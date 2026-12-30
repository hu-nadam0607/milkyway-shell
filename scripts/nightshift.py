#!/usr/bin/env python3
"""Night Shift: colour temperature through the wlr-gamma-control protocol, no other program needed.
Input, one per line:  <kelvin> <fade ms>  |  off <fade ms>   (off: fade back to neutral, then exit)
Output: ok | busy (another program controls it) | unsupported (the compositor can't do it)
Exits together with the shell, and the compositor then restores the original colours. Sleeps when idle."""
import array, math, os, select, socket, struct, sys, time

MGR = b"zwlr_gamma_control_manager_v1"
NEUTRAL = 6500


def white(k):
    t = k / 100
    return 1.0, 0.39008 * math.log(t) - 0.63184, 0.54321 * math.log(t - 10) - 1.19625


def ramps(k, size):
    ref, out = white(NEUTRAL), array.array("H")
    for c, r in zip(white(k), ref):
        m = 65535 * min(1.0, max(0.0, c / r)) / (size - 1)
        out.extend(int(i * m + 0.5) for i in range(size))
    return out.tobytes()


class Way:
    def __init__(self):
        path = os.path.join(os.environ.get("XDG_RUNTIME_DIR", ""), os.environ.get("WAYLAND_DISPLAY", "wayland-0"))
        self.s = socket.socket(socket.AF_UNIX)
        self.s.connect(path)
        self.buf, self.next, self.mgr = b"", 4, 0
        self.outs = {}      # registry name -> gamma control id
        self.wait = []      # outputs announced before the manager
        self.size = {}      # gamma control -> table size
        self.synced = False
        self.req(1, 1, struct.pack("<I", 2))        # get_registry
        self.req(1, 0, struct.pack("<I", 3))        # sync

    def req(self, obj, op, data=b"", fd=None):
        msg = struct.pack("<IHH", obj, op, 8 + len(data)) + data
        if fd is None:
            self.s.sendall(msg)
        else:
            socket.send_fds(self.s, [msg], [fd])

    def new(self):
        self.next += 1
        return self.next - 1

    def bind(self, name, iface):
        i, n = self.new(), iface + b"\0"
        self.req(2, 0, struct.pack("<II", name, len(n)) + n + b"\0" * (-len(n) % 4) + struct.pack("<II", 1, i))
        return i

    def output(self, name):
        out, ctl = self.bind(name, b"wl_output"), self.new()
        self.req(self.mgr, 0, struct.pack("<II", ctl, out))
        self.outs[name] = ctl

    def read(self):
        """True if a new or changed monitor needs the table written again."""
        data = self.s.recv(65536)
        if not data:
            sys.exit(1)
        self.buf += data
        fresh = False
        while len(self.buf) >= 8:
            obj, op, ln = struct.unpack("<IHH", self.buf[:8])
            if len(self.buf) < ln:
                break
            d, self.buf = self.buf[8:ln], self.buf[ln:]
            if obj == 1 and op == 0:                # wl_display.error
                say("unsupported")
                sys.exit(3)
            elif obj == 2 and op == 0:
                name, n = struct.unpack("<II", d[:8])
                iface = d[8:8 + n - 1]
                if iface == MGR:
                    self.mgr = self.bind(name, MGR)
                    for w in self.wait:
                        self.output(w)
                    self.wait = []
                elif iface == b"wl_output":
                    self.output(name) if self.mgr else self.wait.append(name)
            elif obj == 2 and op == 1:              # monitor unplugged
                ctl = self.outs.pop(struct.unpack("<I", d[:4])[0], None)
                if ctl and self.size.pop(ctl, None):
                    self.req(ctl, 1)
            elif obj == 3:
                self.synced = True
            elif obj in self.outs.values():
                if op == 0:
                    self.size[obj] = struct.unpack("<I", d[:4])[0]
                    fresh = True
                else:                               # failed
                    self.size.pop(obj, None)
                    self.outs = {k: v for k, v in self.outs.items() if v != obj}
                    self.req(obj, 1)
        return fresh

    def paint(self, k):
        done = {}
        for ctl, n in self.size.items():
            if n < 2:
                continue
            if n not in done:
                done[n] = ramps(k, n)
            fd = os.memfd_create("gamma")
            os.write(fd, done[n])
            os.lseek(fd, 0, 0)
            self.req(ctl, 0, struct.pack(""), fd)
            os.close(fd)


def say(t):
    print(t, flush=True)


def main():
    w = Way()
    while not w.synced:
        w.read()
    if not w.mgr:
        say("unsupported")
        return 3
    # Second round trip: by now every output has reported its table size or an error
    w.synced = False
    cb = w.new()
    w.req(1, 0, struct.pack("<I", cb))
    t0 = time.monotonic()
    while len(w.size) < len(w.outs) and time.monotonic() - t0 < 2:
        if select.select([w.s], [], [], 0.5)[0]:
            w.read()
    if not w.size:
        say("busy")
        return 4
    say("ok")

    cur = a = b = float(NEUTRAL)
    start, dur, leaving, moving = 0.0, 0.001, False, False
    pend = b""
    while True:
        # Nobody sees steps below 0.1%, so long fades can wake up less often
        gap = min(0.5, max(0.033, dur / max(1, abs(b - a)) * 8)) if moving else None
        r = select.select([w.s, 0], [], [], gap)[0]
        fresh = w.s in r and w.read()
        if 0 in r:
            data = os.read(0, 4096)
            if not data:
                return 0
            pend += data
            *lines, pend = pend.split(b"\n")
            for ln in lines:
                p = ln.split()
                if len(p) != 2:
                    continue
                leaving = p[0] == b"off"
                a, b = cur, float(NEUTRAL) if leaving else min(6500.0, max(1500.0, float(p[0])))
                start, dur, moving = time.monotonic(), max(0.001, float(p[1]) / 1000), True
        if moving:
            t = min(1.0, (time.monotonic() - start) / dur)
            cur = a + (b - a) * (t * t * (3 - 2 * t))
            moving = t < 1
            fresh = True
        if fresh:
            w.paint(cur)
        if leaving and not moving:
            return 0


if __name__ == "__main__":
    try:
        sys.exit(main())
    except (KeyboardInterrupt, BrokenPipeError, ConnectionError):
        sys.exit(1)
