# milkyway-shell

A desktop shell for [Niri](https://github.com/YaLTeR/niri), written in [Quickshell](https://quickshell.org): a bar and frame that panels
grow out of, an island with dashboard, media, performance and weather, launcher, notifications, wallpapers, lock screen, settings,
quick switches, and colours that follow the wallpaper in GTK, Qt and terminal programs too.

It speaks Hungarian and English. Private and unfinished: so far used on one Arch Linux machine with a single 2560×1080 screen.

## Layout

| Folder | What |
|---|---|
| `shell.qml`, `core/`, `components/` | entry point; settings, theme, springs and translation; shared parts |
| `bar/`, `frame/`, `island/`, `popups/`, `quick/`, `launcher/`, `notifications/`, `settings/`, `wallpaper/`, `welcome/`, `connect/`, `screenshot/` | one folder per surface |
| `lock.qml`, `lock.sh`, `lock/` | lock screen, a process of its own |
| `services/`, `scripts/` | what works in the background; Python and shell helpers |
| `themes/` | colours for other programs, see its README |
| `niri/` | the Niri configuration that goes with the shell |
| `bin/milkyway` | starts the shell and calls its functions |
| `dev/check.sh` | checks to run before a commit |

Nothing personal is stored here. Settings live in `~/.config/milkyway-shell`, state in `~/.local/state/milkyway-shell`.

## Setting it up by hand

There is no installer yet. **Back up `~/.config/niri` first.**

1. Put this folder at `~/.config/quickshell/milkyway-shell`.
2. `ln -s ~/.config/quickshell/milkyway-shell/bin/milkyway ~/.local/bin/milkyway`
3. Copy `niri/` to `~/.config/niri`. Set the keyboard layout in `modules/input.kdl` and your programs in `modules/binds/apps.kdl`.
4. Log in to Niri again, or run `milkyway start`.

Needs `niri`, `quickshell` 0.3, `python`, `python-pillow`, `networkmanager`, `bluez-utils`, `pipewire` with `wireplumber`, `awww`, `grim`, `slurp`,
`wl-clipboard`, `inter-font` and JetBrainsMono Nerd Font. Optional: `mpvpaper` (live wallpapers), `sawari` (visualiser),
`hyprlock` (stand-in should the lock screen fail), `fastfetch`, and what `themes/README.md` lists.
