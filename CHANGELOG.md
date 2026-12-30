# Changelog

## Prism 1.7.0 — 2026-12-30

- **macmon removed — native in-process power sampling:** the bundled `macmon` CLI and its short-lived child process are gone. A small C shim (`src/mac/power_shim.c`) reads IOReport Energy Model / macOS 27 AppleCLPC counters (`CPU Energy`, `GPU Energy`, `ANE`, `DRAM`, `DCS`, `Package Energy`) and CPU/GPU performance-state residency directly in-process; Blood (`src/collect/power.blood`) schedules the 15 s sample, merges the SMC `PSTR`/`PD0R`/`PZD` rails, and supplies the existing SMC fallback on Intel/unsupported systems. No binary is bundled, no JSON pipe is parsed, and no macmon process is ever spawned. IOReport sampling and the macOS 27 CLPC report table are derived from macmon 0.13.0 (MIT, see `THIRD_PARTY_NOTICES.md`).
- **Much lower idle CPU and no periodic spikes:** when the panel, hover card and battery report are closed, Prism sends a compact menu-bar snapshot (only the values/histories the status item needs) instead of encoding, parsing and applying the entire 13-page snapshot every second. Page-only collectors (detailed SMC temperature rows, fans, UPS, interfaces, external drive temperatures, NVMe health) and the weather/SMART/public-IP/Bluetooth probes refresh immediately when a surface opens and then stay live while it is open; core CPU/memory/disk/network histories stay continuous at 1 Hz. The hover timer is 60 ms only near the status item and 250 ms otherwise (with a tracking area that switches immediately on entry), the menu-bar image is pre-rendered once per update instead of being redrawn lazily by AppKit, and the SMC temperature summary caches the live Tp/Te/Tg key set and reads a representative subset on each 10 s refresh (~6 ms instead of ~35 ms).
- **Accurate CPU temperature summary:** the SMC summary ignores parked sentinel values (-4/0/2.5/4 °C) and only averages live 10–125 °C readings.
- **Benchmark (M4 Max, macOS 27.4, fresh defaults, 60 s idle, same run):** Prism 1.6.0 averaged **2.49% combined CPU** (1.65% parent + 0.85% macmon child), p95 **12.94%** and max **15.43%** at **22.7 wakeups/s**; Prism 1.7.0 averages **1.48% CPU** with **zero child processes**, p95 **2.36%** and max **2.61%** at **11.2 wakeups/s**. With the panel open: 2.44% → 1.75% combined CPU and 23.9 → 10.4 wakeups/s. Physical footprint is unchanged (~55 MB); RSS is ~115 MB (shared IOReport pages). The in-process power sample costs ~8.4 ms per 15 s (~0.06% CPU) versus ~0.09 s CPU + 17.5 MB peak RSS per macmon spawn.
- **Tests:** 48 Blood unit tests and 41 native self-checks pass on both arm64 and x86_64 (including compact status snapshot/menu-bar bridge, surface state reporting, power conversion and fallback tests).

## Prism 1.6.0 — 2026-12-30

- **Much lower idle CPU and no periodic stalls:** the process collector now reads the whole table in one `KERN_PROC_ALL` sysctl plus one `proc_pidinfo(PROC_PIDTASKINFO)` per PID and decodes compact 96-byte records — about 0.4 ms for ~700 processes instead of ~20 ms — and the 1 Hz snapshot path keeps only the cached top-5 CPU and memory rows. SystemConfiguration interface/VPN metadata is cached for 5 minutes (refreshed early for a newly appeared active adapter or VPN tunnel), cutting the ~40 ms SystemConfiguration scan that caused a CPU spike every 10 seconds to ~0.06 ms warm, and `NET_RT_IFLIST2` interface names are mapped through a small index→name cache instead of calling `if_indextoname` every tick (~1.3 ms → ~0.06 ms). Idle CPU measured over 60 s drops from ~3.3% to ~2.1% average on the M4 Max test machine.
- **Lighter UI loop:** the 60 ms hover timer returns immediately while the card is closed and the pointer is away from every menu bar, and the status-item accessibility label is only reassigned when its text actually changes, avoiding needless AppKit replicant updates.
- **Fixed: update checks on larger GitHub responses.** The update probe previously tried to parse the GitHub release JSON as soon as `tag_name` appeared in the first pipe read, which could feed a truncated document to the parser and end in a spurious “Couldn’t check for updates” error. It now drains all available curl output, waits for a complete decodable response, and retries on the next poll until curl finishes or the timeout fires.
- **Airflow on M4 Mac mini (and similar Macs):** when none of the dedicated `TaF*`/`TaR*` airflow keys are live, the Sensors list falls back to the ambient `Ta0p` SMC sensor and shows it as the Airflow row; Macs with dedicated airflow sensors keep their original average.
- **Power page: duplicate “All” row removed.** macmon’s deprecated `all_power` alias mirrors chip power, producing a second total that could look smaller than “System” (the SMC total). The Power page now lists CPU, GPU, ANE, System and RAM only (ring = Chip power); the Sensors footer and Power detail grid replace the duplicate cell with RAM and Chip power.
- **Disk storage display fixes:** sizes on the Disk page now use decimal units (1000-based, matching Finder, `diskutil` and `system_profiler`), and the boot-volume row explicitly labels its percentage as the **APFS container**. The Disk totals and detailed storage grid follow the same decimal formatting.
- **NVMe SSD health on the Disk page:** reads the NVMe SMART health log in-process for internal and external NVMe SSDs (Apple SSD AP1024Z verified live) and adds an NVMe HEALTH card — life left, percentage used, TB written and read — with available spare and critical-warning information in the tooltip and warning colours for wear/spare thresholds. The Disk page grows dynamically to fit the rows in both detail levels.
- **Sleep time next to uptime:** the shim reports time spent asleep since boot via `mach_continuous_time() - mach_absolute_time()` (scaled by the timebase). The hover card, Overview footer and Dashboard show “Up … · sleep …” when the Mac has slept, and the About dialog shows full “Uptime … · awake … · sleep …”.
- **No hover card while the menu bar item is collapsed into overflow:** the status-item frame is only used when the button window is actually visible in a menu bar (`occlusionState` + on-screen menu-bar frame check). When macOS collapses Prism into the overflow, the hover card stays closed instead of opening over another app’s menus, and closes if the item disappears while the card is open.
- **Update checks retry after failure:** only a successful update check counts toward the 24-hour interval, so a transient network/API error is retried on the next launch instead of being suppressed for a day.
- **SMART status robustness:** the SMART probe waits for a complete `SMART Status:` line (newline-terminated) instead of accepting a substring, so a split pipe read can no longer parse a truncated status.
- **Process-table safety:** `kinfo_proc` field offsets are verified at compile time against the Blood decoder constants, and the `KERN_PROC_ALL` buffer keeps 25% headroom for process-table growth.
- **Tests:** 47 Blood unit tests (including compact process-record decoding, update parser complete/partial reads and SMART line completeness) and 39 native self-checks on both arm64 and x86_64 — covering decimal storage/NVMe health rows, the Power row cleanup, hidden-window/sleep formatting and the compact process table feeding top CPU/memory rows.

