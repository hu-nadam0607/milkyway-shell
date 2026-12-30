# milkyway-shell

A desktop shell for [Niri](https://github.com/YaLTeR/niri), written in [Quickshell](https://quickshell.org): a bar and frame that panels
grow out of, an island with dashboard, media, performance and weather, launcher, notifications, wallpapers, lock screen, settings,
quick switches, administrator password prompt (polkit), idle handling, screen, keyboard and mouse setup, default programs, clipboard history, a list of all shortcuts, and colours that follow the wallpaper in GTK, Qt and terminal programs too.

It speaks Hungarian and English. Private and unfinished: so far used on one Arch Linux machine with a single 2560×1080 screen.

## Layout

| Folder | What |
|---|---|
| `shell.qml`, `core/`, `components/` | entry point; settings, theme, springs and translation; shared parts |
| `bar/`, `frame/`, `island/`, `popups/`, `quick/`, `launcher/`, `notifications/`, `settings/`, `wallpaper/`, `welcome/`, `connect/`, `screenshot/`, `auth/`, `clipboard/`, `help/` | one folder per surface |
| `lock.qml`, `lock.sh`, `lock/` | lock screen, a process of its own |
| `services/`, `scripts/` | what works in the background; Python and shell helpers |
| `themes/` | colours for other programs, see its README |
| `niri/` | the Niri configuration that goes with the shell |
| `niri-user/` | what the user's own `user.kdl` starts out as, in both languages |
| `install.sh`, `scripts/setup.py` | installer, update and removal |
| `bin/milkyway` | starts the shell and calls its functions |
| `dev/check.sh` | checks to run before a commit |

Nothing personal is stored here. Settings live in `~/.config/milkyway-shell`, state in `~/.local/state/milkyway-shell`.

## Installing

For Arch Linux with Niri (made with 26.12). As your own user, not as root:

```sh
git clone https://github.com/hu-nadam0607/milkyway-shell ~/.config/quickshell/milkyway-shell
~/.config/quickshell/milkyway-shell/install.sh --dry-run     # shows what would happen
~/.config/quickshell/milkyway-shell/install.sh
```

Then log out and choose Niri. The installer works in your home folder only. It never installs packages: if something is missing it says which,
with the `pacman` command, and stops. Before anything changes it lists what it is going to do and asks.

- Your `~/.config/niri` is put aside and replaced. Screen, keyboard and mouse settings are carried over; shortcuts and window rules aren't.
- `~/.config/niri/user.kdl` is for you, see below.
- Shortcuts for programs you don't have are pointed at ones you do have (the terminal) or left out; browser and file manager are the ones picked in Settings.
- After another question GTK, Qt and terminal programs take the colours of the shell. What that means is in `themes/README.md`.

| Command | What |
|---|---|
| `milkyway update` | fetches the new version and merges it with your changes in `~/.config/niri`; where both changed the same lines yours stay |
| `milkyway restart` | starts the shell again |
| `milkyway check` | lists missing packages |
| `milkyway remove` | puts everything back the way it was before installing |

What was replaced is kept in `~/.local/state/milkyway-shell/setup/originals`.

### Your own changes: `~/.config/niri/user.kdl`

Shortcuts, startup programs, window rules: write them here instead of changing the files of the shell. It is read after those, so yours counts,
and **no update ever touches it**. It comes with an explanation and examples to switch on, in Hungarian or English.

```kdl
binds {
    Mod+G { spawn "gimp"; }                                  // a new shortcut
    Mod+T { spawn "kitty"; }                                 // instead of the shell's
    Mod+H hotkey-overlay-title=null { spawn "true"; }        // takes one away
}
```

With a mistake in it Niri keeps the settings it had and the shell says which line is wrong. Screens, keyboard, mouse and default programs belong in
Settings (Mod+I). Only game mode comes after this file.

Worth knowing:

- With several screens each gets wallpaper, frame and a bar with its own workspaces; the panels open on the main one, chosen in Settings.
  Tested with simulated screens only.
- The Monitor page of Settings writes `~/.config/niri/modules/outputs.kdl`, and only the lines that were changed.
- The Keyboard and Mouse pages do the same with `modules/input.kdl`. Default programs go to `~/.config/mimeapps.list`, startup programs to
  `~/.config/autostart`; entries of the system are switched off by one of your own on top, never changed.
- The list of shortcuts (Mod+F1) is read from your Niri configuration; `hotkey-overlay-title="..."` on a bind gives it a text of your own.
- Clipboard history (Mod+C) is on by default and lives in `~/.cache/milkyway-shell/clipboard`. Copies marked as secret by
  password managers aren't kept. It can be turned off under Programs, Clipboard.
- The tray icon for updates only looks (pacman, AUR, APT, DNF, Zypper, XBPS, Flatpak, Snap: whatever is installed), half a minute after login and then every
  few hours; nothing is ever installed by it. On Arch it needs `pacman-contrib`. The page is under Programs, Updates.
- Game mode (quick switches, bottom right corner) stops every animation, transparency, blur and a live wallpaper, in Niri and in the shell,
  until it is switched off or you log out. No setting is changed by it.
- "Check for updates" on the About page only looks (`git fetch`), and only when you press it; `milkyway update` does the updating.
- Screen sharing goes through Niri's own portal setting (`niri-portals.conf`, with `xdg-desktop-portal-gnome`). A `portals.conf` of yours in
  `~/.config/xdg-desktop-portal` overrides it, so check that it doesn't name another desktop.
- The shell answers polkit's password requests itself. If another agent is already running, that one stays in charge.

Needs `niri`, `quickshell` 0.3, `python`, `python-pillow`, `python-gobject`, `networkmanager`, `bluez-utils`, `pipewire` with `wireplumber` and `libpulse`, `awww`, `polkit`,
`xdg-desktop-portal-gnome`, `grim`, `slurp`, `wl-clipboard`, `cliphist`, `ffmpeg`, `libnotify`, `curl`, `playerctl`, `inter-font` and JetBrainsMono Nerd Font. Optional: `mpvpaper` (live wallpapers), `sawari` (visualiser),
`hyprlock` (stand-in should the lock screen fail), `fastfetch`, and what `themes/README.md` lists.
