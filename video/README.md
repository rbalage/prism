# Prism — product filmek

> Ez a fájl a **60 másodperces, Prism 1.7.4-es film** dokumentációjával kezdődik; a korábbi
> 30 másodperces (1.0-s) spot leírása alább, a *30 másodperces spot* szakaszban maradt meg.

## Prism 1.7.4 — 60 másodperces product film (2026-12-31)

A **Prism 1.7.4** (natív Liquid Glass macOS menüsávos rendszerfigyelő, `github.com/rbalage/prism`)
60,0 mp-es marketing filmje, Bloodshotban, Blood nyelven. **Két vágás készült ugyanabból a
forrásból**, azonos idővonalon és zenével:

| Vágás | Mi ez | Fájlok |
|---|---|---|
| **Hybrid (fő film)** | a **valódi 1.7.4-es felületek** (a 32 friss 1.7.4-es hi-res screenshotból a 16 használt) + élő vektoros animációk (menüsáv, kapszula, témák, hover card, ventilátor, riasztás, grafikonok) | `prism-showcase-60s-1080p60.mp4`, `prism-showcase-60s-720p.mp4`, `poster.jpg`, `contact-sheet.png` |
| **100% vektoros vágás** | **minden felület vektorban újrarajzolva** (13 tabos panel, detail/minimal Overview, csoportosított Sensors, Battery report, Power + UPS, Disk + NVMe, Network, Rules, hover card, vektoros app ikon), csak a betűk, SF Symbolok és a kártyák élnek | `prism-showcase-60s-vector-1080p60.mp4`, `prism-showcase-60s-vector-720p.mp4`, `poster-vector.jpg`, `contact-sheet-vector.png` |

- **60,0 mp**, 1920×1080 @ 60 fps, H.264 High + AAC 48 kHz stereo, **120 BPM, 30 ütem** (minden
  vágás ütemhatáron). Render: ~15–16 mp vágásonként (`--no-verify --shutter-samples 1`, ~230 fps).
- **Zene:** új Gemini szám, **`Glass_and_Gravity.mp3`** (85,76 mp, 120,0 BPM) ütemre vágott
  60,0 mp-es editje + finom SFX réteg (`audio/build_music_60.py` → `audio/prism-showcase-60s-score.wav`,
  **−14,0 LUFS, −1,8 dBTP**, `bloodshot qa --audio`: **PASS**, 0 kattintás). A film hangja a
  renderelt MP4-ben: −14,0 LUFS, −1,6 dBTP.
- **Vizuális nyelv:** a live product site (`rbalage.github.io/prism/`) és a features oldal
  tokenjei — `Instrument Sans` + `JetBrains Mono`, papír `#f3f6f3`, tinta `#0b1b20`, éjszakai
  üveg `#071216/#0b1c22`, menta `#5fe3bd`, feature-színek és a 6 lépcsős **prism spectrum**
  szalag; „LIVE · 13 PANELS”, `01 — OVERVIEW` monó eyebrow-k, „NEW IN 1.x” tagek.
- **A film üzenetei:** „See every side of your Mac.” · 13 panels · 60-sample history · 8 capsule
  modules · 4 themes · detailed/minimal · grouped sensors + fans · battery report · native power,
  **0 helper process** · minden volumen + NVMe health · minden interfész · 5 rule + per-rule
  toggle · 13 panel fal · Liquid Glass / Native AppKit, universal arm64 + x86_64, macOS 15+ ·
  **Written in Blood**: 1,44% idle CPU, 7,8 wakeups/s, ~55 MB footprint, 52 Blood teszt +
  41 native self-check × 2 slice · **Free, open source and local-first.**
- **Nincs benne** „iStat”, sem „English & Magyar” jelölés (a felhasználó kérésére kivéve), sem
  Bloodshot-meta szöveg. A 1.7.4-es számok a CHANGELOG / README / product site számaival egyeznek (a benchmark 1.7.1-es mérés: 1,44% / 7,8 / ~55 MB, 1.7.2–1.7.4 óta változatlan).
