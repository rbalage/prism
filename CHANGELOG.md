# Changelog

## Unreleased

- **Stuck tooltip fixed:** removed the dynamically reassigned native status-item tooltip that could stay attached to and follow the pointer. The hover statistics card remains the detailed readout, and the status item's accessibility label still carries the live summary.
- **Fast interface motion:** the main panel fades and settles 6 px from the menu bar in 180 ms (closing in 120 ms), the hover card appears in 140 ms / leaves in 100 ms, and page switches crossfade in 140 ms using a strong ease-out curve (`0.23, 1, 0.32, 1`). Reduce Motion keeps the fades and drops the slide.
- **UPS support on the Power page:** macOS-compatible USB/HID UPS devices (Eaton, APC, CyberPower, etc.) reported through IOPowerSources now appear in a dedicated UPS card with the device name, line voltage (e.g. 235 V), charge bar and status (On AC / Charging / On battery), runtime, current and the Mac’s DC-in/adapter readings. Sampled in-process every 10 s with no helper process; the minimal Power page expands and scrolls to include the card when a UPS is attached.
- **Flexible panel window:** the panel now grows dynamically to fit the current page’s content while it fits on the screen (up to the visible frame) and only then scrolls. In particular, the Disk page shows every mounted volume in one list (up to 32) instead of scrolling inside the Volumes card, with the activity chart and Storage details moving below; detailed Sensors (many cores) and minimal Power (UPS card) also let the window expand instead of clipping to a fixed height. Switching tabs or mounting/ejecting volumes resizes the window under the menu bar, keeping its top edge anchored.
- **Battery report window:** clicking the battery card (or its info glyph) on the Battery page opens a dedicated report rendered live from the system battery controller and IOPowerSources. It shows charge now in mAh, full-charge and design capacity, cycle count / design cycle count, Apple battery condition and health rating, voltage, current, signed power, temperature, remaining/full time, state, power source, energy mode, serial number, manufacture date + age, battery controller model, and the connected adapter’s name, wattage and output. Missing fields degrade to “—”. The card gets a pointing-hand cursor, hover outline and tooltip; the report stays live while open and works in all detail levels.
- **Network interfaces list:** the Network page now shows an INTERFACES card with the active adapters — Ethernet, Wi-Fi, USB LAN dongles, Thunderbolt Bridge and active VPN tunnels (Tailscale and generic utun) — using friendly names from SystemConfiguration and a primary IPv4/IPv6 address per interface. Collected in-process with `getifaddrs`/SystemConfiguration (no subprocess) every 10 s alongside the battery/UPS sample; the Network page grows with its list in both Detailed and Minimal modes.
- **Category header click fix:** clicking a temperature category header now reliably expands or collapses the group (the header hit-test used the wrong coordinate space, so clicks missed the header even though the accessibility action worked).
- **Grouped, collapsible temperature list:** Detailed Sensors now groups temperature rows into CPU, GPU, Storage, Memory, Wi-Fi, Airflow, Battery and Other categories, each with a small coloured SF Symbol icon. Multi-sensor categories (such as 16 CPU cores or Apple SSD + external SMART SSDs) collapse by default into one summary row showing the sensor count, average temperature and a ring gauge; clicking the header expands/collapses the individual rows (state persisted in preferences), with indentation for expanded rows. Single-sensor categories show their icon inline; the Sensors page and panel resize dynamically to fit the collapsed or expanded list, and the header is keyboard/accessibility pressable with hover feedback.
- **External SMART SSD temperatures:** the Detailed Sensors temperature list now adds a row for each externally connected SMART-capable solid-state drive (USB/Thunderbolt ATA SMART bridges such as the Samsung T5, and external NVMe), reading the drive’s SMART temperature in-process through the public IOKit ATA/NVMe SMART plugin interfaces (no `smartctl` or subprocess). Rows use the drive’s vendor/product name (e.g. “Samsung Portable SSD T5”), are sampled every 10 s with the battery/UPS cycle, appear before the battery row, and are skipped cleanly when a drive reports no temperature. Non-SSD or non-SMART devices and the internal Apple SSD (already covered by the SMC “Apple SSD” row) are not duplicated.
- **Core temperature parking resilience:** M4 P-core SMC keys can briefly park at sentinel values while the P cluster idles, which previously hid all P-core rows on a sample. Every reported core now keeps its row (showing “—” only until a valid sample arrives), previous good core values are reused when a sample is parked, and the SMC read retries after 1 s while placeholders remain instead of waiting for the next 10 s cycle.
- **Dynamic per-core temperature rows:** the Detailed Sensors temperature list now follows the Mac’s reported CPU topology (`hw.perflevel0/1.logicalcpu`) instead of relying on a fixed sensor-group count. Performance and Efficiency core rows are generated dynamically for every logical core, with sensor groups spread across cores when Apple shares one sensor between several cores (for example the 4 E cores on M4 Pro/Max are backed by 2 E-cluster sensor groups), and trimmed when a table has more sensors than reported cores. Rows are no longer capped at 19: up to 64 sensor rows are supported and the Sensors page grows and scrolls when the list is taller than the panel.

