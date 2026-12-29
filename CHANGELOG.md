# Changelog

## Prism 1.1.1 — 2026-12-29

- **Fan control:** first change prompts for administrator authorization once and installs a small setuid-root helper (`/Library/PrivilegedHelperTools/com.rbalage.prism.fanhelper`) that performs validated Apple Silicon SMC writes; Max/Balanced/Quiet/Auto then work without repeated prompts. The helper is restored to automatic on quit.
- More robust fan reads (retry) and a clear status message if authorization is cancelled; Detailed Sensors shows the fan-control status line.

## Prism 1.1.0 — 2026-12-29

- **Customizable menu bar capsule** with up to 8 modules (CPU, memory, disk, network, temperature, GPU, battery, power), label/graph toggles, Show All Modules and Reset.
- **Detailed & Minimal interfaces**: every page has a rich hover-card-style layout by default; Settings → Detail level switches back to the compact pages.
- **Liquid Glass hover card** and **glass update window**.
- **Battery**: macOS 27 `BatteryData` health fix, charge/health rings, state-coloured history, battery power, temperature, capacity and energy mode.
- **Rules**: every alert rule can be switched off individually from the Rules page or Settings → Rules.
- **Pages**: show or hide any of the 13 pages; hidden Weather/Network/Disk/Battery skip their background probes.
- **Weather**: custom location by city name or `lat, lon` coordinates.
- **SMC telemetry**: direct SMC temperatures (CPU/GPU averages + 9 sensor keys), system/DC-in power rails, adapter voltage/current; `macmon` is now optional for clocks, activity and per-block power.
- **Updates**: GitHub release update checks (manual + automatic every 24 h), glass update window with release notes and download button, plus an in-app Changelog menu item.
- **Support**: Ko-fi support link at the bottom of Settings.

## Prism 1.0.0 — 2026-12-29

- First public release: 13 pages, real history graphs, iStat-style hover card, Liquid Glass panel and universal `arm64 + x86_64` build.