- **„Since 1.0” ív:** a 10–14 mp-es release-sín a 1.0 → 1.7.4 újdonságait sorolja fel
  (1.1 kapszula/hover card/updates · 1.2 témák · 1.3 hőmérséklet-lista + fan kártyák · 1.4
  összes volumen · 1.5 csoportosított érzékelők, akkureport, UPS, interfészek · 1.6 NVMe health,
  alacsonyabb idle · 1.7 natív, in-process tápellátás · 1.7.4 1,44% idle, 7,8 wakeups/s, 52 + 41 teszt; 1.7.2–1.7.4: fan slider, 1 Hz temps, energy mode, PWR total), a
  jelenetek „NEW IN 1.x” tagjei jelzik, melyik verzióban érkezett a funkció.

### Fájlok (60 mp-es film)

| Fájl | Mi az |
|---|---|
| `prism-showcase-60s-1080p60.mp4` | **hybrid master** (1920×1080, 60 fps, H.264, AAC, 60,0 s, 54,6 MB) |
| `prism-showcase-60s-720p.mp4` | hybrid, 1280×720 (6,8 MB) |
| `prism-showcase-60s-vector-1080p60.mp4` | **100% vektoros master** (1920×1080, 60 fps, 49,7 MB) |
| `prism-showcase-60s-vector-720p.mp4` | vektoros, 1280×720 (6,2 MB) |
| `poster.jpg` / `poster-vector.jpg` | 1920×1080 plakátok (a finálé lockup, 58,0 s) |
| `contact-sheet.png` / `contact-sheet-vector.png` | 26 kockás ellenőrző lapok a kódolt MP4-kből |
| `prism-showcase-60s.blood` / `prism-showcase-60s-vector.blood` | a két film forrása (a vector fájl a hybrid forrásból `VECTOR_VERSION=true`-val generált másolat) |
| `audio/build_music_60.py` | a 60,0 mp-es zenei edit + SFX + master script (stdlib Python) |
| `audio/Glass_and_Gravity.mp3` / `.wav` | az új Gemini szám (eredeti MP3 + 48 kHz stereo WAV dekód) |
| `audio/prism-showcase-60s-score.wav` | a 60,0 mp-es zene + SFX (48 kHz stereo, −14,0 LUFS, −1,8 dBTP) |
| `GEMINI_MUSIC_PROMPT_60.md` / `_EN.txt` | a beérkezett szám szerkezete, a 60 mp-es vágástérkép, SFX-ek és a *következő* generálás promptja |
| `QA-60s.md` | render / lint / audio QA bizonyítékok, ffprobe, sha256 |
| `prism-demo-1.7.4.gif` / `.mp4` / `-poster.jpg` / `prism-demo.tape` | frissített 29 mp-es terminálfelvétel (`shot`, 1500×840): 1.7.4 build (`build.sh --install`), 52 Blood teszt, 41 native self-check, 26 renderelt screenshot, `open` — a product page „Terminal” szekciójában (`docs/assets/prism-demo-1.7.4.*`) |

A film forrása a Bloodshot checkoutban:

```
~/CODE/BLOODSHOT/src/examples/flagship/prism_showcase_60.blood          # hybrid
~/CODE/BLOODSHOT/src/examples/flagship/prism_showcase_60_vector.blood   # 100% vektoros
~/CODE/BLOODSHOT/assets/prism-film/                                     # 1.7.4 screenshotok + ikon
~/CODE/BLOODSHOT/assets/fonts/prism-film/                               # Instrument Sans + JetBrains Mono (OFL)
```

```sh
cd ~/CODE/BLOODSHOT
./scripts/bloodshot build prism_showcase_60
./scripts/bloodshot build prism_showcase_60_vector
./target/prism_showcase_60        --render target/prism_60_hybrid.mp4 --no-verify --shutter-samples 1
./target/prism_showcase_60_vector --render target/prism_60_vector.mp4 --no-verify --shutter-samples 1
```

A vektoros vágás a hybrid forrásból készül: `namespace` + `VECTOR_VERSION = true` + cím/kép
cserével (lásd `prism-showcase-60s-vector.blood`). A `VECTOR_VERSION` ágak a 2. fejezet minden
paneljét vektorban rajzolják (`v_overview_detail`, `v_overview_minimal`, `v_sensors_groups`,
`v_fan_card`, `v_battery_report`, `v_power_page`, `v_disk_page`, `v_network_page`, `v_rules_page`,
`v_hovercard`), a hybrid vágás ugyanezeken a helyeken a valódi 1.7.4 screenshotokat használja.

