# Installing and removing, step by step

Magyarul: [TELEPITES.md](TELEPITES.md)

What the installer does, what it asks, what it keeps for you, and what to do if something goes wrong. The short version is in the
[README](../README.md#installing).

## Before you start

- Arch Linux or a system based on it, with `pacman` and `systemd`. SteamOS isn't supported.
- An up-to-date system: `sudo pacman -Syu`.
- **Try to log in as text once**: Ctrl+Alt+F3, name, password, then `exit`. Ctrl+Alt+F1 or F2 brings you back. This works even if no desktop starts,
  so it is your way in whatever happens.
- Save your work. The installer doesn't restart anything, but you will do so at the end.

## Installing

```sh
git clone https://github.com/hu-nadam0607/milkyway-shell ~/.config/quickshell/milkyway-shell
~/.config/quickshell/milkyway-shell/install.sh --dry-run     # shows what would happen
~/.config/quickshell/milkyway-shell/install.sh
```

1. **Language.** Hungarian or English; the shell starts in it too. `--lang=hu` or `--lang=en` answers it beforehand.
2. **Backup.** Before anything else a copy goes to `~/milkyway-backup/<date>/`, see below. If that fails, the installer stops.
3. **Packages.** It lists what is missing and asks before it calls `pacman`. `greetd` and `greetd-agreety` are among them, for the login screen; being
   installed they do nothing yet. Optional packages are a question of their own, and what is only in the AUR is left to you.
   If an external monitor is connected, `ddcutil` comes along, for its brightness. The installer then asks the monitor whether it can do that (DDC/CI) and
   tells you; if none answers, it offers to remove `ddcutil` again. On a laptop without a monitor and in a virtual machine it isn't installed at all.
   For the power modes `power-profiles-daemon` is installed, unless `tuned`, TLP or auto-cpufreq already does that job.
4. **Niri.** If you have a configuration already, it asks whether to keep it and put the shell next to it.
5. **The list.** You see everything that is going to happen, and are asked once more. If you say no here, nothing in your home folder has changed.
6. **Colours of other programs.** Another question, if there are any it knows.
7. **The login screen.** The last question: use the one of the shell, or keep the one you have? No is the answer offered.
8. **Restart the computer yourself** when it suits you, and choose Niri when logging in. The installer never restarts it.

If something fails in between, the installer puts back what it had done so far.

### The backup

| In `~/milkyway-backup/<date>/` | What |
|---|---|
| `README.txt` | how to get things back, and which login screen and desktops there were |
| `restore.sh` | does it; needs neither the shell nor a desktop nor Python |
| `home/` | settings of your desktops, bars, terminals, GTK and Qt, startup programs, shell profiles |
| `dconf.ini` | settings of GNOME and GTK programs |
| `system/` | settings of the login screen, PAM, services, boot and keyboard, to look things up. The shell doesn't change these files |
| `packages.txt` | the packages you had installed yourself |

Only you can read it. It may hold passwords from your settings, so don't pass it on. Left out are documents and pictures, files over 20 MB, and what only root
can read; `README.txt` names what was skipped. It isn't a backup of your computer. `milkyway backup` makes another one at any time. Nothing deletes them but you.

### The login screen

| | |
|---|---|
| Try it, nothing changes | `milkyway greeter` |
| Switch it on | Mod+I, System, Login screen, or `milkyway greeter on` |
| Switch it off | the same place, or `sudo milkyway-greeter-off` |
| Renew it after an update | the same place, or `milkyway greeter on`; `milkyway update` says when |

All of these count **from the next start of the computer**.

What it writes, all of it files of its own: `/etc/greetd/milkyway/`, `/etc/pam.d/milkyway-greeter`,
`/etc/systemd/system/greetd.service.d/milkyway.conf`, `/usr/local/share/milkyway-greeter/`, `/usr/local/bin/milkyway-greeter-off`,
`/var/lib/milkyway-greeter/` and `/var/cache/milkyway-greeter/`. Besides that it changes which service systemd starts as `display-manager.service`, and, on a
computer that started into the text console, the default target. It remembers both as they were.

What it is prepared for:

| You had | What happens |
|---|---|
| GDM, SDDM, LightDM or another display manager | it stays installed, and is what comes back |
| greetd with another greeter | your `/etc/greetd/config.toml` isn't touched and counts again afterwards |
| no login screen | the computer starts into ours, and into the text console again afterwards |
| ly, lemurs, emptty, kmscon or cdm, started as a service of their own | it can't be switched on, and says so |
| a line in `~/.bash_profile`, `~/.zprofile` and the like that starts a desktop | it can't be switched on until you take that line out, and says so |

Limits: it logs in one person, the one who switched it on. GNOME's own screen lock needs GDM, so in a GNOME session it probably doesn't work with this.
It has run on one computer so far, with GDM as the earlier login screen; the other cases were tried on copies of a system only.

## When something goes wrong

| What you see | What to do |
|---|---|
| black or frozen where the login screen should be | wait a minute and a half: after three failures the earlier login screen starts by itself, or the text console |
| the login screen is there but doesn't let you in | Ctrl+Alt+F3, log in, `sudo milkyway-greeter-off`, `reboot` |
| that command is gone or fails | `sh ~/milkyway-backup/<date>/restore.sh login`, then `reboot` |
| that fails too | `sudo systemctl enable --force gdm`, with the name of your own login screen, then `reboot` |
| Niri starts but the shell doesn't | Ctrl+Alt+F3, log in, `~/.local/bin/milkyway report` and open an issue; or remove the shell, see below |
| your settings are not what they were | `sh ~/milkyway-backup/<date>/restore.sh settings`; what is there now is put aside, not deleted |

## Removing

```sh
milkyway remove --dry-run     # shows what would happen
milkyway remove
```

1. It lists what is put back and what goes, **the login screen of the shell among it**, and asks.
2. If the login screen of the shell is on, the earlier one is put back first. Should that fail, it stops there and nothing is removed. If the earlier
   one was uninstalled meanwhile, it takes another one it finds, or else the text console, and says so.
3. Your files come back from `~/.local/state/milkyway-shell/setup/originals`. What you changed since is put aside, and it says where.
4. Then it asks one by one; no is the answer offered to each:
   - your settings of the shell and its folder,
   - **greetd**. If your own login screen runs on it, it stays without a question,
   - Niri; it says which other desktops are left, and warns if there is none,
   - the other packages that came with the shell.
5. **Restart the computer yourself** when it suits you.

`~/milkyway-backup` stays; delete it once you are sure you don't need it. If the folder of the shell is gone already:
`~/.local/state/milkyway-shell/setup/uninstaller/uninstall.sh`.

Without questions: `--yes` keeps all that is asked about. Add `--all`, `--greetd`, `--niri` or `--packages` for what should go.
