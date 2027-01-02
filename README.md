# milkyway-shell

**Milkyway morphing shell, built on Niri.**

**Website: [hu-nadam0607.github.io/milkyway-shell](https://hu-nadam0607.github.io/milkyway-shell/)**, with the video to watch, in English and Hungarian (magyarul is).

> **BETA.** It works and is in daily use, but on one computer so far (Arch Linux, an AMD card, a single screen). Expect rough edges, and please
> [report them](#when-something-is-wrong). It can be removed at any time, and everything it replaced comes back.

> **Testers wanted!** Feedback of any kind is welcome, in English or Hungarian: what broke, what was confusing, what you miss, and also that it
> simply worked. [This is what helps most](#testers-wanted).

A desktop shell for [Niri](https://github.com/YaLTeR/niri), written in [Quickshell](https://quickshell.org): a bar and a frame that the panels
grow out of, with colours that follow the wallpaper, in GTK, Qt and terminal programs too.

![The shell in motion: login screen, launcher, island, wallpapers, settings, overview and lock screen](assets/readme/preview.webp)

The whole video, a minute and a half in 1080p with sound: [download it](https://github.com/hu-nadam0607/milkyway-shell/raw/main/assets/readme/demo.mp4)
(6 MB; GitHub doesn't play it on the page).

![Desktop](assets/readme/desktop.jpg)

| | |
|---|---|
| ![Island](assets/readme/dashboard.jpg) | ![Wallpapers](assets/readme/wallpapers.jpg) |
| ![Light theme](assets/readme/light.jpg) | ![Settings](assets/readme/settings.jpg) |
| ![Notifications](assets/readme/notifications.jpg) | ![Overview](assets/readme/overview.jpg) |
| ![Login screen](assets/readme/login.jpg) | ![Lock screen](assets/readme/lock.jpg) |

**What is in it:** an island with dashboard, media, performance and weather; launcher, notifications, clipboard history, emoji picker, wallpapers (moving ones
too), quick switches, power menu with sleep and keep awake, lock screen, idle handling, administrator password prompt (polkit), a list of all shortcuts, and settings for
network, Bluetooth, sound, screens, keyboard, mouse, colours and default programs. It speaks English and Hungarian.

## Wallpapers

Six come with the shell, in 2560x1080: three dark ones, and three light ones that turn the shell light too (when the theme is on automatic). **They are AI-generated:** Claude, an AI model by Anthropic, wrote the code that draws them.

| Galaxy | Rings | Lake |
|---|---|---|
| ![Galaxy](wallpapers/milkyway-galaxy.jpg) | ![Rings](wallpapers/milkyway-rings.jpg) | ![Lake](wallpapers/milkyway-lake.jpg) |

| Dunes | Clouds | Mist |
|---|---|---|
| ![Dunes](wallpapers/milkyway-dunes.jpg) | ![Clouds](wallpapers/milkyway-clouds.jpg) | ![Mist](wallpapers/milkyway-mist.jpg) |

## What it runs on

**Arch Linux and systems based on it only**, such as EndeavourOS, CachyOS or Manjaro. The installer refuses anything else.

- It is made and tried on Arch Linux itself, on a single computer with an AMD graphics card (see [Testers wanted](#testers-wanted)). The others should work, because they have the same packages, but nobody has tried them yet.
- Manjaro gets its packages some weeks later, so Niri or Quickshell may still be too old there. Needed are Niri 26.12 or newer and Quickshell 0.3.
- Not SteamOS (its system is read-only) and not Artix (no systemd).
- Any desktop may be there already: KDE Plasma, GNOME, Hyprland, COSMIC, Sway, Xfce… **Niri is installed next to it as a dependency**, and you choose
  between them when logging in.

## Installing

As your own user, not as root:

```sh
git clone https://github.com/hu-nadam0607/milkyway-shell ~/.config/quickshell/milkyway-shell
~/.config/quickshell/milkyway-shell/install.sh --dry-run     # shows what would happen
~/.config/quickshell/milkyway-shell/install.sh
```

The installer speaks English and Hungarian (magyarul is) and asks which one first. Then it makes a backup of your settings and of how you log in (`~/milkyway-backup`), lists what it is going to do, and asks. Missing
packages, Niri among them, are installed with `pacman` after a question of its own; what is only in the AUR it names and leaves to you. At the end it asks
whether to use the login screen of the shell; apart from that everything happens in your home folder. Then restart the computer yourself, and choose Niri.

**Step by step, with what to do when something goes wrong: [docs/INSTALL.md](docs/INSTALL.md)** (magyarul: [docs/TELEPITES.md](docs/TELEPITES.md)).

**If you use Niri already**, your configuration stays yours: `config.kdl` gets one line at the top and one at the end, and the files of the shell go to
`~/.config/niri/milkyway/`. Your own shortcuts, rules and screens win. Bars and notification programs that do the same as the shell are
kept from starting until it is removed. `--replace` puts your configuration aside and uses the shell's instead.

**If you use another desktop**, that one stays the way it is:

- Waybar, Mako and the like that start as services are switched off in Niri only.
- Colours of GTK, Qt and terminal programs, icons and cursor are shared by all desktops, so with another desktop around the answer offered for them is no.
- The installer says so when something is set up in a way that gets in the way of Niri, e.g. another desktop started from `~/.zprofile`.

| Command | What |
|---|---|
| `milkyway update` | fetches the new version and merges it with your changes in the Niri configuration; where both changed the same lines yours stay |
| `milkyway restart` | starts the shell again |
| `milkyway greeter` | shows the login screen in a window, see below |
| `milkyway check` | lists missing packages |
| `milkyway backup` | another backup, to `~/milkyway-backup` |
| `milkyway version` | which version this is; [what is new in it](CHANGELOG.md) |
| `milkyway report` | writes down what helps to find a bug |
| `milkyway remove` | takes the shell off again, see below |

## Login screen (optional)

The shell has a login screen of its own, in the look of its lock screen and always with the wallpaper you used last. The installer asks whether you want it,
and Mod+I, System, Login screen switches it on and off later. It runs on `greetd`, and counts from the next start of the computer.

```sh
milkyway greeter              # try it in a window; nothing is changed
milkyway greeter on           # the same as in Settings
sudo milkyway-greeter-off     # the earlier login screen comes back; works from the text console too
```

The login screen you had stays installed, and starts by itself if ours fails three times in a row. What it is prepared for and where its limits are:
[docs/INSTALL.md](docs/INSTALL.md#the-login-screen).

## Removing

```sh
milkyway remove --dry-run     # shows what would happen
milkyway remove               # or uninstall.sh in the folder of the shell
```

Everything the shell brought goes, and what it had replaced comes back from `~/.local/state/milkyway-shell/setup/originals`. Files you changed
since then aren't thrown away but put aside, and it says where. The login screen of the shell goes as well, and the earlier one
comes back. Then it asks, each on its own:

- whether your settings and the folder of the shell should go too,
- whether `greetd` should go; it stays without a question if your own login screen runs on it,
- **whether Niri should be removed as well**. It says which other desktops you can still log in to, and warns if there is none.
- whether the packages that were installed for the shell should go. Those that something else needs stay in any case.

The answer offered to all of them is no. If the folder of the shell is already gone, there is a copy of the uninstaller:
`~/.local/state/milkyway-shell/setup/uninstaller/uninstall.sh`.

## When something is wrong

Run `milkyway report`. It collects versions, graphics card, screens, settings of the shell and its error messages into a file and shows it; names,
networks, addresses and your place are left out, and nothing is sent anywhere. Read it through, then paste it into a
[new issue](https://github.com/hu-nadam0607/milkyway-shell/issues/new/choose).

## Testers wanted

**Known limits:** so far the shell has only run on the computer it is made on, with an Intel processor and an AMD graphics card. It was
[never put on a freshly installed system](https://github.com/hu-nadam0607/milkyway-shell/issues/2),
[never run with an NVIDIA card](https://github.com/hu-nadam0607/milkyway-shell/issues/1), and its
[battery display never ran on a real laptop](https://github.com/hu-nadam0607/milkyway-shell/issues/3). Each has an issue with a list of what to look at; that is the place to write if you tried one of them.

If you have any of these, you can tell us something we can't find out ourselves:

- a freshly installed Arch Linux, or EndeavourOS, CachyOS or Manjaro
- an NVIDIA or Intel graphics card, or an AMD processor
- a laptop, or more than one screen
- a Niri configuration of your own, or KDE Plasma, Hyprland, COSMIC or another desktop next to it

Start with `install.sh --dry-run`, which changes nothing. Then tell us how it went, even if all went well: problems and ideas both go into a
[new issue](https://github.com/hu-nadam0607/milkyway-shell/issues/new/choose). Please add the output of `milkyway report`, so that we know what it ran on.

## Your own changes: `~/.config/niri/user.kdl`

Shortcuts, startup programs, window rules: write them here instead of changing the files of the shell. It is read after those, so yours counts,
and **no update ever touches it**. With a Niri configuration of your own you don't need it: just use that. The file comes with an explanation and examples to switch on, in Hungarian or English.

```kdl
binds {
    Mod+G { spawn "gimp"; }                                  // a new shortcut
    Mod+T { spawn "kitty"; }                                 // instead of the shell's
    Mod+H hotkey-overlay-title=null { spawn "true"; }        // takes one away
}
```

With a mistake in it Niri keeps the settings it had and the shell says which line is wrong. Screens, keyboard, mouse and default programs belong in
Settings (Mod+I). Only game mode comes after this file.

## Worth knowing

- Which quick switches are there is up to you: Mod+I, Bar and Island, Edges and switches. The panel opens from the bottom edge, beside the right corner.
- Power modes: saver, balanced and performance, above the quick switches and in Settings (System, Energy). They are those of `power-profiles-daemon`, or of
  `tuned` with `tuned-ppd`; a computer that has only two of them shows two. With TLP or auto-cpufreq they are missing, as those do the same job by themselves.
  On a laptop the saver can come by itself from a charge of your choice, until the charger is back; and while it is on, the movements of the shell can take half
  as many pictures a second. Both are off until you want them.
  For a shortcut, bind `milkyway setPowerMode power-saver` (or `balanced`, `performance`) in `user.kdl`.
- A laptop has its battery on the bar, left of Bluetooth: charge, whether it is charging, and the time left or until it is full. It warns at 20, 10 and
  5 percent. The lock and login screens show it too. So far this was only tried with a simulated battery: [testers wanted](https://github.com/hu-nadam0607/milkyway-shell/issues/3).
- Recording the screen: the last of the quick switches, on the bottom edge beside the right corner (with `gpu-screen-recorder` installed). Choose the whole screen or an area, with or
  without sound and microphone. The videos go to `Milkyway-shell_ScreenRecords` in your Videos folder. For a shortcut, bind `milkyway recordFull` or
  `milkyway recordRegion` in `user.kdl`; the same again stops it.
- Beside the screenshots on that panel: drawing on one (arrow, box, highlight, and a solid cover for what nobody should read), the text of an area, and
  the colour of a point; the last two go to the clipboard. Any screenshot can be drawn on later too, with the button on its notification. Saving makes
  a new picture: **the one without the cover stays** in `~/Pictures/Screenshots` and in the clipboard history, so look at which one you send. Reading happens on your
  computer, in the language of the shell, of the system and in English. In the launcher they are `>draw`, `>text` and `>colour`; for a shortcut, bind
  `milkyway screenshotDraw`, `readText` or `pickColor` in `user.kdl`.
- A timer on the island: a planet goes round once in the time that is set. Start it on the Dashboard or in the launcher (`>timer 15`, `>timer 1:30` for an
  hour and a half); it can be paused and extended, and goes on through sleep and a restart of the shell. At the end there is a notification with the sound of the
  shell, under Do not disturb without it.
- Coloured dots beside the clock show that a program uses the microphone (orange), the camera (green) or the picture of the screen (blue); the open island says which
  program. It only shows, it can't forbid anything, and it sees your own programs only, not those of other users or the system. Mod+I, Bar and Island switches it off.
- The launcher puts first what you start often; what hasn't been used for a while sinks again. The right mouse button or Ctrl+P pins a program to the top. The
  counts stay in `~/.local/state/milkyway-shell`; Mod+I, Programs, Launcher switches it off or forgets them.
- Notifications of one program lie on a pile in the panel: a click opens it, and thrown to the right a closed pile goes as a whole.
- A wallpaper for the light and one for the dark theme, and another one every half hour up to daily, from all of them or from one folder in `~/Pictures/Wallpapers`:
  Mod+I, Appearance, Wallpaper. Both are off at first.
- The Wi-Fi page of Settings shows the network in use as a QR code for phones (needs `qrencode`). The password is in it: it only appears when asked for, is
  written nowhere, and goes away after 45 seconds.
- The launcher finds open windows too, by title or program: Enter goes there. It also does sums (`12,5*(3+4)`, `200+10%`, `sqrt(2)`; angles in
  degrees), and Enter copies the result.
- Tap Super on its own for the overview: all workspaces as cards. Niri's hot corner at the top left is off; `gestures { hot-corners { top-left; }; }`
  in your `user.kdl` brings it back.
- With several screens each gets wallpaper, frame and a bar with its own workspaces; the panels open on the main one, chosen in Settings.
  Tested with simulated screens only.
- The bar fits itself to the screen: where it gets narrow the window title, the song, the date and the percentages give way. On a 4K screen everything is
  small at 100%; set the scale to 150% on the Monitor page of Settings.
- The Monitor page of Settings writes `modules/outputs.kdl` in the Niri configuration of the shell, and only the lines that were changed.
- The Keyboard and Mouse pages do the same with `modules/input.kdl`. Default programs go to `~/.config/mimeapps.list`, startup programs to
  `~/.config/autostart`; entries of the system are switched off by one of your own on top, never changed.
- The list of shortcuts (Mod+F1) is read from your Niri configuration; `hotkey-overlay-title="..."` on a bind gives it a text of your own.
- Clipboard history (Mod+C) is on by default and lives in `~/.cache/milkyway-shell/clipboard`. Copies marked as secret by
  password managers aren't kept. It can be turned off under Programs, Clipboard.
- The emoji picker (Mod+S) finds them by their English and Hungarian names, whichever language is set. What you pick goes to the clipboard,
  and with it into the history, where it can be found by its name too.
- Do not disturb goes on and off by itself if you like (Mod+I, Bar and Island, Notifications), or for an hour from the notification panel.
  Urgent ones still come through, and nothing is lost: all of them are in the list.
- Notifications have the buttons their programs offer, such as Reply or Mark as read: on the island and in the panel, for as long as the program runs. With the
  mouse moving over it, the one on the island waits.
- The screen is locked before the computer goes to sleep, however it was sent there, and sleep waits until the lock screen is up (five seconds at most).
  Mod+I, Display, Idle switches it off. Nothing of the system is changed for it.
- With idle handling on, a laptop can also go to sleep by itself after a while on battery (Mod+I, Display, Idle).
- Keep awake, the cup in the power menu: no dimming, locking or dark screen by itself until it is switched off, there or on its icon on the bar. Sleep still
  works by hand. It is off again after the next login.
- Brightness: a slider on the Monitor page of Settings and behind the icon beside the volume, and the brightness keys of the keyboard. An external
  monitor has to understand DDC/CI, which most do; it is often a switch in the monitor's own menu. It is told by `ddcutil`, which the installer
  brings along if such a monitor is connected, and then it asks the monitor and tells you the answer. With a monitor bought later, or after `milkyway update`:
  `sudo pacman -S ddcutil`, then restart the computer once if it doesn't work right away. The package loads the kernel module `i2c-dev` and lets the
  logged-in user use it. The panel of a laptop needs nothing extra, but was not tested. Where a screen can't be set, the icon is missing and the
  Monitor page says why; so does `milkyway check`.
- Notifications have one short sound (Mod+I, Bar and Island, Notifications). It is silent under Do not disturb, for unimportant messages, and for programs
  that say they play their own.
- The tray icon for updates only looks (pacman, AUR, APT, DNF, Zypper, XBPS, Flatpak, Snap: whatever is installed), half a minute after login and then every
  few hours; nothing is ever installed by it. On Arch it needs `pacman-contrib`. The page is under Programs, Updates.
- Game mode (quick switches, bottom edge) stops every animation, transparency, blur and a live wallpaper, in Niri and in the shell,
  until it is switched off or you log out. No setting is changed by it.
- "Check for updates" on the About page only looks (`git fetch`), and only when you press it; `milkyway update` does the updating.
- Screen sharing goes through Niri's own portal setting (`niri-portals.conf`, with `xdg-desktop-portal-gnome`). A `portals.conf` of yours in
  `~/.config/xdg-desktop-portal` overrides it, so check that it doesn't name another desktop.
- The shell answers polkit's password requests itself. If another agent is already running, that one stays in charge.

## Packages

Needs `niri`, `quickshell` 0.3, `python`, `python-pillow`, `python-gobject`, `networkmanager`, `bluez-utils`, `pipewire` with `wireplumber`, `pipewire-pulse` and `libpulse`, `awww`, `greetd` with `greetd-agreety`, `polkit`,
`xdg-desktop-portal-gnome`, `grim`, `slurp`, `wl-clipboard`, `cliphist`, `ffmpeg`, `libnotify`, `curl`, `playerctl`, `inter-font`, `noto-fonts-emoji` and JetBrainsMono Nerd Font.

The installer offers to install all of these, and the optional ones below that are in Arch's own repositories.

### From the AUR, by yourself

The installer leaves these to you. **The shell works without them**; only what stands beside them is missing.

| Package | What it gives |
|---|---|
| [`mpvpaper`](https://aur.archlinux.org/packages/mpvpaper) | live wallpapers (videos) |
| [`sawari-git`](https://aur.archlinux.org/packages/sawari-git) | the music visualiser in the island and on its media page |
| [`qtengine`](https://aur.archlinux.org/packages/qtengine) and [`darkly-bin`](https://aur.archlinux.org/packages/darkly-bin) | Qt programs in the colours of the shell; they belong together |

With an AUR helper such as `paru` or `yay` (have a look at the build files first, as with anything from the AUR):

```sh
paru -S mpvpaper sawari-git qtengine darkly-bin
```

Then `milkyway restart`; for the colours of Qt programs log out and in once. `milkyway check` tells what is still missing.

### Optional, from Arch's repositories

| Package | What it gives |
|---|---|
| `gpu-screen-recorder` | recording the screen |
| `tesseract` with `tesseract-data-eng`, `tesseract-data-hun` | reading the text of an area of the screen; for other languages the package named after it |
| `hyprlock` | stand-in should the lock screen fail |
| `papirus-icon-theme`, `librsvg`, `python-cairo` | pictures of the programs, icons and the mouse cursor of the shell |
| `adw-gtk-theme` | GTK programs in the colours of the shell |
| `pacman-contrib` | looking for updates |
| `udisks2` | USB drives |
| `power-profiles-daemon` | power modes: saver, balanced, performance; left out if `tuned`, TLP or auto-cpufreq is there |
| `upower` | battery of a laptop |
| `ddcutil` | brightness of an external monitor that understands DDC/CI; the installer brings it along if one is connected, and removes it again on your word if the monitor doesn't answer |
| `bluez-obex`, `zenity` | sending files over Bluetooth |
| `xwayland-satellite` | X11 programs |
| `fastfetch` | `milkyway-fetch` |

### What we use it with

The shell is made and tried every day with the programs below, and they take on its colours. None of them is required: Mod+I, Programs decides what
opens web pages, files and the like, and any other program works as well. How each is set up: [`themes/README.md`](themes/README.md).

| For | Program |
|---|---|
| Terminal | Ghostty (Mod+T), with zsh and Starship |
| Files | Luciole, Nautilus, Thunar; Yazi in the terminal |
| Web | qutebrowser |
| Writing code | Neovim with LazyVim, Qt Creator |
| Pictures and video | Blender, Shotcut |

## Layout

| Folder | What |
|---|---|
| `shell.qml`, `core/`, `components/` | entry point; settings, theme, springs and translation; shared parts |
| `bar/`, `frame/`, `island/`, `popups/`, `quick/`, `launcher/`, `notifications/`, `settings/`, `wallpaper/`, `welcome/`, `connect/`, `screenshot/`, `record/`, `auth/`, `clipboard/`, `emoji/`, `help/` | one folder per surface |
| `lock.qml`, `lock.sh`, `lock/` | lock screen, a process of its own |
| `greeter.qml`, `greeter/` | login screen, run by greetd |
| `services/`, `scripts/` | what works in the background; Python and shell helpers |
| `themes/` | colours for other programs, see its README |
| `niri/` | the Niri configuration that goes with the shell |
| `niri-user/` | what the user's own `user.kdl` starts out as, in both languages |
| `niri-beside/` | the same for next to a configuration of your own |
| `install.sh`, `uninstall.sh`, `scripts/setup.py` | installer, update and removal |
| `docs/` | installing and removing step by step, in English and Hungarian |
| `lang/` | Hungarian translation |
| `wallpapers/`, `assets/readme/` | six AI-generated wallpapers to start with; pictures and video for this page |
| `bin/milkyway` | starts the shell and calls its functions |
| `dev/check.sh` | checks to run before a commit |
| `VERSION`, `CHANGELOG.md` | the version, in this one place, and what changed in it |

Nothing personal is stored in this folder. Settings live in `~/.config/milkyway-shell`, state in `~/.local/state/milkyway-shell`.

## Inspiration and origin

Other shells showed what a desktop can be, and some of the ideas here were met there first. Thank you to
[Caelestia](https://github.com/caelestia-dots/shell), [Noctalia](https://github.com/noctalia-dev/noctalia) and [ML4W](https://github.com/mylinuxforwork/dotfiles).
If you know Caelestia, the frame around the screen with panels growing out of it will look familiar. If milkyway-shell isn't for you, have a look at them.

The code is written with the help of AI: Claude, by Anthropic. What gets built, how it should look and behave, and what is good enough is decided by
hu-nadam0607, who uses it every day.

## Licence

[GPL-3.0-or-later](LICENSE), © 2026 hu-nadam0607. It comes without any warranty.

The signs on the folder icons (`themes/icons/glyphs.json`) are from [Material Design Icons](https://pictogrammers.com/library/mdi/), Apache License 2.0
([text](themes/icons/LICENSE-glyphs)). The names of the emoji (`emoji/emoji.tsv`) come from [emojibase](https://github.com/milesj/emojibase) (MIT) and
[Unicode CLDR](https://cldr.unicode.org) (Unicode License v3), by way of GTK ([texts](emoji/LICENSE-names)). Weather data by [Open-Meteo](https://open-meteo.com) (CC BY 4.0). The wallpapers in `wallpapers/`, which the pictures and the video show too, are AI-generated (see [above](#wallpapers)). The music of the video was made for this project.