### Jelenetsor (30 ütem × 2,0 mp)

| Idő | Ütem | Jelenet | Mit mutat |
|---|---|---|---|
| 0–2 | 1 | **See every side of your Mac.** | ikon, verzió-pirula `v1.7.4 · Native power · 1.44% idle CPU`, spectrum vonal, FREE · LIQUID GLASS · WRITTEN IN BLOOD |
| 2–6 | 2–3 | **01 — OVERVIEW** | „Every side, at a glance.” + a valódi (hybrid) / vektoros (vector) 1.7.4 Overview panel, LIVE · 13 PANELS, 60-SAMPLE HISTORY, 8 CAPSULE MODULES, LIQUID GLASS calloutok, 13 panel neve |
| 6–10 | 4–5 | **One capsule. Every vital.** (NEW IN 1.1) | 8 modul bekapcsol a menüsávban (CPU/MEM/DISK/NET/TEMP/GPU/BATT/PWR, sparkline-ok), hover → élő hover statistics card (valódi / vektoros), 8 modul-chip, 4 check, `150 ms · Liquid Glass` pirula |
| 10–14 | 6–7 | **What's new since 1.0.** | 8 verzió-csomópontos release-sín (v1.1 → v1.7.4) rövid leírásokkal, alatta „Also new” sor (fan slider, 1 Hz temps, energy mode, PWR total, weather location, show/hide pages, updates & changelog, rule toggles) |
| 14–18 | 8–9 | **Four themes.** (NEW IN 1.2) | menüsáv Glass → OLED → Graphite → Bare váltással (1 mp-enként), 4 téma-kártya aktív kiemeléssel, kapszula-élő példa |
| 18–22 | 10–11 | **Two detail levels. One window.** (NEW IN 1.1 · 1.5) | Detailed (valódi / vektoros 400×756) ↔ Minimal (400×600) crossfade, `180 ms settle`, show/hide any page, GitHub update window + changelog |
| 22–26 | 12–13 | **Every sensor, sorted.** (NEW IN 1.3 · 1.5) | csoportosított, kinyitható érzékelőlista (CPU 16 avg 40°, Graphics 34°, Storage 2 avg 26°, Samsung Portable SSD T5 26°, Airflow 29°) + élő ventilátor-kártya (a valódi 1.7.4-es képen fan slider is van) Auto → Balanced → Max → Quiet → Auto, `Fan control is ready` |
| 26–30 | 14–15 | **Battery report. Native power.** (NEW IN 1.5 · 1.7) | Battery report ablak (64% / 94% / 150 cycle / 12,5 V / +45,3 W) + Power oldal (4,1 W chip, CPU/GPU/ANE/System/RAM, P/E/GPU clock, Energy mode: Automatic, UPS 235 V) + `0 helper processes` |
| 30–34 | 16–17 | **Every volume. Every interface.** (NEW IN 1.4 · 1.5 · 1.6) | Disk (volumes, NVMe HEALTH 100% life left · 10,7 TB written) + Network (rates, interfaces: Ethernet, Wi-Fi, Tailscale VPN) döntött panelek |
| 34–38 | 18–19 | **Rules that think ahead.** (NEW IN 1.1) | Rules panel 5 szabállyal és egyenkénti checkboxszal (Temperature Off), CPU 11% → 94% riasztás, natív macOS értesítés |
| 38–42 | 20–21 | **Every part of your Mac, covered.** | hybrid: 5 nagy valódi panel legyezős galériája (Overview, CPU, Sensors, Battery report, Power) feliratokkal; vector: 13 színes SF Symbol csempe (7+6) |
| 42–46 | 22–23 | **Liquid Glass. Native AppKit.** | éjszakai üveg jelenet: sima (bandamentes) teal→indigo fénytér + letisztult, lit-rimű frosted glass kártya, vektoros Prism ikonnal (Prism 1.7.4, „Real refraction, specular rim and depth — not a flat blur.”, NSGlassEffectView chip), 4 check (universal, macOS 15+, 13 panels · 4 themes, Blood 0.0.25) |
| 46–50 | 24–25 | **Written in Blood.** (NEW IN 1.6 → 1.7.4) | benchmark oszlopok 1.5.0 ~3,3% → 1.6.0 2,49% → 1.7.0 1,48% → 1.7.1 1,44%; 1,44% · 7,8 · ~55 MB · 0; −42% CPU / −66% wakeups; 52 Blood tests, 41 native self-checks, No Electron/WebView |
| 50–54 | 26–27 | **Free. Open source. Local-first.** | óriás „Free.”, site closing szövegek, NO ACCOUNT · NO TELEMETRY · NO SUBSCRIPTION · NO UPSELL, chipek: MIT license · 1.9 MB download · v1.7.4 · No account needed |
| 54–60 | 28–30 | **Finale lockup** | ikon + Prism + „See every side of your Mac.” + verzió/kompatibilitás pirula, `rbalage.github.io/prism · github.com/rbalage/prism`, „13 panels · 1.44% idle CPU · Liquid Glass · Written in Blood”, `Created by Balázs Rosta · @rbalazs_` |

