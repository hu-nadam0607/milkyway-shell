#!/usr/bin/env python3
"""Bluetooth agent for milkyway-shell: pairing with codes, visibility, receiving and sending files.
Lives only as long as there is something to do. One JSON per line: commands on stdin, events on stdout."""
import json, os, shutil, sys, time
import dbus, dbus.service, dbus.mainloop.glib
from gi.repository import GLib, Gio
from lang import t as tr

AGENT, OBEX_AGENT = "/milkyway/agent", "/milkyway/obex"
BZ, OB = "org.bluez", "org.bluez.obex"
PROPS, OM = "org.freedesktop.DBus.Properties", "org.freedesktop.DBus.ObjectManager"
VISIBLE_S = 300

dbus.mainloop.glib.DBusGMainLoop(set_as_default=True)
ses = dbus.SessionBus()
sysb = ses if os.environ.get("MILKYWAY_BT_TEST") else dbus.SystemBus()
loop = GLib.MainLoop()


def emit(ev, **k):
    try:
        print(json.dumps(dict(ev=ev, **k), ensure_ascii=False), flush=True)
    except BrokenPipeError:
        os._exit(0)


def get(bus, svc, path, iface, prop, default=None):
    try:
        return dbus.Interface(bus.get_object(svc, path), PROPS).Get(iface, prop)
    except dbus.DBusException:
        return default


def put(path, iface, prop, val):
    try:
        dbus.Interface(sysb.get_object(BZ, path), PROPS).Set(iface, prop, val)
    except dbus.DBusException as e:
        print(e, file=sys.stderr)


def objects():
    return dbus.Interface(sysb.get_object(BZ, "/"), OM).GetManagedObjects()


def adapter():
    return next((p for p, i in objects().items() if BZ + ".Adapter1" in i), None)


def device(mac):
    return next((p for p, i in objects().items() if str(i.get(BZ + ".Device1", {}).get("Address", "")).upper() == mac.upper()), None)


def name_of(path):
    return str(get(sysb, BZ, path, BZ + ".Device1", "Alias", tr("Unknown device")))


def note(title, body):
    """For the island and the list of notifications"""
    emit("note", title=title, text=body)


WHY = {"AuthenticationFailed": "The code did not match, or the device declined.", "AuthenticationCanceled": "Pairing was cancelled.",
       "AuthenticationRejected": "The device declined pairing.", "AuthenticationTimeout": "The device did not respond in time.",
       "ConnectionAttemptFailed": "The device cannot be reached. Turn it on and put it in pairing mode.", "InProgress": "Another operation is already running.",
       "NoReply": "The device did not respond in time."}


def reason(e):
    return tr(WHY.get(e.get_dbus_name().split(".")[-1], e.get_dbus_message() or "Unknown error"))


class Rejected(dbus.DBusException):
    _dbus_error_name = "org.bluez.Error.Rejected"


class ObexRejected(dbus.DBusException):
    _dbus_error_name = "org.bluez.obex.Error.Rejected"


class Asker:
    """Only one question is shown at a time; the answer comes from the shell."""
    pending, n = None, 0

    def ask(self, kind, ok, err, exc=Rejected, **k):
        if self.pending:
            self.pending[2](self.pending[3]("Interrupted"))
        self.n += 1
        self.pending = (self.n, ok, err, exc)
        emit("ask", id=self.n, kind=kind, **k)

    def reply(self, i, yes, text=""):
        if not self.pending or self.pending[0] != i:
            return
        _, ok, err, exc = self.pending
        self.pending = None
        ok(text) if yes else err(exc("Declined"))

    def drop(self):
        self.pending = None
        emit("closed")


asker = Asker()


