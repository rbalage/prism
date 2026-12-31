# Prism 1.7.4 — marketing / launch kit

Minden, ami a film köré kell. A videó, a product page és a release assetek már kint vannak
(2026-12-31).

## Mi van már kint

| Csatorna | Állapot | Link |
|---|---|---|
| **Product page** | él, `#film` szekció (Real UI cut / 100% vector cut váltó) + `#terminal` szekció a friss 1.7.4-es `shot` felvétellel | https://rbalage.github.io/prism/#film |
| **GitHub README** | „🎬 Prism in sixty seconds” blokk poszterrel, film linkekkel, source-szal | https://github.com/rbalage/prism#-prism-in-sixty-seconds |
| **GitHub Release v1.7.4** | release notes + 6 új asset: `Prism-film-60s-1080p60.mp4` (54,6 MB), `Prism-film-60s-720p.mp4` (6,8 MB), `Prism-film-60s-vector-1080p60.mp4` (49,7 MB), `Prism-film-60s-vector-720p.mp4` (6,2 MB), `Prism-film-poster.jpg`, `Prism-film-poster-vector.jpg` | https://github.com/rbalage/prism/releases/tag/v1.7.4 |
| **Repo dokumentáció** | `video/README.md`, `QA-60s.md`, `GEMINI_MUSIC_PROMPT_60.md`, `X_LAUNCH.md` | https://github.com/rbalage/prism/tree/main/video |
| **Site assetek** | `assets/prism-film-hybrid.mp4` (4,7 MB), `assets/prism-film-vector.mp4` (4,3 MB), plakátok, `prism-demo-1.7.4.*` | https://rbalage.github.io/prism/ |

## 1. X / Twitter — fő poszt (videóval)

Csatold a **`Prism-film-60s-720p.mp4`**-t (6,8 MB, 60 mp, 720p) vagy a vektorosat; a hosszabb
1080p60-at inkább a release linkre tedd.

```text
Prism 1.7.4 — 60 seconds, every side of your Mac. 🎬

13 panels, 8 menu bar modules, 4 themes, grouped sensors with a fan slider, battery report, UPS, NVMe health, energy mode — at 1.44% idle CPU with zero helper processes.

Free & open source, written in @blood_lang.

https://rbalage.github.io/prism/#film
```

A teljes 3 posztos szál és a további posztok a `X_LAUNCH.md` / `X_LAUNCH_en.txt` fájlban.
**Tipp:** a videót posztold natív videóként (ne linkként), és a válaszokban tedd ki a vektoros
cutot és a 1080p60 release linket. UTOLSÓ ELLENŐRZÉS POSZTOLÁS ELŐTT: a számok és linkek.

## 2. Hacker News — Show HN

**Title:** `Show HN: Prism – a 1.44% CPU macOS menu-bar monitor written in Blood`

**Első komment / body:**

```text
Hi HN — I built Prism, a native macOS menu-bar system monitor written in Blood (a new
systems language from the team behind OpenCode) with AppKit + C shims only where the
system framework requires it.

What it does: 13 panels (CPU, memory, disk, network, GPU, battery, grouped temperature
sensors with fan control, power/UPS, weather, clock, rules), a customizable 8-module
menu-bar capsule in 4 themes, a Liquid Glass hover card, a live battery report, NVMe
health, network interfaces and native macOS alerts. Real 60-sample history everywhere.

Why it's different:
- In-process telemetry: SMC, IOReport, IOKit, sysctl, IOPowerSources — no helper daemons,
  no subprocesses on the hot path (only timed curl/diskutil probes). 0 child processes.
- 1.44% combined idle CPU, 7.8 wakeups/s, ~55 MB physical footprint on an M4 Max
  (measurements and methodology in the repo).
- Native AppKit + real NSGlassEffectView on macOS 26+, universal arm64 + x86_64,
  macOS 15+, MIT, no account, no telemetry.
- 52 Blood unit tests + 41 native self-checks on both slices.

There's a 60-second product film (two cuts: the real UI with vector motion, and a 100%
vector redraw of every panel) on the product page:
https://rbalage.github.io/prism/#film
Download: https://github.com/rbalage/prism/releases/tag/v1.7.4

Happy to answer anything about the language, the telemetry plumbing, or the numbers.
```