## Prism 1.5.0 — 2026-12-30

- **Grouped, collapsible temperature list:** Detailed Sensors now organises temperatures into CPU, GPU, Storage, Memory, Wi-Fi, Airflow, Battery and Other categories, each with a small coloured SF Symbol icon. Multi-sensor groups — such as 16 CPU cores or an Apple SSD plus external SMART drives — collapse into a single summary row with the sensor count, average temperature and ring gauge; clicking a group header expands or collapses the indented sensor rows and remembers the choice. A hit-test fix ensures header clicks always register, single-sensor categories keep their icon inline, and the Sensors page and panel resize live as groups open and close.
- **External SMART SSD temperatures:** the temperature list adds a row for each externally connected SMART-capable SSD (USB/Thunderbolt ATA SMART bridges such as the Samsung T5 and external NVMe), read in-process through the public IOKit ATA/NVMe SMART plugin interfaces with no `smartctl` or subprocess. Rows use the drive’s vendor/product name, appear before the battery row, refresh every 10 s, and skip drives that report no temperature; non-SSD, non-SMART and internal Apple SSD devices are not duplicated.
- **Resilient, dynamic per-core temperatures:** the Detailed Sensors list follows the Mac’s reported logical P/E core counts (`hw.perflevel0/1.logicalcpu`), spreading shared sensor groups across cores where Apple exposes fewer sensors than cores, up to 64 rows. M4 P-core SMC keys that briefly park at sentinel values now keep their row with the last good value and retry the SMC read after 1 s instead of dropping rows until the next cycle.
- **Battery report window:** clicking the battery card (or its info glyph) on the Battery page opens a dedicated live report rendered from the system battery controller and IOPowerSources: charge now, full-charge and design capacity, cycle and design-cycle counts, condition and health rating, voltage, current, signed power, temperature, time remaining/to full, state, power source, energy mode, serial number, manufacture date and age, battery controller, and the connected adapter’s name, wattage and output. Missing fields show “—”.
- **Network interfaces list:** the Network page adds an INTERFACES card listing the active adapters — Ethernet, Wi-Fi, USB LAN, Thunderbolt Bridge and active VPN tunnels such as Tailscale — with friendly SystemConfiguration names, BSD name, type icon and primary IPv4/IPv6 address. Collected in-process every 10 s with no subprocess, and the Network page grows to fit the list in both detail levels.
- **UPS support on the Power page:** USB/HID UPS devices reported through IOPowerSources now appear in a dedicated UPS card with device name, line voltage, charge bar, state (On AC / Charging / On battery), runtime, current and the Mac’s DC-in/adapter readings. The minimal Power page expands and scrolls to include the card when a UPS is attached.
- **Flexible panel window:** the panel grows dynamically to fit the current page’s content while it fits on screen, anchored under the menu bar, and only scrolls beyond that. The Disk page now shows every mounted volume (up to 32) in one list with the activity chart and storage details below; tall Sensors and UPS-equipped minimal Power pages expand instead of clipping.
- **Fast interface motion:** the main panel fades and settles 6 px from the menu bar in 180 ms (120 ms close), the hover card appears in 140 ms (100 ms close), and page switches crossfade in 140 ms with a strong ease-out curve. Reduce Motion keeps the fades and drops positional movement.
- **About & bundle metadata:** the About dialog now credits Balázs Rosta with a clickable **@rbalazs_** link to X (`https://x.com/rbalazs_`) plus the build/licence line, and the app bundle carries complete version metadata so Finder and Spotlight display the version number.
- **Stuck tooltip fixed:** removed the dynamically reassigned native status-item tooltip that could stay attached to and follow the pointer. The hover statistics card remains the detailed readout, and the status item’s accessibility label keeps the live summary.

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