### Bloodshot tanulságok (60 mp-es film)

- **Két kapacitás-korlát** okozott gondot, mindkettőt a lint/`--stills` jelezte: `STAGE_MAX_UNDER = 96`
  (a `paper_bg` / `night_bg` ezért 6 alapsáv + 2×44 mosás = 94 under-quad), és a **128 szövegrun**
  keret (`runs: Vec::with_capacity(128)`): a túllépés `heap_budget_exceeded` trap. Ezért a film
  minden szövege **egy-runos, untracked** (a custom fontok szélességét a `aw()` táblázat számolja
  a TTF-ek `hmtx`-éből, pontosan), a vektoros panelek pedig SF helyett Instrument Sans/JetBrains
  Mono arcot használnak (`pface()`), így a jobbra/ középre igazítás és a pirula-szélességek pontosak.
- **Szín-kezelés**: `draw_panel_spec` áttetsző fehér rétegei lineáris térben keverednek, ezért a
  vektoros panelek sötét kártyái fix sRGB színek (`rgb(33,33,36)`, keret `rgb(46,46,49)`) a
  `white(0.058)` helyett; így a vektoros panelek a valódi 1.7.4 screenshotok sötétjéhez illenek.
- **Kép-slotok**: 1–47 SF Symbolok (13 inaktív + 13 aktív tab ikon, pause/refresh/gear/alert/check/
  fan/weather/spark/wifi/battery/checkmark/chevron/arrow), 60–75 a 16 használt 1.7.4 screenshot.
- `--no-verify --shutter-samples 1`: 2D render ~117–133 fps; a `--lint` a stilizált UI miatt sok
  kontraszt/clip findingot ad, de a `dropped = 0`, `gpu_cap = 0`, `overflow = 0` mindkét vágáson.

---


Az `istat` projekt (**Prism**, natív Liquid Glass macOS menüsávos rendszerfigyelő) reklámfilmje,
a **Bloodshot** filmstúdióval Blood nyelven megírva. Apple „MacBook Neo” stílusú, világos hátterű
spot: fehér „papír” kártyák nagy fekete tipográfiával és egy-egy színes kulcsszóval, köztük a
sötét Prism panel világos stúdióban — **100% 2D vektor + tipográfia + SF Symbols** (a 3D renderelt
shotok a végső vágásból kikerültek).

- **30,0 mp**, 1920×1080 @ 60 fps, 120 BPM (15 ütem), H.264 + AAC 48 kHz stereo
- **Zene:** a Gemini `Morning_Aperture.mp3` (76,7 mp, 120,0 BPM) ütemre vágott 30,0 mp-es editje
  + finom SFX réteg (lásd `audio/build_music.py`)
- **Nem szerepel benne „iStat”** — csak **Prism**; kiemelt üzenet: **ingyenes**, és **Blood** miatt
  rendkívül **hatékony** (1,28% CPU zárt panel / 1,72% nyitva / 74,2 MB RSS)

## A 30 másodperces spot (Prism 1.0 — archív) — fájlok

