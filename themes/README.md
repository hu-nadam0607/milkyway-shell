# Themes for the terminal and its programs

All of them follow the shell while running: light or dark, and the colour of the wallpaper.
`scripts/app_themes.py` works out the colours; the shell runs it when its own change.

`install.sh` offers to set these up. By hand it goes like this:

- **LazyVim:** copy `nvim/lazyvim.lua` to `~/.config/nvim/lua/plugins/milkyway.lua`.
- **Yazi:** put this in `~/.config/yazi/theme.toml` (the flavor is generated from `yazi/flavor.toml`, by turns as `milkyway-a` and `milkyway-b`):

  ```toml
  [flavor]
  dark  = "milkyway-a"
  light = "milkyway-a"
  ```
- **Ghostty:** `theme = milkyway` in `~/.config/ghostty/config` (in `config.ghostty` if you have that one), then restart the shell: it writes the theme file.
  `app-notifications = no-config-reload` keeps Ghostty from announcing every change of colour.
- **Starship:** copy `starship.toml` to `~/.config/starship.toml`. It takes its colours from the terminal, so it wants the Ghostty theme too.

## GTK and Qt programs

These change while running as well (`scripts/backend/toolkits.py`). Transparency and blur, menus included, come from Niri (`modules/rules.kdl`).

- **GTK 3 and 4** (needs `adw-gtk-theme`): copy `gtk/gtk-3.css` to `~/.config/gtk-3.0/gtk.css`, `gtk/thunar.css` next to it, and
  `gtk/gtk-4.css` to `~/.config/gtk-4.0/gtk.css`. Then `gsettings set org.gnome.desktop.interface gtk-theme milkyway-a` and restart the shell.
  The themes `milkyway-a` and `milkyway-b` are generated in `~/.local/share/themes` and used by turns.
- **Qt 5 and 6** (needs `qtengine` and `darkly`): copy `qt/qtengine.json` to `~/.config/qtengine/config.json`. The Niri config sets
  `QT_QPA_PLATFORMTHEME`; programs started before that need a new login.
- **KDE programs:** copy `qt/kdeglobals` to `~/.config/kdeglobals`, or set `ColorScheme=milkyway` in the one you have.
- **Luciole:** nothing to do. It has a look of its own and only gets told light or dark (`color_scheme` in its `config.toml`).
- **Shotcut, Qt Creator:** have themes of their own; the shell sets the light or dark one for their next start.
- **qutebrowser:** copy `qutebrowser/milkyway.py` to `~/.config/qutebrowser/` and add `config.source("milkyway.py")` near the end of `config.py`.
  A start page in `startpage/index.html` gets the colours in `startpage/milkyway.css`, if it links to that.
- **Blender:** copy `blender/milkyway.py` to `~/.config/blender/<version>/scripts/startup/` and restart Blender; a new version of Blender needs a new copy.
  The saved theme stays as it is: "Follow Milkyway" under Preferences, Themes switches between the two.
- **Icons and cursor:** nothing to do, they are switched on in Settings, Appearance (`icons/README.md`). `papirus-icon-theme` has the pictures of most programs,
  `python-cairo` is needed for the cursor. The Niri config has to include `modules/cursor.kdl`, as the one in `niri/` does.
- **No window buttons:** `gsettings set org.gnome.desktop.wm.preferences button-layout ''` for GTK; for Qt `prefer-no-csd` in the Niri config is enough.
