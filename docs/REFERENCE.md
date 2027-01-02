# Prism — technical reference

Full feature details, architecture, performance measurements, compatibility notes, build/test/render commands and known limitations for **Prism 1.7.5**.

[← Back to README](../README.md) · [Product page](https://rbalage.github.io/prism/) · [Feature tour](https://rbalage.github.io/prism/features.html) · [Changelog](../CHANGELOG.md)

---

## Features

**Menu bar**
- One combined status item drawn as a single frosted capsule, composed from up to eight toggleable modules: CPU, memory, disk, network, temperature, GPU, battery and power. Each module shows a compact label, a live value and an optional 10-bar sparkline (CPU, memory, GPU); network stacks download and upload rates on two lines. Everything is drawn in light and dark menu bar variants and carries an accessibility summary (updated only when the text actually changes); the detailed readout is the hover statistics card (no native tooltip, so nothing can linger under the pointer).
- Hovering over the item shows an iStat-style detailed statistics card after 150 ms: CPU user/system history, load and uptime plus sleep time, memory pressure + segmented composition + breakdown + swap, disk and network rates with sparklines, CPU/GPU temperatures and clocks, GPU usage, VRAM, fans, chip power and the top CPU / memory processes. The 60 ms hover timer returns immediately while the card is closed and the pointer is away from every menu bar, and the card stays closed (or closes) when the status item is collapsed into the macOS menu bar overflow. Moving the pointer out of both the item and the card closes it after a 350 ms grace period. Clicking opens the full panel; right click (or Control-click) opens a menu with Refresh, Pause/Resume, Settings, About and Quit. The hover card uses the same Liquid Glass material as the full panel on macOS 26+ and the same popover material fallback on older systems.
- **Settings → Menu Bar** toggles each of the eight modules individually, plus Show Labels, Show Graphs, Show All Modules and Reset to Default. At least one module always stays visible; old menu bar presets migrate automatically. Module display sits in a fixed order (CPU, memory, disk, network, temperature, GPU, battery, power).
- **Menu bar themes:** Settings → Appearance offers four capsule themes: **Glass** (default adaptive frosted capsule), **OLED** (near-black capsule with a hairline rim that blends into a black menu bar), **Graphite** (opaque dark capsule) and **Bare** (no capsule; adaptive text and sparklines). The capsule redraws immediately when the theme changes.

**Panel — 13 pages**
- **Updates & changelog:** Settings → Updates → **Check for Updates…** queries the latest GitHub release (`api.github.com/repos/rbalage/prism/releases/latest`) via a short-lived `curl`; automatic checks run at most every 24 hours (`Settings → Updates → Check Automatically`, default on, persisted in `NSUserDefaults`). A new version opens a Liquid Glass window with the version, GitHub release notes/changelog and a Download button (release zip asset, falling back to the release page); manual checks also show an up-to-date or error result, and an in-app Changelog window is available from Settings → Updates, the right-click menu and this release. The probe drains the curl pipe and only accepts a complete decodable JSON document (retrying until the child finishes or the timeout fires), and failed checks are not marked as checked so a transient error is retried on the next launch. The app never downloads or executes an update by itself — it opens the GitHub asset/release link in the browser.
- **Detail level:** Settings → Detail level switches the panel instantly between **Detailed** (default) and **Minimal**. Detailed gives every one of the 13 pages a rich, dense multi-card layout in the style of the hover card — larger charts, rings, metric grids, process lists and detail rows — and opens the panel at 400×756 (368×632 content); on shorter screens the height is clamped to the visible frame and the page scrolls instead of hanging off-screen. Minimal keeps the original compact 13 pages at 400×600. The hover card and menu bar are unaffected.
- **Overview:** 2×3 tiles for CPU, memory, network, disk, GPU and battery/power, with live micro-graphs and ring gauges.
- **Dashboard:** compact combined view: a CPU card with current frequency and temperature, a stacked User / System 60-second histogram and legend; memory-pressure and segmented memory-composition rings; a disk row with usage ring, volume name, available space and read/write activity dots; upload / download rates with a dual sparkline; CPU, GPU and battery mini rings; and a battery bar with remaining time.
- **CPU:** usage ring, 1/5/15-minute load averages, core counts (P+E), a 60-second history, per-core bars and the top five CPU processes.
- **Memory:** memory and swap rings, pressure, a breakdown (App, Wired, Compressed, Cached, Free), history and the top memory processes.
- **Disk:** every mounted, browsable volume — the boot volume, external SSD/HDD/NVMe volumes under `/Volumes` and mounted network/NAS shares — listed with a drive icon, filesystem, Boot/External/Network type, used percentage, free-of-total space and a usage bar. The Volumes card lists all mounted volumes at once (up to 32) with no inner scroll: the panel window grows to fit the list, activity chart and storage details while they fit on the screen (clamped to the visible frame, then the whole panel scrolls). Sizes use decimal units (1000-based, matching Finder, `diskutil` and `system_profiler`) and the boot volume percentage is labelled as its APFS container. S.M.A.R.T. status for the boot volume (async `diskutil`, every 5 minutes), read/write rate with a mirrored history graph, totals since launch and detailed storage metrics (capacity, used, available, SMART, read/write totals and peaks). An **NVMe HEALTH** card reads the NVMe SMART health log in-process for internal and external NVMe SSDs — life left, percentage used, TB written/read, plus available spare and critical-warning details in the tooltip, with warning colours for wear/spare thresholds; the page grows to fit the card in both detail levels.
- **Network:** download/upload rates, mirrored bandwidth history, active interface count, local IP, **public IP, latency and internet connectivity** (async `curl`, every 5 minutes) and totals since boot. An **Interfaces** card lists the active adapters with friendly SystemConfiguration names — Ethernet, Wi-Fi, USB LAN dongles, Thunderbolt Bridge and active VPN tunnels such as Tailscale — with the BSD name, primary IPv4/IPv6 address, type icon and a tooltip with all addresses. Inactive/loopback/Apple wireless helper interfaces are hidden. Addresses and link state are refreshed in-process every 10 s; the SystemConfiguration name/type/VPN metadata is cached for 5 minutes (refreshed early when a new active adapter or VPN tunnel appears), and interface index→name lookups are cached, so steady-state collection costs well under 1 ms instead of tens of milliseconds. The Network page grows to fit the list in both detail levels.
- **GPU:** usage ring, renderer/tiler, temperature (direct SMC) and frequency (in-process IOReport), history and GPU memory (in use / allocated / Metal device).
- **Battery:** charge and health rings, state-dependent colors (green charging, orange discharging, blue on AC/charged), a 60-second history chart colored per sample by charge state, and details for power source, state, time remaining or time to full, battery power in watts, energy mode (Automatic / Low Power), battery temperature, health with condition, cycle count and full/design capacity in mAh. Health reads the macOS 27 nested `BatteryData` capacities (`FccComp1` / `NominalChargeCapacity` / `AppleRawMaxCapacity` against `DesignCapacity`) with older-key fallbacks. Clicking the battery card (or the info glyph in its corner) opens a **Battery report** window with extended data from `AppleSmartBattery` and `IOPowerSources`: charge now (mAh), full-charge and design capacity, cycle count and design cycle count, battery condition and health rating, voltage, current, signed power, temperature, time remaining/to full, state, power source, energy mode, serial number, manufacture date and age, battery controller (`DeviceName`), and the connected adapter’s name, wattage, voltage/current output and connection state. Fields the controller does not expose show “—”; the report refreshes live while open. On desktops it shows a “Running on AC power” empty state. Bluetooth accessory batteries appear in a card at the bottom (IOKit `AppleDeviceManagementHIDEventService` / `IOBluetoothDevice` battery properties).
- **Sensors:** direct SMC temperatures with no external tool. Detailed mode leads with an iStat-style temperature list with a mini ring gauge per row: Airflow (falling back to the `Ta0p` ambient sensor when no dedicated `TaF*`/`TaR*` airflow keys are live), per-core CPU Efficiency/Performance rows, Graphics, Apple SSD, Memory, Wi-Fi and Battery whenever the hardware exposes them, plus **SMART temperature rows for externally connected SMART-capable SSDs** (USB/Thunderbolt ATA SMART bridges such as Samsung T5 and external NVMe) read in-process through the public IOKit ATA/NVMe SMART plugin interfaces — named by vendor/product, sampled every 10 s, no `smartctl` or subprocess, and omitted when the drive reports no temperature. Core rows follow the Mac’s reported logical core counts dynamically (curated SMC sensor groups per Apple Silicon family, live keys only): when several logical cores share a sensor group — e.g. the 4 E cores on M4 Pro/Max backed by 2 E-cluster groups — the group value is shown for each of those cores, and groups are trimmed when the table has more sensors than reported cores. Up to 64 rows are supported and the Sensors page grows/scrolls for tall lists; compact fan cards below carry RPM (with an `F0Ac`..`F7Ac` fallback when SMC key enumeration misses fans), target, min–max range bar and Auto / Quiet / Balanced / Max control. On Apple Silicon, where SMC writes require root, the first fan change prompts for administrator authorization once and installs a small validated setuid-root helper (`/Library/PrivilegedHelperTools/com.rbalage.prism.fanhelper`); it runs a per-user daemon with an open SMC connection, probes both `F0Md`/`F0md` mode keys and performs the M4 `Ftst` unlock sequence, so settings apply without repeated prompts while automatic mode is restored on quit or disconnect. If authorization is cancelled the page says so and keeps the controls available to retry. The temperature list is grouped into CPU, GPU, Storage, Memory, Wi-Fi, Airflow, Battery and Other categories with small coloured SF Symbol icons; multi-sensor groups collapse by default into one average-temperature summary row (count, average and ring gauge) and expand/collapse individually on click, with the choice persisted and the panel resizing dynamically. The Power & Clocks strip adds P/E/GPU clocks, CPU/GPU activity and board power from the in-process IOReport sampler.
- **Power:** chip-power ring, CPU/GPU/ANE/System/RAM breakdown, P/E/GPU clocks and activity and 60-second power history read in-process through IOReport — no bundled binary, child process or `brew install` required. On macOS 27 the shim uses the macOS 27 AppleCLPC energy report IDs (CPU/GPU/ANE/DRAM/DCS/Package Energy); on macOS 15–26 it uses the IOReport Energy Model, with the SMC rails as fallback — `PSTR` system total power, `PDTR`/`PD0R` DC-in power, `VD0R`/`ID0R` adapter voltage/current, `PZD1..PZD9` DRAM rails / `PMVC` and `PHPC` heatpipe rails — showing system total power and a clear SMC source label. Unknown per-block values display as “—”. When a macOS-compatible USB HID UPS is attached (Eaton, APC, CyberPower, etc.), a UPS card replaces the duplicated power grid: device name, line voltage (e.g. 235 V), state (On AC / Charging / On battery), charge bar, runtime, current and the Mac’s DC-in/adapter readings. Battery and UPS are read together from IOPowerSources in-process every 10 s; no vendor driver or helper process is needed.
- **Weather & astronomy:** Open-Meteo without an API key (async `curl`, every 10 minutes); six preset cities (Budapest, London, New York, Los Angeles, Tokyo, Sydney) plus **Custom Location…** — enter a city name (geocoded through Open-Meteo) or coordinates as `lat, lon`. Current temperature, feels-like, WMO description and SF Symbol, daily high/low, wind and direction, humidity, pressure, cloud cover, precipitation and chance, **next 5 hours** and **next 4 days** forecast, sunrise/sunset and moon phase + illumination computed locally from the synodic cycle.
- **Clock:** large local time, localized date, time zone, five world clocks and a month calendar with today marked.
- **Alerts & rules:** five rules (CPU, memory pressure, free disk space, battery, temperature) with hold times and a cooldown. Every rule can be switched off individually with the checkbox on the Rules page or under Settings → Rules. Thresholds are editable under Settings → Rules (CPU 70/80/90/95%, free disk 5/8/10/15%, battery 10/15/20/25%, temperature 85/90/95/100 °C) and cooldown can be set to 1, 5 or 15 minutes. Notifications are delivered through `UNUserNotificationCenter` and can be switched off.

**Interaction and customization**
- Header: Pause/Resume, Refresh, Settings menu (appearance including the menu bar theme, detail level, updates, °C/°F, weather location with Custom Location…, rule thresholds, menu bar modules and labels/graphs, Pages visibility, Launch at Login via `SMAppService`, notification toggle). All preferences persist in `NSUserDefaults`.
- **Settings → Pages** shows or hides any of the 13 pages from the tab bar (at least one page always stays visible). Hiding Weather, Network, Disk or Battery also stops their background probes (weather, public IP/latency, S.M.A.R.T., Bluetooth).
- On quit, SIGTERM, SIGINT or SIGHUP, Blood stops cleanly; if manual fan control was used, every fan is restored to automatic mode.
- Bilingual interface (English/Hungarian) following the system language; `PRISM_LANG=hu|en` for development.
- **Motion:** opening the panel (180 ms) and showing the hover card (140 ms) use a strong ease-out fade with a 4–6 px settle from the menu bar; closing is faster (120 ms / 100 ms) and page switches crossfade in 140 ms. Reduce Motion keeps the opacity fades and drops positional movement.
- The panel is a borderless, non-activating `NSPanel` (`NSGlassEffectView` on macOS 26+, `NSVisualEffectView` fallback) that closes on an outside click, Esc, or app deactivation. Its height adapts to the detail level and is clamped to the screen's visible frame (with vertical scrolling in Detailed mode when space is tight). The hover statistics card is a separate non-activating rounded glass panel that updates live from the snapshot and never steals focus; clicking the menu bar item hides it and opens the full panel.

## Architecture

```
src/
├── main.blood            # event loop, scheduling, fan actions, JSON snapshot dispatch
├── app.blood             # action codes, FanPreset, fan_target_rpm (range clamp), tests
├── history.blood         # 60-sample ring buffer (NaN rejection, clamp)
├── format.blood          # number formatting with unit promotion (KB→MB→GB→TB)
├── rules.blood           # threshold rule engine (hold time + cooldown), tests
├── snapshot.blood        # UiSnapshot structs + std.Json encoding, Histories
├── collect/
│   ├── sys.blood         # CPU, memory, disk I/O, network (in-process, no subprocess)
│   ├── battery.blood     # IOPowerSources decoding
│   ├── drivetemp.blood   # external SSDs: IOKit ATA/NVMe SMART temperature
│   ├── ups.blood         # IOPowerSources USB/HID UPS decoding
│   ├── gpu.blood         # IOAccelerator decoding
│   ├── power.blood       # PowerSample + in-process PowerSampler (IOReport + SMC merge)
│   ├── weather.blood     # Open-Meteo parser, moon phase, non-blocking WeatherProbe
│   ├── netcheck.blood    # public IP / latency / connectivity probe
│   ├── netif.blood       # active network interfaces (SystemConfiguration + getifaddrs)
│   └── smart.blood       # diskutil SMART parser + non-blocking SmartProbe
├── procs/                # Darwin process table (compact KERN_PROC_ALL fast path, top-5 CPU/memory cached, every 10 s)
└── mac/
    ├── collect.blood/.c  # sysctl(NET_RT_IFLIST2), SystemConfiguration NICs, IOKit disk/GPU + SMART SSD temps, IOPowerSources (battery + UPS), statfs, BT
    ├── smc.blood/.c      # SMC direct temperatures/power rails, fans, md flag, target writes, auto restore
    ├── power.blood/.c    # IOReport Energy Model / macOS 27 CLPC counters, CPU/GPU frequencies + activity
    ├── sys.blood/.c      # Mach CPU ticks, VM statistics, loadavg, uptime, swap
    └── ui.blood/.m       # AppKit status item, NSPanel + Liquid Glass, 13 pages, hover/click, localization
```

- **Blood → native:** a compact `UiSys.set_status(handle, json)` document every second while the panel/hover/battery report are closed (only menu bar values plus 15-sample histories), and a full `UiSys.set_snapshot(handle, json)` document while any surface is open. The native side parses both with `NSJSONSerialization`; there is no “Title: value” text protocol. The native side reports visible surfaces and the menu bar module mask through `UiSys.state(handle)` and wakes Blood on surface changes with action code 11.
- **Native → Blood:** `UiSys.pump` returns a single integer action code (`(index+1)<<8 | action`), keeping the bridge callback-free.
- **Real history:** every graph reads the last 60 samples from Blood ring buffers.
- **Flexible height:** the panel’s window height follows the current page and content (mounted volumes, sensor rows, UPS card) up to the screen’s visible frame, anchored to the menu bar top; content taller than that scrolls in the panel. Keep the base Detailed/Minimal heights (632/476 pt content) as the minimum layout grid for fixed pages.
- **Non-blocking external work:** `curl` for Open-Meteo (10 min while open), `curl` for public IP (5 min while open) and `diskutil` for SMART (5 min while open) are short-lived child processes read without blocking the main loop, with timeouts and cancellation. Disk, network, GPU, battery/UPS, Bluetooth, temperatures, fans, IOReport power/clock/activity and SMC power rails are collected in-process.
- **Efficiency:** while the panel, hover card and battery report are closed only core CPU/memory/disk/network and cheap menu-bar sources refresh at 1 Hz; page-only collectors (detailed SMC rows, fans, UPS, interfaces, external drive temperatures, NVMe health) and weather/SMART/public-IP/Bluetooth probes refresh immediately when a surface opens and stay live while it is open. The pump waits at 1 Hz (60 s while paused) and is woken immediately by a private event when a surface opens or closes or a hover starts; hover detection uses a 1 s idle fallback timer and switches to 60 ms via a status-item tracking area near the pointer; the menu bar image is pre-rendered into a bitmap once per update with cached text widths; while the panel/hover card/battery report is closed SMC temperatures refresh every 10 s (~6 ms per cached live-key subset); while a surface is open SMC temperatures, detailed sensor rows and fans refresh at 1 Hz (cached SMC key metadata); IOReport power/frequency/activity samples every 15 s (~8 ms per sample); processes every 10 s (one `KERN_PROC_ALL` scan + per-PID taskinfo, ~0.4 ms), battery every 10 s, Bluetooth 30 s while a surface is open.
- **Memory management:** the Objective-C bridge is built with ARC (`c_flags: ["-fobjc-arc"]`); native collectors use static IOKit-handle and sysctl-buffer caches.

## Performance

Measured on a Mac Studio (Apple M4 Max), macOS 27.4, with fresh app defaults (default CPU + Memory menu-bar modules, labels + graphs on, panel closed), using `proc_pid_rusage` (RUSAGE_INFO_V4) for exact parent + child CPU time, wakeups, resident memory and physical footprint. Each 1.7.1 run is 30 s after a 4 s warm-up; the primary table uses four rounds, and the older builds were rerun in the same session for direct comparison.

| State | Parent CPU | Child CPU | Combined CPU | p95 combined | Max single-second | Wakeups/s | Physical footprint | RSS |
|---|---:|---:|---:|---:|---:|---:|---:|---:|
| Prism 1.5.0 (old helper child included) | 2.3–2.8% | 0.7–0.8% | **~3.3%** | 6.2–7.1% | 11.7–15.4% | 22–24 | 53.5 MB | 107.7 MB |
| Prism 1.6.0 (clean 60 s baseline) | 1.65% | 0.85% | **2.49%** | 12.94% | 15.43% | 22.7 | 55.2 MB | 109.6 MB |
| Prism 1.7.0 (native IOReport, no child) | 1.48% | 0.00% | **1.48%** | 2.36% | 2.61% | 11.2 | 55.2 MB | 114.7 MB |
| Prism 1.7.1 / 1.7.3 idle (measured; unchanged) | 1.44% | **0.00%** | **1.44%** | **2.3%** | **3.0%** | **7.8** | **54.9 MB** | **114.4 MB** |
| Prism 1.6.0, panel open | 1.91% | 0.53% | **2.44%** | 2.50% | 14.91% | 23.9 | 57.1 MB | 112.6 MB |
| **Prism 1.7.1, panel open** | **1.58%** | **0.00%** | **1.58%** | **2.4%** | **3.5%** | **6.6** | **57.1 MB** | **122.5 MB** |

Prism 1.7.2 fixed the GPU temperature/SMC sentinel and external USB-SATA SSD detection paths; Prism 1.7.3 added the fan slider and restored 1 Hz SMC temperature/sensor refresh while a surface is open; 1.7.4 makes the menu bar PWR show system total and adds Energy mode to the Power page (closed-panel idle remains on the 10 s SMC cadence). Idle numbers below remain the reference; a fresh 20 s open-panel check on 1.7.3 measured ~2.47% CPU, p95 4.1%, max 4.6% and 5.7 wakeups/s because SMC temperatures now refresh every second.

The 1.7.1 idle numbers are four 30 s rounds (range 1.33–1.49% combined CPU, 7.6–8.1 wakeups/s) on a host that was also running unrelated background system load; a same-session rerun of 1.5.0/1.6.0 fluctuated between 3.2% and 7.4% with their periodic SMC/old-helper spikes, while 1.7.1 stayed stable at ~1.4%. The 1.6.0 clean baseline comes from the earlier 60 s run on the same machine, so both the clean and loaded comparisons are shown. With the panel open, 1.7.1 also halves wakeups versus 1.6.0.

The remaining idle cost is mostly AppKit's menu-bar status item refresh plus the 1 Hz CPU/memory/network/system collection; the menu bar still updates every second, graph history remains continuous, detailed pages/collectors refresh immediately on open, and only `curl`/`diskutil` run as timed external probes. The 15 s IOReport sample costs ~8.4 ms (~0.06% CPU), the cached SMC temperature summary ~6 ms every 10 s, and the 10 s process scan ~0.4 ms.

## Compatibility

- **Universal release:** `build/Prism.app` is an `x86_64 arm64` universal binary; both slices target `minos 15.0` (verified with `otool -l`). The x86_64 slice also passed the 41-check native self-test under Rosetta 2 and rendered the full 30-image harness (13 pages × light/dark, hover cards and battery report). Intel Macs (up to macOS 26 Tahoe) run the x86_64 slice natively; Apple Silicon runs the arm64 slice natively.
- **Local install is arm64-only by default:** `./scripts/build.sh --install` strips the Intel slice from `~/Applications/Prism.app`. macOS 27 warns after an x86_64 slice is launched under Rosetta (“App Update Required … will not open in macOS 28”); an arm64-only local install avoids that. Use `--install-universal` for a universal local install.
- **Liquid Glass:** `NSGlassEffectView` on macOS 26+, `NSVisualEffectView` + toolbar buttons as fallback, for both the main panel and the hover statistics card. Both paths pass `PRISM_LEGACY_UI=1` self-test.
- **Desktop Mac:** no battery → empty state; the power tile appears on Overview and the Bluetooth card stays visible.
- **No fans / read-only SMC:** controls are disabled with an explanatory status message.
- **Fan writes need admin once:** on Apple Silicon the SMC endpoint rejects writes from an unprivileged process, so changing a fan preset installs a root-owned setuid helper after a macOS administrator prompt. The helper runs a per-user daemon over a 0600 `/tmp` socket, accepts only a fan index + RPM (or restore-auto), probes `F0Md`/`F0md`, performs the `Ftst` unlock on M4 firmware, and restores automatic mode when the app disconnects; it is not installed until a fan preset is changed.
- **Without IOReport / SMC fallback:** temperatures, sensors and system/DC-in/adapter power still come from direct SMC; clocks, activity and CPU/GPU/ANE/RAM power breakdown show “—” (and the Power page uses the SMC system-total fallback). `PRISM_NO_IOREPORT=1` forces this mode for testing/screenshots; on Intel Macs only the SMC fallback is available.
- **Network:** `sysctl(NET_RT_IFLIST2)` 64-bit counters; tunnel and virtual interfaces are filtered out so VPN traffic is not double-counted. The Interfaces card uses `getifaddrs` plus cached SystemConfiguration (`SCNetworkInterfaceCopyAll` / `SCNetworkServiceCopyAll`) metadata for friendly names and `ioctl(SIOCGIFMEDIA)` for link state; Tailscale tunnels are identified by their 100.64/10 and `fd7a:115c:a1e0::/48` addresses, and generic active utun interfaces appear as VPN.
- **Permissions:** notifications ask once; if denied, the Rules page still works but no banners are delivered.

## Build, test, run

```sh
./scripts/build.sh                      # check + 52 tests + universal build -> build/Prism.app
./scripts/build.sh --install            # + arm64-only ~/Applications/Prism.app (recommended on Apple Silicon)
./scripts/build.sh --install-universal  # + universal ~/Applications/Prism.app (also for Intel Macs)
BLOOD=/path/to/blood ./scripts/build.sh
open ~/Applications/Prism.app
```

Manual run / verification:

```sh
BLOOD=~/.blood/toolchains/v0.0.25/blood
$BLOOD check
$BLOOD test                     # 52 tests (formatting, rules, weather + geocoding, update parser, process record decode, power decode/fallback, compact status snapshot, surface state, SMART parser, moon, CPU breakdown, fan clamp, battery history, …)
PRISM_SELFTEST=1 ~/Applications/Prism.app/Contents/MacOS/prism
# -> SELFTEST RESULT pass=41 fail=0 (panel toggle, surface state, hover card open/close, 13 pages, menus, custom location, hidden pages, rule toggles, menu bar themes, detail level, NVMe/disk/power fixes, hidden-window/sleep, compact process table, compact status snapshot, settings)
```

**Off-screen render harness:**

```sh
PRISM_RENDER_DIR=/tmp/prism-render PRISM_RENDER_DELAY=4 PRISM_RENDER_HOVER=1 PRISM_RENDER_BATTERY_REPORT=1 \
  PRISM_MOCK_BATTERY=charging PRISM_MOCK_UPS=charging PRISM_RENDER_MASK_IP=1 ~/Applications/Prism.app/Contents/MacOS/prism
# -> 13 pages × {dark, light} + hovercard + battery report, each page at its adaptive height
PRISM_RENDER_DIR=docs/screenshots-hi PRISM_RENDER_DELAY=4 PRISM_RENDER_SCALE=2 ... build/Prism.app/Contents/MacOS/prism
# -> 2x retina renders used by the product pages (PRISM_RENDER_FIXED_HEIGHT=1 restores legacy fixed height)
# Sensor expansion screenshots: set PZTemperatureExpandedGroups=5 in the render bundle's defaults before a run
```

Developer switches: `PRISM_LANG=hu|en`, `PRISM_NO_IOREPORT=1`, `PRISM_LEGACY_UI=1`, `PRISM_AUTO_OPEN=1`, `PRISM_AUTO_TAB=<0..12>`, `PRISM_RENDER_HOVER=1` (adds `hovercard-{dark,light}.png` to the render dir), `PRISM_RENDER_STATUSBAR=1` (adds `statusbar-{dark,light}.png`), `PRISM_MENUBAR_MODULES=<bitmask>`, `PRISM_MENUBAR_LABELS=0|1`, `PRISM_MENUBAR_GRAPHS=0|1`, `PRISM_MENUBAR_THEME=glass|oled|graphite|bare`, `PRISM_STATUSBAR_APPEARANCE=light|dark`, `PRISM_SELFTEST=1`.

## Product page

The GitHub Pages site lives in [`docs/`](../docs/) and is served from the `main` branch `/docs` folder. It is a static English-first site with a landing page (`index.html`) and a feature tour (`features.html`), locally hosted Instrument Sans and JetBrains Mono, fresh 2x screenshots, an interactive 13-panel gallery with dark/light toggle, a live menu bar demo, animated feature bento, performance data and the architecture overview. Download buttons link straight to the release zip.

## Known limitations

- Weather ships six preset cities plus Custom Location: a city name is geocoded through Open-Meteo (network required) or coordinates can be entered directly as `lat, lon`; there is no automatic geolocation. The forecast covers the next 5 hours and 4 days. Hiding the Weather, Network, Disk or Battery page skips its background probe until the page is shown again.
- World clocks are a fixed list of five cities; the calendar shows the current month only.
- Temperature sensors are read directly from SMC; the Detailed list maps live keys to curated sensor groups (M1–M5 tables derived from the public iSMC/stats mappings — per-core `Tp`/`Te`/`Tf`, `Tg` for Graphics, `TH0x` for Apple SSD, `Tm*` for Memory, `TaF*`/`TaR*` for Airflow, `TW0P` for Wi-Fi, battery from IOKit). SMC keys vary by chip and model, so only live rows appear and Memory/Wi-Fi/Airflow rows are omitted when absent; external SMART SSDs are discovered through `IOBlockStorageDevice` properties (`Medium Type` = Solid State, `Physical Interconnect Location` = External, `SMART Capable` / `NVMe SMART Capable`) and their temperature comes from ATA SMART attribute 194 (or 190 fallback) or the NVMe SMART temperature field; per-core rows follow the live `hw.perflevel0/1.logicalcpu` counts (e.g. 12 P + 4 E rows on a 16-core M4 Max, with the shared E-cluster sensors applied to each E core), and the hottest 9 raw keys remain in `smc_temps` for diagnostics, and SMC directly supplies the CPU/GPU averages used when IOReport temperatures are unavailable. The in-process IOReport shim supplies CPU/GPU/ANE/RAM/DCS/package power, P/E/GPU clocks and CPU/GPU activity; `PRISM_NO_IOREPORT=1` disables it for SMC fallback testing. No external power binary is bundled; MIT attribution for the derived CLPC report table is in `THIRD_PARTY_NOTICES.md`. Battery temperature is read from the `AppleSmartBatteryPack` `BatteryData` `Temperature` field (hundredths of °C) when macOS exposes it. Health, battery power, capacity and temperature depend on IOKit fields that Apple may move between macOS releases; the macOS 27 nested `BatteryData` layout is handled and missing fields show as “—”. Power, clock and activity sensors appear on the Power and Sensors pages. The hover card reads the boot volume only (Prism does not track multiple volumes or per-process disk I/O) and lists top CPU / memory processes rather than GPU processes.
- Dashboard's pressure percentage is a Prism metric — wired, compressed and swapped memory as a share of physical RAM — while its colour follows the kernel memory-pressure level. The CPU User/System split is computed from the same Mach tick counters as total CPU usage.
- S.M.A.R.T. reads the boot volume (`/`) only. The volume list covers mounted, browsable volumes (`/` and `/Volumes/*`); unmounted partitions, hidden system volumes (Preboot/Recovery/VM) and per-volume I/O or per-volume S.M.A.R.T./temperature are not shown — the read/write activity and history are the sum of all block storage.
- Bluetooth batteries only appear for connected accessories that expose IOKit battery properties; none was connected on the test machine, so only the empty state was verified live (collector and UI path are covered by compilation and unit-level checks).
- The build/test machine has no internal battery. The battery page screenshots, report window and visual checks use a synthetic snapshot (`PRISM_MOCK_BATTERY=1`, plus `PRISM_RENDER_BATTERY_REPORT=1` for the report preview); the IOPowerSources/AppleSmartBattery collector and battery state decoding are covered by unit tests and the live health/capacity fallbacks. Manufacture date, serial, controller, design cycles and adapter details depend on keys Apple exposes per model and macOS release; missing values render as “—”.
- The build/test machine has no UPS attached. The UPS card rendering and selftest use a synthetic snapshot (`PRISM_MOCK_UPS=1`, or `battery` / `charging`); the IOPowerSources collector and UPS decoding are covered by unit tests and by the same keys macOS exposes in System Settings → Energy → UPS Options.
- Flexible panel sizing is exercised by the selftest with synthetic volume lists (`PRISM_MOCK_VOLUMES=10` / `32` for live checks), including the screen-height clamp and scroll fallback.
- Each rule has its own on/off toggle on the Rules page and in Settings → Rules; thresholds and cooldowns are presets and hold times and the memory-pressure threshold are fixed. Delivery through `UNUserNotificationCenter` could not be verified end-to-end automatically because it depends on a system permission prompt; the rule engine and alert states are unit- and UI-tested.
- The menu bar draws all enabled modules inside one frosted status item in a fixed order; separate reorderable status items are not supported.
- Further modules common in desktop system monitors (a separate Astronomy page, multi-day hourly detail, arbitrary world clocks, Bluetooth device lists, detailed S.M.A.R.T. attributes, a free-form rule editor) are not part of this project.
- Ad-hoc signed for local use, not notarized.
- The icon and interface are original work. The project is independent and not affiliated with or endorsed by Bjango.

## Support

If you find Prism useful, you can support development on [Ko-fi](https://ko-fi.com/balazsrosta). The link also lives unobtrusively at the bottom of the in-app Settings menu.

## License

MIT — see [LICENSE](../LICENSE). The icon and interface are original work. The project is independent and not affiliated with or endorsed by Bjango.