| Fájl | Mi az |
|---|---|
| `prism-showcase-1080p60.mp4` | master render (1920×1080, 60 fps, H.264, AAC, 30,0 s) |
| `prism-showcase-720p.mp4` | könnyű, megosztható változat (1280×720) |
| `poster.jpg` | 1920×1080-es plakát (a finálé lockup) |
| `contact-sheet.png` | 27 képkockás ellenőrző lap a kódolt filmből |
| `prism-showcase-score.wav` | a 30,0 mp-es zenei edit + SFX (48 kHz stereo 16-bit, −14,0 LUFS, −2,6 dBTP) |
| `prism-demo.gif` / `prism-demo.mp4` / `prism-demo.tape` | 26 mp-es terminálfelvétel (`shot`-tal): `build.sh --install`, 33 teszt, 19 self-check, 24 renderelt screenshot, `open` — a product page „Terminal” szekciójában is ez van beágyazva (`docs/assets/prism-demo.*`) |
| `GEMINI_MUSIC_PROMPT.md` / `.txt` | a Gemini zenei prompt (magyarázattal / nyers szöveg) |
| `audio/build_music.py` | a vágás + SFX + master script (stdlib Python) |
| `audio/Morning_Aperture.wav` | a Gemini zenéje dekódolva (48 kHz stereo) |

A film forrása a Bloodshot checkoutban:

```
~/CODE/BLOODSHOT/src/examples/flagship/prism_showcase.blood
```

```sh
cd ~/CODE/BLOODSHOT
./scripts/bloodshot build prism_showcase
./target/prism_showcase --render target/prism_showcase_master.mp4 --no-verify --shutter-samples 1
# csak egy részlet, pl. az ikonkártya:
./target/prism_showcase --render target/covered.mp4 --from 20s --to 22s --no-verify --no-audio
```

## Jelenetek (15 ütem × 2,0 mp)

| Idő | Típus | Jelenet | Mit mutat |
|---|---|---|---|
| 0,0–2,0 | fehér kártya | **Hello, Prism.** | app ikon, „Hello, **Prism.**” (zöld), „System monitoring, refined.”, színkép-vonal, FREE · LIQUID GLASS · WRITTEN IN BLOOD |
| 2,0–4,0 | light stage | **Áttekintés** | a sötét panel üveges fényben, 2×3 csempe egymás után (2,25 / 2,5 / … / 3,5 mp), ringek, számlálók, sparkline-ok; 4 fehér callout-pirula |
| 4,0–6,0 | fehér kártya | **Every metric. One glance.** | „One glance.” kék, 6 színes pont |
| 6,0–7,0 | light stage | **CPU oldal** | ring 11%, load average, 60 másodperces hisztogram, per-core bars, top processzek |
| 7,0–8,0 | light stage | **Memória oldal** | memória + swap ringek (MEMORY / SWAP feliratok a ringen belül), breakdown sáv, előzmény, top processzek |
| 8,0–10,0 | fehér kártya | **Twelve pages deep.** | „Twelve” lila, „EVERY PAGE, ONE PANEL”, 11 oldal neve, 12 színes pont (2,0 mp) |
| 10,0–12,0 | light stage | **Időjárás + Óra kollázs** | két enyhén döntött panel (Weather Budapest / Clock + világórák + naptár), 2,0 mp |
| 12,0–14,0 | light stage | **Cool under pressure.** | Érzékelők oldal: Auto → Balanced → Max → Quiet → Auto kattintások 0,5 mp-enként, valódi RPM fel/lefutás |
| 14,0–16,0 | light stage | **Rules that think ahead.** | Szabályok oldal: CPU 11% → 94% riasztás 14,5-nél, narancs kiemelés, ALERT, natív macOS értesítés csúszik be jobbról |
| 16,0–18,0 | fehér kártya | **Liquid Glass.** | „Liquid” kék, NSGlassEffectView (macOS 26+), „Real refraction, specular rim and depth — not a flat blur.”, 3 chip |
| 18,0–20,0 | fehér kártya | **Written in Blood.** | „Blood.” pink; 3 nagy színes pirula: **1,28%** CPU zárt panel, **1,72%** CPU nyitva, **74,2 MB** RSS; „No Electron · No WebView · No helper daemons · 33 tests passing” |
| 20,0–22,0 | fehér kártya | **Every part of your Mac, covered.** | 11 színes, app-ikon stílusú csempe (CPU, Memory, Disk, Network, GPU, Battery, Sensors, Power, Weather, Clock, Rules) |
| 22,0–24,0 | light stage | **Pick a page. Any page.** | triptichon: CPU, Érzékelők (Max, 3538 RPM) és Szabályok (94% riasztás) panel egyszerre, enyhén döntve |
| 24,0–26,0 | fehér kártya | **Free.** | óriás „Free.” zöld ponttal, „Every feature. Every page. No subscription. No upsell. No catch.” + 4 chip |
| 26,0–28,0 | light stage | **Montázs** | 4 gyors kép (0,5 mp): Overview → CPU → Érzékelők Max-on → Időjárás+Óra, váltakozó pasztell háttérrel |
| 28,0–30,0 | fehér kártya | **Finálé lockup** | Prism ikon, „Prism” szómark, „System monitoring, refined.”, színkép-vonal, FREE · LIQUID GLASS · WRITTEN IN BLOOD, „macOS 15+ · Universal arm64 + x86_64 · English / Magyar” pirula |

