"""The milkyway cursor: dark, with an outline in the colours of the wallpaper; while something is loading, a moon goes round its planet.

Drawn as SVG on a board of 64 by 64, stored in the format of X cursors, which is what Wayland uses too.
"""
import hashlib
import math
import os
import struct

DATA = os.environ.get("XDG_DATA_HOME") or os.path.join(os.path.expanduser("~"), ".local/share")
SIZES = (24, 32, 48)           # what programs ask for; the board is a third larger than that
FRAMES, DELAY = 24, 50         # one round of the moon in 1.2 seconds
BODY = "#0A101B"


def mix(a, b, t):
    x, y = ([int(h[i:i + 2], 16) for i in (1, 3, 5)] for h in (a, b))
    return "#%02X%02X%02X" % tuple(round(m * (1 - t) + n * t) for m, n in zip(x, y))


class Pen:
    def __init__(self, c1, c2, small):
        self.c1, self.c2, self.small = mix(c1, "#FFFFFF", 0.38 if small else 0.18), mix(c2, "#FFFFFF", 0.38 if small else 0.18), small

    def shape(self, *parts, w=5.2, extra=""):
        """Outline first and the body on top, so that several parts get one contour"""
        s, w = "".join(parts), w * (1.5 if self.small else 1.12)
        return (f'<defs><linearGradient id="g" gradientUnits="userSpaceOnUse" x1="8" y1="6" x2="54" y2="58"><stop offset="0" stop-color="{self.c1}"/><stop offset="1" stop-color="{self.c2}"/></linearGradient></defs>'
                f'<g stroke="#000" stroke-opacity=".5" stroke-width="{w + 2.8}" stroke-linejoin="round" fill="none">{s}</g>'
                f'<g stroke="url(#g)" stroke-width="{w}" stroke-linejoin="round" fill="url(#g)">{s}</g><g fill="{BODY}">{s}</g>' + ("" if self.small else extra))

    def star(self, r):
        k = r * 0.13
        return f'<path fill="#fff" d="M32 {32 - r}Q{32 + k} {32 - k} {32 + r} 32Q{32 + k} {32 + k} 32 {32 + r}Q{32 - k} {32 + k} {32 - r} 32Q{32 - k} {32 - k} 32 {32 - r}Z"/>'

    def planet(self, x, y, r, a):
        big = r * 1.62
        at = lambda d: f"{x + big * math.cos(math.radians(d)):.2f} {y + big * math.sin(math.radians(d)):.2f}"
        mx, my = at(a).split()
        return (f'<defs><radialGradient id="p" cx=".36" cy=".32" r=".8"><stop offset="0" stop-color="{self.c1}"/><stop offset=".55" stop-color="{mix(self.c1, BODY, 0.45)}"/><stop offset="1" stop-color="{BODY}"/></radialGradient></defs>'
                f'<circle cx="{x}" cy="{y}" r="{big}" fill="{BODY}" fill-opacity=".55" stroke="#000" stroke-opacity=".45" stroke-width="{r * 0.5}"/><circle cx="{x}" cy="{y}" r="{r}" fill="url(#p)"/>'
                f'<circle cx="{x}" cy="{y}" r="{big}" fill="none" stroke="{self.c1}" stroke-opacity=".3" stroke-width="{r * 0.18}"/>'
                f'<path d="M{at(a - 250)}A{big} {big} 0 1 1 {at(a)}" fill="none" stroke="{self.c1}" stroke-width="{r * 0.26}" stroke-linecap="round"/><circle cx="{mx}" cy="{my}" r="{r * 0.34}" fill="#fff"/>')

    def badge(self, path):
        """A small sign next to the arrow"""
        return (f'<circle cx="46" cy="50" r="10.5" fill="{BODY}" stroke="{self.c1}" stroke-width="{3 if self.small else 2.2}"/>'
                f'<path d="{path}" fill="none" stroke="#fff" stroke-width="{3.6 if self.small else 2.8}" stroke-linecap="round" stroke-linejoin="round"/>')


ARROW = '<path d="M12 8L12 47Q12 50 14.4 48L23 40.4L41 39.6Q44.4 39.3 42 37L14.6 7Q12 4.6 12 8Z"/>'
HAND = ('<rect x="21" y="7" width="8.6" height="32" rx="4.3"/><rect x="29" y="22" width="8.2" height="18" rx="4.1"/><rect x="36.6" y="24" width="8" height="18" rx="4"/>'
        '<rect x="44" y="27" width="7.6" height="17" rx="3.8"/><path d="M21 34L51.6 34V42Q51.6 57 37 57H33Q26 57 21.6 50.6L12.6 38.6Q10.4 35 13.6 33.2Q16.4 32 18.6 34.6L21 37.4Z"/>')
OPEN = ('<rect x="17" y="14" width="7.6" height="28" rx="3.8"/><rect x="25" y="9" width="7.8" height="30" rx="3.9"/><rect x="33.2" y="10.4" width="7.8" height="30" rx="3.9"/><rect x="41.4" y="16" width="7.4" height="26" rx="3.7"/>'
        '<path d="M17 34H48.8V42Q48.8 57 35 57H32Q25 57 20.6 50.6L11 39.4Q8.8 36 12 34Q14.6 32.8 17 35.6Z"/>')
