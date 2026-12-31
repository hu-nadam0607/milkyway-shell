# Telepítés és eltávolítás lépésről lépésre

In English: [INSTALL.md](INSTALL.md)

Mit csinál a telepítő, mit kérdez, mit őriz meg neked, és mit tegyél, ha valami nem sikerül.

## Mielőtt belekezdesz

- Arch Linux vagy erre épülő rendszer kell, `pacman`-nal és `systemd`-vel. A SteamOS nem támogatott.
- Legyen friss a rendszer: `sudo pacman -Syu`.
- **Próbáld ki egyszer a szöveges bejelentkezést**: Ctrl+Alt+F3, név, jelszó, majd `exit`. A Ctrl+Alt+F1 vagy F2 hoz vissza. Ez akkor is működik, ha
  egyetlen asztal sem indul el, tehát bármi történik, így be tudsz lépni.
- Mentsd el a munkádat. A telepítő semmit nem indít újra, a végén viszont te újra fogod indítani a gépet.

## Telepítés

```sh
git clone https://github.com/hu-nadam0607/milkyway-shell ~/.config/quickshell/milkyway-shell
~/.config/quickshell/milkyway-shell/install.sh --dry-run     # megmutatja, mi történne
~/.config/quickshell/milkyway-shell/install.sh
```

1. **Nyelv.** Magyar vagy angol; a shell is ezen indul. A `--lang=hu` vagy `--lang=en` előre megválaszolja.
2. **Biztonsági mentés.** Minden más előtt másolat készül ide: `~/milkyway-backup/<dátum>/`, lásd lentebb. Ha ez nem sikerül, a telepítő megáll.
3. **Csomagok.** Felsorolja, mi hiányzik, és kérdez, mielőtt a `pacman`-t hívja. Köztük van a `greetd` és a `greetd-agreety` a bejelentkező képernyőhöz;
   attól, hogy települnek, még nem csinálnak semmit. A nem kötelező csomagokra külön kérdez, ami pedig csak az AUR-ban van, azt rád hagyja.
   Ha külső monitor van csatlakoztatva, a fényerejéhez a `ddcutil` is települ. A telepítő ezután megkérdezi a monitort, tudja-e ezt (DDC/CI), és kiírja az
   eredményt; ha egyik sem válaszol, felajánlja a `ddcutil` eltávolítását. Monitor nélküli laptopra és virtuális gépre nem telepíti.
   Az energiamódokhoz a `power-profiles-daemon` települ, kivéve, ha ezt már a `tuned`, a TLP vagy az auto-cpufreq intézi.
4. **Niri.** Ha már van beállításod, megkérdezi, hogy megtartsa-e, és a shellt mellé tegye-e.
5. **A lista.** Látod, mi minden fog történni, és még egyszer kérdez. Ha itt nemet mondasz, a saját mappádban nem változott semmi.
6. **Más programok színei.** Külön kérdés, ha van olyan, amit ismer.
7. **A bejelentkező képernyő.** Az utolsó kérdés: a shellét használod, vagy marad a mostani? Alapból marad a mostani.
8. **Indítsd újra a gépet te magad**, amikor neked megfelel, és bejelentkezéskor válaszd a Nirit. A telepítő soha nem indítja újra.

Ha közben valami elromlik, a telepítő visszateszi, amit addig csinált.

### A biztonsági mentés

| A `~/milkyway-backup/<dátum>/` mappában | Mi ez |
|---|---|
| `README.txt` | hogyan jönnek vissza a dolgok, és milyen bejelentkező képernyőd, asztalaid voltak |
| `restore.sh` | ez végzi el; sem a shell, sem asztal, sem Python nem kell hozzá |
| `home/` | az asztalok, sávok, terminálok, a GTK és a Qt beállításai, az induló programok, a parancssor profiljai |
| `dconf.ini` | a GNOME és a GTK-s programok beállításai |
| `system/` | a bejelentkező képernyő, a PAM, a szolgáltatások, az indulás és a billentyűzet beállításai, hogy utána lehessen nézni. Ezeket a fájlokat a shell nem módosítja |
| `packages.txt` | az általad telepített csomagok |

Csak te tudod olvasni. A beállításaidból jelszavak is lehetnek benne, ezért ne add tovább. Nincsenek benne a dokumentumaid és képeid, a 20 MB-nál nagyobb
fájlok, és amit csak a root olvashat; a `README.txt` felsorolja, mi maradt ki. Ez nem a teljes géped mentése. A `milkyway backup` bármikor készít egy
újabbat. Rajtad kívül semmi nem törli őket.

### A bejelentkező képernyő