## Terminálfelvétel (`shot`)

A `prism-demo.tape` a BloodBank `package/shot-terminal-recorder` csomagjával (VHS-port Bloodban,
https://github.com/evalexpr/bloodshot) készült. Fordítás: `brew install pango libssh ffmpeg`, majd
`blood toolchain install 0.0.19` + `blood pkg fetch` + `blood build bloodshot.main -o shot` a
`~/CODE/SHOT-TERMINAL-RECORDER` klónban. A tape a `~/prism` symlinken keresztül dolgozik
(`ln -sfn ~/CODE/istat ~/prism`), így a kimenetben márkázott `~/prism/...` útvonalak látszanak:

```sh
cd ~/CODE/SHOT-TERMINAL-RECORDER
./shot ~/CODE/istat/video/prism-demo.tape                 # -> video/prism-demo.gif
./shot ~/CODE/istat/video/prism-demo.tape -o ~/CODE/istat/video/prism-demo.mp4
```

A felvétel a valódi gépen készült (Mac Studio, M4 Max): `ls`, `./scripts/build.sh --install`
(Blood check, 33 teszt, univerzális build, telepítés), `PRISM_SELFTEST=1 … | tail -3`
(`SELFTEST RESULT pass=19 fail=0`), `PRISM_RENDER_DIR=/tmp/prism-render PRISM_RENDER_DELAY=1.5 …`
majd `ls /tmp/prism-render | wc -l` → 24 és a 24 PNG listája, végül `open ~/Applications/Prism.app`.
A product page `#demo` szekciója `<video>`-ként játssza le (mp4, autoplay/loop/muted, GIF fallback).

## Zene: a beérkezett szám ütemre vágása

A `Morning_Aperture.mp3` 76,7 mp, **120,0 BPM**, a downbeat-rács 0,075 mp eltolással (2,000 mp-es
ütemek). A `audio/build_music.py` ezt használja ki:

```
0,0– 8,0 mp  <-  0,075– 8,075   intró: 2,0-nál csúcsosodó swell, 4–6 halk lélegzet, 6–8 build
8,0–16,0 mp  <- 42,075–50,075   teljes, fényes groove (D1)
16,0–24,0 mp <- 56,075–64,075   teljes groove (D2, a Liquid Glass / Blood / ikonok / triptichon alatt)
24,0–30,0 mp <- 68,075–74,075   2 ütem felfutás (Free.) + természetes outro-lecsengés 30,0-ig
```

Minden vágás ütemhatáron van, 3 ms-os élekkel; a script ezután teszi rá a filmhez időzített SFX-et
(üveges ping 0,10-nél; panel-pop 2,0-nál + 6 csempetikk 2,25–3,5; kártya-pop 4,0-nál; oldaltikkek
6,0/7,0-nél; üvegharang 8,0-nál; kollázs-tikkek 10,0-nál; ventilátor-kattintások 12,25–13,75;
suhanás; két hangból álló értesítő chime 14,5-nél; harang 16,0-nál; 3 „pop” a statisztika-pirulákra
18,12–18,28; felfelé futó szikra-sor az ikonokra 20,14-től; triptichon-popok 22,0–22,14;
„Free” arpeggio 24,12; montázs-tikkek 26,5/27,0/27,5; záró ping 28,0-nál), majd −3,0 dB gain +
lágy limiter. Eredmény: **30,000 mp, −14,0 LUFS, −2,6 dBTP, 0 kattintás**.

## Bloodshot tippek, amiket ez a film használ (best practice)

**Világos „papír” stage (2D)**
- **A `Stage.under(...)` quadok minden felület alá kerülnek**, míg a `fill_quad_gradient` háromszögek
  a quadok **fölé** — ezért a papír alap és a pasztell szélek keskeny `QUAD_RECT` sávokból állnak
  (36 sáv oldalanként, 8-bit lépésenként ~1 szint, gyakorlatilag sima). A fehér kártyákon a szöveg
  fekete SF (`ui.FACE_BOLD`), egy kulcsszó színes (zöld/kék/lila/pink/narancs/cián).
- **A sötét Prism panel a világos stúdión:** `draw_panel_spec` (0,985 alpha) + `Stage.surface(...,
  Surface.glass(26*s).lifted(1).rimmed(1))` adja a Liquid Glass peremet; alá két réteg puha
  `pcard` árnyék. A panelek és oldalak (Overview, CPU, Memory, Sensors, Rules, Weather, Clock)
  vektorban újraépítve, a valódi app színeivel (CPU zöld, Memória kék, Lemez lila, GPU pink, Power
  narancs, Hőmérséklet piros) és SF Symbol ikonjaival (`ImageSpec.sf_symbol` → `Stage.image`).
- **Pattogó belépők:** `LayerTransform { anchor_x, anchor_y, sx, sy, ty, opacity }` + `ease_out_back`
  rugó; a panelek, kártyák és ikoncsempék külön layerben (a 11 csempés kártyánál 11 layer).
- **Két fontos engine-csapda, amit a film kikerül:**
  1. `STAGE_MAX_GLIDES = 96` — a `txt_t`/`type_line` minden betűje külön „glide” run; egyszerre
     legfeljebb ~90 betű lehet betűközzel (tracked) rajzolva, különben `heap_budget_exceeded` trap.
     Ezért csak a kickerek, címek és pár kiemelt sor tracked; a kis címkék sima `txt`-ek.
  2. **Tracked szöveg után tett base-pass `Stage.image` ikonok eltűnnek** (pl. a panel tab-bar
     ikonjai, ha a felső captioned `ctr2`-vel rajzoljuk előbb). Megoldás: a tracked captioned a
     panelek **után** rajzoljuk (a `scene_sensors_shot` / `scene_rules_shot` / `scene_triptych`
     így tesz), vagy a képet layerbe tesszük.
- **Tri/quad büdzsé:** csúcs 616 tri / 277 quad / 2 shader rect, `dropped: 0`, szóütközés 0.

**Renderelés**
- `--shutter-samples 1`: a 2D frame-ek egyetlen tap-pel renderelnek; a teljes 30 mp-es film
  **~4,7 mp alatt** renderel (~380 fps), natív AVFoundation H.264 + AAC kimenettel (nincs ffmpeg).
  A `ShutterMode.Auto` 3–16 tapet próbál (3,4× lassabb).
- `--no-verify`: a beépített CPU lint szándékosan stilizált UI-n (fehér papíron szürke alcímek,
  kis 4–7 pt-os panel-címkék, 0,8 pt átfedő háttérsávok, pattogó layer-animációk) sok ezer
  kontraszt/mozgás/clip „findingot” ad; a `--lint` így is hasznos: `dropped: 0`, büdzsé rendben,
  `word_collisions: 0`.
- **Ellenőrzés:** `./scripts/bloodshot frames <mp4> --at f0,f300,... --out sheet.png` (natív
  lejátszó, ffmpeg nélkül), `./scripts/bloodshot qa --audio <wav>`, `afinfo <mp4>`.

## Változások a korábbi vágáshoz képest

- **3D shotok kivéve** (nyitány és makró): a film 100%-ban 2D vektor/tipográfia, gyorsabb render.
- **Újravágva olvashatóbb tempóra:** a „Twelve pages deep.” kártya 1,0 → 2,0 mp, az Időjárás+Óra
  kollázs 1,0 → 2,0 mp; a felszabaduló helyen új triptichon shot („Pick a page. Any page.”).
- **Javítva:** tab-bar ikonok az Érzékelők / Szabályok / triptichon paneleken; MEMORY / SWAP
  feliratok a ringeken belül; a korábbi 3D-s copy (Bloodshot-meta) és a public IP a filmből
  egyáltalán nem látszik (a Network oldal nincs a filmben; a README screenshotjaiban az IP
  pixelve van).
