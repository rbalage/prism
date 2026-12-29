# Prism

**Product page:** [rbalage.github.io/prism](https://rbalage.github.io/prism/) · **Letöltés:** [Releases](https://github.com/rbalage/prism/releases/latest) · **Licenc:** MIT

**Prism** (korábban iStat) egy könnyű, natív macOS menüsávos rendszerfigyelő. A teljes
adatgyűjtés, a történetek, az ütemezés, a ventilátorvezérlés döntései, a szabálymotor és a
UI-nak küldött pillanatkép **Blood** nyelven készülnek; a natív AppKit réteg csak rajzol és
eseményeket jelent vissza. A megjelenés a Bjango iStat Menus 7.5 nyelvezetét követi, valódi
Liquid Glass panelellel macOS 26/27-en.

Univerzális bináris: **arm64 + x86_64**, minimum **macOS 15.0**.

![Prism áttekintés](docs/screenshots/overview-dark.png)

| CPU | Memória | Érzékelők |
|---|---|---|
| ![CPU](docs/screenshots/cpu-dark.png) | ![Memória](docs/screenshots/memory-dark.png) | ![Szenzorok](docs/screenshots/sensors-dark.png) |

| Időjárás | Óra / naptár | Értesítési szabályok |
|---|---|---|
| ![Időjárás](docs/screenshots/weather-dark.png) | ![Óra](docs/screenshots/clock-dark.png) | ![Szabályok](docs/screenshots/rules-dark.png) |

További képek a [`docs/screenshots/`](docs/screenshots/) mappában: mind a 12 oldal világos és
sötét módban (24 kép), valamint magyar nyelvű és `macmon` nélküli állapotok (11 kép).

## Funkciók

**Menüsáv**
- Egy kombinált status item valós CPU-történet-sparkline-nal és `15%  RAM 82%` összegzéssel,
  részletes tooltippel (host, CPU, memória, akku, hálózat).
- Bal klikk: panel nyitása/zárása. Jobb klikk (vagy Control-klikk): menü (Frissítés most,
  Szüneteltetés/Folytatás, Beállítások, Névjegy, Kilépés).
- A panel saját borderless `NSPanel` (`NSPopUpMenuWindowLevel`, nem aktiváló, minden Space-en
  és fullscreen felett): macOS 26+ esetén `NSGlassEffectView` (Regular, 18 pt sarok), régebbi
  rendszeren / `PRISM_LEGACY_UI=1` esetén `NSVisualEffectView` + fejléc gombok
  `NSBezelStyleToolbar` stílusban. Kattintás máshova, Esc vagy app-váltás bezárja.

**Panel – 12 oldal**
- **Áttekintés:** 2×3 csempe: CPU, memória, hálózat, lemez, GPU, akku/energia; élő
  mikro-grafikonokkal és ring gauge-okkal.
- **CPU:** használat ring, load average (1/5/15 m), magszám (P+E), 60 másodperces előzmény
  oszlopdiagram, magonkénti használat, top CPU-fogyasztó folyamatok.
- **Memória:** memória- és swap-ring, memória-nyomás, részletes bontás (App, Wired,
  Compressed, Cached, Free), előzmény grafikon, top memóriafogyasztók.
- **Lemez:** kapacitás sáv, **S.M.A.R.T. állapot** (aszinkron `diskutil`, 5 percenként),
  olvasás/írás sebesség tükrözött előzmény grafikonnal, I/O összesen és kapacitás sorok.
- **Hálózat:** letöltés/feltöltés, tükrözött sávszélesség-előzmény, helyi IP-cím, **nyilvános IP,
  késleltetés (ping) és internet-elérhetőség** (aszinkron `curl`, 5 percenként), aktív interfészek
  száma, összes fogadott/küldött adat.
- **GPU:** használat ring, renderer/tiler, hőmérséklet és frekvencia (macmonból, ha van),
  előzmény grafikon, GPU-memória (in use / allocated / Metal eszköz).
- **Akku:** töltöttségi ring, állapot, hátralévő idő, health, ciklusszám, előzmény;
  asztali Macen „Running on AC power” üres állapot. Alul **Bluetooth-kellékek akkuja**
  (IOKit `AppleDeviceManagementHIDEventService` / `IOBluetoothDevice` battery property-k).
- **Érzékelők:** CPU/GPU hőmérséklet (macmon), ventilátoronként valós RPM, célérték,
  min–max tartomány sáv, Auto / Quiet / Balanced / Max vezérlés; írási hiba esetén azonnal
  letiltja a vezérlést és jelzi, hogy az SMC-végpont csak olvasható. Alsó „Power & Clocks”
  panel: P/E-mag és GPU órajel, CPU/GPU aktivitás, összes lapkakártya-energia.
- **Energia:** chip-energia ring, CPU/GPU/ANE/System/**All**/**RAM** bontás, P/E/GPU frekvencia
  és aktivitás, 60 másodperces teljesítmény-előzmény; `macmon` hiányában érthető üres állapot.
- **Időjárás + csillagászat:** Open-Meteo (kulcs nélkül, aszinkron `curl`, 10 percenként),
  **6 választható helyszín** (Budapest, London, New York, Los Angeles, Tokió, Sydney – Beállítások
  → Weather Location): aktuális hőmérséklet, hőérzet, WMO leírás és SF Symbol, napi max/min,
  6 feltétel (szél + irány, páratartalom, légnyomás, felhőzet, csapadék, esély), **következő
  5 óra** és **következő 4 nap** előrejelzés ikonokkal, napkelte/napnyugta, holdfázis +
  megvilágítás (helyben számolt szinodikus ciklusból).
- **Óra / Dátum és idő:** nagy helyi idő, lokalizált dátum, időzóna, öt világóra (London, New
  York, Los Angeles, Tokió, Sydney), havi naptár a mai nap kiemelésével, lokalizált
  hétkezdettel.
- **Értesítések / szabályok:** öt szabály (CPU, memórianyomás, szabad lemezhely, akkumulátor,
  hőmérséklet) tartásidővel és szünettel, állapot- és értéktábla. A Beállítások → Rules alatt
  szerkeszthető a **CPU-küszöb** (70/80/90/95%), **szabad lemez küszöb** (5/8/10/15%), **akku
  küszöb** (10/15/20/25%), **hőmérséklet küszöb** (85/90/95/100 °C) és a **szünet**
  (1/5/15 perc); a tábla a beállított értékeket és tartásidőket mutatja. Riasztásnál natív
  értesítés (`UNUserNotificationCenter`), a Beállításokban ki/be kapcsolható.

**Interakció és testreszabás**
- Fejléc: Szüneteltetés/Folytatás, Frissítés, Beállítások menü (megjelenés, °C/°F, időjárás
  helye, szabály-küszöbök/szünet, **menüsáv-összeállítás**, Launch at Login `SMAppService`-szel,
  értesítések engedélyezése) – mind perzisztens `NSUserDefaults`-ban.
- **Menüsáv-módok** (Settings → Menu Bar): CPU + memória (alapértelmezett, CPU-sparkline-nal),
  csak CPU, csak memória (memória-sparkline-nal), illetve CPU + memória + hálózat (letöltési
  sebességgel) – „combined” módok egyetlen status itemen.
- Kilépéskor/SIGTERM/SIGINT/SIGHUP esetén a Blood leáll, és ha kézi ventilátorvezérlés történt,
  minden ventilátort visszaállít automatikus módba.
- Kétnyelvű felület (magyar/angol) a rendszer nyelvéből; fejlesztéshez `PRISM_LANG=hu|en`.

## Architektúra

```
src/
├── main.blood            # eseményhurok, ütemezés, ventilátor-akciók, JSON snapshot küldése
├── app.blood             # akciókódok, FanPreset, fan_target_rpm (tartomány-clamp), tesztek
├── history.blood         # 60 mintás ring buffer (NaN-szűrés, clamp)
├── format.blood          # számformázás, egységváltásnál előlépő kerekítés (KB→MB→GB→TB)
├── rules.blood           # küszöb-szabálymotor (tartásidő + cooldown), tesztek
├── snapshot.blood        # UiSnapshot struct + std.Json kódolás, History-k
├── collect/
│   ├── sys.blood         # CPU, memória, lemez I/O, hálózat (in-process, nincs subprocess)
│   ├── battery.blood     # IOPowerSources dekódolás
│   ├── gpu.blood         # IOAccelerator dekódolás
│   ├── power.blood       # macmon JSON parser + nem blokkoló PowerProbe
│   ├── weather.blood     # Open-Meteo parser, holdfázis, nem blokkoló WeatherProbe
│   └── smart.blood       # diskutil SMART parser + nem blokkoló SmartProbe
├── procs/                # Darwin processztábla (top processzekhez, 10 s-onként)
└── mac/
    ├── collect.blood/.c  # sysctl(NET_RT_IFLIST2), IOKit disk/GPU, IOPowerSources, statfs, BT
    ├── smc.blood/.c      # SMC fan actual/target/min/max, md flag, target írás, auto restore
    ├── sys.blood/.c      # Mach CPU tickek, VM statisztika, loadavg, uptime, swap
    └── ui.blood/.m       # AppKit status item, NSPanel + Liquid Glass, 12 oldal, lokalizáció
```

- **Blood → natív:** egyetlen `UiSys.set_snapshot(handle, json)` hívás snapshotonként (1 Hz).
  A natív oldal `NSJSONSerialization`-nal olvassa; nincs szöveges „Title: value” protokoll.
- **Natív → Blood:** `UiSys.pump` egyetlen egész akciókódot ad vissza
  (`(index+1)<<8 | action`), így a callback-mentes híd megmaradt.
- **Valós előzmények:** minden grafikon a Blood ring buffereiből kapja az utolsó 60 mintát.
- **Nem blokkoló külső munkák:** `macmon` (15 s), `curl` Open-Meteo (10 min), `diskutil`
  SMART (5 min) mind rövid életű gyermekfolyamatok, amelyeket a fő hurok nem blokkolva olvas,
  timeouttal és megszakítással. A lemez/hálózat/GPU/akku/BT a meleg úton in-process.
- **Hatékonyság:** a panel csak látható állapotban frissíti az oldalakat; a menüsáv
  sparkline 4 másodpercenként rajzolódik újra; a `pump` 1 Hz-es ébresztéssel vár; a
  folyamatlista 10, a ventilátorok 3, az akku 10, a Bluetooth 30 másodpercenként frissül.
- **Memóriakezelés:** az ObjC híd ARC-vel fordul (`c_flags: ["-fobjc-arc"]`), a natív
  gyűjtők statikus IOKit handle-/sysctl-buffer gyorsítótárral dolgoznak.

## Teljesítmény

Mérés: Mac Studio (Apple M4 Max), macOS 27.4, `ps -o cputime` delták 25 másodperces
ablakokban, a telepített univerzális `Prism.app` arm64 szeletével.

| Állapot | CPU | RSS |
|---|---|---|
| Prism, panel zárva | **1,28%** | 74,2 MB |
| Prism, panel nyitva (Időjárás oldal) | **1,72%** | 81,9 MB |
| Korábbi iStat build (README szerint) | 4,5–6,3% | 64 MB |

A RSS a 3 új oldallal (időjárás, óra/naptár, szabályok) és a top processzekkel nőtt
58 MB-ról ~74 MB-ra; a meleg úton továbbra sincs `ioreg`/`df`/`netstat`/`pmset` helper, a
`curl`/`diskutil`/`macmon` csak időzítve, nem blokkolva fut.

## Kompatibilitás

- **Univerzális kiadás:** a `build/Prism.app` `x86_64 arm64` univerzális bináris; mindkét
  szelet `minos 15.0` (`otool -l` ellenőrizve). Az x86_64 szelet Rosetta 2 alatt futtatva is
  átment a 19/19-es natív self-testen és legenerálta mind a 24 renderképet. Intel Macen
  (macOS 26 Tahoe-ig) natívan fut az x86_64 szelet; Apple Siliconon az arm64 szelet natív.
- **macOS 27 „App Update Required” figyelmeztetés:** ez akkor jelenik meg, ha Apple Silicon
  Macen egy x86_64 (Intel) szeletet Rosetta alatt indítunk – nálunk ez a kompatibilitási
  tesztelés miatt történt. A `./scripts/build.sh --install` ezért az `~/Applications/Prism.app`
  alá **csak arm64 szeletet** telepít (a `build/Prism.app` univerzális marad Intel Macre),
  így ez a figyelmeztetés a helyi gépen nem tér vissza, és a telepített app a macOS 28-on is
  natív arm64-ként indul. Univerzális helyi telepítéshez: `./scripts/build.sh --install-universal`.
- **Blood 0.0.25** (a 0.0.23 nem tud x86_64-et kibocsátani); a build script a 0.0.25-öt
  használja, ha elérhető.
- **Liquid Glass:** macOS 26+ `NSGlassEffectView`; fallback `NSVisualEffectView` + toolbar
  gombok. Mindkét út (`PRISM_LEGACY_UI=1`) átmegy a self-testen.
- **Asztali Mac:** nincs akkumulátor → üres állapot, az Áttekintésen az energia csempe jelenik
  meg; a Bluetooth-kártya ilyenkor is látszik.
- **Nincs ventilator / csak olvasható SMC:** a vezérlők letiltva, magyarázó státuszszöveg.
- **macmon hiányában:** Energia oldal és a hőmérséklet üres állapotot mutat.
- **Hálózat:** `sysctl(NET_RT_IFLIST2)` 64 bites számlálók; VPN/virtuális interfészek
  kiszűrve, így nincs dupla számolás.
- **Engedélyek:** az értesítések az első indításkor rendszerengedélyt kérnek; elutasítás esetén
  a szabálytábla továbbra is működik, csak a banner marad el.

## Fordítás, tesztelés, futtatás

```sh
./scripts/build.sh                      # check + 33 teszt + univerzális build -> build/Prism.app
./scripts/build.sh --install            # + arm64-only ~/Applications/Prism.app (ajánlott Apple Siliconon)
./scripts/build.sh --install-universal  # + univerzális ~/Applications/Prism.app (Intel Macre is)
BLOOD=/path/to/blood ./scripts/build.sh
open ~/Applications/Prism.app
```

Kézi futtatás / ellenőrzés:

```sh
BLOOD=~/.blood/toolchains/v0.0.25/blood
$BLOOD check
$BLOOD test                     # 33 teszt (formázás, szabálymotor, időjárás, holdfázis, SMC fan clamp, …)
PRISM_SELFTEST=1 ~/Applications/Prism.app/Contents/MacOS/prism
# -> SELFTEST RESULT pass=19 fail=0 (panel ki/be, 12 oldal, menük, action kódok, beállítások)
arch -x86_64 /usr/bin/env PRISM_SELFTEST=1 ~/Applications/Prism.app/Contents/MacOS/prism
```

**Vizuális ellenőrzés (off-screen render harness):**

```sh
PRISM_RENDER_DIR=/tmp/prism-render PRISM_RENDER_DELAY=20 ~/Applications/Prism.app/Contents/MacOS/prism
# -> 12 oldal × {dark, light} = 24 PNG (a docs/screenshots mappában a végleges képek)
```

Fejlesztői kapcsolók: `PRISM_LANG=hu|en`, `PRISM_NO_MACMON=1`, `PRISM_LEGACY_UI=1`,
`PRISM_AUTO_OPEN=1`, `PRISM_AUTO_TAB=<0..11>`, `PRISM_SELFTEST=1`.

## Ismert korlátok

- Az időjáráshoz 6 előre beállított város választható (nincs szabad koordináta-bevitel és
  nincs automatikus helymeghatározás); az előrejelzés a következő 5 órára és 4 napra szól.
- A világórák listája fix (5 város), a naptár csak az aktuális hónapot mutatja.
- A hőmérséklet-érzékelők a `macmon` által adott CPU/GPU átlagok; további érzékelők
  (magonkénti hőmérséklet, SSD/akku-hőmérséklet, feszültség/áram) nem elérhetők ezen a
  platformon a használt forrásokból. Az energia/órajel/aktivitás érzékelők a Power és
  Sensors oldalakon jelennek meg.
- A S.M.A.R.T. csak a rendszerkötet (`/`) állapotát olvassa; további lemezek nem.
- Bluetooth-akkumulátor csak olyan csatlakoztatott kelléknél jelenik meg, amely IOKit
  battery property-t expose-ol; ezen a gépen nem volt ilyen csatlakozva, ezért csak az üres
  állapot élőben tesztelt (a gyűjtő kódja és a UI-út unit/fordítási szinten ellenőrzött).
- A szabály-szerkesztő a Beállítások → Rules menüben előre megadott értékeket kínál
  (CPU/lemez/akku/hőmérséklet küszöb, szünet); a tartásidők és a memóriaszabály küszöbe fix.
  Az értesítés kézbesítését (`UNUserNotificationCenter`) engedélyhez kötött rendszerPrompt
  miatt nem tudtuk automatikusan végponttól végpontig tesztelni; a szabálymotor és a
  riasztási állapotok unit- és UI-szinten ellenőrzöttek.
- A Bjango iStat Menus 7.5 további moduljai (külön Astronomy oldal, óránkénti többnapos
  részletes előrejelzés, tetszőleges világórák, Bluetooth-eszközlista, S.M.A.R.T. részletek,
  szabad szöveges szabály-szerkesztő) nem részei a projektnek.
- Az alkalmazás ad-hoc van aláírva (helyi használatra), nem notarizált.
- Az ikon és a felület saját munka; a Bjango iStat Menus csak design-referencia volt.


## Licenc

MIT — lásd [LICENSE](LICENSE). A felület és az ikon saját munka; a Bjango iStat Menus csak design-referencia volt, a projekttel semmilyen kapcsolatban nem áll.