GRAB = ('<rect x="17" y="23" width="8.4" height="20" rx="4.2"/><rect x="25" y="19.6" width="8.4" height="20" rx="4.2"/><rect x="33" y="20" width="8.4" height="20" rx="4.2"/><rect x="41" y="23" width="8.4" height="20" rx="4.2"/>'
        '<path d="M17 32H49.4V42Q49.4 56 35 56H32Q24 56 20 49L13 40Q12 35 17 35Z"/>')
BEAM = '<path d="M24 9H29.6L32 11.4L34.4 9H40V13H35.4L34 14.6V49.4L35.4 51H40V55H34.4L32 52.6L29.6 55H24V51H28.6L30 49.4V14.6L28.6 13H24Z"/>'
CROSS = '<rect x="30.6" y="8" width="2.8" height="17"/><rect x="30.6" y="39" width="2.8" height="17"/><rect y="30.6" x="8" height="2.8" width="17"/><rect y="30.6" x="39" height="2.8" width="17"/>'
NO = '<path fill-rule="evenodd" d="M32 11A21 21 0 1 0 32 53A21 21 0 1 0 32 11ZM32 17.6A14.4 14.4 0 0 1 40.4 20.3L20.3 40.4A14.4 14.4 0 0 1 32 17.6ZM43.7 23.6A14.4 14.4 0 0 1 23.6 43.7Z"/>'
LENS = '<path d="M41.6 37.2L54 49.6Q56 52 54 54Q52 56 49.6 54L37.2 41.6Z"/><circle cx="27" cy="27" r="17"/>'


def head(*turns):
    return "".join(f'<g transform="rotate({d} 32 32)"><path d="M32 7L41 18H23Z"/><rect x="29.6" y="16" width="4.8" height="14"/></g>' for d in turns)


def bar(turn):
    """Arrows to both sides of a line, for the edge between two columns or rows"""
    return f'<g transform="rotate({turn} 32 32)"><rect x="29.8" y="12" width="4.4" height="40"/><path d="M6 32L16 23V41Z"/><rect x="14" y="29.8" width="10" height="4.4"/><path d="M58 32L48 23V41Z"/><rect x="40" y="29.8" width="10" height="4.4"/></g>'