| | |
|---|---|
| Kipróbálás, semmi nem változik | `milkyway greeter` |
| Bekapcsolás | Mod+I, Rendszer, Bejelentkező képernyő, vagy `milkyway greeter on` |
| Kikapcsolás | ugyanott, vagy `sudo milkyway-greeter-off` |
| Megújítás frissítés után | ugyanott, vagy `milkyway greeter on`; a `milkyway update` szól, ha kell |

Mindegyik **a számítógép következő indításától** érvényes.

Amit létrehoz, az mind a saját fájlja: `/etc/greetd/milkyway/`, `/etc/pam.d/milkyway-greeter`,
`/etc/systemd/system/greetd.service.d/milkyway.conf`, `/usr/local/share/milkyway-greeter/`, `/usr/local/bin/milkyway-greeter-off`,
`/var/lib/milkyway-greeter/` és `/var/cache/milkyway-greeter/`. Ezen kívül azt állítja át, melyik szolgáltatást indítja a systemd `display-manager.service`
néven, illetve ha a gép eddig szöveges módba indult, akkor az alapértelmezett célt. Mindkettőnél megjegyzi, mi volt előtte.

Amire fel van készítve:

| Eddig ez volt | Ez történik |
|---|---|
| GDM, SDDM, LightDM vagy más bejelentkező képernyő | telepítve marad, és ez jön vissza |
| greetd egy másik képernyővel | az `/etc/greetd/config.toml` fájlodhoz nem nyúl, utána újra az érvényes |
| nem volt bejelentkező képernyő | a gép a miénkbe indul, kikapcsolás után pedig újra szöveges módba |
| ly, lemurs, emptty, kmscon vagy cdm, saját szolgáltatásként | nem kapcsolható be, és ezt meg is mondja |
| a `~/.bash_profile`, `~/.zprofile` vagy hasonló fájl egyik sora asztalt indít | addig nem kapcsolható be, amíg ki nem veszed azt a sort, és ezt meg is mondja |

Korlátok: egy felhasználót léptet be, azt, aki bekapcsolta. A GNOME saját képernyőzára a GDM-re épül, ezért GNOME-ban ezzel valószínűleg nem működik.
Eddig egyetlen gépen futott, ahol előtte GDM volt; a többi esetet csak rendszermásolatokon próbáltuk.

## Ha valami nem sikerül

| Mit látsz | Mit tegyél |
|---|---|
| fekete vagy álló kép a bejelentkező képernyő helyén | várj másfél percet: három hiba után magától a korábbi bejelentkező képernyő vagy a szöveges bejelentkezés indul |
| a bejelentkező képernyő ott van, de nem enged be | Ctrl+Alt+F3, belépés, `sudo milkyway-greeter-off`, `reboot` |
| ez a parancs nincs meg, vagy hibát ír | `sh ~/milkyway-backup/<dátum>/restore.sh login`, majd `reboot` |
| ez sem sikerül | `sudo systemctl enable --force gdm`, a saját bejelentkező képernyőd nevével, majd `reboot` |
| a Niri elindul, de a shell nem | Ctrl+Alt+F3, belépés, `~/.local/bin/milkyway report`, és jelezd a GitHubon; vagy távolítsd el a shellt, lásd lentebb |
| nem olyanok a beállításaid, mint régen | `sh ~/milkyway-backup/<dátum>/restore.sh settings`; a mostaniakat félreteszi, nem törli |

## Eltávolítás

```sh
milkyway remove --dry-run     # megmutatja, mi történne
milkyway remove
```

1. Felsorolja, mi kerül vissza és mi törlődik, **köztük a shell bejelentkező képernyőjét is**, és kérdez.
2. Ha a shell bejelentkező képernyője be van kapcsolva, először a korábbit állítja vissza. Ha ez nem sikerül, megáll, és semmit nem távolít el. Ha a korábbit
   közben törölted, egy másik telepítettet választ, vagy ha nincs, a szöveges bejelentkezést, és ezt kiírja.
3. A fájljaid visszajönnek innen: `~/.local/state/milkyway-shell/setup/originals`. Amit azóta módosítottál, azt félreteszi, és megmondja, hova.
4. Ezután egyenként kérdez; alapból mindegyik marad:
   - a shell beállításai és mappája,
   - a **greetd**. Ha a saját bejelentkező képernyőd is ezen fut, kérdés nélkül marad,
   - a Niri; megmondja, milyen más asztalod van, és figyelmeztet, ha egy sincs,
   - a többi csomag, ami a shellel érkezett.
5. **Indítsd újra a gépet te magad**, amikor neked megfelel.

A `~/milkyway-backup` megmarad; töröld, ha már biztosan nem kell. Ha a shell mappája már nincs meg:
`~/.local/state/milkyway-shell/setup/uninstaller/uninstall.sh`.

Kérdések nélkül: a `--yes` mindent megtart, amire kérdezne. Ami menjen, azt add hozzá: `--all`, `--greetd`, `--niri`, `--packages`.