class Agent(dbus.service.Object):
    I = BZ + ".Agent1"

    @dbus.service.method(I)
    def Release(self):
        pass

    @dbus.service.method(I, in_signature="o", out_signature="s", async_callbacks=("ok", "err"))
    def RequestPinCode(self, dev, ok, err):
        asker.ask("pin", lambda t: ok(t[:16]), err, device=name_of(dev))

    @dbus.service.method(I, in_signature="o", out_signature="u", async_callbacks=("ok", "err"))
    def RequestPasskey(self, dev, ok, err):
        asker.ask("passkey", lambda t: ok(dbus.UInt32(int(t))) if t.isdigit() and len(t) <= 6 else err(Rejected("Wrong code")), err, device=name_of(dev))

    @dbus.service.method(I, in_signature="ou", async_callbacks=("ok", "err"))
    def RequestConfirmation(self, dev, key, ok, err):
        asker.ask("confirm", lambda t: ok(), err, device=name_of(dev), code="%06d" % key)

    @dbus.service.method(I, in_signature="o", async_callbacks=("ok", "err"))
    def RequestAuthorization(self, dev, ok, err):
        asker.ask("authorize", lambda t: ok(), err, device=name_of(dev))

    @dbus.service.method(I, in_signature="os", async_callbacks=("ok", "err"))
    def AuthorizeService(self, dev, uuid, ok, err):
        if get(sysb, BZ, dev, BZ + ".Device1", "Paired", False):   # pairing was already approved
            ok()
        else:
            asker.ask("authorize", lambda t: ok(), err, device=name_of(dev))

    @dbus.service.method(I, in_signature="os")
    def DisplayPinCode(self, dev, pin):
        emit("show", device=name_of(dev), code=str(pin), entered=0)

    @dbus.service.method(I, in_signature="ouq")
    def DisplayPasskey(self, dev, key, entered):
        emit("show", device=name_of(dev), code="%06d" % key, entered=int(entered))

    @dbus.service.method(I)
    def Cancel(self):
        asker.drop()


class ObexAgent(dbus.service.Object):
    I = OB + ".Agent1"

    @dbus.service.method(I)
    def Release(self):
        pass

    @dbus.service.method(I)
    def Cancel(self):
        asker.drop()

    @dbus.service.method(I, in_signature="o", out_signature="s", async_callbacks=("ok", "err"))
    def AuthorizePush(self, path, ok, err):
        p = dbus.Interface(ses.get_object(OB, path), PROPS).GetAll(OB + ".Transfer1")
        name = os.path.basename(str(p.get("Name", "")).replace("\\", "/")).lstrip(".") or tr("file")
        mac = str(get(ses, OB, p.get("Session", "/"), OB + ".Session1", "Destination", ""))
        dev = device(mac)
        who = name_of(dev) if dev else mac

        def yes(_):
            track(path, "in", name, who)
            ok("%d-%s" % (time.time(), name))     # obexd writes to its own cache; the finished file is moved from there
        asker.ask("file", yes, err, exc=ObexRejected, device=who, file=name, size=int(p.get("Size", 0)))


transfers = {}


def downloads():
    return GLib.get_user_special_dir(GLib.UserDirectory.DIRECTORY_DOWNLOAD) or os.path.expanduser("~")


def deliver(src, name):
    stem, ext = os.path.splitext(name)
    dst, i = os.path.join(downloads(), name), 1
    while os.path.exists(dst):
        dst, i = os.path.join(downloads(), "%s (%d)%s" % (stem, i, ext)), i + 1
    shutil.move(src, dst)
    return dst


def track(path, way, name, who, done=None, before=0, whole=0):
    """Follows a transfer to its end. "before" and "whole" are the bytes of all the files, if there are several."""
    def changed(iface, ch, _inv):
        t = transfers.get(path)
        if not t:
            return
        try:
            a = dbus.Interface(ses.get_object(OB, path), PROPS).GetAll(OB + ".Transfer1")
            t["size"], t["file"] = int(a.get("Size", t["size"])), str(a.get("Filename", t["file"]))
        except dbus.DBusException:
            pass
        st = str(ch.get("Status", ""))
        if st in ("complete", "error"):
            settle(path, st == "complete")
        elif "Transferred" in ch and (whole or t["size"]):
            emit("progress", name=name, way=way, ratio=round(min(1, (before + int(ch["Transferred"])) / (whole or t["size"])), 3))
    match = ses.add_signal_receiver(changed, "PropertiesChanged", PROPS, path=path)
    transfers[path] = dict(way=way, name=name, who=who, size=0, file="", done=done, match=match, cancelled=False)
    if way == "in":
        emit("progress", name=name, way=way, ratio=0)


def settle(path, good):
    t = transfers.pop(path, None)
    if not t:
        return
    t["match"].remove()
    if t["done"]:
        t["done"](good)
        return
    if good:
        emit("progress", name=t["name"], way="in", ratio=1)
    emit("progress", name="", ratio=0)
    if good:
        try:
            note(tr("File received: ") + t["who"], deliver(t["file"], t["name"]).replace(os.path.expanduser("~"), "~", 1))
        except OSError as e:
            good = False
            print(e, file=sys.stderr)
    if not good:
        note(tr("Receiving was cancelled") if t["cancelled"] else tr("Could not receive the file"), t["name"] + " • " + t["who"])
    idle()


def gone(path, _interfaces):
    """The other side may vanish without a word; if it did say something, that arrives first"""
    if path in transfers:
        GLib.timeout_add(500, lambda: settle(path, False))


