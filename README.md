[![BloodPkg](https://bloodpkg.org/badge/rbalage/prism.svg)](https://bloodpkg.org/pkg/rbalage/prism/)

<h1 align="center">Prism</h1>
<p align="center">
  <img src="docs/assets/prism-icon.png" width="96" height="96" alt="Prism app icon">
</p>
<p align="center">
  <strong>See every side of your Mac.</strong><br>
  A calm, native macOS menu-bar system monitor — 13 instrument panels, real 60-sample history,
  grouped temperature sensors, battery report, UPS, storage, network and alerts.
  Written in <strong>Blood</strong> and <strong>AppKit</strong>, with real Liquid Glass on macOS 26+.
</p>
<p align="center">
  <a href="https://github.com/rbalage/prism/releases/download/v1.7.4/Prism-1.7.4.zip"><img src="https://img.shields.io/badge/Download-Prism%201.7.4%20for%20macOS-0b1b20?style=for-the-badge&logo=apple&logoColor=white" alt="Download Prism 1.7.4 for macOS" height="42"></a>
  <a href="https://rbalage.github.io/prism/features.html"><img src="https://img.shields.io/badge/Feature_tour-Explore-087a63?style=for-the-badge" alt="Explore the feature tour" height="42"></a>
  <a href="https://rbalage.github.io/prism/"><img src="https://img.shields.io/badge/Product_page-Visit-0b1b20?style=for-the-badge" alt="Visit the product page" height="42"></a>
</p>
<p align="center">
  <img src="https://img.shields.io/badge/platform-macOS%2015%2B-0b1b20?style=flat-square&logo=apple&logoColor=white" alt="macOS 15 or later">
  <img src="https://img.shields.io/badge/universal-arm64%20%2B%20x86__64-0b1b20?style=flat-square" alt="Universal binary: arm64 + x86_64">
  <a href="https://github.com/rbalage/prism/releases"><img src="https://img.shields.io/github/v/release/rbalage/prism?style=flat-square&color=087a63" alt="Latest release"></a>
  <a href="https://github.com/rbalage/prism/releases"><img src="https://img.shields.io/github/downloads/rbalage/prism/total?style=flat-square&color=2fa58a" alt="Downloads"></a>
  <img src="https://img.shields.io/badge/tests-52%20Blood%20%2B%2041%20native-087a63?style=flat-square" alt="52 Blood tests and 41 native self-checks">
  <a href="LICENSE"><img src="https://img.shields.io/badge/license-MIT-0b1b20?style=flat-square" alt="MIT license"></a>
</p>

![Prism dashboard in Liquid Glass](docs/assets/og.png)

> [!NOTE]
> **New in 1.7.4** — the menu bar PWR module shows the whole-system power total again, and Energy mode (Automatic / Low Power) appears on the Power page even on desktops without a battery. [Read the release notes →](https://github.com/rbalage/prism/releases/tag/v1.7.4)

## 🎬 Prism in sixty seconds

[![Prism — the 60-second product film](docs/assets/prism-film-hybrid.jpg)](https://rbalage.github.io/prism/#film)

One film, two cuts, same 120 BPM score: the real **Prism 1.7.4** app surfaces with live vector motion — or every panel, chart and report redrawn in vectors. Every feature since 1.0, in sixty seconds.

[**Watch the film →**](https://rbalage.github.io/prism/#film) · [720p film](https://github.com/rbalage/prism/releases/download/v1.7.4/Prism-film-60s-720p.mp4) · [100% vector cut](https://github.com/rbalage/prism/releases/download/v1.7.4/Prism-film-60s-vector-720p.mp4) · [1080p60 master](https://github.com/rbalage/prism/releases/download/v1.7.4/Prism-film-60s-1080p60.mp4) · [Source](video/prism-showcase-60s.blood) · [Film notes](video/README.md)

## Everything at a glance

| | |
|:--|:--|
| **🌡️ Grouped temperatures** | CPU, GPU, Storage, Memory, Wi-Fi, Airflow and Battery with coloured icons. Multi-sensor groups collapse into one average row — count, average and ring gauge — and expand on click. Open surfaces refresh at 1 Hz. |
| **🎛️ Fan control** | Per-fan 20–100% precision slider with a hard 20% safety floor (UI + Blood + SMC/helper clamp), alongside Auto / Quiet / Balanced / Max presets; restores automatic control on quit. |
| **🔋 Battery report** | Click the battery card for a live report: charge and health, capacity, cycles, condition, voltage, current, temperature, serial, age, controller and adapter. |
| **⚡ Power & UPS** | Native in-process chip, CPU, GPU, ANE, System and RAM power, P/E/GPU clocks and activity via IOReport (SMC fallback, no subprocess); a USB/HID UPS card shows line voltage, charge bar, state, runtime and current. |
| **💾 Storage & network** | Every mounted volume in one list with decimal sizes, SMART status, NVMe health (life left, TB written/read), external SSD temperatures, active network interfaces with friendly names and addresses, public IP and latency. |
| **🧭 13 panels** | Overview, Dashboard, CPU, Memory, Disk, Network, GPU, Battery, Sensors, Power, Weather, Clock and Rules — all sharing real 60-sample history. |
| **🔔 Patient alerts** | Five threshold rules with hold times and cooldown, live state and an individual toggle per rule; thresholds and cooldown are adjustable. |
| **✨ Liquid Glass, refined** | Native NSPanel with NSGlassEffectView on macOS 26+ and a visual-effect fallback; four menu-bar themes: Glass, OLED, Graphite and Bare. |
| **⚡ Fast & local-first** | **1.44%** idle CPU (down from 2.49% in 1.6.0), **7.8 wakeups/s** (was 22.7), ~55 MB physical footprint (~114 MB RSS) on an M4 Max, compact menu-bar snapshots, cached network/process collection, zero helper processes on the hot path, no telemetry, universal arm64 + x86_64. |

[**Explore every feature in the interactive feature tour →**](https://rbalage.github.io/prism/features.html)

## A look inside

| Overview | Sensors — grouped, click to expand |
|:--:|:--:|
| <img src="docs/screenshots/overview-dark.png" width="380" alt="Prism Overview panel"> | <img src="docs/screenshots/sensors-expanded-dark.png" width="380" alt="Prism Sensors panel with grouped temperatures and expanded CPU cores"> |
| **Battery report** | **Network interfaces** |
| <img src="docs/screenshots/battery-report-dark.png" width="380" alt="Prism battery report window"> | <img src="docs/screenshots/network-dark.png" width="380" alt="Prism Network panel with interfaces list"> |

More in [`docs/screenshots/`](docs/screenshots/) — all 13 pages in light and dark mode, the hover statistics card, battery report and collapsed/expanded Sensors. Retina renders live in [`docs/screenshots-hi/`](docs/screenshots-hi/).

## Install

### Download

[**Download Prism 1.7.4 for macOS →**](https://github.com/rbalage/prism/releases/download/v1.7.4/Prism-1.7.4.zip) — direct zip, 1.9 MB.

- **Universal:** Apple Silicon and Intel (`arm64` + `x86_64`), minimum **macOS 15.0**.
- **Ad-hoc signed:** if Gatekeeper asks on first open, right-click `Prism.app` in Finder and choose **Open**.
- The archive contains `Prism.app`; power, clocks, temperatures, SMC rails, battery/UPS, storage and network are all sampled in-process — no bundled CLI and no helper process on the hot path.
- Interface available in **English** and **Hungarian**, following the system language.

<details>
<summary><strong>Build from source</strong></summary>

```sh
git clone https://github.com/rbalage/prism.git
cd prism
./scripts/build.sh --install
open ~/Applications/Prism.app
```

Needs Xcode Command Line Tools and the Blood 0.0.25 toolchain. The script looks in `~/.blood` and accepts `BLOOD=/path/to/blood`. It runs 52 Blood tests, builds both slices and installs an arm64-only copy for local use.

</details>

## Under the hood

| | |
|:--|:--|
| **Core** | Blood 0.0.25 — collectors, history, scheduling, rules, fan limits and snapshot encoding; thin Objective-C (ARC) AppKit shell and C23 shims. |
| **Bridge** | A compact status JSON every second via `UiSys.set_status` while closed; a full snapshot via `UiSys.set_snapshot` when the panel, hover card or battery report opens. The native side answers with a single integer action code via `UiSys.pump`. No callbacks. |
| **Probes** | SMC, IOReport (Energy Model / macOS 27 CLPC), IOKit, sysctl, IOPowerSources and SystemConfiguration in-process; only `curl` and `diskutil` run as timed, non-blocking probes. |
| **Measured** | **1.44%** combined idle CPU with the panel closed (M4 Max, macOS 27.4; 1.6.0 was 2.49%, 1.5.0 ~3.3%) · **7.8** wakeups/s (was 22.7) · **~55 MB** physical footprint (~114 MB RSS) · **0** child processes on the hot path. |
| **Verified** | **52** Blood unit tests · **41** native self-check items on both `arm64` and `x86_64` slices. |

[Technical reference — architecture, full feature details, compatibility notes and known limitations →](docs/REFERENCE.md)

## Links

[Product page](https://rbalage.github.io/prism/) · [Feature tour](https://rbalage.github.io/prism/features.html) · [Film](https://rbalage.github.io/prism/#film) · [Releases](https://github.com/rbalage/prism/releases) · [Changelog](CHANGELOG.md) · [Technical reference](docs/REFERENCE.md) · [Issues](https://github.com/rbalage/prism/issues) · [Ko-fi](https://ko-fi.com/balazsrosta)

<p align="center">
  <sub>Created by <strong>Balázs Rosta</strong> · <a href="https://x.com/rbalazs_">@rbalazs_ on X</a> · MIT licensed</sub><br>
  <sub>Independent project. Inspired by the density of classic macOS system monitors; not affiliated with or endorsed by Bjango. Instrument Sans and JetBrains Mono are used under the SIL Open Font License; third-party notices are bundled with the app (`THIRD_PARTY_NOTICES.md`).</sub>
</p>