## 3. Reddit — r/macapps (és r/mac)

**Title:** `Prism 1.7.4 — free, native macOS menu-bar monitor (13 panels, Liquid Glass, 1.44% idle CPU)`

```text
Hey r/macapps — I've been building Prism, a free and open-source macOS menu-bar system
monitor written in Blood (the AppKit shell is Objective-C/C). It's now at 1.7.4 and I
just published a 60-second product film: https://rbalage.github.io/prism/#film

Highlights:
- 13 panels: Overview, Dashboard, CPU, Memory, Disk, Network, GPU, Battery, Sensors,
  Power, Weather, Clock, Rules
- Customizable menu-bar capsule: 8 modules, labels/graphs, 4 themes (Glass, OLED,
  Graphite, Bare)
- Groups for CPU/GPU/Storage/Memory/Wi-Fi/Airflow/Battery temperature rows, per-core
  rows, fan presets + a safe 20–100% fan slider
- Battery report window, UPS card, every mounted volume with NVMe health, network
  interfaces, rules with per-rule toggles and native notifications
- Liquid Glass panel on macOS 26+, macOS 15+, universal arm64 + x86_64, EN/HU
- Idle on an M4 Max: 1.44% CPU, 7.8 wakeups/s, ~55 MB footprint, 0 helper processes
- Free, MIT, local-first, no account, no telemetry

Download: https://github.com/rbalage/prism/releases/latest
Source: https://github.com/rbalage/prism
Film (60 s, two cuts): https://rbalage.github.io/prism/#film

Feedback very welcome — especially from people on Intel Macs and non-M4 Apple Silicon.
```

## 4. Product Hunt

- **Tagline:** `A calm, native macOS menu-bar system monitor — 13 panels, 1.44% CPU.`
- **Description:** `Prism is a free, native macOS system monitor for your menu bar: 13 instrument panels, a customizable Liquid Glass capsule, grouped temperature sensors, fan control, battery report, UPS, NVMe health, network interfaces and alerts. Written in Blood and AppKit. No Electron, no WebView, no helper processes on the hot path — 1.44% idle CPU, universal arm64 + x86_64, local-first, MIT.`
- **Első komment:** a fenti HN body rövidített változata + a 60 mp-es film és a vektoros cut linkje.
- **Galéria:** `video/poster.jpg` + `docs/screenshots-hi/*-dark.png` + `docs/assets/og.png`.

## 5. Rövid szövegek (Mastodon / LinkedIn / Bluesky)

```text
Prism 1.7.4 is out — and it has a 60-second film. 🎬

A native macOS menu-bar system monitor: 13 panels, Liquid Glass, grouped sensors, battery
report, UPS, NVMe health, fan slider — written in Blood. 1.44% idle CPU, 0 helper processes,
free & open source.

https://rbalage.github.io/prism/#film
```

## 6. Megjelenés utáni teendők (checklist)

- [ ] Fő X poszt kiposztolása natív videóval; a szálat pin-eld a profilra.
- [ ] A GitHub repo „About” social preview maradjon az `og.png`; a README film blokk már kint van.
- [ ] BloodBank `film/prism-showcase` bejegyzés frissítése az 1.7.4-es filmre (catalog + preview + source).
- [ ] Heti emlékeztető: a film rövidített 15–20 mp-es változatából vertikális (9:16) teaser a Reels/Shorts-ra.
- [ ] Kapcsolódó közösségek: Bloodshot / Blood Discord, macOS Power Users, Hacker News Show HN (kedd–csütörtök reggel).