def cancel():
    if state["stop"]:
        state["stop"]()
    for path, t in list(transfers.items()):
        t["cancelled"] = True
        dbus.Interface(ses.get_object(OB, path), OB + ".Transfer1").Cancel(reply_handler=lambda: None, error_handler=lambda e: print(e, file=sys.stderr))
        GLib.timeout_add(1500, lambda path=path: settle(path, False))      # in case nobody confirms it


state = dict(registered=False, obex=False, until=0, timer=0, pairing=0, sending=False, picking=False, stop=None, old_timeout=None)


def register():
    if state["registered"]:
        return
    m = dbus.Interface(sysb.get_object(BZ, "/org/bluez"), BZ + ".AgentManager1")
    m.RegisterAgent(AGENT, "KeyboardDisplay")
    m.RequestDefaultAgent(AGENT)
    state["registered"] = True


def pair(mac):
    state["pairing"] += 1
    register()
    ad = adapter()

    def end(good, text):
        state["pairing"] -= 1
        emit("result", ok=good, text=text)
        idle()

    def paired(dev):
        put(dev, BZ + ".Device1", "Trusted", True)       # so it can reconnect by itself later
        n = name_of(dev)
        dbus.Interface(sysb.get_object(BZ, dev), BZ + ".Device1").Connect(
            reply_handler=lambda: end(True, tr("Connected: ") + n), timeout=20,
            error_handler=lambda e: end(True, tr("Paired: ") + n))      # phones often have nothing to connect to

    def go(dev):
        d = dbus.Interface(sysb.get_object(BZ, dev), BZ + ".Device1")
        if get(sysb, BZ, dev, BZ + ".Device1", "Paired", False):
            return paired(dev)

        def fail(e):
            asker.drop()
            paired(dev) if e.get_dbus_name().endswith("AlreadyExists") else end(False, reason(e))
        d.Pair(reply_handler=lambda: (emit("closed"), paired(dev)), error_handler=fail, timeout=90)

    dev = device(mac)
    if dev:
        return go(dev)
    # BlueZ soon forgets unknown devices after a scan, so look for it again
    a = dbus.Interface(sysb.get_object(BZ, ad), BZ + ".Adapter1")
    try:
        a.StartDiscovery()
    except dbus.DBusException:
        pass
    tries = [0]

    def look():
        tries[0] += 1
        dev = device(mac)
        if not dev and tries[0] < 12:
            return True
        try:
            a.StopDiscovery()
        except dbus.DBusException:
            pass
        go(dev) if dev else end(False, tr("The device is no longer visible. Search again."))
        return False
    GLib.timeout_add(1000, look)


def tick():
    if time.time() < state["until"] or transfers or asker.pending:
        return True
    state["timer"] = 0
    visible(False)
    return False


def visible(on):
    ad = adapter()
    if not ad:
        return emit("result", ok=False, text=tr("No Bluetooth adapter."))
    A = BZ + ".Adapter1"
    if on:
        register()
        if state["old_timeout"] is None:
            state["old_timeout"] = get(sysb, BZ, ad, A, "DiscoverableTimeout", dbus.UInt32(180))
        put(ad, A, "DiscoverableTimeout", dbus.UInt32(VISIBLE_S + 60))      # safety net in case the agent dies
        put(ad, A, "Pairable", True)
        put(ad, A, "Discoverable", True)
        try:
            if not state["obex"]:
                dbus.Interface(ses.get_object(OB, "/org/bluez/obex"), OB + ".AgentManager1").RegisterAgent(OBEX_AGENT)
                state["obex"] = True
        except dbus.DBusException as e:
            print(e, file=sys.stderr)
        state["until"] = time.time() + VISIBLE_S
        if not state["timer"]:
            state["timer"] = GLib.timeout_add_seconds(2, tick)
        emit("visible", on=True, until=int(state["until"] * 1000), files=state["obex"])
    else:
        state["until"] = 0
        if state["timer"]:
            GLib.source_remove(state["timer"])
            state["timer"] = 0
        put(ad, A, "Discoverable", False)
        if state["old_timeout"] is not None:
            put(ad, A, "DiscoverableTimeout", state["old_timeout"])
            state["old_timeout"] = None
        emit("visible", on=False, until=0, files=False)
        idle()


# A phone paired at its own request: trust it, so it can connect by itself later
def dev_changed(iface, ch, _inv, path=None):
    if iface == BZ + ".Device1" and ch.get("Paired") and not state["pairing"]:
        put(path, iface, "Trusted", True)
        emit("closed")
        emit("result", ok=True, text=tr("Paired: ") + name_of(path))