## Prism 1.4.1 — 2026-12-29

- **Panel placement fix:** the main panel and the hover statistics card now anchor to the menu bar click/hover position and the screen under the pointer, instead of relying solely on the `NSStatusItem` button window frame. On macOS 27 with a wide module capsule or multiple displays, the panel could open at the right edge of the screen rather than below the menu bar item. Detail-level resizing also uses the screen's visible frame rather than the status item rect.

## Prism 1.4.0 — 2026-12-29

- **All mounted volumes:** the Disk page now lists every browsable mounted volume — the boot volume, external SSD/HDD/NVMe volumes under `/Volumes`, and mounted network/NAS shares — with drive icon, filesystem, Boot/External/Network type, used percentage, free-of-total space and a usage bar. The list scrolls when more than five volumes are mounted (four in Minimal mode).
- The read/write activity chart (sum of all block storage), SMART status and detailed storage metrics stay below the volume list.

## Prism 1.3.0 — 2026-12-29

- **Temperature list:** the Detailed Sensors page now leads with an iStat-style temperature list with a mini ring gauge per row: Airflow, per-core CPU Efficiency/Performance sensors (curated SMC key groups per Apple Silicon family), Graphics, Apple SSD, Memory, Wi-Fi and Battery whenever the hardware exposes them. Only live sensors become rows, so a 12-core M4 Max shows 12 Performance Core rows while a base M4 shows fewer.
- **Compact fan cards:** RPM, target/range summary, range bar and Auto / Quiet / Balanced / Max controls sit below the temperature list.

## Prism 1.2.0 — 2026-12-29

- **Menu bar themes:** Settings → Appearance now offers four capsule themes: **Glass** (the default adaptive frosted capsule), **OLED** (a near-black capsule with a hairline rim that blends into a black OLED menu bar), **Graphite** (an opaque dark capsule) and **Bare** (no capsule; text and sparklines follow the menu bar's own colour). Themes apply immediately to every module, label and graph combination.

## Prism 1.1.2 — 2026-12-29

- **Fan control fixed on M4 Macs:** the helper now probes both `F0Md`/`F0md` mode keys, runs as a persistent root daemon with an open SMC connection over a user-only socket, performs the `Ftst` unlock/poll sequence, and restores automatic mode on quit or disconnect. Successful status is shown in green.
- **Power data works out of the box:** bundled `macmon` 0.13.0 (MIT, Apple Silicon) supplies CPU/GPU/ANE/RAM power, P/E/GPU clocks and activity without requiring Homebrew. The SMC fallback now reads per-die `PZD1..PZD9` DRAM rails and `PD0R` DC-in.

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
