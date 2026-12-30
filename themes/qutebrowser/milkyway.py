# milkyway-shell theme for qutebrowser. Copy it to ~/.config/qutebrowser/ and add this near the end of config.py:
#
#     config.source("milkyway.py")
#
# The colours come from the shell (palette.json). When they change, the shell has every running
# qutebrowser read its config again; websites follow the light/dark setting through the desktop portal.
import json
import os

# This platform theme is the one that passes the light/dark setting on to the pages
os.environ["QT_QPA_PLATFORMTHEME"] = "xdgdesktopportal"
c.colors.webpage.preferred_color_scheme = "auto"

p = {
    "bg": "#0A0D15", "panel": "#10141F", "raised": "#1A2131", "line": "#2A3448", "fg": "#E0E6ED", "soft": "#B4BFCC", "muted": "#8793A3", "faint": "#4C586A",
    "red": "#FF6B7A", "yellow": "#FFD166", "green": "#7BE0A0", "accent": "#7FC8FF", "accent2": "#C9A0FF", "ink": "#0A0D15",
    "accent_bg": "#1F2F3F", "red_bg": "#361E27", "yellow_bg": "#362F24", "selection": "#2F4860",
}
try:
    with open(os.path.expanduser("~/.local/state/milkyway-shell/palette.json"), encoding="utf-8") as f:
        p.update(json.load(f))
except (OSError, ValueError):
    pass

# --- Shape and type ---
c.fonts.default_family = ["Inter"]
c.fonts.default_size = "11pt"
c.fonts.tabs.selected = "600 11pt default_family"
c.fonts.hints = "bold 10pt default_family"
c.fonts.keyhint = "11pt default_family"
c.tabs.padding = {"top": 7, "bottom": 7, "left": 12, "right": 12}
c.tabs.favicons.scale = 1.0
c.statusbar.padding = {"top": 6, "bottom": 6, "left": 10, "right": 10}
c.completion.scrollbar.width = 8
c.completion.scrollbar.padding = 2
c.hints.radius = 8
c.hints.padding = {"top": 3, "bottom": 3, "left": 7, "right": 7}
c.hints.border = "1px solid " + p["accent"]
c.keyhint.radius = 12
c.prompt.radius = 12
c.messages.timeout = 4000

# --- Tabs: the open one stands out as a capsule of the accent colour would ---
t = c.colors.tabs
t.bar.bg = p["bg"]
for kind in (t.odd, t.even):
    kind.bg, kind.fg = p["bg"], p["muted"]
for kind in (t.selected.odd, t.selected.even):
    kind.bg, kind.fg = p["accent_bg"], p["fg"]
for kind in (t.pinned.odd, t.pinned.even):
    kind.bg, kind.fg = p["panel"], p["accent"]
for kind in (t.pinned.selected.odd, t.pinned.selected.even):
    kind.bg, kind.fg = p["accent_bg"], p["accent"]
t.indicator.start, t.indicator.stop, t.indicator.error = p["accent2"], p["accent"], p["red"]

# --- Status bar ---
s = c.colors.statusbar
s.normal.bg, s.normal.fg = p["bg"], p["fg"]
s.command.bg, s.command.fg = p["panel"], p["fg"]
s.insert.bg, s.insert.fg = p["accent_bg"], p["accent"]
s.passthrough.bg, s.passthrough.fg = p["accent_bg"], p["accent2"]
s.private.bg, s.private.fg = p["raised"], p["accent2"]
s.command.private.bg, s.command.private.fg = p["raised"], p["accent2"]
s.caret.bg, s.caret.fg = p["selection"], p["fg"]
s.caret.selection.bg, s.caret.selection.fg = p["selection"], p["fg"]
s.progress.bg = p["accent"]
s.url.fg = p["fg"]
s.url.hover.fg = p["accent"]
s.url.success.http.fg, s.url.success.https.fg = p["yellow"], p["green"]
s.url.warn.fg, s.url.error.fg = p["yellow"], p["red"]

# --- Completion ---
m = c.colors.completion
m.fg = [p["fg"], p["soft"], p["muted"]]
m.odd.bg = m.even.bg = p["panel"]
m.category.fg, m.category.bg = p["accent"], p["bg"]
m.category.border.top = m.category.border.bottom = p["bg"]
m.item.selected.fg, m.item.selected.bg = p["fg"], p["selection"]
m.item.selected.border.top = m.item.selected.border.bottom = p["selection"]
m.item.selected.match.fg = m.match.fg = p["accent"]
m.scrollbar.fg, m.scrollbar.bg = p["line"], p["panel"]

# --- Hints, prompts, messages, downloads, menus ---
c.colors.hints.bg, c.colors.hints.fg, c.colors.hints.match.fg = p["panel"], p["fg"], p["accent"]
c.colors.keyhint.bg, c.colors.keyhint.fg, c.colors.keyhint.suffix.fg = p["panel"], p["fg"], p["accent"]
c.colors.prompts.bg, c.colors.prompts.fg = p["panel"], p["fg"]
c.colors.prompts.border = "1px solid " + p["line"]
c.colors.prompts.selected.bg, c.colors.prompts.selected.fg = p["selection"], p["fg"]
for kind, bg, fg in ((c.colors.messages.info, "panel", "fg"), (c.colors.messages.warning, "yellow_bg", "yellow"), (c.colors.messages.error, "red_bg", "red")):
    kind.bg = kind.border = p[bg]
    kind.fg = p[fg]
d = c.colors.downloads
d.bar.bg = p["bg"]
d.start.bg, d.start.fg = p["accent_bg"], p["fg"]
d.stop.bg, d.stop.fg = p["accent"], p["ink"]
d.error.bg, d.error.fg = p["red_bg"], p["red"]
n = c.colors.contextmenu
n.menu.bg, n.menu.fg = p["panel"], p["fg"]
n.selected.bg, n.selected.fg = p["selection"], p["fg"]
n.disabled.bg, n.disabled.fg = p["panel"], p["faint"]
c.colors.tooltip.bg, c.colors.tooltip.fg = p["raised"], p["fg"]
