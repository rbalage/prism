/* Prism product page — bilingual copy, gallery, menu bar demo. */
(function () {
  "use strict";

  const I18N = {
    en: {
      "skip": "Skip to content",
      "nav.panels": "Panels", "nav.performance": "Performance", "nav.inside": "Inside", "nav.install": "Install",
      "hero.status": "macOS 15+ · Universal · v1.4.1",
      "hero.title": "A calm instrument panel for the macOS menu bar.",
      "hero.lead": "Prism reads the Mac’s sensors, memory, network, power and weather in one native panel. Thirteen pages, real 60-sample history, hover statistics card, Liquid Glass on macOS 26 and later — and 2.0% idle CPU on an M4 Max.",
      "hero.download": "Download Prism", "hero.source": "View source", "hero.build": "Build from source",
      "hero.stat.cpu.l": "idle CPU on M4 Max", "hero.stat.panels.l": "panels in one window", "hero.stat.arch.l": "universal binary",
      "gallery.aria": "Prism panels",
      "panel.overview": "Overview", "panel.dashboard": "Dashboard", "panel.cpu": "CPU", "panel.memory": "Memory", "panel.disk": "Disk",
      "panel.network": "Network", "panel.gpu": "GPU", "panel.battery": "Battery", "panel.sensors": "Sensors",
      "panel.power": "Power", "panel.weather": "Weather", "panel.clock": "Clock", "panel.rules": "Rules",
      "cap.overview": "Six live tiles plus a detailed system strip: CPU and memory rings, mirrored network and disk history, GPU, battery and power.",
      "cap.dashboard": "Compact combined view: CPU user/system histogram, pressure and memory rings, disk, network sparkline, mini rings and battery.",
      "cap.cpu": "Per-core usage, load averages, a 60-second graph and the top five CPU processes.",
      "cap.memory": "Pressure, swap, a four-way breakdown and the apps using the most memory.",
      "cap.disk": "Every mounted volume — internal, external SSD/HDD/NVMe and network/NAS — with usage, free space and type, plus read/write activity, SMART and totals.",
      "cap.network": "Live rates, a mirrored bandwidth graph, local and public IP, latency and connectivity.",
      "cap.gpu": "Device, renderer and tiler usage, GPU memory, temperature and clock.",
      "cap.battery": "Charge and health rings, state-colored history bars, battery power, temperature, capacity, energy mode, cycles and Bluetooth batteries.",
      "cap.sensors": "A full temperature list with mini ring gauges — per-core CPU sensors, Graphics, Apple SSD, Airflow, Memory, Wi-Fi and Battery — above compact fan cards with Auto/Quiet/Balanced/Max control.",
      "cap.power": "Chip, CPU, GPU, ANE, system, RAM and total power, P/E/GPU clocks and activity.",
      "cap.weather": "Six preset cities plus a custom location, the next five hours, next four days, sun and moon.",
      "cap.clock": "Local time and zone, five world clocks and a month calendar with today marked.",
      "cap.rules": "Five threshold rules with hold times and a cooldown; each rule and notifications can be switched off.",

      "mb.kicker": "Menu bar", "mb.title": "One menu bar, your modules.",
      "mb.lead": "Pick any mix of eight modules — CPU, memory, disk, network, temperature, GPU, battery and power — and toggle labels and small sparklines under Settings → Menu Bar. Show All Modules puts everything beside the clock.",
      "mb.mock.aria": "Preview of menu bar module configurations", "mb.modes.aria": "Menu bar module presets",
      "mb.mode0": "CPU + Memory", "mb.mode1": "CPU only", "mb.mode2": "Memory only", "mb.mode3": "CPU + Memory + Network",
      "mb.themes.aria": "Menu bar theme", "mb.themes.label": "Theme", "mb.theme.glass": "Glass", "mb.theme.oled": "OLED", "mb.theme.graphite": "Graphite", "mb.theme.bare": "Bare",
      "mb.note1.t": "At a glance", "mb.note1.b": "A label and live value per module with optional sparklines for CPU, memory and GPU; network stacks download and upload rates.",
      "mb.note2.t": "Out of the way", "mb.note2.b": "Hovering shows a detailed stats card after 150 ms and leaving it closes it after a short grace period. Click opens the full panel; Esc or clicking elsewhere dismisses it.",
      "mb.note3.t": "Right-click", "mb.note3.b": "Refresh, pause monitoring, open settings or quit. Settings cover appearance and menu bar themes, detail level (Detailed or Minimal), units, weather location, rule thresholds, menu bar modules, page visibility and individual alert rules.",
      "mb.illustration": "This is how the real item looks on macOS: Prism draws one capsule divided into compact module segments, with live values and optional sparklines. Settings → Appearance picks the menu bar theme — Glass (adaptive frosted), OLED (near-black, blending into a black menu bar), Graphite or Bare; Settings → Menu Bar toggles the eight modules, labels, graphs, Show All Modules and Reset to Default. Hovering shows a detailed statistics card; clicking opens the full panel; right-click opens the menu. The preview uses fixed sample values.",

      "nav.changelog": "Changelog",
      "ch.kicker": "Changelog", "ch.title": "What’s new in Prism.", "ch.lead": "Release notes for the latest versions. Prism checks GitHub Releases automatically every 24 hours, or on demand from Settings → Updates.", "ch.latest": "Latest",
      "ch.141.b1": "Fixed panel placement: the main panel and the hover card now anchor to the menu bar click/hover position and the screen containing the pointer, so a wide module capsule or a secondary display can no longer push the panel to the screen edge.",
      "ch.140.b1": "Storage: the Disk page now lists every mounted volume — internal boot, external SSD/HDD/NVMe volumes and network/NAS volumes — with icon, filesystem, type, used percentage, free-of-total space and a usage bar.",
      "ch.140.b2": "The read/write activity chart, SMART status and detailed storage metrics stay below the list; the volume list scrolls when more than five volumes are mounted.",
      "ch.130.b1": "Sensors: the Detailed Sensors page now leads with a named temperature list and mini ring gauges — Airflow, per-core CPU Efficiency/Performance sensors, Graphics, Apple SSD, Memory, Wi-Fi and Battery when the hardware exposes them.",
      "ch.130.b2": "Compact fan cards with RPM, target/range summary, range bar and Auto / Quiet / Balanced / Max presets sit below the list.",
      "ch.120.b1": "Menu bar themes under Settings → Appearance: Glass, OLED (a near-black capsule that blends into a black menu bar), Graphite and Bare.",
      "ch.120.b2": "Each theme redraws the capsule immediately and works with every module, label and graph combination.",
      "ch.112.b1": "Fan control fixed on M4 Macs: probes both F0Md/F0md mode keys, runs a persistent root daemon with an open SMC connection over a user-only socket, performs the Ftst unlock sequence and restores automatic mode on quit or disconnect. Successful status is shown in green.",
      "ch.112.b2": "Power data works out of the box: bundled macmon 0.13.0 (MIT, Apple Silicon) supplies CPU/GPU/ANE/RAM power, P/E/GPU clocks and activity without Homebrew; SMC fallback reads PZD1..PZD9 DRAM rails and PD0R DC-in.",
      "ch.111.b1": "Fan control: one-time admin authorization installs a validated setuid-root helper for Apple Silicon SMC writes, so Max/Balanced/Quiet/Auto work; status is shown on Detailed Sensors and automatic mode is restored on quit.",
      "ch.111.b2": "More robust fan reads and a clear message if authorization is cancelled.",
      "ch.110.b1": "Customizable menu bar capsule with up to 8 toggleable modules, label and graph toggles, Show All Modules and Reset.",
      "ch.110.b2": "Detailed and Minimal interfaces: rich hover-card-style layouts on all 13 pages by default; switch under Settings → Detail level.",
      "ch.110.b3": "Liquid Glass hover statistics card and update window.",
      "ch.110.b4": "Battery: macOS 27 BatteryData health fix, charge/health rings, state-coloured history, power, temperature and capacity.",
      "ch.110.b5": "Rules: every alert rule can be switched off individually; hide any of the 13 pages and their probes.",
      "ch.110.b6": "Custom weather location by city name or coordinates; direct SMC temperatures, 9 sensors and system/DC-in/adapter power rails with optional macmon.",
      "ch.110.b7": "GitHub update checks (manual and automatic every 24 hours), in-app changelog and a Ko-fi support link in Settings.",
      "ch.100.b1": "First public release: 13 pages, real history graphs, an iStat-style hover statistics card, Liquid Glass panel and a universal arm64 + x86_64 build.",
      "f1.kicker": "Weather & sky",
      "f1.title": "Forecast, sun and moon without opening a browser.",
      "f1.body": "Six preset cities plus a custom location (a geocoded city name or lat, lon). Current conditions, the next five hours and four days, sunrise and sunset, plus a moon phase computed locally from the synodic cycle. Open-Meteo answers a short-lived curl probe every ten minutes, so a slow network never touches the UI loop.",
      "f1.b1": "Current conditions and six live metrics", "f1.b2": "Hourly and daily forecast with weather symbols",
      "f1.b3": "Moon phase and illumination from a local calculation",
      "f1.alt1": "Prism weather panel in dark mode", "f1.alt2": "Prism clock and calendar panel in dark mode",

      "f2.kicker": "Sensors & power",
      "f2.title": "Every sensor has a name.",
      "f2.body": "The Detailed Sensors page puts a real temperature list first: Airflow, CPU Efficiency and Performance cores, Graphics, Apple SSD, Memory, Wi-Fi and Battery when the hardware exposes them, each with a live value and a mini ring gauge. Fan cards below carry RPM, target, min–max range and Auto/Quiet/Balanced/Max presets; on Apple Silicon the first change asks for administrator authorization once, installs a small persistent helper daemon, unlocks M4 firmware and restores automatic mode on exit, SIGTERM or disconnect.",
      "f2.b1": "Named temperature rows with per-core CPU sensors, Graphics, SSD, Airflow, Memory, Wi-Fi and Battery when present",
      "f2.b2": "Chip, CPU, GPU, ANE, system, RAM and total power",
      "f2.b3": "Every probe is a non-blocking child with a timeout",
      "f2.alt1": "Prism temperature list and fan control in dark mode", "f2.alt2": "Prism power panel in dark mode",

      "f3.kicker": "Network & disk",
      "f3.title": "Rates, routes and the health of your drive.",
      "f3.body": "Network totals come from the routing sysctl with 64-bit counters and tunnel interfaces excluded; a five-minute probe checks public IP, latency and connectivity. Disk I/O is read straight from IOKit, and capacity, S.M.A.R.T. status and totals sit on the same page.",
      "f3.b1": "Mirrored 60-sample graphs for rx/tx and read/write",
      "f3.b2": "Local IP, public IP, latency and online state",
      "f3.b3": "S.M.A.R.T. status of the boot volume",
      "f3.alt1": "Prism network panel in dark mode", "f3.alt2": "Prism disk panel in dark mode",

      "f4.kicker": "Alerts",
      "f4.title": "Rules that wait for a pattern, not a spike.",
      "f4.body": "Five rules watch CPU, memory pressure, free disk space, battery and temperature. A rule fires only after its condition holds for the full hold time, then stays quiet for the cooldown. Each rule can be switched off from the Rules page or Settings → Rules; thresholds and cooldown are editable there too. Notifications go through UNUserNotificationCenter.",
      "f4.b1": "10 s hold for CPU, memory and temperature; 30 s for disk and battery",
      "f4.b2": "Cooldown adjustable to 1, 5 or 15 minutes",
      "f4.b3": "The Rules page shows live value, threshold and state, with an on/off checkbox per rule",
      "f4.alt1": "Prism rules panel in dark mode", "f4.alt2": "Prism CPU panel in dark mode",

      "pf.kicker": "Performance", "pf.title": "Measured, not promised.",
      "pf.body": "On a Mac Studio with an M4 Max running macOS 27.4, Prism 1.1 used 2.0% CPU with the panel closed and 2.9% with the detailed Weather page open, over 25-second measurements. The first text-protocol build used 4.5–6.3%. Resident memory is 92 MB; Prism 1.0 measured 1.28% CPU and 74 MB before the rich detailed pages and direct SMC sampling.",
      "pf.note": "The hot path spawns no helper processes. Temperatures and SMC power rails are read directly; bundled macmon, curl and diskutil run only as timed, non-blocking children with timeouts. Pages update only while the panel is open.",
      "pf.bar1": "First version", "pf.bar2": "Prism 1.1",
      "pf.stat1.l": "CPU · panel closed", "pf.stat2.l": "CPU · panel open", "pf.stat3.l": "Resident memory",
      "pf.stat4.l": "Helper processes on the hot path",
      "pf.foot": "38 unit tests · 28 native self-check items on arm64 and x86_64 · 1 Hz snapshot",

      "in.kicker": "Inside", "in.title": "A Blood core, a thin AppKit shell.",
      "in.body": "Collection, history, scheduling, fan limits, rules and the snapshot encoder live in Blood. Once a second the core encodes one JSON document for the native layer; the native side answers with a single integer action code. Nothing else crosses the bridge.",
      "in.node1.t": "C shims", "in.node1.b": "sysctl, IOKit, IOPowerSources, statfs",
      "in.node2.t": "Blood core", "in.node2.b": "collectors · history · rules · fan limits · JSON snapshot",
      "in.node3.t": "AppKit panel", "in.node3.b": "NSPanel · NSGlassEffectView · 13 pages · EN / HU",
      "in.arrow1": "raw readings", "in.arrow2": "JSON snapshot, 1 Hz",
      "in.spec1.t": "Language", "in.spec1.b": "Blood 0.0.25 core, Objective-C (ARC) shell, C23 shims",
      "in.spec2.t": "Snapshot", "in.spec2.b": "One JSON document per change, parsed with NSJSONSerialization",
      "in.spec3.t": "Bridge", "in.spec3.b": "Callback-free: UiSys.pump returns one integer action",
      "in.spec4.t": "Probes", "in.spec4.b": "SMC direct · bundled macmon 15 s · weather 10 min · public IP 5 min · SMART 5 min — all non-blocking",
      "in.spec5.t": "Build", "in.spec5.b": "Universal arm64 + x86_64, minimum macOS 15.0, Liquid Glass on macOS 26+",
      "in.spec6.t": "Verification", "in.spec6.b": "38 unit tests, 28 native self-check items on arm64 and x86_64",
      "in.github": "Browse the source",

      "inst.kicker": "Install", "inst.title": "Download it, or build it in four commands.",
      "inst.dl.title": "Prism 1.4.1 for macOS",
      "inst.dl.body": "Universal app for Apple Silicon and Intel, macOS 15 or later. Ad-hoc signed: if Gatekeeper asks, right-click the app in Finder and choose Open.",
      "inst.dl.button": "Download from GitHub Releases",
      "inst.dl.note": "The archive contains Prism.app and bundled macmon on Apple Silicon, so temperatures, SMC rails, clocks, activity and per-block power work out of the box.",
      "inst.src.title": "Build from source", "inst.copy": "Copy", "inst.copied": "Copied",
      "inst.src.note": "Needs Xcode Command Line Tools and the Blood 0.0.25 toolchain. The script looks in ~/.blood and accepts BLOOD=/path/to/blood. It runs 38 tests, builds both slices and installs an arm64-only copy for local use.",
      "inst.req1": "macOS 15 or later", "inst.req2": "Universal: arm64 + x86_64",
      "inst.req3": "macmon bundled — clocks/activity/per-block power out of the box", "inst.req4": "Source build: Xcode Command Line Tools",

      "ft.tagline": "A calm instrument panel for the macOS menu bar.", "ft.license": "MIT licensed",
      "ft.disclaimer": "Independent project. Inspired by the density of classic macOS system monitors; not affiliated with or endorsed by Bjango. Instrument Sans and JetBrains Mono are used under the SIL Open Font License."
    },
    hu: {
      "skip": "Ugrás a tartalomra",
      "nav.panels": "Panelek", "nav.performance": "Teljesítmény", "nav.inside": "Működés", "nav.install": "Telepítés",
      "hero.status": "macOS 15+ · Univerzális · v1.4.1",
      "hero.title": "Nyugodt műszerfal a macOS menüsávjában.",
      "hero.lead": "A Prism egyetlen natív panelen olvassa a Mac érzékelőit, memóriáját, hálózatát, energiáját és az időjárást. Tizenhárom oldal, valódi 60 mintás előzmény, hover statisztika-kártya, Liquid Glass a macOS 26-tól — és 2,0% tétlen CPU egy M4 Maxon.",
      "hero.download": "Prism letöltése", "hero.source": "Forráskód", "hero.build": "Fordítás forrásból",
      "hero.stat.cpu.l": "tétlen CPU (M4 Max)", "hero.stat.panels.l": "oldal egy panelen", "hero.stat.arch.l": "univerzális bináris",
      "gallery.aria": "Prism oldalak",
      "panel.overview": "Áttekintés", "panel.dashboard": "Műszerfal", "panel.cpu": "CPU", "panel.memory": "Memória", "panel.disk": "Lemez",
      "panel.network": "Hálózat", "panel.gpu": "GPU", "panel.battery": "Akku", "panel.sensors": "Érzékelők",
      "panel.power": "Energia", "panel.weather": "Időjárás", "panel.clock": "Óra", "panel.rules": "Szabályok",
      "cap.overview": "Hat élő csempe és egy részletes rendszer-sáv: CPU- és memória-ring, tükrözött hálózat- és lemez-előzmény, GPU, akkumulátor és energia.",
      "cap.dashboard": "Kompakt egyesített nézet: CPU felhasználó/rendszer hisztogram, terhelés- és memória-ringek, lemez, hálózati sparkline, mini ringek és akkumulátor.",
      "cap.cpu": "Magonkénti használat, terhelési átlagok, 60 másodperces grafikon és a top öt CPU-folyamat.",
      "cap.memory": "Nyomás, swap, négyszínű bontás és a legtöbb memóriát fogyasztó alkalmazások.",
      "cap.disk": "Minden felcsatolt kötet — belső, külső SSD/HDD/NVMe és hálózati/NAS — használtsággal, szabad hellyel és típussal, valamint olvasási/írási aktivitás, S.M.A.R.T. és összesítők.",
      "cap.network": "Élő sebességek, tükrözött sávszélesség-grafikon, helyi és nyilvános IP, késleltetés és elérhetőség.",
      "cap.gpu": "Device, renderer és tiler használat, GPU-memória, hőmérséklet és órajel.",
      "cap.battery": "Töltöttség- és állapot-ring, állapot szerint színezett előzmény, teljesítmény, hőmérséklet, kapacitás, energiamód, ciklusok és Bluetooth-akkuk.",
      "cap.sensors": "Teljes hőmérséklet-lista mini ring-mérőkkel — CPU-magonkénti érzékelők, Grafika, Apple SSD, Légáram, Memória, Wi-Fi és Akkumulátor —, alatta kompakt ventilátor-kártyák Auto/Quiet/Balanced/Max vezérléssel.",
      "cap.power": "Chip-, CPU-, GPU-, ANE-, rendszer-, RAM- és összes energia, P/E/GPU órajel és aktivitás.",
      "cap.weather": "Hat előre beállított város és egyéni hely, következő öt óra, következő négy nap, nap és hold.",
      "cap.clock": "Helyi idő és időzóna, öt világóra és havi naptár a mai nap kiemelésével.",
      "cap.rules": "Öt küszöbszabály tartásidővel és szünettel; minden szabály és az értesítések is kikapcsolhatók.",

      "mb.kicker": "Menüsáv", "mb.title": "Egy menüsáv, a te moduljaid.",
      "mb.lead": "Nyolc modul közül válogathatsz — CPU, memória, lemez, hálózat, hőmérséklet, GPU, akkumulátor és energia —, a címkék és a kis sparkline-ok a Beállítások → Menüsáv alatt kapcsolhatók. A Minden modul megjelenítése mindet az óra mellé teszi.",
      "mb.mock.aria": "Menüsáv-modul konfigurációk előnézete", "mb.modes.aria": "Menüsáv modul-előbeállítások",
      "mb.mode0": "CPU + memória", "mb.mode1": "Csak CPU", "mb.mode2": "Csak memória", "mb.mode3": "CPU + memória + hálózat",
      "mb.themes.aria": "Menüsáv témája", "mb.themes.label": "Téma", "mb.theme.glass": "Glass", "mb.theme.oled": "OLED", "mb.theme.graphite": "Grafit", "mb.theme.bare": "Keret nélküli",
      "mb.note1.t": "Egy pillantás", "mb.note1.b": "Címke és élő érték modulonként, opcionális sparkline-nal CPU-hoz, memóriához és GPU-hoz; a hálózat két sorban mutatja a le- és feltöltést.",
      "mb.note2.t": "Nem zavar", "mb.note2.b": "A kapszulára mutatva 150 ms után részletes statisztika-kártya jelenik meg, elhagyva rövid türelmi idő után bezárul. Kattintásra a teljes panel nyílik meg; Esc-cel vagy máshová kattintva bezárható.",
      "mb.note3.t": "Jobb klikk", "mb.note3.b": "Frissítés, megfigyelés szüneteltetése, beállítások vagy kilépés. A beállításokban állítható a megjelenés és a menüsáv témája, a részletesség (Részletes vagy Minimalista), a mértékegység, az időjárás helye, a szabály-küszöbök, a menüsáv moduljai, az oldalak láthatósága és az egyes szabályok.",
      "mb.illustration": "Így néz ki a valódi elem macOS-en: a Prism egyetlen kapszulát rajzol, kompakt modulszegmensekkel, élő értékekkel és opcionális sparkline-okkal. A Beállítások → Megjelenés alatt a menüsáv témája választható — Glass (adaptív fagyott), OLED (feketébe olvadó, majdnem fekete), Grafit vagy Keret nélküli; a Beállítások → Menüsáv alatt mind a nyolc modul, a címkék, a grafikonok, a Minden modul megjelenítése és az Alapértelmezés visszaállítása kapcsolható. A kapszulára mutatva részletes statisztika-kártya jelenik meg, kattintásra a teljes panel nyílik meg, jobb klikkre a menü jön elő. Az előnézet rögzített mintaértékeket mutat.",

      "nav.changelog": "Változásnapló",
      "ch.kicker": "Változásnapló", "ch.title": "Újdonságok a Prismben.", "ch.lead": "Kiadási jegyzetek a legújabb verziókhoz. A Prism 24 óránként automatikusan, vagy a Beállítások → Frissítések alatt kézzel is ellenőrzi a GitHub kiadásokat.", "ch.latest": "Legújabb",
      "ch.141.b1": "Panel-pozíció javítva: a fő panel és a hover kártya mostantól a kattintás/mutatás helyéhez és a mutatót tartalmazó képernyő menüsávjához igazodik, így széles kapszula vagy másodlagos kijelző sem löki a panelt a képernyő szélére.",
      "ch.140.b1": "Tároló: a Lemez oldal mostantól minden felcsatolt kötetet felsorol — belső rendszerkötet, külső SSD/HDD/NVMe és hálózati/NAS kötetek — ikonnal, fájlrendszerrel, típussal, használtsággal, szabad/összes hellyel és használati sávval.",
      "ch.140.b2": "Az olvasási/írási grafikon, a S.M.A.R.T. állapot és a részletes tárolási mutatók a lista alatt maradnak; a kötetlista görgethető, ha ötnél több kötet van felcsatolva.",
      "ch.130.b1": "Érzékelők: a Részletes Érzékelők oldal névvel ellátott hőmérséklet-listát és mini ring-mérőket mutat — Légáram, CPU E/P-magok, Grafika, Apple SSD, Memória, Wi-Fi és Akkumulátor, ha a hardver kínálja.",
      "ch.130.b2": "Alatta kompakt ventilátor-kártyák RPM-mel, cél/tartomány összegzéssel, tartománysávval és Auto/Quiet/Balanced/Max presetekkel.",
      "ch.120.b1": "Menüsáv-témák a Beállítások → Megjelenés alatt: Glass, OLED (feketébe olvadó, majdnem fekete kapszula), Grafit és Keret nélküli.",
      "ch.120.b2": "A témák azonnal újrarajzolják a kapszulát, és minden modul-, címke- és grafikonkombinációval működnek.",
      "ch.112.b1": "Ventilátorvezérlés javítva M4 Macen: mindkét módkulcsot (F0Md/F0md) felismeri, perzisztens root daemonként fut nyitott SMC-kapcsolattal és felhasználói socketon, elvégzi az Ftst nyitást, kilépéskor vagy megszakadáskor automatikus módba áll vissza. A sikeres állapot zöld.",
      "ch.112.b2": "Az energiaadatok alapból működnek: a beépített macmon 0.13.0 (MIT, Apple Silicon) adja a CPU/GPU/ANE/RAM energiát, a P/E/GPU órajeleket és aktivitást Homebrew nélkül; az SMC fallback a PZD1..PZD9 DRAM síneket és a PD0R DC-in értéket olvassa.",
      "ch.111.b1": "Ventilátorvezérlés: egyszeri rendszergazdai engedélyezéssel validált setuid-root helper települ az Apple Silicon SMC-írásokhoz, így a Max/Balanced/Quiet/Auto működik; az állapot a részletes Érzékelők oldalon látszik, kilépéskor automatikus módba áll vissza.",
      "ch.111.b2": "Stabilabb ventilátor-olvasás és érthető üzenet megszakított engedélyezés esetén.",
      "ch.110.b1": "Testreszabható menüsáv-kapszula akár 8 kapcsolható modullal, címke- és grafikonkapcsolókkal, Minden modul és visszaállítás lehetőséggel.",
      "ch.110.b2": "Részletes és Minimalista felület: mind a 13 oldal gazdag, hover-kártya stílusú nézetet kap alapból; a Beállítások → Részletesség alatt váltható.",
      "ch.110.b3": "Liquid Glass hover-statisztika kártya és frissítésablak.",
      "ch.110.b4": "Akkumulátor: macOS 27 BatteryData health javítás, töltés/health ringek, állapot szerint színezett előzmény, teljesítmény, hőmérséklet és kapacitás.",
      "ch.110.b5": "Szabályok: minden értesítési szabály külön kikapcsolható; a 13 oldal bármelyike elrejthető a háttérpróbákkal együtt.",
      "ch.110.b6": "Egyéni időjárás-hely városnévből vagy koordinátákból; közvetlen SMC-hőmérsékletek, 9 szenzor és rendszer/DC-in/adapter energia sínek opcionális macmonnal.",
      "ch.110.b7": "GitHub frissítésellenőrzés (kézi és automatikus 24 óránként), beépített változásnapló és Ko-fi támogatási link a Beállításokban.",
      "ch.100.b1": "Első nyilvános kiadás: 13 oldal, valós előzménygrafikonok, iStat-stílusú hover kártya, Liquid Glass panel és univerzális arm64 + x86_64 build.",
      "f1.kicker": "Időjárás és égbolt",
      "f1.title": "Előrejelzés, nap és hold böngésző nélkül.",
      "f1.body": "Hat előre beállított város és egyéni hely (geokódolt városnév vagy szélesség, hosszúság). Aktuális adatok, a következő öt óra és négy nap, napkelte és napnyugta, valamint helyben számolt holdfázis a szinodikus ciklusból. Az Open-Meteo egy rövid életű curl-próbának válaszol tízpercenként, így a lassú hálózat sosem akasztja meg a felületet.",
      "f1.b1": "Aktuális adatok és hat élő mérőszám", "f1.b2": "Órás és napi előrejelzés időjárás-ikonokkal",
      "f1.b3": "Holdfázis és megvilágítás helyi számítással",
      "f1.alt1": "Prism időjárás oldal sötét módban", "f1.alt2": "Prism óra és naptár oldal sötét módban",

      "f2.kicker": "Érzékelők és energia",
      "f2.title": "Minden érzékelőnek neve van.",
      "f2.body": "A Részletes Érzékelők oldal első helyen valódi hőmérséklet-listát mutat: Légáram, CPU E- és P-magok, Grafika, Apple SSD, Memória, Wi-Fi és Akkumulátor, ha a hardver kínálja, mindegyik élő értékkel és mini ring-mérővel. Alatta a ventilátor-kártyák hozzák az RPM-et, a célt, a min–max tartományt és az Auto/Quiet/Balanced/Max preseteket; Apple Siliconon az első módosítás egyszer rendszergazdai engedélyt kér, kis perzisztens helper daemont telepít, feloldja az M4 firmware-t, kilépéskor, SIGTERM-re vagy megszakadt kapcsolatnál pedig automatikus módba áll vissza.",
      "f2.b1": "Névvel ellátott hőmérséklet-sorok CPU-magonkénti érzékelőkkel, Grafikával, SSD-vel, Légárammal, Memóriával, Wi-Fi-vel és Akkumulátorral, ha elérhető",
      "f2.b2": "Chip-, CPU-, GPU-, ANE-, rendszer-, RAM- és összes energia",
      "f2.b3": "Minden próba nem blokkoló gyermekfolyamat időkorláttal",
      "f2.alt1": "Prism hőmérséklet-lista és ventilátorvezérlés sötét módban", "f2.alt2": "Prism energia oldal sötét módban",

      "f3.kicker": "Hálózat és lemez",
      "f3.title": "Sebesség, útvonalak és a lemez állapota.",
      "f3.body": "A hálózati összesítők a routing sysctl 64 bites számlálóiból jönnek, az alagút-interfészek kizárásával; egy ötperces próba ellenőrzi a nyilvános IP-t, a késleltetést és az elérhetőséget. A lemez I/O közvetlenül az IOKitból érkezik, a kapacitás, a S.M.A.R.T. állapot és az összesítők ugyanazon az oldalon vannak.",
      "f3.b1": "Tükrözött 60 mintás grafikonok rx/tx és olvasás/írás adatokhoz",
      "f3.b2": "Helyi IP, nyilvános IP, késleltetés és online állapot",
      "f3.b3": "A rendszerkötet S.M.A.R.T. állapota",
      "f3.alt1": "Prism hálózat oldal sötét módban", "f3.alt2": "Prism lemez oldal sötét módban",

      "f4.kicker": "Értesítések",
      "f4.title": "Szabályok, amelyek mintát várnak, nem egyetlen kiugrást.",
      "f4.body": "Öt szabály figyeli a CPU-t, a memórianyomást, a szabad lemezhelyet, az akkumulátort és a hőmérsékletet. Egy szabály csak akkor szól, ha az állapot a teljes tartásidő alatt fennáll, utána pedig a szünet idejére elhallgat. Minden szabály külön kikapcsolható a Szabályok oldalon vagy a Beállítások → Szabályok alatt; a küszöbök és a szünet is ott szerkeszthetők. Az értesítéseket az UNUserNotificationCenter kézbesíti.",
      "f4.b1": "10 mp tartás a CPU, memória és hőmérséklet esetén; 30 mp a lemez és az akku esetén",
      "f4.b2": "A szünet 1, 5 vagy 15 percre állítható",
      "f4.b3": "A Szabályok oldal élő értéket, küszöböt és állapotot mutat",
      "f4.alt1": "Prism szabályok oldal sötét módban", "f4.alt2": "Prism CPU oldal sötét módban",

      "pf.kicker": "Teljesítmény", "pf.title": "Mérve, nem ígérve.",
      "pf.body": "Egy M4 Max-os Mac Studio-n, macOS 27.4-en a Prism 1.1 2,0% CPU-t használt zárt panellel és 2,9%-ot nyitott részletes Időjárás oldallal, 25 másodperces mérések szerint. Az első, szöveges protokollos build 4,5–6,3%-ot evett. A memóriahasználat 92 MB; a Prism 1.0 még 1,28% CPU-t és 74 MB-ot mért a részletes oldalak és a közvetlen SMC-mintavétel előtt.",
      "pf.note": "A meleg úton nincs segédfolyamat. A hőmérsékleteket és az SMC energiát közvetlenül olvassuk; a beépített macmon, curl és diskutil csak időzített, nem blokkoló gyermekfolyamatként fut, időkorláttal. Az oldalak csak nyitott panel mellett frissülnek.",
      "pf.bar1": "Első verzió", "pf.bar2": "Prism 1.1",
      "pf.stat1.l": "CPU · panel zárva", "pf.stat2.l": "CPU · panel nyitva", "pf.stat3.l": "Memóriahasználat",
      "pf.stat4.l": "Segédfolyamat a meleg úton",
      "pf.foot": "38 unit teszt · 28 natív önteszt arm64-en és x86_64-en · 1 Hz-es pillanatkép",

      "in.kicker": "Működés", "in.title": "Blood mag, vékony AppKit héj.",
      "in.body": "A gyűjtés, az előzmények, az ütemezés, a ventilátorhatárok, a szabályok és a pillanatkép-kódoló Bloodban élnek. A mag másodpercenként egy JSON dokumentumot kódol a natív rétegnek; a natív oldal egyetlen egész akciókóddal válaszol. Semmi más nem kel át a hídon.",
      "in.node1.t": "C shimek", "in.node1.b": "sysctl, IOKit, IOPowerSources, statfs",
      "in.node2.t": "Blood mag", "in.node2.b": "gyűjtők · előzmény · szabályok · ventilátorhatárok · JSON pillanatkép",
      "in.node3.t": "AppKit panel", "in.node3.b": "NSPanel · NSGlassEffectView · 13 oldal · EN / HU",
      "in.arrow1": "nyers adatok", "in.arrow2": "JSON pillanatkép, 1 Hz",
      "in.spec1.t": "Nyelv", "in.spec1.b": "Blood 0.0.25 mag, Objective-C (ARC) héj, C23 shimek",
      "in.spec2.t": "Pillanatkép", "in.spec2.b": "Egy JSON dokumentum változásonként, NSJSONSerialization-nel olvasva",
      "in.spec3.t": "Híd", "in.spec3.b": "Callback nélküli: a UiSys.pump egy egész akciókódot ad vissza",
      "in.spec4.t": "Próbák", "in.spec4.b": "SMC közvetlen · beépített macmon 15 mp · időjárás 10 perc · nyilvános IP 5 perc · SMART 5 perc — mind nem blokkoló",
      "in.spec5.t": "Build", "in.spec5.b": "Univerzális arm64 + x86_64, minimum macOS 15.0, Liquid Glass macOS 26-tól",
      "in.spec6.t": "Ellenőrzés", "in.spec6.b": "38 unit teszt, 28 natív önteszt arm64-en és x86_64-en",
      "in.github": "Forráskód a GitHubon",

      "inst.kicker": "Telepítés", "inst.title": "Töltsd le, vagy fordítsd négy paranccsal.",
      "inst.dl.title": "Prism 1.4.1 macOS-re",
      "inst.dl.body": "Univerzális app Apple Siliconra és Intelre, macOS 15 vagy újabb. Ad-hoc aláírt: ha a Gatekeeper kérdez, jobb klikk az appra a Finderben, majd Megnyitás.",
      "inst.dl.button": "Letöltés a GitHub Releases oldalról",
      "inst.dl.note": "Az archívum a Prism.app-ot és Apple Siliconon a beépített macmont tartalmazza, így a hőmérsékletek, SMC-sínek, órajelek, aktivitás és blokkonkénti energia alapból működnek.",
      "inst.src.title": "Fordítás forrásból", "inst.copy": "Másolás", "inst.copied": "Másolva",
      "inst.src.note": "Xcode Command Line Tools és Blood 0.0.25 toolchain kell hozzá. A szkript a ~/.blood alatt keresi, vagy elfogadja a BLOOD=/path/to/blood értéket. Lefuttat 38 tesztet, lefordítja mindkét szeletet, és helyi használatra arm64-only példányt telepít.",
      "inst.req1": "macOS 15 vagy újabb", "inst.req2": "Univerzális: arm64 + x86_64",
      "inst.req3": "macmon beépítve — órajelek/aktivitás/blokk-energia alapból", "inst.req4": "Forrásból: Xcode Command Line Tools",

      "ft.tagline": "Nyugodt műszerfal a macOS menüsávjában.", "ft.license": "MIT licenc",
      "ft.disclaimer": "Független projekt. A klasszikus macOS-rendszerfigyelők sűrűsége ihlette; nem áll kapcsolatban a Bjangóval, és nem is támogatja azt. Az Instrument Sans és a JetBrains Mono az SIL Open Font License alatt használt betűtípusok."
    }
  };

  const PANELS = ["overview", "dashboard", "cpu", "memory", "disk", "network", "gpu", "battery", "sensors", "power", "weather", "clock", "rules"];
  const MOCK_MODES = [
    { modules: [
      { label: "CPU", value: "11%", spark: "cpu" },
      { label: "MEM", value: "27%", spark: "mem" }
    ] },
    { modules: [
      { label: "CPU", value: "11%", spark: "cpu" }
    ] },
    { modules: [
      { label: "MEM", value: "27%", spark: "mem" }
    ] },
    { modules: [
      { label: "CPU", value: "11%", spark: "cpu" },
      { label: "MEM", value: "27%", spark: "mem" },
      { label: "NET", stack: ["↓ 27 KB/s", "↑ 30 KB/s"] }
    ] }
  ];
  const SPARKS = {
    cpu: [0.22, 0.38, 0.3, 0.55, 0.44, 0.32, 0.66, 0.5, 0.42, 0.58],
    mem: [0.64, 0.67, 0.65, 0.68, 0.7, 0.68, 0.71, 0.69, 0.67, 0.7]
  };

  const reduceMotion = window.matchMedia("(prefers-reduced-motion: reduce)");
  const $ = (sel, root) => (root || document).querySelector(sel);
  const $$ = (sel, root) => Array.from((root || document).querySelectorAll(sel));

  let lang = "en";
  let currentPanel = "overview";
  const state = { mode: 0, copyTimer: 0, copied: false };

  /* Gallery */
  const galleryImage = $("#galleryImage");
  const galleryCaption = $("#galleryCaption");
  const panelTabs = $$(".panel-tab");

  function captionFor(id) {
    return (I18N[lang] && I18N[lang]["cap." + id]) || "";
  }

  function paintGalleryMeta() {
    if (galleryCaption) {
      galleryCaption.textContent = captionFor(currentPanel);
      galleryCaption.setAttribute("data-i18n", "cap." + currentPanel);
    }
    if (galleryImage) galleryImage.alt = captionFor(currentPanel);
  }

  function selectPanel(id, animate) {
    if (!PANELS.includes(id)) return;
    const changed = id !== currentPanel;
    currentPanel = id;
    panelTabs.forEach((tab) => {
      const active = tab.getAttribute("data-panel") === id;
      tab.classList.toggle("is-active", active);
      tab.setAttribute("aria-selected", active ? "true" : "false");
      tab.tabIndex = active ? 0 : -1;
    });
    paintGalleryMeta();
    if (!changed || !galleryImage) return;
    const src = "screenshots-hi/" + id + "-dark.png";
    if (reduceMotion.matches || animate === false) {
      galleryImage.src = src;
      return;
    }
    galleryImage.classList.add("is-swapping");
    window.setTimeout(() => {
      galleryImage.src = src;
      const done = () => galleryImage.classList.remove("is-swapping");
      if (galleryImage.decode) galleryImage.decode().then(done, done);
      else window.setTimeout(done, 60);
    }, 150);
  }

  panelTabs.forEach((tab) => {
    tab.addEventListener("click", () => selectPanel(tab.getAttribute("data-panel")));
    tab.addEventListener("keydown", (event) => {
      const idx = panelTabs.indexOf(tab);
      let next = -1;
      if (event.key === "ArrowRight" || event.key === "ArrowDown") next = (idx + 1) % panelTabs.length;
      else if (event.key === "ArrowLeft" || event.key === "ArrowUp") next = (idx - 1 + panelTabs.length) % panelTabs.length;
      else if (event.key === "Home") next = 0;
      else if (event.key === "End") next = panelTabs.length - 1;
      if (next >= 0) {
        event.preventDefault();
        panelTabs[next].focus();
        selectPanel(panelTabs[next].getAttribute("data-panel"));
      }
    });
  });

  function preloadPanels() {
    PANELS.forEach((id) => {
      if (id === currentPanel) return;
      const img = new Image();
      img.src = "screenshots-hi/" + id + "-dark.png";
    });
  }

  /* Menu bar mock */
  const mockCapsule = $("#mockCapsule");
  const mockBar = $(".menubar-mock");
  const modeButtons = $$(".mode-btn[data-mode]");
  const themeButtons = $$(".mode-btn[data-theme]");

  function buildSpark(kind) {
    const vals = SPARKS[kind] || SPARKS.cpu;
    const spark = document.createElement("span");
    spark.className = "mock-spark";
    vals.forEach((v) => {
      const bar = document.createElement("i");
      bar.style.setProperty("--v", String(v));
      spark.appendChild(bar);
    });
    return spark;
  }

  function buildModule(mod) {
    const item = document.createElement("span");
    item.className = "mock-module";
    if (mod.spark) item.appendChild(buildSpark(mod.spark));
    const label = document.createElement("span");
    label.className = "mock-label";
    label.textContent = mod.label;
    item.appendChild(label);
    if (mod.stack) {
      const stack = document.createElement("span");
      stack.className = "mock-stack";
      mod.stack.forEach((line) => {
        const row = document.createElement("span");
        row.textContent = line;
        stack.appendChild(row);
      });
      item.appendChild(stack);
    } else {
      const value = document.createElement("span");
      value.className = "mock-value";
      value.textContent = mod.value;
      item.appendChild(value);
    }
    return item;
  }

  function setMode(mode, animate = true) {
    const m = MOCK_MODES[mode];
    if (!m || !mockCapsule) return;
    state.mode = mode;
    modeButtons.forEach((btn) => {
      const active = Number(btn.getAttribute("data-mode")) === mode;
      btn.classList.toggle("is-active", active);
      btn.setAttribute("aria-pressed", active ? "true" : "false");
    });
    const swap = () => {
      mockCapsule.replaceChildren(...m.modules.map(buildModule));
      mockCapsule.classList.remove("is-swapping");
    };
    if (!animate || reduceMotion.matches) { swap(); return; }
    mockCapsule.classList.add("is-swapping");
    window.setTimeout(swap, 130);
  }

  modeButtons.forEach((btn) => btn.addEventListener("click", () => setMode(Number(btn.getAttribute("data-mode")))));

  themeButtons.forEach((btn) => {
    btn.addEventListener("click", () => {
      const theme = btn.getAttribute("data-theme");
      if (!mockBar || !theme) return;
      mockBar.setAttribute("data-theme", theme);
      themeButtons.forEach((other) => {
        const active = other === btn;
        other.classList.toggle("is-active", active);
        other.setAttribute("aria-pressed", active ? "true" : "false");
      });
    });
  });

  /* Performance bars reveal */
  function setupPerf() {
    const panel = $(".perf-readout");
    if (!panel) return;
    if (reduceMotion.matches || !("IntersectionObserver" in window)) {
      panel.classList.add("is-visible");
      return;
    }
    const io = new IntersectionObserver((entries) => {
      entries.forEach((entry) => {
        if (entry.isIntersecting) {
          panel.classList.add("is-visible");
          io.disconnect();
        }
      });
    }, { threshold: 0.35 });
    io.observe(panel);
  }

  /* Copy button */
  const copyBtn = $("#copyBtn");
  const copyStatus = $("#copyStatus");

  function resetCopyLabel() {
    if (!copyBtn) return;
    copyBtn.classList.remove("is-copied");
    copyBtn.textContent = I18N[lang]["inst.copy"];
    state.copied = false;
  }

  function legacyCopy(text) {
    const ta = document.createElement("textarea");
    ta.value = text;
    ta.setAttribute("readonly", "");
    ta.style.position = "fixed";
    ta.style.opacity = "0";
    document.body.appendChild(ta);
    ta.select();
    let ok = false;
    try { ok = document.execCommand("copy"); } catch (e) { ok = false; }
    ta.remove();
    return ok;
  }

  function markCopied(ok) {
    if (!copyBtn) return;
    state.copied = ok;
    copyBtn.classList.add("is-copied");
    copyBtn.textContent = I18N[lang][ok ? "inst.copied" : "inst.copy"];
    if (copyStatus) copyStatus.textContent = ok ? I18N[lang]["inst.copied"] : "";
    window.clearTimeout(state.copyTimer);
    state.copyTimer = window.setTimeout(() => { state.copied = false; resetCopyLabel(); }, 1800);
  }

  if (copyBtn) {
    copyBtn.addEventListener("click", () => {
      const target = $("#" + copyBtn.getAttribute("data-copy-target"));
      if (!target) return;
      const text = target.textContent || "";
      const finish = (ok) => { if (ok) markCopied(true); };
      if (navigator.clipboard && navigator.clipboard.writeText) {
        navigator.clipboard.writeText(text).then(() => finish(true), () => finish(legacyCopy(text)));
      } else {
        finish(legacyCopy(text));
      }
    });
  }

  /* Language: English only */
  function applyLang() {
    lang = "en";
    document.documentElement.lang = "en";
    const dict = I18N[lang];
    $$("[data-i18n]").forEach((el) => {
      const key = el.getAttribute("data-i18n");
      if (dict[key] != null) el.textContent = dict[key];
    });
    $$("[data-i18n-aria]").forEach((el) => {
      const key = el.getAttribute("data-i18n-aria");
      if (dict[key] != null) el.setAttribute("aria-label", dict[key]);
    });
    $$("[data-i18n-alt]").forEach((el) => {
      const key = el.getAttribute("data-i18n-alt");
      if (dict[key] != null) el.setAttribute("alt", dict[key]);
    });
    paintGalleryMeta();
    if (copyBtn && !state.copied) copyBtn.textContent = dict["inst.copy"];
  }

  /* Changelog scroll fade */
  const changelogBox = document.querySelector(".changelog-box");
  const changelogViewport = document.querySelector(".changelog-viewport");
  if (changelogBox && changelogViewport) {
    const syncChangelogFade = () => {
      const max = changelogBox.scrollHeight - changelogBox.clientHeight;
      changelogViewport.classList.toggle("at-top", changelogBox.scrollTop <= 2);
      changelogViewport.classList.toggle("at-bottom", changelogBox.scrollTop >= max - 2);
    };
    changelogBox.addEventListener("scroll", syncChangelogFade, { passive: true });
    window.addEventListener("resize", syncChangelogFade, { passive: true });
    syncChangelogFade();
  }

  /* Init */
  applyLang();
  selectPanel("overview", false);
  panelTabs.forEach((tab) => { tab.tabIndex = tab.classList.contains("is-active") ? 0 : -1; });
  setMode(0, false);
  setupPerf();
  window.setTimeout(preloadPanels, 300);
})();