def send(mac):
    state["picking"] = True

    def picked(p, res):
        state["picking"] = False
        _, out, _ = p.communicate_utf8_finish(res)
        files = [f for f in (out or "").split("\n") if os.path.isfile(f)]
        push(mac, files) if files else idle()
    p = Gio.Subprocess.new(["zenity", "--file-selection", "--multiple", "--separator=\n", "--title=" + tr("Send over Bluetooth")],
                           Gio.SubprocessFlags.STDOUT_PIPE | Gio.SubprocessFlags.STDERR_SILENCE)
    p.communicate_utf8_async(None, None, picked)


def push(mac, files):
    if state["sending"]:
        return note(tr("Could not send the file"), tr("Another operation is already running."))
    dev = device(mac)
    who = name_of(dev) if dev else mac
    what = os.path.basename(files[0]) if len(files) == 1 else tr("%d files") % len(files)
    sizes = [os.path.getsize(f) for f in files]
    cl = dbus.Interface(ses.get_object(OB, "/org/bluez/obex"), OB + ".Client1")
    job = dict(session=None, cancelled=False)

    def stop():
        job["cancelled"] = True
        if not job["session"]:      # still calling the other device
            end(False)

    def end(good, why=""):
        if job["session"]:
            cl.RemoveSession(job["session"], reply_handler=lambda: None, error_handler=lambda e: None)
        state["sending"], state["stop"] = False, None
        if good:
            emit("progress", name=what, way="out", ratio=1)
        emit("progress", name="", ratio=0)
        if good:
            note(tr("Sent: ") + who, what)
        else:
            note(tr("Sending was cancelled") if job["cancelled"] else tr("Could not send the file"), what + " • " + (why or who))
        idle()

    def opened(session):
        if job["cancelled"]:
            cl.RemoveSession(session, reply_handler=lambda: None, error_handler=lambda e: None)
            return
        job["session"] = session
        step(0)

    def failed(_error):
        if not job["cancelled"]:
            end(False, tr("The device is not accepting files right now."))

    def step(i):
        if i == len(files):
            return end(True)
        if job["cancelled"]:
            return end(False)
        try:
            path, _ = dbus.Interface(ses.get_object(OB, job["session"]), OB + ".ObjectPush1").SendFile(files[i])
        except dbus.DBusException as e:
            return end(False, reason(e))
        track(path, "out", os.path.basename(files[i]), who, lambda good: step(i + 1) if good else end(False), sum(sizes[:i]), sum(sizes))

    state["sending"], state["stop"] = True, stop
    emit("progress", name=what, way="out", ratio=0)
    cl.CreateSession(mac, {"Target": "opp"}, reply_handler=opened, timeout=40, error_handler=failed)


def busy():
    return state["until"] or state["pairing"] or state["sending"] or state["picking"] or transfers or asker.pending


def idle():
    GLib.timeout_add(300, lambda: (None if busy() else loop.quit(), False)[1])


def on_line(ch, cond):
    line = ch.readline() if cond & GLib.IO_IN else ""
    if not line:              # the shell closed the pipe: don't stay visible with nobody listening
        loop.quit()
        return False
    try:
        c = json.loads(line)
        {"pair": lambda: pair(c["mac"]), "visible": lambda: visible(bool(c["on"])), "send": lambda: send(c["mac"]), "cancel": cancel,
         "reply": lambda: asker.reply(c["id"], bool(c["ok"]), str(c.get("text", "")))}[c["cmd"]]()
    except Exception as e:
        print(repr(e), file=sys.stderr)
        emit("result", ok=False, text=tr("Bluetooth error: ") + (e.get_dbus_message() if isinstance(e, dbus.DBusException) else str(e)))
        idle()
    return True


if __name__ == "__main__":
    Agent(sysb, AGENT)
    ObexAgent(ses, OBEX_AGENT)
    sysb.add_signal_receiver(dev_changed, "PropertiesChanged", PROPS, path_keyword="path")
    ses.add_signal_receiver(gone, "InterfacesRemoved", OM, bus_name=OB)
    io = GLib.IOChannel.unix_new(0)
    io.set_encoding("utf-8")
    GLib.io_add_watch(io, GLib.PRIORITY_DEFAULT, GLib.IO_IN | GLib.IO_HUP, on_line)
    try:
        from gi.repository import GLibUnix
        on_signal = GLibUnix.signal_add
    except (ImportError, AttributeError):
        on_signal = GLib.unix_signal_add
    for s in (15, 2):
        on_signal(GLib.PRIORITY_HIGH, s, loop.quit)
    try:
        loop.run()
    finally:
        if state["until"]:
            visible(False)