def drawings():
    """name: (hot spot, function drawing it with a pen for the moon at an angle, other names); moving ones are named in MOVING"""
    tip, mid = (12, 6), (32, 32)
    both = lambda *t: lambda q, a: q.shape(head(*t), w=4.4, extra=q.star(4.6))
    arrow = lambda sign: lambda q, a: q.shape(ARROW) + q.badge(sign)
    lens = lambda sign: lambda q, a: q.shape(LENS, w=4.4) + f'<path d="{sign}" stroke="#fff" stroke-width="{4.4 if q.small else 3.4}" stroke-linecap="round"/>'
    return {
        "default": (tip, lambda q, a: q.shape(ARROW), "left_ptr arrow top_left_arrow X_cursor right_ptr center_ptr"),
        "pointer": ((25, 6), lambda q, a: q.shape(HAND, extra="".join(f'<path d="M{x} 31V39" stroke="{q.c1}" stroke-opacity=".55" stroke-width="1.4" stroke-linecap="round"/>' for x in (29.3, 36.9, 44.3))),
                    "hand2 hand pointing_hand 9d800788f1b08800ae810202380a0822 e29285e634086352946a0e7090d73106"),
        "text": (mid, lambda q, a: q.shape(BEAM, w=3.8, extra=q.star(5.4)), "xterm ibeam"),
        "vertical-text": (mid, lambda q, a: f'<g transform="rotate(90 32 32)">{q.shape(BEAM, w=3.8, extra=q.star(5.4))}</g>', ""),
        "progress": (tip, lambda q, a: q.shape(ARROW) + q.planet(46, 49, 7.4 if q.small else 6.8, a), "left_ptr_watch half-busy 00000000000000020006000e7e9ffc3f 3ecb610c1bf2410f44200f48c40d3599 08e8e1c95fe2fc01f976f1e063a24ccd"),
        "wait": (mid, lambda q, a: q.planet(32, 32, 14, a), "watch clock"),
        "grab": (mid, lambda q, a: q.shape(OPEN), "openhand hand1 5aca4d189052212118709018842178c0"),
        "grabbing": (mid, lambda q, a: q.shape(GRAB), "closedhand dnd-none fcf21c00b30f7e3f83fe0dfd12e71cff"),
        "all-scroll": (mid, both(0, 90, 180, 270), "fleur size_all all-resize move dnd-move 4498f0e0c1937ffe01fd06f973665830 9081237383d90e509aa00f00170e968f"),
        "ew-resize": (mid, both(90, 270), "e-resize w-resize sb_h_double_arrow h_double_arrow left_side right_side size_hor size-hor 028006030e0e7ebffc7f7070c0600140 14fef782d02440884392942c1120523"),
        "ns-resize": (mid, both(0, 180), "n-resize s-resize sb_v_double_arrow v_double_arrow double_arrow top_side bottom_side size_ver size-ver 00008160000006810000408080010102 2870a09082c103050810ffdffffe0204"),
        "nesw-resize": (mid, both(45, 225), "ne-resize sw-resize fd_double_arrow top_right_corner bottom_left_corner size_bdiag size-bdiag fcf1c3c7cd4491d801f1e1c78f100000"),
        "nwse-resize": (mid, both(135, 315), "nw-resize se-resize bd_double_arrow top_left_corner bottom_right_corner size_fdiag size-fdiag c7088f0f3e6c8088236ef8e1e3e70000"),
        "col-resize": (mid, lambda q, a: q.shape(bar(0), w=4), "split_h"),
        "row-resize": (mid, lambda q, a: q.shape(bar(90), w=4), "split_v"),
        "crosshair": (mid, lambda q, a: q.shape(CROSS, w=3.6, extra=q.star(5)), "cross tcross cross_reverse diamond_cross color-picker"),
        "cell": (mid, lambda q, a: q.shape('<rect x="28.6" y="12" width="6.8" height="40"/><rect x="12" y="28.6" width="40" height="6.8"/>', w=4.6), "plus"),
        "not-allowed": (mid, lambda q, a: q.shape(NO, w=3.8), "crossed_circle forbidden circle 03b6e0fcb3499374a867c041f52298f0"),
        "no-drop": (tip, arrow("M42.4 46.4L49.6 53.6M49.6 46.4L42.4 53.6"), "dnd-no-drop dnd_no_drop"),
        "copy": (tip, arrow("M46 45V55M41 50H51"), "dnd-copy 1081e37283d90000800003c07f3ef6bf 6407b0e94181790501fd1e167b474872 b66166c04f8c3109214a4fbd64a50fc8"),
        "alias": (tip, arrow("M42 54L50 46M44.4 45.6H50.4V51.6"), "link dnd-link 3085a0e285430894940527032f8b26df 640fb0e74195791501fd1ed57b41487f a2a266d0498c3104214a47bd64ab0fc8"),
        "context-menu": (tip, arrow("M41.6 46.4H50.4M41.6 50H50.4M41.6 53.6H50.4"), "dnd-ask"),
        "help": (tip, arrow("M43 47.4Q43 44.4 46 44.4Q49 44.4 49 47Q49 49 46 50.4V51.4M46 55V55.1"), "question_arrow whats_this left_ptr_help 5c6cd98b3f3ebcb1f9c7f1c204630408 d9ce0ab605698f320427677b458ad60b"),
        "zoom-in": ((27, 27), lens("M27 19V35M19 27H35"), ""),
        "zoom-out": ((27, 27), lens("M19 27H35"), ""),
    }


MOVING = ("progress", "wait")


def stamp(p):
    with open(__file__, "rb") as f:
        return hashlib.sha1(f.read() + (p["accent"] + p["accent2"]).encode()).hexdigest()


def build(p, name, write):
    """Draws the theme into a folder of this name. Needs librsvg and pycairo; without them there is no cursor of ours."""
    import cairo
    import gi
    gi.require_version("Rsvg", "2.0")
    from gi.repository import Rsvg
    base = os.path.join(DATA, "icons", name)
    for n, (hot, draw, others) in drawings().items():
        images = []
        for size in SIZES:
            px = round(size * 4 / 3)
            pen = Pen(p["accent"], p["accent2"], size < 32)
            for i in range(FRAMES if n in MOVING else 1):
                body = f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 64 64">{draw(pen, i * 360 / FRAMES - 60)}</svg>'
                surface = cairo.ImageSurface(cairo.FORMAT_ARGB32, px, px)
                box = Rsvg.Rectangle()
                box.x = box.y = 0
                box.width = box.height = px
                Rsvg.Handle.new_from_data(body.encode()).render_document(cairo.Context(surface), box)
                surface.flush()
                images.append((size, px, [min(px - 1, round(v * px / 64)) for v in hot], bytes(surface.get_data())))
        toc, chunks, pos = b"", b"", 16 + 12 * len(images)
        for size, px, (x, y), data in images:
            toc += struct.pack("<3I", 0xFFFD0002, size, pos)
            chunk = struct.pack("<9I", 36, 0xFFFD0002, size, 1, px, px, x, y, DELAY if n in MOVING else 0) + data
            chunks += chunk
            pos += len(chunk)
        write(os.path.join(base, "cursors", n), b"Xcur" + struct.pack("<3I", 16, 0x10000, len(images)) + toc + chunks)
        for o in others.split():
            link = os.path.join(base, "cursors", o)
            if not os.path.islink(link):
                os.symlink(n, link)
    write(os.path.join(base, "index.theme"), f"[Icon Theme]\nName={name}\nComment=Made by milkyway-shell (scripts/backend/cursors.py) in the colours of the wallpaper\nInherits=Adwaita\n".encode())
    write(os.path.join(base, "stamp"), stamp(p).encode())
