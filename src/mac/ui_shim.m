// Prism UI bridge — AppKit status item, popover panel and custom-drawn views.
// Blood sends one JSON snapshot; this file lays it out, localizes labels and
// reports user actions back through a single integer event channel.
#import <AppKit/AppKit.h>
#import <QuartzCore/QuartzCore.h>
#import <ServiceManagement/ServiceManagement.h>
#import <UserNotifications/UserNotifications.h>
#include <errno.h>
#include <math.h>
#include <sys/socket.h>
#include <sys/un.h>
#include <unistd.h>
#include <signal.h>
#include <stdint.h>
#include <stddef.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <strings.h>

int prism_weather_site(char *out, size_t cap);
int prism_hidden_pages_mask(void);
int prism_rule_settings(char *out, size_t cap);

#pragma mark - Localization

static BOOL PZIsHungarian(void);

static NSDictionary<NSString *, NSString *> *PZStrings(void) {
    static NSDictionary<NSString *, NSString *> *en = nil;
    static NSDictionary<NSString *, NSString *> *hu = nil;
    static dispatch_once_t once;
    dispatch_once(&once, ^{
        en = @{
            @"overview": @"Overview", @"dashboard": @"Dashboard", @"cpu": @"CPU", @"memory": @"Memory", @"disk": @"Disk",
            @"user": @"User", @"bat.short": @"BAT",
            @"available.format": @"%@ available", @"remaining.format": @"%@ remaining",
            @"hover.sensors": @"Temperature & Power", @"hover.cpu.temp": @"CPU temp", @"hover.gpu.temp": @"GPU temp",
            @"hover.fans": @"Fans", @"hover.chip": @"Chip power", @"hover.cpu.freq": @"CPU clock",
            @"hover.gpu.freq": @"GPU clock", @"hover.gpu.util": @"GPU usage", @"hover.vram": @"VRAM",
            @"hover.load": @"Load", @"hover.procs.cpu": @"Top CPU", @"hover.procs.mem": @"Top memory",
            @"network": @"Network", @"gpu": @"GPU", @"battery": @"Battery", @"sensors": @"Sensors",
            @"power": @"Power",
            @"load.average": @"LOAD AVERAGE", @"cores": @"CORES", @"cores.value": @"%lu cores",
            @"cores.split": @"%luP + %luE", @"pcores": @"P-cores", @"ecores": @"E-cores",
            @"cpu.history": @"CPU USAGE — LAST 60 s", @"percore": @"PER-CORE USAGE",
            @"top.cpu": @"TOP PROCESSES BY CPU", @"top.memory": @"TOP PROCESSES BY MEMORY",
            @"used": @"Used", @"of": @"of %@", @"memory.breakdown": @"MEMORY BREAKDOWN",
            @"memory.history": @"MEMORY USED — LAST 60 s", @"swap": @"Swap", @"swap.used": @"Swap used",
            @"app": @"App", @"wired": @"Wired", @"compressed": @"Compressed", @"cached": @"Cached",
            @"free": @"Free", @"pressure": @"Pressure", @"pressure.normal": @"Normal",
            @"pressure.warning": @"Warning", @"pressure.critical": @"Critical",
            @"capacity": @"CAPACITY", @"free.of": @"%@ free of %@", @"used.bytes": @"Used %@",
            @"free.bytes": @"Free %@", @"disk.activity": @"DISK ACTIVITY", @"read": @"Read", @"write": @"Write",
            @"disk.volumes": @"VOLUMES", @"disk.kind.boot": @"Boot", @"disk.kind.container": @"APFS container",
            @"disk.kind.external": @"External", @"disk.kind.network": @"Network",
            @"nvme.health": @"NVME HEALTH", @"nvme.internal": @"Internal", @"nvme.external": @"External",
            @"nvme.used_fmt": @"%d%% used", @"nvme.life_fmt": @"%d%% life left",
            @"nvme.written": @"Written", @"nvme.read": @"Read",
            @"nvme.written_fmt": @"%@ written", @"nvme.read_fmt": @"%@ read",
            @"nvme.spare_fmt": @"Spare %d%%", @"nvme.critical_fmt": @"Critical warning 0x%02X",
            @"disk.history": @"READ / WRITE — LAST 60 s", @"io.totals": @"I/O TOTALS",
            @"read.total": @"Read since launch", @"write.total": @"Written since launch",
            @"capacity.total": @"Capacity", @"available": @"Available",
            @"network.bandwidth": @"BANDWIDTH — LAST 60 s", @"download": @"Download", @"upload": @"Upload",
            @"network.details": @"CONNECTION", @"ip.address": @"IP address", @"interfaces": @"Interfaces",
            @"net.ifaces": @"Network interfaces", @"net.noifaces": @"No active network interfaces",
            @"net.noip": @"No IP", @"net.type.ethernet": @"Ethernet", @"net.type.wifi": @"Wi-Fi",
            @"net.type.vpn": @"VPN", @"net.type.bridge": @"Bridge",
            @"interfaces.value": @"%d active", @"received.total": @"Received since boot",
            @"sent.total": @"Sent since boot",
            @"gpu.renderer": @"Renderer", @"gpu.tiler": @"Tiler", @"gpu.temp": @"Temperature",
            @"gpu.freq": @"Frequency", @"gpu.history": @"GPU USAGE — LAST 60 s",
            @"gpu.memory": @"GPU MEMORY", @"gpu.inuse": @"In use", @"gpu.allocated": @"Allocated",
            @"gpu.unavailable": @"No GPU accelerator found",
            @"gpu.unavailable.sub": @"IOAccelerator did not report performance statistics.",
            @"battery.charging": @"Charging", @"battery.charged": @"Charged",
            @"battery.ac": @"On AC power", @"battery.discharging": @"Discharging",
            @"battery.unknown": @"Battery", @"battery.history": @"BATTERY LEVEL — LAST 60 s",
            @"battery.details": @"BATTERY DETAILS", @"time.remaining": @"Time remaining", @"time.full": @"Time to full",
            @"battery.power": @"Battery power", @"battery.power.short": @"Power %@",
            @"battery.temperature": @"Battery temperature", @"battery.capacity": @"Capacity (full / design)",
            @"battery.energy": @"Energy mode", @"battery.energy.auto": @"Automatic", @"battery.energy.low": @"Low Power",
            @"battery.condition.normal": @"Normal", @"battery.condition.service": @"Service",
            @"battery.remaining.fmt": @"%@ remaining", @"battery.tofull.fmt": @"%@ to full",
            @"battery.acpower": @"AC Power", @"battery.battpower": @"Battery Power",
            @"health": @"Health", @"cycles": @"Cycle count", @"source": @"Power source",
            @"state": @"State", @"battery.none": @"Running on AC power",
            @"battery.none.sub": @"No battery was detected on this Mac.",
            @"battery.report": @"Battery report", @"battery.report.open": @"Open battery report",
            @"battery.report.summary": @"Charge & health", @"battery.report.electrical": @"Electrical",
            @"battery.report.identity": @"Battery identity", @"battery.report.charger": @"Charger",
            @"battery.report.footer": @"Live data from the system battery controller",
            @"battery.charge.current": @"Charge now", @"battery.full_charge": @"Full charge capacity",
            @"battery.design_capacity": @"Design capacity", @"battery.condition": @"Condition",
            @"battery.health_rating": @"Health rating", @"battery.health.good": @"Good",
            @"battery.health.fair": @"Fair", @"battery.health.poor": @"Poor",
            @"battery.voltage": @"Voltage", @"battery.current": @"Current", @"battery.time": @"Time",
            @"battery.serial": @"Serial number", @"battery.manufacture": @"Manufacture date",
            @"battery.age": @"Age", @"battery.age.days": @"%d days", @"battery.controller": @"Controller",
            @"battery.design_cycles": @"Design cycle count", @"battery.adapter": @"Adapter",
            @"battery.adapter_power": @"Adapter power", @"battery.adapter_output": @"Output",
            @"battery.charger.status": @"Charger status", @"battery.connected": @"Connected",
            @"battery.charger.none": @"Not connected",
            @"battery.power.metric": @"Power", @"battery.temperature.metric": @"Temperature",
            @"battery.state.metric": @"State", @"battery.source.metric": @"Source",
            @"battery.charge.ring": @"Charge",
            @"temps": @"TEMPERATURES", @"cpu.avg": @"CPU average", @"gpu.avg": @"GPU average",
            @"sensor.cpue": @"CPU Efficiency Core %d", @"sensor.cpup": @"CPU Performance Core %d",
            @"sensor.gpu": @"Graphics", @"sensor.ssd": @"Apple SSD", @"sensor.ssd.external": @"External SSD", @"sensor.memory": @"Memory",
            @"sensor.cat.cpu": @"CPU", @"sensor.cat.gpu": @"GPU", @"sensor.cat.storage": @"Storage",
            @"sensor.cat.memory": @"Memory", @"sensor.cat.wifi": @"Wi-Fi", @"sensor.cat.airflow": @"Airflow",
            @"sensor.cat.battery": @"Battery", @"sensor.cat.other": @"Other",
            @"sensor.avg": @"avg", @"sensor.group.show": @"Show %@", @"sensor.group.hide": @"Hide %@",
            @"sensor.airflow": @"Airflow", @"sensor.wifi": @"Wi-Fi", @"sensor.battery": @"Battery",
            @"fans": @"FAN %d", @"fan.actual": @"%d RPM", @"fan.target": @"Target %d RPM",
            @"fan.range": @"Range %d–%d RPM", @"fan.auto": @"Auto", @"fan.quiet": @"Quiet",
            @"fan.balanced": @"Balanced", @"fan.max": @"Max",
            @"fan.ready": @"Fan control is ready", @"fan.updated": @"Fan target updated",
            @"fan.speed": @"Fan speed", @"fan.safe.hint": @"Manual fan speed — minimum 20% for safety",
            @"fan.write_failed": @"Fan control is not supported on this Mac",
            @"fan.unsupported": @"SMC is not available", @"fan.no_sensor": @"No fan sensors found",
            @"fan.auth_needed": @"Administrator permission is needed to change fans",
            @"fan.range_unknown": @"Fan range is unknown — nothing was written",
            @"power.ok": @"Power data from native sensors", @"power.waiting": @"Sampling power…",
            @"power.idle": @"Waiting for first power sample", @"power.unavailable": @"Power sensors unavailable",
            @"power.empty.body": @"IOReport power counters are not available on this Mac.",
            @"power.chip": @"CHIP POWER", @"power.clock": @"CLOCK & ACTIVITY", @"sys.short": @"Sys", @"total": @"Total",
            @"power.history": @"CHIP POWER — LAST 60 s", @"system": @"System",
            @"ups": @"UPS", @"ups.voltage": @"Voltage", @"ups.charge": @"Charge",
            @"ups.runtime": @"Runtime", @"ups.current": @"Current",
            @"ups.status.online": @"On AC", @"ups.status.charging": @"Charging",
            @"ups.status.battery": @"On battery",
            @"cpu.active": @"CPU active", @"gpu.active": @"GPU active",
            @"uptime": @"Up %@", @"updated": @"Updated", @"paused": @"Paused",
            @"loading": @"Waiting for first sample…",
            @"pause": @"Pause monitoring", @"resume": @"Resume monitoring", @"refresh": @"Refresh now",
            @"settings": @"Settings", @"quit": @"Quit Prism", @"about": @"About Prism",
            @"appearance": @"Appearance", @"appearance.system": @"System", @"appearance.light": @"Light",
            @"appearance.dark": @"Dark", @"temperature": @"Temperature", @"celsius": @"Celsius (°C)",
            @"fahrenheit": @"Fahrenheit (°F)", @"login": @"Launch at Login", @"refresh.menu": @"Refresh Now",
            @"pause.menu": @"Pause Monitoring", @"resume.menu": @"Resume Monitoring",
            @"about.body": @"Prism %@ — a fast menu-bar system monitor.\nCPU, memory, disk, network, GPU, power, battery and sensors.",
            @"about.uptime": @"Uptime %@ · awake %@ · sleep %@",
            @"uptime.sleep": @"Up %@ · sleep %@", @"sleep": @"sleep",
            @"about.created": @"Created by", @"about.built": @"Built with Blood · AppKit · Liquid Glass · MIT License",
            @"no.processes": @"No process data", @"ane": @"ANE", @"of.one": @"of %@", @"unit.cores": @"cores",
            @"no.data": @"No data", @"power.unavailable.short": @"No data",
            @"power.waiting.short": @"Waiting…", @"power.idle.short": @"Waiting…", @"power.ok.short": @"IOReport",
            @"fan.readonly.hint": @"Fan control is read-only in the SMC endpoint.",
            @"hist.loading": @"Collecting samples…",

            @"weather": @"Weather", @"weather.current": @"Weather", @"weather.conditions": @"CONDITIONS",
            @"feels.like": @"Feels like %@", @"high.low": @"High %@ · Low %@", @"wind": @"Wind",
            @"humidity": @"Humidity", @"weather.pressure": @"Pressure", @"cloud.cover": @"Cloud cover",
            @"precipitation": @"Precipitation", @"rain.chance": @"Rain chance", @"sun.moon": @"SUN & MOON",
            @"sunrise": @"Sunrise", @"sunset": @"Sunset", @"moon": @"Moon", @"moon.illum": @"%@ illuminated",
            @"weather.unavailable": @"Weather unavailable", @"weather.idle": @"Waiting for weather data",
            @"weather.loading": @"Fetching forecast…", @"weather.error": @"Could not fetch the forecast",
            @"weather.stale": @"Showing last forecast", @"weather.ok": @"Open-Meteo",
            @"wmo.clear": @"Clear sky", @"wmo.partly": @"Partly cloudy", @"wmo.overcast": @"Overcast",
            @"wmo.fog": @"Fog", @"wmo.drizzle": @"Drizzle", @"wmo.rain": @"Rain", @"wmo.snow": @"Snow",
            @"wmo.showers": @"Rain showers", @"wmo.snow_showers": @"Snow showers", @"wmo.storm": @"Thunderstorm",
            @"wmo.unknown": @"Unknown conditions",
            @"moon.new": @"New moon", @"moon.waxing_crescent": @"Waxing crescent", @"moon.first_quarter": @"First quarter",
            @"moon.waxing_gibbous": @"Waxing gibbous", @"moon.full": @"Full moon", @"moon.waning_gibbous": @"Waning gibbous",
            @"moon.last_quarter": @"Last quarter", @"moon.waning_crescent": @"Waning crescent",
            @"clock": @"Clock", @"date.time": @"DATE & TIME", @"world.clocks": @"WORLD CLOCKS", @"calendar": @"CALENDAR",
            @"city.london": @"London", @"city.newyork": @"New York", @"city.losangeles": @"Los Angeles",
            @"city.tokyo": @"Tokyo", @"city.sydney": @"Sydney",
            @"rules": @"Alerts", @"alerts.rules": @"ALERTS & RULES",
            @"alerts.sub": @"An alert fires when a metric stays past its limit. Toggle any rule off below; each has a five-minute cooldown.",
            @"rule.cpu": @"CPU usage", @"rule.cpu.desc": @"Above 90% for 10 seconds",
            @"rule.memory": @"Memory pressure", @"rule.memory.desc": @"Warning or critical for 10 seconds",
            @"rule.disk": @"Disk space", @"rule.disk.desc": @"Less than 8% free for 30 seconds",
            @"rule.battery": @"Battery level", @"rule.battery.desc": @"Below 20% while discharging for 30 seconds",
            @"rule.temperature": @"Temperature", @"rule.temperature.desc": @"95 °C or higher for 10 seconds",
            @"rule.ok": @"OK", @"rule.active": @"Over limit", @"rule.off": @"Off", @"rule.toggle.hint": @"Enable or disable this rule", @"rule.value.free": @"%@ free",
            @"alerts.enable": @"Enable Alerts",
            @"notify.cpu.title": @"High CPU usage", @"notify.cpu.body": @"CPU usage is %@.",
            @"notify.memory.title": @"Memory pressure", @"notify.memory.body": @"Memory pressure is %@.",
            @"notify.disk.title": @"Low disk space", @"notify.disk.body": @"%@ free on the boot volume.",
            @"notify.battery.title": @"Low battery", @"notify.battery.body": @"%@ remaining.",
            @"notify.temp.title": @"High temperature", @"notify.temp.body": @"Sensor reading is %@.",
            @"smart": @"SMART", @"smart.verified": @"Verified", @"smart.failing": @"Failing",
            @"smart.not_supported": @"Not supported", @"smart.unknown": @"Unknown", @"smart.checking": @"Checking…",
            @"smart.unavailable": @"Unavailable",
            @"bt.accessories": @"BLUETOOTH ACCESSORIES", @"bt.none": @"No Bluetooth accessories with a battery",
            @"weather.next.hours": @"NEXT HOURS", @"weather.next.days": @"NEXT DAYS", @"forecast": @"FORECAST",
            @"public.ip": @"Public IP", @"ping": @"Latency", @"connection": @"Internet",
            @"net.online": @"Online", @"net.offline": @"Offline", @"net.checking": @"Checking…",
            @"net.stale": @"Last known (offline)", @"city.budapest": @"Budapest",
            @"alerts.sub.fmt": @"An alert fires when a metric stays past its limit. Toggle any rule below. Cooldown: %@ minutes.",
            @"rule.cpu.desc.fmt": @"Above %@ for %llu s", @"rule.mem.desc.fmt": @"Warning or critical for %llu s",
            @"rule.disk.desc.fmt": @"Less than %@ free for %llu s", @"rule.bat.desc.fmt": @"Below %@ while discharging for %llu s",
            @"rule.temp.desc.fmt": @"%@ or higher for %llu s",
            @"weather.location": @"Weather Location", @"weather.custom.menu": @"Custom Location…", @"weather.custom.title": @"Weather Location", @"weather.custom.hint": @"Enter a city name (e.g. Szeged) or coordinates (lat, lon).", @"weather.custom.placeholder": @"City or 47.4979, 19.0402", @"common.ok": @"OK", @"common.cancel": @"Cancel", @"pages": @"Pages", @"rules.menu": @"Rules",
            @"rule.thr.cpu": @"CPU threshold", @"rule.thr.disk": @"Disk free threshold",
            @"rule.thr.battery": @"Battery threshold", @"rule.thr.temp": @"Temperature threshold",
            @"rule.thr.cooldown": @"Cooldown", @"rule.minutes": @"%d min", @"menubar": @"Menu Bar",
            @"menubar.mod.cpu": @"CPU", @"menubar.mod.memory": @"Memory", @"menubar.mod.disk": @"Disk",
            @"menubar.mod.network": @"Network", @"menubar.mod.sensors": @"Temperature", @"menubar.mod.gpu": @"GPU",
            @"menubar.mod.battery": @"Battery", @"menubar.mod.power": @"Power",
            @"menubar.labels": @"Show Labels", @"menubar.graphs": @"Show Graphs",
            @"menubar.showall": @"Show All Modules", @"menubar.reset": @"Reset to Default",
            @"menubar.theme": @"Menu Bar Theme", @"menubar.theme.glass": @"Glass", @"menubar.theme.oled": @"OLED",
            @"menubar.theme.graphite": @"Graphite", @"menubar.theme.bare": @"Bare",
            @"sensors.extra": @"POWER & CLOCKS", @"sensors.pcores": @"P-cores", @"sensors.ecores": @"E-cores",
            @"sensors.gpuclock": @"GPU clock", @"sensors.cpuactive": @"CPU active", @"sensors.gpuactive": @"GPU active",
            @"sensors.allpower": @"Chip power", @"all": @"All", @"ram": @"RAM",
            @"detail.mode": @"Detail level", @"detail.detailed": @"Detailed", @"detail.minimal": @"Minimal",
            @"detail.cap.overview": @"SYSTEM DETAILS", @"detail.cap.dashboard": @"SENSORS & PROCESSES",
            @"detail.cap.cpu": @"CPU DETAILS", @"detail.cap.memory": @"MEMORY DETAILS",
            @"detail.cap.disk": @"STORAGE DETAILS", @"detail.cap.network": @"NETWORK DETAILS",
            @"detail.cap.gpu": @"GPU DETAILS", @"detail.cap.battery": @"BATTERY TREND",
            @"detail.cap.sensors": @"THERMAL & POWER", @"detail.cap.power": @"POWER DETAILS",
            @"detail.cap.weather": @"WEATHER DETAILS", @"detail.cap.clock": @"TIME DETAILS",
            @"detail.cap.rules": @"RULE SUMMARY",
            @"detail.topcpu": @"Top CPU", @"detail.topmem": @"Top memory", @"detail.uptime": @"Uptime",
            @"detail.peakread": @"Read peak", @"detail.peakwrite": @"Write peak",
            @"detail.peakdown": @"Peak down", @"detail.peakup": @"Peak up",
            @"detail.device": @"Device", @"detail.metal": @"Metal", @"detail.min60": @"Min 60 s",
            @"detail.max60": @"Max 60 s", @"detail.avg60": @"Avg 60 s", @"detail.fan1": @"Fan 1", @"detail.fan2": @"Fan 2",
            @"detail.syspower": @"System power", @"detail.allpower": @"All power",
            @"detail.feels": @"Feels like", @"detail.sunrise": @"Sunrise", @"detail.sunset": @"Sunset",
            @"detail.timezone": @"Time zone", @"detail.utcoffset": @"UTC offset", @"detail.utctime": @"UTC time",
            @"detail.week": @"Week", @"detail.dayyear": @"Day of year", @"detail.locale": @"Locale",
            @"detail.epoch": @"Unix time", @"detail.weekday": @"Weekday",
            @"detail.active": @"Active", @"detail.enabled": @"Enabled", @"detail.alerts": @"Alerts",
            @"detail.on": @"On", @"detail.off": @"Off",
            @"detail.dcpower": @"DC-in power", @"detail.adapter": @"Adapter V/A",
            @"smc.sensors": @"SMC TEMPERATURES", @"power.system": @"System total power",
            @"power.system.history": @"SYSTEM POWER — LAST 60 s",
            @"temps.no.smc": @"No temperature sensors available",
            @"support.menu": @"Support Prism on Ko-fi…",
            @"updates.menu": @"Updates", @"update.check": @"Check for Updates…", @"update.auto": @"Check Automatically",
            @"changelog": @"Changelog", @"changelog.kicker": @"CHANGELOG", @"changelog.title": @"What’s new",
            @"changelog.sub": @"Prism %@", @"changelog.open": @"Open on GitHub",
            @"update.kicker": @"UPDATE AVAILABLE", @"update.kicker.latest": @"UP TO DATE",
            @"update.kicker.checking": @"CHECKING FOR UPDATES", @"update.kicker.error": @"UPDATE CHECK FAILED",
            @"update.kicker.changelog": @"CHANGELOG",
            @"update.checking": @"Checking for Updates…", @"update.checking.sub": @"Contacting GitHub…",
            @"update.checking.body": @"Looking for the latest Prism release.",
            @"update.available.sub.fmt": @"Installed %@ · Latest release from GitHub",
            @"update.up_to_date.title": @"Prism %@", @"update.up_to_date.body": @"You’re running the latest version.",
            @"update.error.title": @"Couldn’t check for updates", @"update.error.sub": @"GitHub was not reachable",
            @"update.error.body": @"Check your internet connection and try again.",
            @"update.release_notes": @"RELEASE NOTES", @"update.download": @"Download",
            @"update.later": @"Later", @"update.close": @"Close",
        };
        hu = @{
            @"overview": @"Áttekintés", @"dashboard": @"Műszerfal", @"cpu": @"CPU", @"memory": @"Memória", @"disk": @"Lemez",
            @"user": @"Felhasználó", @"bat.short": @"AKK",
            @"available.format": @"%@ elérhető", @"remaining.format": @"%@ hátralévő",
            @"hover.sensors": @"Hőmérséklet és energia", @"hover.cpu.temp": @"CPU hőm.", @"hover.gpu.temp": @"GPU hőm.",
            @"hover.fans": @"Ventilátorok", @"hover.chip": @"Chip energia", @"hover.cpu.freq": @"CPU órajel",
            @"hover.gpu.freq": @"GPU órajel", @"hover.gpu.util": @"GPU használat", @"hover.vram": @"VRAM",
            @"hover.load": @"Terhelés", @"hover.procs.cpu": @"Top CPU", @"hover.procs.mem": @"Top memória",
            @"network": @"Hálózat", @"gpu": @"GPU", @"battery": @"Akkumulátor", @"sensors": @"Érzékelők",
            @"power": @"Energia",
            @"load.average": @"TERHELÉS", @"cores": @"MAGOK", @"cores.value": @"%lu mag",
            @"cores.split": @"%luP + %luE", @"pcores": @"P-magok", @"ecores": @"E-magok",
            @"cpu.history": @"CPU-HASZNÁLAT — UTOLSÓ 60 s", @"percore": @"MAGONKÉNTI HASZNÁLAT",
            @"top.cpu": @"LEGNAGYOBB CPU-FOGYASZTÓK", @"top.memory": @"LEGNAGYOBB MEMÓRIAFOGYASZTÓK",
            @"used": @"Használt", @"of": @"%@ / %@", @"memory.breakdown": @"MEMÓRIA-FELBONTÁS",
            @"memory.history": @"MEMÓRIAHASZNÁLAT — UTOLSÓ 60 s", @"swap": @"Swap", @"swap.used": @"Swap használt",
            @"app": @"App", @"wired": @"Wired", @"compressed": @"Tömörített", @"cached": @"Gyorsítótár",
            @"free": @"Szabad", @"pressure": @"Terhelés", @"pressure.normal": @"Normál",
            @"pressure.warning": @"Figyelmeztetés", @"pressure.critical": @"Kritikus",
            @"capacity": @"KAPACITÁS", @"free.of": @"%@ szabad / %@", @"used.bytes": @"Használt: %@",
            @"free.bytes": @"Szabad: %@", @"disk.activity": @"LEMEZAKTIVITÁS", @"read": @"Olvasás", @"write": @"Írás",
            @"disk.volumes": @"KÖTETEK", @"disk.kind.boot": @"Rendszer", @"disk.kind.container": @"APFS konténer",
            @"disk.kind.external": @"Külső", @"disk.kind.network": @"Hálózat",
            @"nvme.health": @"NVME ÁLLAPOT", @"nvme.internal": @"Belső", @"nvme.external": @"Külső",
            @"nvme.used_fmt": @"%d%% használt", @"nvme.life_fmt": @"%d%% élettartam",
            @"nvme.written": @"Írva", @"nvme.read": @"Olvasva",
            @"nvme.written_fmt": @"%@ írva", @"nvme.read_fmt": @"%@ olvasva",
            @"nvme.spare_fmt": @"Tartalék %d%%", @"nvme.critical_fmt": @"Kritikus figyelmeztetés 0x%02X",
            @"disk.history": @"OLVASÁS / ÍRÁS — UTOLSÓ 60 s", @"io.totals": @"I/O ÖSSZESEN",
            @"read.total": @"Olvasás indulás óta", @"write.total": @"Írás indulás óta",
            @"capacity.total": @"Kapacitás", @"available": @"Elérhető",
            @"network.bandwidth": @"SÁVSZÉLESSÉG — UTOLSÓ 60 s", @"download": @"Letöltés", @"upload": @"Feltöltés",
            @"network.details": @"KAPCSOLAT", @"ip.address": @"IP-cím", @"interfaces": @"Interfészek",
            @"net.ifaces": @"Hálózati interfészek", @"net.noifaces": @"Nincs aktív hálózati interfész",
            @"net.noip": @"Nincs IP", @"net.type.ethernet": @"Ethernet", @"net.type.wifi": @"Wi-Fi",
            @"net.type.vpn": @"VPN", @"net.type.bridge": @"Híd",
            @"interfaces.value": @"%d aktív", @"received.total": @"Fogadva indulás óta",
            @"sent.total": @"Küldve indulás óta",
            @"gpu.renderer": @"Renderer", @"gpu.tiler": @"Tiler", @"gpu.temp": @"Hőmérséklet",
            @"gpu.freq": @"Frekvencia", @"gpu.history": @"GPU-HASZNÁLAT — UTOLSÓ 60 s",
            @"gpu.memory": @"GPU-MEMÓRIA", @"gpu.inuse": @"Használatban", @"gpu.allocated": @"Lefoglalva",
            @"gpu.unavailable": @"Nem található GPU-gyorsító",
            @"gpu.unavailable.sub": @"Az IOAccelerator nem szolgáltatott teljesítményadatokat.",
            @"battery.charging": @"Töltés", @"battery.charged": @"Feltöltve",
            @"battery.ac": @"Hálózatról", @"battery.discharging": @"Merülés",
            @"battery.unknown": @"Akkumulátor", @"battery.history": @"AKKUMULÁTOR — UTOLSÓ 60 s",
            @"battery.details": @"AKKUMULÁTOR RÉSZLETEI", @"time.remaining": @"Hátralévő idő", @"time.full": @"Teljes töltésig",
            @"battery.power": @"Akkumulátor teljesítmény", @"battery.power.short": @"Teljesítmény %@",
            @"battery.temperature": @"Akkumulátor hőmérséklet", @"battery.capacity": @"Kapacitás (teljes / terv.)",
            @"battery.energy": @"Energiamód", @"battery.energy.auto": @"Automatikus", @"battery.energy.low": @"Energiatakarékos",
            @"battery.condition.normal": @"Normál", @"battery.condition.service": @"Szerviz",
            @"battery.remaining.fmt": @"%@ hátra", @"battery.tofull.fmt": @"%@ a teljes töltésig",
            @"battery.acpower": @"Hálózati táp", @"battery.battpower": @"Akkumulátor",
            @"health": @"Állapot", @"cycles": @"Töltési ciklusok", @"source": @"Energiaforrás",
            @"state": @"Töltési állapot", @"battery.none": @"Hálózati tápellátás",
            @"battery.none.sub": @"Ezen a Macen nincs akkumulátor.",
            @"battery.report": @"Akkumulátor-jelentés", @"battery.report.open": @"Akkumulátor-jelentés megnyitása",
            @"battery.report.summary": @"Töltöttség és állapot", @"battery.report.electrical": @"Elektromos adatok",
            @"battery.report.identity": @"Akkumulátor azonosítók", @"battery.report.charger": @"Töltő",
            @"battery.report.footer": @"Élő adatok a rendszer akkumulátor-vezérlőjétől",
            @"battery.charge.current": @"Jelenlegi töltés", @"battery.full_charge": @"Teljes kapacitás",
            @"battery.design_capacity": @"Tervezési kapacitás", @"battery.condition": @"Kondíció",
            @"battery.health_rating": @"Állapot minősítés", @"battery.health.good": @"Jó",
            @"battery.health.fair": @"Közepes", @"battery.health.poor": @"Gyenge",
            @"battery.voltage": @"Feszültség", @"battery.current": @"Áram", @"battery.time": @"Idő",
            @"battery.serial": @"Sorozatszám", @"battery.manufacture": @"Gyártási dátum",
            @"battery.age": @"Életkor", @"battery.age.days": @"%d nap", @"battery.controller": @"Vezérlő",
            @"battery.design_cycles": @"Tervezett ciklusszám", @"battery.adapter": @"Adapter",
            @"battery.adapter_power": @"Adapter teljesítménye", @"battery.adapter_output": @"Kimenet",
            @"battery.charger.status": @"Töltő állapota", @"battery.connected": @"Csatlakozva",
            @"battery.charger.none": @"Nincs csatlakoztatva",
            @"battery.power.metric": @"Teljesítmény", @"battery.temperature.metric": @"Hőmérséklet",
            @"battery.state.metric": @"Állapot", @"battery.source.metric": @"Forrás",
            @"battery.charge.ring": @"Töltés",
            @"temps": @"HŐMÉRSÉKLETEK", @"cpu.avg": @"CPU átlag", @"gpu.avg": @"GPU átlag",
            @"sensor.cpue": @"CPU E-mag %d", @"sensor.cpup": @"CPU P-mag %d",
            @"sensor.gpu": @"Grafika", @"sensor.ssd": @"Apple SSD", @"sensor.ssd.external": @"Külső SSD", @"sensor.memory": @"Memória",
            @"sensor.cat.cpu": @"CPU", @"sensor.cat.gpu": @"GPU", @"sensor.cat.storage": @"Tároló",
            @"sensor.cat.memory": @"Memória", @"sensor.cat.wifi": @"Wi-Fi", @"sensor.cat.airflow": @"Légáram",
            @"sensor.cat.battery": @"Akkumulátor", @"sensor.cat.other": @"Egyéb",
            @"sensor.avg": @"átl.", @"sensor.group.show": @"%@ megjelenítése", @"sensor.group.hide": @"%@ elrejtése",
            @"sensor.airflow": @"Légáram", @"sensor.wifi": @"Wi-Fi", @"sensor.battery": @"Akkumulátor",
            @"fans": @"%d. VENTILÁTOR", @"fan.actual": @"%d RPM", @"fan.target": @"Cél %d RPM",
            @"fan.range": @"Tartomány %d–%d RPM", @"fan.auto": @"Auto", @"fan.quiet": @"Halk",
            @"fan.balanced": @"Közepes", @"fan.max": @"Max",
            @"fan.ready": @"A ventilátorvezérlés kész", @"fan.updated": @"A ventilátor célértéke frissítve",
            @"fan.speed": @"Ventilátorsebesség", @"fan.safe.hint": @"Kézi ventilátorsebesség — biztonsági minimum 20%",
            @"fan.write_failed": @"Ezen a Macen a ventilátorvezérlés nem támogatott",
            @"fan.unsupported": @"Az SMC nem érhető el", @"fan.no_sensor": @"Nem találhatók ventilátorok",
            @"fan.auth_needed": @"A ventilátorok módosításához rendszergazdai engedély kell",
            @"fan.range_unknown": @"A ventilátor tartománya ismeretlen — nem történt írás",
            @"power.ok": @"Energiaadatok natív érzékelőkből", @"power.waiting": @"Energiamérés…",
            @"power.idle": @"Várakozás az első energiamintára", @"power.unavailable": @"Az energiaszenzorok nem elérhetők",
            @"power.empty.body": @"Az IOReport energiaszámlálói nem érhetők el ezen a Macen.",
            @"power.chip": @"CHIP-ENERGIA", @"power.clock": @"ÓRAJEL ÉS AKTIVITÁS", @"sys.short": @"Rendsz.", @"total": @"Összesen",
            @"power.history": @"CHIP-ENERGIA — UTOLSÓ 60 s", @"system": @"Rendszer",
            @"ups": @"UPS", @"ups.voltage": @"Feszültség", @"ups.charge": @"Töltöttség",
            @"ups.runtime": @"Üzemidő", @"ups.current": @"Áram",
            @"ups.status.online": @"Hálózatról", @"ups.status.charging": @"Töltés",
            @"ups.status.battery": @"Akkumulátorról",
            @"cpu.active": @"CPU aktív", @"gpu.active": @"GPU aktív",
            @"uptime": @"Üzemidő: %@", @"updated": @"Frissítve", @"paused": @"Szüneteltetve",
            @"loading": @"Várakozás az első mintára…",
            @"pause": @"Megfigyelés szüneteltetése", @"resume": @"Megfigyelés folytatása", @"refresh": @"Frissítés most",
            @"settings": @"Beállítások", @"quit": @"Prism bezárása", @"about": @"A Prism névjegye",
            @"appearance": @"Megjelenés", @"appearance.system": @"Rendszer", @"appearance.light": @"Világos",
            @"appearance.dark": @"Sötét", @"temperature": @"Hőmérséklet", @"celsius": @"Celsius (°C)",
            @"fahrenheit": @"Fahrenheit (°F)", @"login": @"Indítás bejelentkezéskor", @"refresh.menu": @"Frissítés most",
            @"pause.menu": @"Megfigyelés szüneteltetése", @"resume.menu": @"Megfigyelés folytatása",
            @"about.body": @"Prism %@ — gyors menüsávos rendszerfigyelő.\nCPU, memória, lemez, hálózat, GPU, energia, akkumulátor és érzékelők.",
            @"about.uptime": @"Üzemidő %@ · ébren %@ · alvás %@",
            @"uptime.sleep": @"Üzemidő: %@ · alvás %@", @"sleep": @"alvás",
            @"about.created": @"Készítette", @"about.built": @"Blood · AppKit · Liquid Glass · MIT licenc",
            @"no.processes": @"Nincs folyamatadat", @"ane": @"ANE", @"of.one": @"%@", @"unit.cores": @"mag",
            @"no.data": @"Nincs adat", @"power.unavailable.short": @"Nincs adat",
            @"power.waiting.short": @"Várakozás…", @"power.idle.short": @"Várakozás…", @"power.ok.short": @"IOReport",
            @"fan.readonly.hint": @"Az SMC-végpont csak olvasható.",
            @"hist.loading": @"Minták gyűjtése…",

            @"weather": @"Időjárás", @"weather.current": @"Időjárás", @"weather.conditions": @"KÖRÜLMÉNYEK",
            @"feels.like": @"Hőérzet: %@", @"high.low": @"Max %@ · Min %@", @"wind": @"Szél",
            @"humidity": @"Páratartalom", @"weather.pressure": @"Légnyomás", @"cloud.cover": @"Felhőzet",
            @"precipitation": @"Csapadék", @"rain.chance": @"Eső esélye", @"sun.moon": @"NAP ÉS HOLD",
            @"sunrise": @"Napkelte", @"sunset": @"Napnyugta", @"moon": @"Hold", @"moon.illum": @"%@ megvilágítva",
            @"weather.unavailable": @"Nincs időjárásadat", @"weather.idle": @"Várakozás időjárásadatra",
            @"weather.loading": @"Előrejelzés letöltése…", @"weather.error": @"Nem sikerült letölteni az előrejelzést",
            @"weather.stale": @"Utolsó előrejelzés", @"weather.ok": @"Open-Meteo",
            @"wmo.clear": @"Derült", @"wmo.partly": @"Részben felhős", @"wmo.overcast": @"Borult",
            @"wmo.fog": @"Köd", @"wmo.drizzle": @"Szitálás", @"wmo.rain": @"Eső", @"wmo.snow": @"Hó",
            @"wmo.showers": @"Zápor", @"wmo.snow_showers": @"Hózápor", @"wmo.storm": @"Zivatar",
            @"wmo.unknown": @"Ismeretlen időjárás",
            @"moon.new": @"Újhold", @"moon.waxing_crescent": @"Növő sarló", @"moon.first_quarter": @"Első negyed",
            @"moon.waxing_gibbous": @"Növő domború", @"moon.full": @"Telihold", @"moon.waning_gibbous": @"Fogyó domború",
            @"moon.last_quarter": @"Utolsó negyed", @"moon.waning_crescent": @"Fogyó sarló",
            @"clock": @"Óra", @"date.time": @"DÁTUM ÉS IDŐ", @"world.clocks": @"VILÁGÓRÁK", @"calendar": @"NAPTÁR",
            @"city.london": @"London", @"city.newyork": @"New York", @"city.losangeles": @"Los Angeles",
            @"city.tokyo": @"Tokió", @"city.sydney": @"Sydney",
            @"rules": @"Értesítések", @"alerts.rules": @"ÉRTESÍTÉSEK ÉS SZABÁLYOK",
            @"alerts.sub": @"Az értesítés akkor jön, ha egy érték tartósan átlépi a korlátot. Bármelyik szabály kikapcsolható; szünet: 5 perc.",
            @"rule.cpu": @"CPU-használat", @"rule.cpu.desc": @"90% felett 10 másodpercig",
            @"rule.memory": @"Memórianyomás", @"rule.memory.desc": @"Figyelmeztetés vagy kritikus 10 másodpercig",
            @"rule.disk": @"Lemezhely", @"rule.disk.desc": @"Kevesebb mint 8% szabad 30 másodpercig",
            @"rule.battery": @"Akkumulátor", @"rule.battery.desc": @"20% alatt merülés közben 30 másodpercig",
            @"rule.temperature": @"Hőmérséklet", @"rule.temperature.desc": @"95 °C vagy magasabb 10 másodpercig",
            @"rule.ok": @"Rendben", @"rule.active": @"Korlát felett", @"rule.off": @"Kikapcsolva", @"rule.toggle.hint": @"Szabály be- vagy kikapcsolása", @"rule.value.free": @"%@ szabad",
            @"alerts.enable": @"Értesítések engedélyezése",
            @"notify.cpu.title": @"Magas CPU-használat", @"notify.cpu.body": @"A CPU-használat %@.",
            @"notify.memory.title": @"Memórianyomás", @"notify.memory.body": @"A memórianyomás: %@.",
            @"notify.disk.title": @"Kevés szabad lemezhely", @"notify.disk.body": @"%@ szabad a rendszerköteten.",
            @"notify.battery.title": @"Alacsony akkumulátor", @"notify.battery.body": @"%@ maradt.",
            @"notify.temp.title": @"Magas hőmérséklet", @"notify.temp.body": @"Az érzékelő értéke: %@.",
            @"smart": @"SMART", @"smart.verified": @"Ellenőrzött", @"smart.failing": @"Hibás",
            @"smart.not_supported": @"Nem támogatott", @"smart.unknown": @"Ismeretlen", @"smart.checking": @"Ellenőrzés…",
            @"smart.unavailable": @"Nem elérhető",
            @"bt.accessories": @"BLUETOOTH-KELLÉKEK", @"bt.none": @"Nincs akkumulátoros Bluetooth-kellék",
            @"weather.next.hours": @"KÖVETKEZŐ ÓRÁK", @"weather.next.days": @"KÖVETKEZŐ NAPOK", @"forecast": @"ELŐREJELZÉS",
            @"public.ip": @"Nyilvános IP", @"ping": @"Késleltetés", @"connection": @"Internet",
            @"net.online": @"Online", @"net.offline": @"Offline", @"net.checking": @"Ellenőrzés…",
            @"net.stale": @"Utolsó ismert (offline)", @"city.budapest": @"Budapest",
            @"alerts.sub.fmt": @"Az értesítés akkor jön, ha egy érték tartósan átlépi a korlátot. Bármelyik szabály kikapcsolható. Szünet: %@ perc.",
            @"rule.cpu.desc.fmt": @"%@ felett %llu mp-ig", @"rule.mem.desc.fmt": @"Figyelmeztetés/kritikus %llu mp-ig",
            @"rule.disk.desc.fmt": @"Kevesebb mint %@ szabad %llu mp-ig", @"rule.bat.desc.fmt": @"%@ alatt merüléskor %llu mp-ig",
            @"rule.temp.desc.fmt": @"%@ vagy magasabb %llu mp-ig",
            @"weather.location": @"Időjárás helye", @"weather.custom.menu": @"Egyéni hely…", @"weather.custom.title": @"Időjárás helye", @"weather.custom.hint": @"Adj meg egy várost (pl. Szeged) vagy koordinátákat (szélesség, hosszúság).", @"weather.custom.placeholder": @"Város vagy 47.4979, 19.0402", @"common.ok": @"OK", @"common.cancel": @"Mégse", @"pages": @"Oldalak", @"rules.menu": @"Szabályok",
            @"rule.thr.cpu": @"CPU-küszöb", @"rule.thr.disk": @"Szabad lemez küszöb",
            @"rule.thr.battery": @"Akkumulátor küszöb", @"rule.thr.temp": @"Hőmérséklet küszöb",
            @"rule.thr.cooldown": @"Szünet", @"rule.minutes": @"%d perc", @"menubar": @"Menüsáv",
            @"menubar.mod.cpu": @"CPU", @"menubar.mod.memory": @"Memória", @"menubar.mod.disk": @"Lemez",
            @"menubar.mod.network": @"Hálózat", @"menubar.mod.sensors": @"Hőmérséklet", @"menubar.mod.gpu": @"GPU",
            @"menubar.mod.battery": @"Akkumulátor", @"menubar.mod.power": @"Energia",
            @"menubar.labels": @"Címkék megjelenítése", @"menubar.graphs": @"Grafikonok megjelenítése",
            @"menubar.showall": @"Minden modul megjelenítése", @"menubar.reset": @"Alapértelmezés visszaállítása",
            @"menubar.theme": @"Menüsáv témája", @"menubar.theme.glass": @"Glass", @"menubar.theme.oled": @"OLED",
            @"menubar.theme.graphite": @"Grafit", @"menubar.theme.bare": @"Keret nélküli",
            @"sensors.extra": @"ENERGIA ÉS ÓRAJELEK", @"sensors.pcores": @"P-magok", @"sensors.ecores": @"E-magok",
            @"sensors.gpuclock": @"GPU órajel", @"sensors.cpuactive": @"CPU aktív", @"sensors.gpuactive": @"GPU aktív",
            @"sensors.allpower": @"Chip energia", @"all": @"Összes", @"ram": @"RAM",
            @"detail.mode": @"Részletesség", @"detail.detailed": @"Részletes", @"detail.minimal": @"Minimalista",
            @"detail.cap.overview": @"RENDSZER RÉSZLETEK", @"detail.cap.dashboard": @"ÉRZÉKELŐK ÉS FOLYAMATOK",
            @"detail.cap.cpu": @"CPU RÉSZLETEK", @"detail.cap.memory": @"MEMÓRIA RÉSZLETEK",
            @"detail.cap.disk": @"TÁROLÓ RÉSZLETEK", @"detail.cap.network": @"HÁLÓZAT RÉSZLETEK",
            @"detail.cap.gpu": @"GPU RÉSZLETEK", @"detail.cap.battery": @"AKKUMULÁTOR TREND",
            @"detail.cap.sensors": @"HŐ ÉS ENERGIA", @"detail.cap.power": @"ENERGIA RÉSZLETEK",
            @"detail.cap.weather": @"IDŐJÁRÁS RÉSZLETEK", @"detail.cap.clock": @"IDŐ RÉSZLETEK",
            @"detail.cap.rules": @"SZABÁLY ÖSSZEGZÉS",
            @"detail.topcpu": @"Top CPU", @"detail.topmem": @"Top memória", @"detail.uptime": @"Üzemidő",
            @"detail.peakread": @"Olv. csúcs", @"detail.peakwrite": @"Ír. csúcs",
            @"detail.peakdown": @"Csúcs le", @"detail.peakup": @"Csúcs fel",
            @"detail.device": @"Eszköz", @"detail.metal": @"Metal", @"detail.min60": @"Min 60 s",
            @"detail.max60": @"Max 60 s", @"detail.avg60": @"Átlag 60 s", @"detail.fan1": @"Vent. 1", @"detail.fan2": @"Vent. 2",
            @"detail.syspower": @"Rendszer energia", @"detail.allpower": @"Összes energia",
            @"detail.feels": @"Hőérzet", @"detail.sunrise": @"Napkelte", @"detail.sunset": @"Napnyugta",
            @"detail.timezone": @"Időzóna", @"detail.utcoffset": @"UTC eltolás", @"detail.utctime": @"UTC idő",
            @"detail.week": @"Hét", @"detail.dayyear": @"Az év napja", @"detail.locale": @"Nyelv",
            @"detail.epoch": @"Unix idő", @"detail.weekday": @"Hétnapja",
            @"detail.active": @"Aktív", @"detail.enabled": @"Bekapcsolva", @"detail.alerts": @"Értesítések",
            @"detail.on": @"Be", @"detail.off": @"Ki",
            @"detail.dcpower": @"DC-in teljesítmény", @"detail.adapter": @"Adapter V/A",
            @"smc.sensors": @"SMC HŐMÉRSÉKLETEK", @"power.system": @"Rendszer összteljesítmény",
            @"power.system.history": @"RENDSZER-ENERGIA — UTOLSÓ 60 s",
            @"temps.no.smc": @"Nem érhető el hőmérséklet-érzékelő",
            @"support.menu": @"Prism támogatása a Ko-fin…",
            @"updates.menu": @"Frissítések", @"update.check": @"Frissítések keresése…", @"update.auto": @"Automatikus ellenőrzés",
            @"changelog": @"Változásnapló", @"changelog.kicker": @"VÁLTOZÁSNAPLÓ", @"changelog.title": @"Újdonságok",
            @"changelog.sub": @"Prism %@", @"changelog.open": @"Megnyitás GitHubon",
            @"update.kicker": @"FRISSÍTÉS ELÉRHETŐ", @"update.kicker.latest": @"NAPRAKÉSZ",
            @"update.kicker.checking": @"FRISSÍTÉSEK KERESÉSE", @"update.kicker.error": @"SIKERTELEN ELLENŐRZÉS",
            @"update.kicker.changelog": @"VÁLTOZÁSNAPLÓ",
            @"update.checking": @"Frissítések keresése…", @"update.checking.sub": @"Kapcsolódás a GitHubhoz…",
            @"update.checking.body": @"A legújabb Prism kiadás keresése.",
            @"update.available.sub.fmt": @"Telepítve: %@ · Legújabb GitHub-kiadás",
            @"update.up_to_date.title": @"Prism %@", @"update.up_to_date.body": @"A legfrissebb verziót használod.",
            @"update.error.title": @"Nem sikerült ellenőrizni a frissítést", @"update.error.sub": @"A GitHub nem érhető el",
            @"update.error.body": @"Ellenőrizd az internetkapcsolatot, és próbáld újra.",
            @"update.release_notes": @"KIADÁSI JEGYZETEK", @"update.download": @"Letöltés",
            @"update.later": @"Később", @"update.close": @"Bezárás",
        };
    });
    return PZIsHungarian() ? hu : en;
}

static BOOL PZIsHungarian(void) {
    static int cached = -1;
    if (cached < 0) {
        NSString *env = NSProcessInfo.processInfo.environment[@"PRISM_LANG"];
        NSString *override = [[NSUserDefaults standardUserDefaults] stringForKey:@"PZLanguage"];
        NSString *lang = env.length > 0 ? env : (override.length > 0 ? override : [NSLocale preferredLanguages].firstObject);
        cached = [lang.lowercaseString hasPrefix:@"hu"] ? 1 : 0;
    }
    return cached == 1;
}

static NSString *PZLoc(NSString *key) {
    if (key.length == 0) return @"";
    NSString *value = PZStrings()[key];
    return value ?: key;
}

static NSString *PZLocFormat(NSString *key, ...) {
    NSString *fmt = PZLoc(key);
    va_list args;
    va_start(args, key);
    NSString *out = [[NSString alloc] initWithFormat:fmt arguments:args];
    va_end(args);
    return out;
}

#pragma mark - Appearance and formatters

static NSColor *PZRGB(CGFloat r, CGFloat g, CGFloat b, CGFloat a) {
    return [NSColor colorWithSRGBRed:r green:g blue:b alpha:a];
}

static NSColor *PZDynamic(NSColor *(^make)(BOOL dark)) {
    return [NSColor colorWithName:nil dynamicProvider:^NSColor *(NSAppearance *appearance) {
        BOOL dark = [[appearance bestMatchFromAppearancesWithNames:@[NSAppearanceNameAqua, NSAppearanceNameDarkAqua]] isEqualToString:NSAppearanceNameDarkAqua];
        return make(dark);
    }];
}

typedef NS_ENUM(NSInteger, PZAccentKind) {
    PZAccentCPU = 0, PZAccentMemory, PZAccentNetwork, PZAccentDisk, PZAccentGPU,
    PZAccentBattery, PZAccentPower, PZAccentTemperature, PZAccentNeutral,
    PZAccentCharge, PZAccentDischarge,
};

static NSColor *PZAccent(PZAccentKind kind) {
    switch (kind) {
        case PZAccentCPU: return PZDynamic(^NSColor *(BOOL d){ return d ? PZRGB(0.42, 0.92, 0.56, 1) : PZRGB(0.05, 0.52, 0.24, 1); });
        case PZAccentMemory: return PZDynamic(^NSColor *(BOOL d){ return d ? PZRGB(0.45, 0.72, 1.00, 1) : PZRGB(0.05, 0.38, 0.84, 1); });
        case PZAccentNetwork: return PZDynamic(^NSColor *(BOOL d){ return d ? PZRGB(0.34, 0.86, 0.88, 1) : PZRGB(0.00, 0.47, 0.56, 1); });
        case PZAccentDisk: return PZDynamic(^NSColor *(BOOL d){ return d ? PZRGB(0.76, 0.58, 1.00, 1) : PZRGB(0.43, 0.22, 0.80, 1); });
        case PZAccentGPU: return PZDynamic(^NSColor *(BOOL d){ return d ? PZRGB(1.00, 0.50, 0.72, 1) : PZRGB(0.76, 0.12, 0.42, 1); });
        case PZAccentBattery: return PZDynamic(^NSColor *(BOOL d){ return d ? PZRGB(1.00, 0.82, 0.36, 1) : PZRGB(0.66, 0.42, 0.00, 1); });
        case PZAccentPower: return PZDynamic(^NSColor *(BOOL d){ return d ? PZRGB(1.00, 0.62, 0.30, 1) : PZRGB(0.77, 0.32, 0.00, 1); });
        case PZAccentTemperature: return PZDynamic(^NSColor *(BOOL d){ return d ? PZRGB(1.00, 0.42, 0.40, 1) : PZRGB(0.78, 0.10, 0.10, 1); });
        case PZAccentCharge: return PZDynamic(^NSColor *(BOOL d){ return d ? PZRGB(0.34, 0.88, 0.52, 1) : PZRGB(0.08, 0.56, 0.26, 1); });
        case PZAccentDischarge: return PZDynamic(^NSColor *(BOOL d){ return d ? PZRGB(1.00, 0.52, 0.32, 1) : PZRGB(0.80, 0.28, 0.04, 1); });
        default: return NSColor.labelColor;
    }
}

static NSColor *PZSecondaryText(void);

static NSColor *PZAccentBatteryState(NSString *state) {
    if ([state isEqualToString:@"charging"]) return PZAccent(PZAccentCharge);
    if ([state isEqualToString:@"discharging"]) return PZAccent(PZAccentDischarge);
    return PZAccent(PZAccentMemory);
}

static NSColor *PZAccentBatteryHealth(double health) {
    if (health <= 0.0) return PZSecondaryText();
    if (health >= 80.0) return PZAccent(PZAccentCharge);
    if (health >= 60.0) return PZAccent(PZAccentBattery);
    return PZAccent(PZAccentTemperature);
}

static NSColor *PZCardBackground(void) {
    return PZDynamic(^NSColor *(BOOL d){ return d ? PZRGB(1, 1, 1, 0.065) : PZRGB(0, 0, 0, 0.045); });
}
static NSColor *PZCardBorder(void) {
    return PZDynamic(^NSColor *(BOOL d){ return d ? PZRGB(1, 1, 1, 0.09) : PZRGB(0, 0, 0, 0.075); });
}
static NSColor *PZTrackColor(void) {
    return PZDynamic(^NSColor *(BOOL d){ return d ? PZRGB(1, 1, 1, 0.13) : PZRGB(0, 0, 0, 0.11); });
}
static NSColor *PZTrackSolid(void) {
    return PZDynamic(^NSColor *(BOOL d){ return d ? PZRGB(0.21, 0.21, 0.24, 1.0) : PZRGB(0.85, 0.85, 0.88, 1.0); });
}
static NSColor *PZHairline(void) {
    return PZDynamic(^NSColor *(BOOL d){ return d ? PZRGB(1, 1, 1, 0.10) : PZRGB(0, 0, 0, 0.09); });
}
static NSColor *PZSecondaryText(void) { return NSColor.secondaryLabelColor; }
static NSColor *PZTertiaryText(void) { return NSColor.tertiaryLabelColor; }
static NSColor *PZGridLine(void) {
    return PZDynamic(^NSColor *(BOOL d){ return d ? PZRGB(1, 1, 1, 0.06) : PZRGB(0, 0, 0, 0.055); });
}

static NSFont *PZDigits(CGFloat size, NSFontWeight weight) {
    return [NSFont monospacedDigitSystemFontOfSize:size weight:weight];
}
static NSFont *PZText(CGFloat size, NSFontWeight weight) {
    return [NSFont systemFontOfSize:size weight:weight];
}

// ── number formatting ───────────────────────────────────────────────────────

static NSString *PZDecimalUnit(double value, NSString *unit, BOOL perSecond) {
    double tenths = floor(value * 10.0 + 0.5);
    if (tenths >= 10240.0) {
        if ([unit isEqualToString:@"MB"]) return PZDecimalUnit(value / 1024.0, @"GB", perSecond);
        if ([unit isEqualToString:@"GB"]) return PZDecimalUnit(value / 1024.0, @"TB", perSecond);
        if ([unit isEqualToString:@"KB"]) return PZDecimalUnit(value / 1024.0, @"MB", perSecond);
    }
    return [NSString stringWithFormat:@"%.1f %@%@", tenths / 10.0, unit, perSecond ? @"/s" : @""];
}

static NSString *PZFormatBytes(double bytes, BOOL perSecond) {
    if (!isfinite(bytes) || bytes <= 0.0) return perSecond ? @"0 B/s" : @"0 B";
    if (bytes >= 1048576.0) return PZDecimalUnit(bytes / 1048576.0, @"MB", perSecond);
    if (bytes >= 1024.0) {
        double kb = floor(bytes / 1024.0 + 0.5);
        if (kb >= 1024.0) return PZDecimalUnit(bytes / 1048576.0, @"MB", perSecond);
        return [NSString stringWithFormat:@"%.0f KB%@", kb, perSecond ? @"/s" : @""];
    }
    return [NSString stringWithFormat:@"%.0f B%@", floor(bytes + 0.5), perSecond ? @"/s" : @""];
}

// Storage sizes use decimal units (1000-based), matching Finder, diskutil and
// system_profiler ("402.9 GB"), while memory/network keep binary units.
static NSString *PZStorageUnit(double value, NSString *unit) {
    double tenths = floor(value * 10.0 + 0.5);
    if (tenths >= 10000.0) {
        if ([unit isEqualToString:@"MB"]) return PZStorageUnit(value / 1000.0, @"GB");
        if ([unit isEqualToString:@"GB"]) return PZStorageUnit(value / 1000.0, @"TB");
        if ([unit isEqualToString:@"KB"]) return PZStorageUnit(value / 1000.0, @"MB");
    }
    return [NSString stringWithFormat:@"%.1f %@", tenths / 10.0, unit];
}

static NSString *PZFormatStorageBytes(double bytes, BOOL perSecond) {
    if (!isfinite(bytes) || bytes <= 0.0) return perSecond ? @"0 B/s" : @"0 B";
    NSString *suffix = perSecond ? @"/s" : @"";
    if (bytes >= 1e9) return [PZStorageUnit(bytes / 1e9, @"GB") stringByAppendingString:suffix];
    if (bytes >= 1e6) return [PZStorageUnit(bytes / 1e6, @"MB") stringByAppendingString:suffix];
    if (bytes >= 1e3) {
        double kb = floor(bytes / 1e3 + 0.5);
        if (kb >= 1000.0) return [PZStorageUnit(bytes / 1e6, @"MB") stringByAppendingString:suffix];
        return [NSString stringWithFormat:@"%.0f KB%@", kb, suffix];
    }
    return [NSString stringWithFormat:@"%.0f B%@", floor(bytes + 0.5), suffix];
}

static NSString *PZFormatWatts(double milliwatts) {
    if (!isfinite(milliwatts) || milliwatts <= 0.0) return @"0 mW";
    if (milliwatts < 999.5) return [NSString stringWithFormat:@"%.0f mW", floor(milliwatts + 0.5)];
    double watts = milliwatts / 1000.0;
    double tenths = floor(watts * 10.0 + 0.5);
    if (tenths >= 10000.0) return [NSString stringWithFormat:@"%.2f kW", watts / 1000.0];
    return [NSString stringWithFormat:@"%.1f W", tenths / 10.0];
}

static NSString *PZFormatBatteryPower(double mw) {
    if (!isfinite(mw) || mw == 0.0) return @"—";
    NSString *base = PZFormatWatts(fabs(mw));
    return mw > 0.0 ? [@"+" stringByAppendingString:base] : [@"−" stringByAppendingString:base];
}

static NSString *PZFormatFreq(double mhz) {
    if (!isfinite(mhz) || mhz <= 0.0) return @"—";
    if (mhz >= 1000.0) return [NSString stringWithFormat:@"%.2f GHz", mhz / 1000.0];
    return [NSString stringWithFormat:@"%.0f MHz", mhz];
}

static BOOL PZFahrenheit(void) {
    return [[NSUserDefaults standardUserDefaults] integerForKey:@"PZTemperatureUnit"] == 1;
}

static NSString *PZFormatTemp(double celsius, BOOL withUnit) {
    if (!isfinite(celsius) || celsius <= -100.0) return @"—";
    double shown = PZFahrenheit() ? celsius * 9.0 / 5.0 + 32.0 : celsius;
    NSString *unit = PZFahrenheit() ? @"°F" : @"°C";
    if (withUnit) return [NSString stringWithFormat:@"%.1f %@", shown, unit];
    return [NSString stringWithFormat:@"%.1f°", shown];
}

/// Hardware temperature sanity gate: rejects missing (-1/-1000) and parked
/// (0 / negative) SMC readings while keeping normal 5–125 °C sensors valid.
static BOOL PZValidHardwareTemp(double celsius) {
    return isfinite(celsius) && celsius > 0.0 && celsius <= 125.0;
}

static double PZFanSliderPercent(double target, double mn, double mx) {
    if (!isfinite(target) || !isfinite(mn) || !isfinite(mx) || !(mx > mn)) return 20.0;
    double pct = round((target - mn) / (mx - mn) * 100.0);
    if (!isfinite(pct) || pct < 20.0) return 20.0;
    if (pct > 100.0) return 100.0;
    return pct;
}


static NSString *PZFormatRPM(double rpm) {
    if (!isfinite(rpm) || rpm <= 0.0) return @"— RPM";
    return [NSString stringWithFormat:@"%.0f RPM", rpm];
}

static NSString *PZFormatUptime(uint64_t seconds) {
    uint64_t days = seconds / 86400; seconds %= 86400;
    uint64_t hours = seconds / 3600; seconds %= 3600;
    uint64_t mins = seconds / 60;
    if (days > 0) return [NSString stringWithFormat:@"%llud %lluh", days, hours];
    if (hours > 0) return [NSString stringWithFormat:@"%lluh %llum", hours, mins];
    return [NSString stringWithFormat:@"%llum", mins];
}

static NSString *PZFormatMinutes(NSInteger minutes) {
    if (minutes < 0) return @"—";
    if (minutes >= 60) return [NSString stringWithFormat:@"%ldh %02ldm", (long)(minutes / 60), (long)(minutes % 60)];
    return [NSString stringWithFormat:@"%ldm", (long)minutes];
}

static NSString *PZFormatClockMinutes(NSInteger minutes) {
    if (minutes < 0) return @"—";
    return [NSString stringWithFormat:@"%ld:%02ld", (long)(minutes / 60), (long)(minutes % 60)];
}

static NSString *PZFormatPercent(double value) {
    if (!isfinite(value) || value < 0) value = 0;
    return [NSString stringWithFormat:@"%.0f%%", value];
}

static NSString *PZFormatVoltage(double volts) {
    if (!isfinite(volts) || volts <= 0.0) return @"—";
    if (volts >= 100.0) return [NSString stringWithFormat:@"%.0f V", volts];
    if (volts >= 10.0) return [NSString stringWithFormat:@"%.1f V", volts];
    return [NSString stringWithFormat:@"%.2f V", volts];
}

static NSString *PZFormatAmps(double amps) {
    if (!isfinite(amps) || amps <= 0.0) return @"—";
    if (amps >= 1.0) return [NSString stringWithFormat:@"%.1f A", amps];
    return [NSString stringWithFormat:@"%.0f mA", amps * 1000.0];
}

static double PZNum(NSDictionary *d, NSString *key) {
    id v = d[key];
    return [v isKindOfClass:NSNumber.class] ? [v doubleValue] : 0.0;
}
static uint64_t PZU64(NSDictionary *d, NSString *key) {
    id v = d[key];
    return [v isKindOfClass:NSNumber.class] ? [v unsignedLongLongValue] : 0ULL;
}
static BOOL PZBool(NSDictionary *d, NSString *key) {
    id v = d[key];
    return [v isKindOfClass:NSNumber.class] ? [v boolValue] : NO;
}
static NSString *PZStr(NSDictionary *d, NSString *key) {
    id v = d[key];
    return [v isKindOfClass:NSString.class] ? v : @"";
}
static NSDictionary *PZDict(NSDictionary *d, NSString *key) {
    id v = d[key];
    return [v isKindOfClass:NSDictionary.class] ? v : @{};
}
static NSArray *PZArr(NSDictionary *d, NSString *key) {
    id v = d[key];
    return [v isKindOfClass:NSArray.class] ? v : @[];
}

static uint64_t PZAppSleepSeconds(NSDictionary *snap) {
    NSDictionary *app = PZDict(snap, @"app");
    uint64_t up = PZU64(app, @"uptime");
    uint64_t sleep = PZU64(app, @"sleep_seconds");
    return sleep > up ? up : sleep;
}

static NSString *PZFormatDuration(uint64_t seconds) {
    if (seconds < 60ULL) return [NSString stringWithFormat:@"%llus", seconds];
    return PZFormatUptime(seconds);
}

// Compact uptime shown in headers/dashboards: append sleep time when the Mac
// has actually slept since boot.
static NSString *PZFormatUptimeSleepCompact(uint64_t uptime, uint64_t sleepSeconds) {
    if (sleepSeconds == 0ULL) return PZLocFormat(@"uptime", PZFormatUptime(uptime));
    return PZLocFormat(@"uptime.sleep", PZFormatUptime(uptime), PZFormatDuration(sleepSeconds));
}

// Full uptime / awake / sleep line used by the About dialog.
static NSString *PZFormatUptimeSleepFull(uint64_t uptime, uint64_t sleepSeconds) {
    uint64_t awake = uptime > sleepSeconds ? uptime - sleepSeconds : 0ULL;
    return PZLocFormat(@"about.uptime", PZFormatUptime(uptime), PZFormatDuration(awake), PZFormatDuration(sleepSeconds));
}


#pragma mark - Small view helpers

static NSTextField *PZLabel(NSString *text, NSFont *font, NSColor *color) {
    NSTextField *label = [NSTextField labelWithString:text ?: @""];
    label.font = font;
    label.textColor = color;
    label.backgroundColor = NSColor.clearColor;
    label.bordered = NO;
    label.editable = NO;
    label.selectable = NO;
    label.drawsBackground = NO;
    label.lineBreakMode = NSLineBreakByTruncatingTail;
    label.maximumNumberOfLines = 1;
    label.translatesAutoresizingMaskIntoConstraints = YES;
    return label;
}

static NSTextField *PZCaptionLabel(NSString *text, NSColor *color) {
    NSMutableAttributedString *attr = [[NSMutableAttributedString alloc] initWithString:[text uppercaseString] attributes:@{
        NSFontAttributeName: PZText(10.0, NSFontWeightSemibold),
        NSForegroundColorAttributeName: color ?: PZSecondaryText(),
        NSKernAttributeName: @0.5,
    }];
    NSTextField *label = PZLabel(@"", PZText(10.0, NSFontWeightSemibold), color ?: PZSecondaryText());
    label.attributedStringValue = attr;
    return label;
}

#pragma mark - Custom drawing views

@interface PZCardView : NSView
@end
@implementation PZCardView
- (BOOL)isFlipped { return YES; }
- (void)drawRect:(NSRect)dirtyRect {
    (void)dirtyRect;
    NSRect r = NSInsetRect(self.bounds, 0.5, 0.5);
    NSBezierPath *path = [NSBezierPath bezierPathWithRoundedRect:r xRadius:12.0 yRadius:12.0];
    [PZCardBackground() setFill];
    [path fill];
    [PZCardBorder() setStroke];
    path.lineWidth = 1.0;
    [path stroke];
}
- (void)viewDidChangeEffectiveAppearance {
    [super viewDidChangeEffectiveAppearance];
    self.needsDisplay = YES;
}
@end

@interface PZHairlineView : NSView
@end
@implementation PZHairlineView
- (void)drawRect:(NSRect)dirtyRect {
    (void)dirtyRect;
    [PZHairline() setFill];
    NSRectFill(NSMakeRect(0, 0, NSWidth(self.bounds), 1.0));
}
- (void)viewDidChangeEffectiveAppearance { [super viewDidChangeEffectiveAppearance]; self.needsDisplay = YES; }
@end

@interface PZDotView : NSView
@property (nonatomic, strong) NSColor *color;
@end
@implementation PZDotView
- (void)drawRect:(NSRect)dirtyRect {
    (void)dirtyRect;
    NSRect r = NSInsetRect(self.bounds, 0.5, 0.5);
    NSBezierPath *p = [NSBezierPath bezierPathWithOvalInRect:r];
    [(self.color ?: NSColor.labelColor) setFill];
    [p fill];
}
- (void)setColor:(NSColor *)color { _color = color; self.needsDisplay = YES; }
@end

/// Circular progress gauge with centred value and optional caption.
@interface PZRingView : NSView
@property (nonatomic) double progress;
@property (nonatomic, strong) NSColor *accent;
@property (nonatomic) CGFloat ringWidth;
@property (nonatomic, copy) NSString *valueText;
@property (nonatomic, copy) NSString *captionText;
@property (nonatomic, copy) NSString *titleText;
@property (nonatomic) CGFloat valueFontSize;
@property (nonatomic) CGFloat captionFontSize;
@property (nonatomic) CGFloat titleFontSize;
@property (nonatomic) BOOL captionUppercase;
@property (nonatomic, copy) NSString *a11yTitle;
@end
@implementation PZRingView
- (instancetype)initWithFrame:(NSRect)frame {
    self = [super initWithFrame:frame];
    if (self) {
        _progress = 0.0; _ringWidth = 7.0; _valueFontSize = 22.0; _captionFontSize = 9.0;
        _titleFontSize = 8.5; _captionUppercase = YES;
        _accent = PZAccent(PZAccentCPU);
        self.accessibilityElement = YES;
        self.accessibilityRole = NSAccessibilityProgressIndicatorRole;
    }
    return self;
}
- (void)setProgress:(double)progress {
    _progress = progress;
    self.needsDisplay = YES;
    self.accessibilityValue = @(MAX(0.0, MIN(1.0, progress)) * 100.0);
}
- (void)setAccent:(NSColor *)accent { _accent = accent; self.needsDisplay = YES; }
- (void)setValueText:(NSString *)valueText { _valueText = [valueText copy]; self.needsDisplay = YES; }
- (void)setCaptionText:(NSString *)captionText { _captionText = [captionText copy]; self.needsDisplay = YES; }
- (void)setTitleText:(NSString *)titleText { _titleText = [titleText copy]; self.needsDisplay = YES; }
- (void)setCaptionUppercase:(BOOL)captionUppercase { _captionUppercase = captionUppercase; self.needsDisplay = YES; }
- (void)setA11yTitle:(NSString *)a11yTitle { _a11yTitle = [a11yTitle copy]; self.accessibilityLabel = a11yTitle; }
- (void)viewDidChangeEffectiveAppearance { [super viewDidChangeEffectiveAppearance]; self.needsDisplay = YES; }
- (void)drawRect:(NSRect)dirtyRect {
    (void)dirtyRect;
    NSRect b = self.bounds;
    CGFloat side = MIN(NSWidth(b), NSHeight(b));
    NSRect square = NSMakeRect(NSMidX(b) - side / 2.0, NSMidY(b) - side / 2.0, side, side);
    CGFloat lw = self.ringWidth;
    NSRect circle = NSInsetRect(square, lw / 2.0 + 0.5, lw / 2.0 + 0.5);
    NSBezierPath *track = [NSBezierPath bezierPathWithOvalInRect:circle];
    track.lineWidth = lw;
    [PZTrackColor() setStroke];
    [track stroke];
    double clamped = MAX(0.0, MIN(1.0, self.progress));
    if (clamped > 0.001) {
        NSPoint center = NSMakePoint(NSMidX(square), NSMidY(square));
        NSBezierPath *arc = [NSBezierPath bezierPath];
        [arc appendBezierPathWithArcWithCenter:center radius:NSWidth(circle) / 2.0 startAngle:90.0 endAngle:90.0 - clamped * 360.0 clockwise:YES];
        arc.lineWidth = lw;
        arc.lineCapStyle = NSLineCapStyleRound;
        [(self.accent ?: NSColor.labelColor) setStroke];
        [arc stroke];
    }
    NSMutableParagraphStyle *para = [[NSMutableParagraphStyle alloc] init];
    para.alignment = NSTextAlignmentCenter;
    para.lineBreakMode = NSLineBreakByTruncatingTail;
    NSString *value = self.valueText ?: @"";
    NSString *title = self.titleText ?: @"";
    NSString *capRaw = self.captionText ?: @"";
    NSString *cap = self.captionUppercase ? [capRaw uppercaseString] : capRaw;
    NSDictionary *titleAttr = @{
        NSFontAttributeName: PZText(self.titleFontSize, NSFontWeightSemibold),
        NSForegroundColorAttributeName: PZSecondaryText(),
        NSParagraphStyleAttributeName: para,
    };
    NSDictionary *valueAttr = @{
        NSFontAttributeName: PZDigits(self.valueFontSize, NSFontWeightSemibold),
        NSForegroundColorAttributeName: NSColor.labelColor,
        NSParagraphStyleAttributeName: para,
    };
    NSDictionary *capAttr = @{
        NSFontAttributeName: PZText(self.captionFontSize, NSFontWeightSemibold),
        NSForegroundColorAttributeName: PZSecondaryText(),
        NSParagraphStyleAttributeName: para,
    };
    NSSize ts = title.length > 0 ? [title sizeWithAttributes:titleAttr] : NSMakeSize(0, 0);
    NSSize vs = value.length > 0 ? [value sizeWithAttributes:valueAttr] : NSMakeSize(0, 0);
    NSSize cs = cap.length > 0 ? [cap sizeWithAttributes:capAttr] : NSMakeSize(0, 0);
    CGFloat gapT = ts.height > 0 && vs.height > 0 ? 0.5 : 0.0;
    CGFloat gapC = cs.height > 0 && (ts.height > 0 || vs.height > 0) ? 1.0 : 0.0;
    CGFloat total = ts.height + gapT + vs.height + gapC + cs.height;
    CGFloat y = NSMidY(square) - total / 2.0;
    CGFloat textWidth = MAX(10.0, side - lw * 2.0 - 8.0);
    // NSView y grows upward: draw bottom line first. Without a title the
    // existing Prism style puts the caption above the value; with a title
    // (compact mini rings) the order is title / value / caption top to bottom.
    if (ts.height > 0) {
        if (cs.height > 0) {
            [cap drawInRect:NSMakeRect(NSMidX(square) - textWidth / 2.0, y, textWidth, cs.height) withAttributes:capAttr];
            y += cs.height + gapC;
        }
        if (vs.height > 0) {
            [value drawInRect:NSMakeRect(NSMidX(square) - textWidth / 2.0, y, textWidth, vs.height) withAttributes:valueAttr];
            y += vs.height + gapT;
        }
        [title drawInRect:NSMakeRect(NSMidX(square) - textWidth / 2.0, y, textWidth, ts.height) withAttributes:titleAttr];
    } else {
        if (vs.height > 0) {
            [value drawInRect:NSMakeRect(NSMidX(square) - textWidth / 2.0, y, textWidth, vs.height) withAttributes:valueAttr];
            y += vs.height + gapC;
        }
        if (cs.height > 0) {
            [cap drawInRect:NSMakeRect(NSMidX(square) - textWidth / 2.0, y, textWidth, cs.height) withAttributes:capAttr];
        }
    }
}
@end

/// Multi-segment ring: colored arcs across the full circle, with a value and
/// caption in the middle (memory composition on the compact dashboard).
@interface PZSegmentRingView : NSView
@property (nonatomic, copy) NSArray<NSNumber *> *segments;
@property (nonatomic, copy) NSArray<NSColor *> *colors;
@property (nonatomic) double maxValue;
@property (nonatomic) CGFloat ringWidth;
@property (nonatomic, copy) NSString *valueText;
@property (nonatomic, copy) NSString *captionText;
@property (nonatomic) CGFloat valueFontSize;
@property (nonatomic) CGFloat captionFontSize;
@property (nonatomic, copy) NSString *a11yTitle;
@end
@implementation PZSegmentRingView
- (instancetype)initWithFrame:(NSRect)frame {
    self = [super initWithFrame:frame];
    if (self) {
        _segments = @[]; _colors = @[]; _ringWidth = 7.0; _valueFontSize = 22.0; _captionFontSize = 9.0;
        self.accessibilityElement = YES;
        self.accessibilityRole = NSAccessibilityImageRole;
    }
    return self;
}
- (void)setSegments:(NSArray<NSNumber *> *)segments colors:(NSArray<NSColor *> *)colors {
    _segments = [segments copy] ?: @[];
    _colors = [colors copy] ?: @[];
    self.needsDisplay = YES;
}
- (void)setValueText:(NSString *)valueText { _valueText = [valueText copy]; self.needsDisplay = YES; }
- (void)setCaptionText:(NSString *)captionText { _captionText = [captionText copy]; self.needsDisplay = YES; }
- (void)setA11yTitle:(NSString *)a11yTitle { _a11yTitle = [a11yTitle copy]; self.accessibilityLabel = a11yTitle; }
- (void)viewDidChangeEffectiveAppearance { [super viewDidChangeEffectiveAppearance]; self.needsDisplay = YES; }
- (void)drawRect:(NSRect)dirtyRect {
    (void)dirtyRect;
    NSRect b = self.bounds;
    CGFloat side = MIN(NSWidth(b), NSHeight(b));
    NSRect square = NSMakeRect(NSMidX(b) - side / 2.0, NSMidY(b) - side / 2.0, side, side);
    CGFloat lw = self.ringWidth;
    NSRect circle = NSInsetRect(square, lw / 2.0 + 0.5, lw / 2.0 + 0.5);
    NSBezierPath *track = [NSBezierPath bezierPathWithOvalInRect:circle];
    track.lineWidth = lw;
    [PZTrackColor() setStroke];
    [track stroke];
    double sum = 0.0;
    for (NSNumber *v in self.segments) sum += MAX(0.0, v.doubleValue);
    double total = MAX(sum, self.maxValue);
    if (total > 0.0) {
        NSPoint center = NSMakePoint(NSMidX(square), NSMidY(square));
        CGFloat radius = NSWidth(circle) / 2.0;
        double cursor = 90.0;
        for (NSUInteger i = 0; i < self.segments.count; i++) {
            double frac = MAX(0.0, self.segments[i].doubleValue) / total;
            if (frac <= 0.0005) continue;
            double sweep = frac * 360.0;
            double gap = (self.segments.count > 1 && sweep > 9.0) ? 3.0 : 0.0;
            double from = cursor - gap / 2.0;
            double to = cursor - sweep + gap / 2.0;
            if (to < from) {
                NSBezierPath *arc = [NSBezierPath bezierPath];
                [arc appendBezierPathWithArcWithCenter:center radius:radius startAngle:from endAngle:to clockwise:YES];
                arc.lineWidth = lw;
                arc.lineCapStyle = gap > 0.0 ? NSLineCapStyleRound : NSLineCapStyleButt;
                NSColor *c = i < self.colors.count ? self.colors[i] : PZAccent(PZAccentNeutral);
                [c setStroke];
                [arc stroke];
            }
            cursor -= sweep;
        }
    }
    NSMutableParagraphStyle *para = [[NSMutableParagraphStyle alloc] init];
    para.alignment = NSTextAlignmentCenter;
    para.lineBreakMode = NSLineBreakByTruncatingTail;
    NSString *value = self.valueText ?: @"";
    NSString *cap = [self.captionText uppercaseString] ?: @"";
    NSDictionary *valueAttr = @{
        NSFontAttributeName: PZDigits(self.valueFontSize, NSFontWeightSemibold),
        NSForegroundColorAttributeName: NSColor.labelColor,
        NSParagraphStyleAttributeName: para,
    };
    NSDictionary *capAttr = @{
        NSFontAttributeName: PZText(self.captionFontSize, NSFontWeightSemibold),
        NSForegroundColorAttributeName: PZSecondaryText(),
        NSParagraphStyleAttributeName: para,
    };
    NSSize vs = value.length > 0 ? [value sizeWithAttributes:valueAttr] : NSMakeSize(0, 0);
    NSSize cs = cap.length > 0 ? [cap sizeWithAttributes:capAttr] : NSMakeSize(0, 0);
    CGFloat gap = (vs.height > 0 && cs.height > 0) ? 1.0 : 0.0;
    CGFloat totalH = vs.height + gap + cs.height;
    CGFloat y = NSMidY(square) - totalH / 2.0;
    CGFloat textWidth = MAX(10.0, side - lw * 2.0 - 8.0);
    if (vs.height > 0) {
        [value drawInRect:NSMakeRect(NSMidX(square) - textWidth / 2.0, y, textWidth, vs.height) withAttributes:valueAttr];
        y += vs.height + gap;
    }
    if (cs.height > 0) {
        [cap drawInRect:NSMakeRect(NSMidX(square) - textWidth / 2.0, y, textWidth, cs.height) withAttributes:capAttr];
    }
}
@end

/// Rounded horizontal progress bar (battery row, compact dashboard).
@interface PZProgressBarView : NSView
@property (nonatomic) double progress;
@property (nonatomic, strong) NSColor *accent;
@end
@implementation PZProgressBarView
- (instancetype)initWithFrame:(NSRect)frame {
    self = [super initWithFrame:frame];
    if (self) {
        _progress = 0.0;
        _accent = PZAccent(PZAccentBattery);
        self.accessibilityElement = YES;
        self.accessibilityRole = NSAccessibilityProgressIndicatorRole;
    }
    return self;
}
- (void)setProgress:(double)progress {
    _progress = progress;
    self.needsDisplay = YES;
    self.accessibilityValue = @(MAX(0.0, MIN(1.0, progress)) * 100.0);
}
- (void)setAccent:(NSColor *)accent { _accent = accent; self.needsDisplay = YES; }
- (void)viewDidChangeEffectiveAppearance { [super viewDidChangeEffectiveAppearance]; self.needsDisplay = YES; }
- (void)drawRect:(NSRect)dirtyRect {
    (void)dirtyRect;
    NSRect b = self.bounds;
    CGFloat r = NSHeight(b) / 2.0;
    NSBezierPath *track = [NSBezierPath bezierPathWithRoundedRect:b xRadius:r yRadius:r];
    [PZTrackColor() setFill];
    [track fill];
    double clamped = MAX(0.0, MIN(1.0, self.progress));
    if (clamped > 0.001) {
        NSRect fill = NSMakeRect(0, 0, MAX(NSHeight(b), NSWidth(b) * clamped), NSHeight(b));
        NSBezierPath *fp = [NSBezierPath bezierPathWithRoundedRect:fill xRadius:r yRadius:r];
        [(self.accent ?: NSColor.labelColor) setFill];
        [fp fill];
    }
}
@end

/// Live history bar chart. `mirrored` draws two series up/down from a shared
/// baseline (network and disk); otherwise one series grows from the bottom.
@interface PZBarChartView : NSView
@property (nonatomic, copy) NSArray<NSNumber *> *values;
@property (nonatomic, copy) NSArray<NSNumber *> *secondValues;
@property (nonatomic, copy) NSArray<NSColor *> *barColors;
@property (nonatomic, strong) NSColor *color;
@property (nonatomic, strong) NSColor *secondColor;
@property (nonatomic) double maxValue;
@property (nonatomic) double minScale;
@property (nonatomic) BOOL mirrored;
@property (nonatomic) BOOL stacked;
@property (nonatomic) BOOL sideBySide;
@property (nonatomic) BOOL grid;
@property (nonatomic) NSInteger slotCount;
@property (nonatomic) BOOL showZeroTicks;
@end
@implementation PZBarChartView
- (instancetype)initWithFrame:(NSRect)frame {
    self = [super initWithFrame:frame];
    if (self) {
        _values = @[]; _secondValues = @[];
        _color = PZAccent(PZAccentCPU);
        _secondColor = PZSecondaryText();
        self.accessibilityElement = YES;
        self.accessibilityRole = NSAccessibilityImageRole;
    }
    return self;
}
- (void)updateValues:(NSArray<NSNumber *> *)values second:(NSArray<NSNumber *> *)second {
    _values = [values copy] ?: @[];
    _secondValues = [second copy] ?: @[];
    self.needsDisplay = YES;
}
- (void)viewDidChangeEffectiveAppearance { [super viewDidChangeEffectiveAppearance]; self.needsDisplay = YES; }
- (void)drawRect:(NSRect)dirtyRect {
    (void)dirtyRect;
    NSRect b = self.bounds;
    CGFloat w = NSWidth(b), h = NSHeight(b);
    if (w < 4 || h < 4) return;
    NSInteger n = (NSInteger)MAX(self.values.count, (self.mirrored || self.stacked || self.sideBySide) ? self.secondValues.count : 0);
    if (n <= 0) {
        [PZTrackColor() setFill];
        NSRectFill(NSMakeRect(0, self.mirrored ? h / 2.0 : 1.0, w, 1.0));
        return;
    }
    double maxVal = 0.0;
    if (self.stacked && !self.mirrored) {
        for (NSInteger i = 0; i < n; i++) {
            double a = i < (NSInteger)self.values.count ? self.values[i].doubleValue : 0.0;
            double b = i < (NSInteger)self.secondValues.count ? self.secondValues[i].doubleValue : 0.0;
            maxVal = MAX(maxVal, a + b);
        }
    } else {
        for (NSNumber *v in self.values) maxVal = MAX(maxVal, [v doubleValue]);
        for (NSNumber *v in self.secondValues) maxVal = MAX(maxVal, [v doubleValue]);
    }
    double scale = self.maxValue > 0.0 ? self.maxValue : MAX(maxVal * 1.08, self.minScale);
    if (scale <= 0.0) scale = 1.0;
    if (self.grid) {
        [PZGridLine() setFill];
        for (int i = 1; i < 4; i++) {
            CGFloat y = floor(h * i / 4.0) + 0.5;
            NSRectFill(NSMakeRect(0, y, w, 1.0));
        }
    }
    [PZHairline() setFill];
    if (self.mirrored) {
        NSRectFill(NSMakeRect(0, floor(h / 2.0), w, 1.0));
    } else {
        NSRectFill(NSMakeRect(0, 1.0, w, 1.0));
    }
    NSInteger slots = self.slotCount > 0 ? self.slotCount : n;
    if (slots < n) slots = n;
    NSInteger offset = slots - n;
    CGFloat step = w / (CGFloat)slots;
    CGFloat barW = MIN(MAX(1.5, step - 2.0), 7.0);
    CGFloat pad = (step - barW) / 2.0;
    for (NSInteger i = 0; i < n; i++) {
        double up = i < (NSInteger)self.values.count ? self.values[i].doubleValue : 0.0;
        double down = i < (NSInteger)self.secondValues.count ? self.secondValues[i].doubleValue : 0.0;
        CGFloat x = (offset + i) * step + pad;
        if (self.mirrored) {
            CGFloat half = (h - 4.0) / 2.0;
            CGFloat mid = h / 2.0;
            if (up > 0.0) {
                CGFloat bh = MIN(half, (CGFloat)(up / scale) * half);
                [self.color setFill];
                NSRectFill(NSMakeRect(x, mid - bh - 1.0, barW, bh));
            }
            if (down > 0.0) {
                CGFloat bh = MIN(half, (CGFloat)(down / scale) * half);
                [self.secondColor setFill];
                NSRectFill(NSMakeRect(x, mid + 1.0, barW, bh));
            }
        } else if (self.stacked) {
            CGFloat avail = h - 4.0;
            CGFloat h1 = up > 0.0 ? MIN(avail, (CGFloat)(up / scale) * avail) : 0.0;
            CGFloat h2 = down > 0.0 ? MIN(avail - h1, (CGFloat)(down / scale) * avail) : 0.0;
            if (h1 > 0.0) {
                [self.color setFill];
                NSRectFill(NSMakeRect(x, 2.0, barW, h1));
            }
            if (h2 > 0.0) {
                [self.secondColor setFill];
                NSRectFill(NSMakeRect(x, 2.0 + h1, barW, h2));
            }
        } else if (self.sideBySide) {
            CGFloat pairW = MIN(MAX(3.0, step - 1.5), 8.0);
            CGFloat bw = MAX(1.0, (pairW - 1.0) / 2.0);
            CGFloat px = (offset + i) * step + (step - pairW) / 2.0;
            CGFloat avail = h - 4.0;
            if (up > 0.0) {
                CGFloat bh = MAX(1.0, MIN(avail, (CGFloat)(up / scale) * avail));
                [self.color setFill];
                NSRectFill(NSMakeRect(px, 2.0, bw, bh));
            }
            if (down > 0.0) {
                CGFloat bh = MAX(1.0, MIN(avail, (CGFloat)(down / scale) * avail));
                [self.secondColor setFill];
                NSRectFill(NSMakeRect(px + bw + 1.0, 2.0, bw, bh));
            }
        } else if (up > 0.0 || self.showZeroTicks) {
            CGFloat avail = h - 4.0;
            CGFloat bh = up > 0.0 ? MIN(avail, (CGFloat)(up / scale) * avail) : 1.0;
            NSColor *fill = self.color;
            if (i < (NSInteger)self.barColors.count && self.barColors[(NSUInteger)i] != nil) fill = self.barColors[(NSUInteger)i];
            [fill setFill];
            NSRectFill(NSMakeRect(x, 2.0 + avail - bh, barW, bh));
        }
    }
}
@end

/// Horizontal segmented breakdown bar (memory composition, disk capacity).
@interface PZStackedBarView : NSView
@property (nonatomic, copy) NSArray<NSNumber *> *values;
@property (nonatomic, copy) NSArray<NSColor *> *colors;
@end
@implementation PZStackedBarView
- (instancetype)initWithFrame:(NSRect)frame {
    self = [super initWithFrame:frame];
    if (self) { _values = @[]; _colors = @[]; self.accessibilityElement = YES; self.accessibilityRole = NSAccessibilityImageRole; }
    return self;
}
- (void)setValues:(NSArray<NSNumber *> *)values colors:(NSArray<NSColor *> *)colors {
    _values = [values copy] ?: @[];
    _colors = [colors copy] ?: @[];
    self.needsDisplay = YES;
}
- (void)viewDidChangeEffectiveAppearance { [super viewDidChangeEffectiveAppearance]; self.needsDisplay = YES; }
- (void)drawRect:(NSRect)dirtyRect {
    (void)dirtyRect;
    NSRect b = self.bounds;
    CGFloat radius = NSHeight(b) / 2.0;
    NSBezierPath *clip = [NSBezierPath bezierPathWithRoundedRect:b xRadius:radius yRadius:radius];
    [NSGraphicsContext saveGraphicsState];
    [clip addClip];
    [PZTrackSolid() setFill];
    NSRectFill(b);
    double total = 0.0;
    for (NSNumber *v in self.values) total += MAX(0.0, v.doubleValue);
    if (total > 0.0) {
        CGFloat x = 0.0;
        CGFloat gap = 1.5;
        for (NSUInteger i = 0; i < self.values.count; i++) {
            double v = MAX(0.0, self.values[i].doubleValue);
            if (v <= 0.0) continue;
            CGFloat seg = (CGFloat)(v / total) * NSWidth(b);
            CGFloat draw = MAX(0.0, seg - (i + 1 < self.values.count ? gap : 0.0));
            if (i >= self.colors.count) { x += seg; continue; }
            NSRect segRect = NSMakeRect(x, 0, draw, NSHeight(b));
            NSBezierPath *p = [NSBezierPath bezierPathWithRoundedRect:segRect xRadius:MIN(2.5, draw / 2.0) yRadius:MIN(2.5, draw / 2.0)];
            [self.colors[i] setFill];
            [p fill];
            x += seg;
        }
    }
    [NSGraphicsContext restoreGraphicsState];
}
@end

/// Range bar for fan RPM: track spans [min, max]; fill and tick show actual
/// and target positions.
@interface PZRangeBarView : NSView
@property (nonatomic) double minValue, maxValue, actual, target;
@property (nonatomic, strong) NSColor *accent;
@end
@implementation PZRangeBarView
@synthesize minValue = _minValue, maxValue = _maxValue, actual = _actual, target = _target, accent = _accent;
- (instancetype)initWithFrame:(NSRect)frame {
    self = [super initWithFrame:frame];
    if (self) { _accent = PZAccent(PZAccentNeutral); self.accessibilityElement = YES; self.accessibilityRole = NSAccessibilityProgressIndicatorRole; }
    return self;
}
- (void)setMinValue:(double)minValue { if (_minValue == minValue) return; _minValue = minValue; self.needsDisplay = YES; }
- (void)setMaxValue:(double)maxValue { if (_maxValue == maxValue) return; _maxValue = maxValue; self.needsDisplay = YES; }
- (void)setActual:(double)actual { if (_actual == actual) return; _actual = actual; self.needsDisplay = YES; }
- (void)setTarget:(double)target { if (_target == target) return; _target = target; self.needsDisplay = YES; }
- (void)setAccent:(NSColor *)accent {
    if (_accent == accent || [_accent isEqual:accent]) return;
    _accent = accent;
    self.needsDisplay = YES;
}
- (void)viewDidChangeEffectiveAppearance { [super viewDidChangeEffectiveAppearance]; self.needsDisplay = YES; }
- (void)drawRect:(NSRect)dirtyRect {
    (void)dirtyRect;
    NSRect b = self.bounds;
    CGFloat h = NSHeight(b);
    NSRect track = NSMakeRect(0, (h - 6.0) / 2.0, NSWidth(b), 6.0);
    NSBezierPath *tp = [NSBezierPath bezierPathWithRoundedRect:track xRadius:3.0 yRadius:3.0];
    [PZTrackColor() setFill];
    [tp fill];
    double span = self.maxValue - self.minValue;
    if (span <= 0.0) return;
    double ratio = MAX(0.0, MIN(1.0, (self.actual - self.minValue) / span));
    if (ratio > 0.0) {
        NSRect fill = NSMakeRect(0, track.origin.y, NSWidth(b) * ratio, 6.0);
        NSBezierPath *fp = [NSBezierPath bezierPathWithRoundedRect:fill xRadius:3.0 yRadius:3.0];
        [(self.accent ?: NSColor.labelColor) setFill];
        [fp fill];
    }
    if (self.target >= self.minValue && self.target <= self.maxValue) {
        double tr = (self.target - self.minValue) / span;
        CGFloat x = NSWidth(b) * tr;
        [NSColor.labelColor setFill];
        NSRectFill(NSMakeRect(x - 1.0, 0.0, 2.0, h));
    }
}
@end

/// Fan slider with coalesced custom mouse tracking. AppKit's stock tracking
/// walks every queued mouseDragged event in order, so after a main-thread
/// stall the knob visibly trails behind the pointer. This loop drains the
/// queued drag backlog immediately and jumps straight to the newest pointer
/// position while preserving the grab offset, keeping the knob under the
/// pointer for the whole drag. It also remembers userDragging so a 1 Hz
/// snapshot apply cannot overwrite the knob with the lagging SMC target.
@interface PZFanSlider : NSSlider
@property (nonatomic, readonly) BOOL userDragging;
- (double)pzValueForPointerX:(CGFloat)pointerX grabOffset:(CGFloat)grabOffset;
@end
@implementation PZFanSlider {
    BOOL _userDragging;
    CGFloat _dragGrabOffset;
    NSInteger _lastSentPercent;
    BOOL _sentDuringDrag;
}
- (BOOL)userDragging { return _userDragging; }
- (CGFloat)pzTravelWidth {
    NSSliderCell *cell = (NSSliderCell *)self.cell;
    if (![cell isKindOfClass:NSSliderCell.class]) return MAX(1.0, NSWidth(self.bounds) - 18.0);
    NSRect track = cell.trackRect;
    CGFloat knob = cell.knobThickness;
    if (!isfinite(knob) || knob <= 0.0) knob = 18.0;
    return MAX(1.0, NSWidth(track) - knob);
}
- (double)pzValueForPointerX:(CGFloat)pointerX grabOffset:(CGFloat)grabOffset {
    double mn = self.minValue, mx = self.maxValue;
    if (!(mx > mn)) return mn;
    NSSliderCell *cell = (NSSliderCell *)self.cell;
    NSRect track = [cell isKindOfClass:NSSliderCell.class] ? cell.trackRect : self.bounds;
    CGFloat knobLeft = pointerX - grabOffset;
    CGFloat fraction = (knobLeft - NSMinX(track)) / [self pzTravelWidth];
    fraction = MAX(0.0, MIN(1.0, fraction));
    double value = mn + (double)fraction * (mx - mn);
    return isfinite(value) ? value : mn;
}
- (void)pzApplyPointerX:(CGFloat)pointerX forceSend:(BOOL)forceSend {
    double value = [self pzValueForPointerX:pointerX grabOffset:_dragGrabOffset];
    BOOL changed = fabs(self.doubleValue - value) > 0.0001;
    if (changed) {
        self.doubleValue = value;
        self.needsDisplay = YES;
    }
    NSInteger rounded = (NSInteger)llround(value);
    if (rounded < 20) rounded = 20;
    if (rounded > 100) rounded = 100;
    BOOL percentChanged = !_sentDuringDrag || rounded != _lastSentPercent;
    BOOL shouldSend = forceSend || (self.isContinuous && percentChanged);
    if (shouldSend && self.action != NULL) {
        _lastSentPercent = rounded;
        _sentDuringDrag = YES;
        [self sendAction:self.action to:self.target];
    }
}
- (void)mouseDown:(NSEvent *)event {
    if (!self.isEnabled || self.isVertical) {
        [super mouseDown:event];
        return;
    }
    NSSliderCell *cell = (NSSliderCell *)self.cell;
    if (![cell isKindOfClass:NSSliderCell.class]) {
        [super mouseDown:event];
        return;
    }
    NSWindow *window = self.window;
    if (window == nil) {
        [super mouseDown:event];
        return;
    }
    NSPoint p = [self convertPoint:event.locationInWindow fromView:nil];
    NSRect knob = [cell knobRectFlipped:self.isFlipped];
    CGFloat knobWidth = NSWidth(knob);
    if (!isfinite(knobWidth) || knobWidth <= 0.0) {
        CGFloat thickness = cell.knobThickness;
        knobWidth = (isfinite(thickness) && thickness > 0.0) ? thickness : 18.0;
    }
    if (NSPointInRect(p, NSInsetRect(knob, -1.0, -3.0))) {
        _dragGrabOffset = p.x - NSMinX(knob);
    } else {
        // Clicking the track centers the knob under the pointer, then it
        // follows the pointer with that center grab offset.
        _dragGrabOffset = knobWidth / 2.0;
    }
    _dragGrabOffset = MAX(0.0, MIN(knobWidth, _dragGrabOffset));
    _sentDuringDrag = NO;
    _lastSentPercent = NSIntegerMin;
    _userDragging = YES;
    @try {
        [self pzApplyPointerX:p.x forceSend:self.isContinuous];
        NSEventMask mask = NSEventMaskLeftMouseDragged | NSEventMaskLeftMouseUp;
        for (;;) {
            if (window == nil) break;
            NSEvent *ev = [window nextEventMatchingMask:mask
                                               untilDate:[NSDate distantFuture]
                                                  inMode:NSEventTrackingRunLoopMode
                                                 dequeue:YES];
            if (ev == nil) break;
            NSEvent *latest = ev;
            CGFloat x = [self convertPoint:ev.locationInWindow fromView:nil].x;
            if (ev.type == NSEventTypeLeftMouseDragged) {
                // Drain everything already queued without waiting, using the
                // newest pointer position rather than replaying stale moves.
                for (;;) {
                    NSEvent *next = [window nextEventMatchingMask:mask
                                                         untilDate:[NSDate distantPast]
                                                            inMode:NSEventTrackingRunLoopMode
                                                           dequeue:YES];
                    if (next == nil) break;
                    latest = next;
                    x = [self convertPoint:next.locationInWindow fromView:nil].x;
                    if (next.type == NSEventTypeLeftMouseUp) break;
                }
            }
            BOOL isUp = latest.type == NSEventTypeLeftMouseUp;
            [self pzApplyPointerX:x forceSend:NO];
            if (isUp) {
                if (!self.isContinuous && self.action != NULL) {
                    _sentDuringDrag = YES;
                    [self sendAction:self.action to:self.target];
                }
                break;
            }
        }
    } @finally {
        _userDragging = NO;
    }
}
@end

/// Tiny target used by the selftest to count continuous fan-slider actions
/// without depending on the controller's pending-action side effects.
@interface PZSliderProbeTarget : NSObject
@property (nonatomic) NSInteger actionCount;
@property (nonatomic) double lastValue;
- (void)sliderChanged:(NSSlider *)sender;
@end
@implementation PZSliderProbeTarget
- (void)sliderChanged:(NSSlider *)sender {
    _actionCount += 1;
    _lastValue = sender.doubleValue;
}
@end

@interface PZKeyValueRow : NSView
@property (nonatomic, strong) NSTextField *titleLabel;
@property (nonatomic, strong) NSTextField *valueLabel;
@property (nonatomic) CGFloat valueWidth;
- (instancetype)initWithTitle:(NSString *)title value:(NSString *)value valueWidth:(CGFloat)valueWidth;
@end
@implementation PZKeyValueRow
- (instancetype)initWithTitle:(NSString *)title value:(NSString *)value valueWidth:(CGFloat)valueWidth {
    self = [super initWithFrame:NSMakeRect(0, 0, 300, 22)];
    if (self) {
        _valueWidth = valueWidth;
        _titleLabel = PZLabel(title, PZText(11.5, NSFontWeightRegular), PZSecondaryText());
        _valueLabel = PZLabel(value, PZDigits(12.0, NSFontWeightMedium), NSColor.labelColor);
        _valueLabel.alignment = NSTextAlignmentRight;
        [self addSubview:_titleLabel];
        [self addSubview:_valueLabel];
    }
    return self;
}
- (BOOL)isFlipped { return YES; }
- (void)layout {
    [super layout];
    CGFloat w = NSWidth(self.bounds), h = NSHeight(self.bounds);
    CGFloat vw = MIN(_valueWidth, w * 0.7);
    _titleLabel.frame = NSMakeRect(0, floor((h - 16.0) / 2.0), MAX(10.0, w - vw - 8.0), 16.0);
    _valueLabel.frame = NSMakeRect(w - vw, floor((h - 16.0) / 2.0), vw, 16.0);
}
- (void)setValue:(NSString *)value { self.valueLabel.stringValue = value ?: @"—"; }
- (void)setValueColor:(NSColor *)color { self.valueLabel.textColor = color ?: NSColor.labelColor; }
@end




static NSImage *PZSymbol(NSString *name, CGFloat size, NSFontWeight weight) {
    static NSMutableDictionary<NSString *, NSImage *> *cache;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{ cache = [NSMutableDictionary dictionary]; });
    NSString *key = [NSString stringWithFormat:@"%@|%.2f|%.2f", name, size, weight];
    NSImage *cached = cache[key];
    if (cached != nil) return cached;
    NSImage *img = [NSImage imageWithSystemSymbolName:name accessibilityDescription:name];
    if (!img) img = [NSImage imageWithSystemSymbolName:@"circle.fill" accessibilityDescription:name];
    NSImageSymbolConfiguration *cfg = [NSImageSymbolConfiguration configurationWithPointSize:size weight:weight];
    NSImage *configured = [img imageWithSymbolConfiguration:cfg];
    if (configured != nil) cache[key] = configured;
    return configured;
}

// Snapshot apply runs once per second for the open panel. Assigning an
// unchanged frame/visibility/string/image still wakes AppKit layout and
// display paths, so only touch properties that actually changed.
static inline void PZAssignHidden(NSView *view, BOOL hidden) {
    if (view != nil && view.hidden != hidden) view.hidden = hidden;
}
static inline void PZAssignFrame(NSView *view, NSRect frame) {
    if (view != nil && !NSEqualRects(view.frame, frame)) view.frame = frame;
}
static inline void PZAssignText(NSTextField *label, NSString *text) {
    if (label == nil) return;
    NSString *value = text != nil ? text : @"";
    if (![label.stringValue isEqualToString:value]) label.stringValue = value;
}
static inline void PZAssignTextColor(NSTextField *label, NSColor *color) {
    if (label == nil || color == nil) return;
    if (label.textColor == color || [label.textColor isEqual:color]) return;
    label.textColor = color;
}
static inline void PZAssignImage(NSImageView *view, NSImage *image) {
    if (view != nil && view.image != image) view.image = image;
}
static inline void PZAssignTint(NSImageView *view, NSColor *color) {
    if (view == nil || color == nil) return;
    if (view.contentTintColor == color || [view.contentTintColor isEqual:color]) return;
    view.contentTintColor = color;
}
static inline void PZAssignA11yLabel(NSView *view, NSString *label) {
    if (view == nil) return;
    NSString *value = label != nil ? label : @"";
    if (![view.accessibilityLabel isEqualToString:value]) view.accessibilityLabel = value;
}
static inline void PZAssignA11yValue(NSView *view, id value) {
    if (view == nil) return;
    if (value == nil) return;
    id current = view.accessibilityValue;
    if (current == value || [current isEqual:value]) return;
    view.accessibilityValue = value;
}

// Date formatters and calendars are expensive to allocate; the detailed and
// compact Clock/Weather pages rebuild their text at 1 Hz, so cache one object
// per format/locale/timezone combination on the main thread.
static NSDateFormatter *PZFormatterWithFormat(NSString *format, NSLocale *locale, NSTimeZone *tz) {
    static NSMutableDictionary<NSString *, NSDateFormatter *> *cache;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{ cache = [NSMutableDictionary dictionary]; });
    NSString *key = [NSString stringWithFormat:@"p|%@|%@|%@", format ?: @"", locale.localeIdentifier ?: @"", tz.name ?: @""];
    NSDateFormatter *formatter = cache[key];
    if (formatter == nil) {
        formatter = [[NSDateFormatter alloc] init];
        if (locale != nil) formatter.locale = locale;
        if (tz != nil) formatter.timeZone = tz;
        formatter.dateFormat = format ?: @"";
        cache[key] = formatter;
    }
    return formatter;
}
static NSDateFormatter *PZFormatterWithTemplate(NSString *tmpl, NSLocale *locale, NSTimeZone *tz) {
    static NSMutableDictionary<NSString *, NSDateFormatter *> *cache;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{ cache = [NSMutableDictionary dictionary]; });
    NSString *key = [NSString stringWithFormat:@"t|%@|%@|%@", tmpl ?: @"", locale.localeIdentifier ?: @"", tz.name ?: @""];
    NSDateFormatter *formatter = cache[key];
    if (formatter == nil) {
        formatter = [[NSDateFormatter alloc] init];
        NSLocale *loc = locale ?: NSLocale.currentLocale;
        formatter.locale = loc;
        if (tz != nil) formatter.timeZone = tz;
        formatter.dateFormat = [NSDateFormatter dateFormatFromTemplate:tmpl ?: @"" options:0 locale:loc];
        cache[key] = formatter;
    }
    return formatter;
}
static NSCalendar *PZGregorianCalendar(NSLocale *locale) {
    static NSMutableDictionary<NSString *, NSCalendar *> *cache;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{ cache = [NSMutableDictionary dictionary]; });
    NSString *key = locale.localeIdentifier ?: @"";
    NSCalendar *cal = cache[key];
    if (cal == nil) {
        cal = [[NSCalendar alloc] initWithCalendarIdentifier:NSCalendarIdentifierGregorian];
        if (locale != nil) cal.locale = locale;
        cache[key] = cal;
    }
    return cal;
}

static NSColor *PZSecondarySeriesColor(void) {
    return PZDynamic(^NSColor *(BOOL d){ return d ? PZRGB(0.56, 0.62, 0.74, 1) : PZRGB(0.34, 0.40, 0.56, 1); });
}

static NSTextField *PZAddLabel(NSView *parent, NSRect frame, NSString *text, NSFont *font, NSColor *color) {
    NSTextField *label = PZLabel(text, font, color);
    label.frame = frame;
    [parent addSubview:label];
    return label;
}

static NSTextField *PZAddRightLabel(NSView *parent, NSRect frame, NSString *text, NSFont *font, NSColor *color) {
    NSTextField *label = PZAddLabel(parent, frame, text, font, color);
    label.alignment = NSTextAlignmentRight;
    return label;
}

@interface PZPageView : NSView
@end
@implementation PZPageView
- (BOOL)isFlipped { return YES; }
@end

static const CGFloat PZVolumeRowHeight = 40.0;
static const CGFloat PZDriveHealthRowHeight = 46.0;

static NSString *PZVolumeKindLabel(NSInteger kind) {
    if (kind == 0) return PZLoc(@"disk.kind.boot");
    if (kind == 2) return PZLoc(@"disk.kind.network");
    return PZLoc(@"disk.kind.external");
}

static NSString *PZVolumeFSLabel(NSString *fs) {
    NSString *lower = [fs lowercaseString];
    if ([lower isEqualToString:@"smbfs"]) return @"SMB";
    if ([lower isEqualToString:@"afpfs"]) return @"AFP";
    if ([lower isEqualToString:@"nfs"]) return @"NFS";
    if ([lower isEqualToString:@"exfat"]) return @"exFAT";
    if (lower.length == 0) return @"—";
    return [fs uppercaseString];
}

@interface PZVolumeRowView : NSView
- (void)configureName:(NSString *)name detail:(NSString *)detail percent:(NSString *)percent
             fraction:(double)fraction color:(NSColor *)color symbol:(NSString *)symbol;
@end
@implementation PZVolumeRowView {
    NSImageView *_icon;
    NSTextField *_nameLabel, *_detailLabel, *_percentLabel;
    PZStackedBarView *_bar;
}
- (BOOL)isFlipped { return YES; }
- (instancetype)initWithFrame:(NSRect)frame {
    self = [super initWithFrame:frame];
    if (self) {
        _icon = [[NSImageView alloc] initWithFrame:NSMakeRect(12, 8, 20, 20)];
        _icon.imageScaling = NSImageScaleProportionallyUpOrDown;
        _icon.accessibilityElement = NO;
        [self addSubview:_icon];
        _nameLabel = PZAddLabel(self, NSMakeRect(40, 4, 228, 16), @"", PZText(12.0, NSFontWeightSemibold), NSColor.labelColor);
        _nameLabel.lineBreakMode = NSLineBreakByTruncatingMiddle;
        _percentLabel = PZAddRightLabel(self, NSMakeRect(270, 4, 86, 16), @"", PZDigits(12.0, NSFontWeightSemibold), PZAccent(PZAccentDisk));
        _detailLabel = PZAddLabel(self, NSMakeRect(40, 20, 316, 13), @"", PZText(9.5, NSFontWeightRegular), PZSecondaryText());
        _detailLabel.lineBreakMode = NSLineBreakByTruncatingMiddle;
        _bar = [[PZStackedBarView alloc] initWithFrame:NSMakeRect(40, 34, 316, 4)];
        _bar.accessibilityElement = NO;
        [self addSubview:_bar];
    }
    return self;
}
- (void)configureName:(NSString *)name detail:(NSString *)detail percent:(NSString *)percent
             fraction:(double)fraction color:(NSColor *)color symbol:(NSString *)symbol {
    _nameLabel.stringValue = name;
    _detailLabel.stringValue = detail;
    _percentLabel.stringValue = percent;
    _percentLabel.textColor = color;
    _icon.contentTintColor = color;
    _icon.image = PZSymbol(symbol, 13.0, NSFontWeightMedium);
    if (fraction >= 0.0) {
        double clamped = MIN(1.0, MAX(0.0, fraction));
        [_bar setValues:@[@(clamped), @(MAX(0.0, 1.0 - clamped))] colors:@[color]];
    } else {
        [_bar setValues:@[] colors:@[]];
    }
    _nameLabel.accessibilityLabel = name;
    _detailLabel.accessibilityLabel = detail;
    _percentLabel.accessibilityLabel = [NSString stringWithFormat:@"%@ %@", percent, PZLoc(@"used")];
}
@end

@interface PZVolumesCard : PZCardView
- (instancetype)initWithFrame:(NSRect)frame;
- (NSInteger)reloadWithVolumes:(NSArray *)volumes;
@end
@implementation PZVolumesCard {
    PZPageView *_doc;
    NSMutableArray<PZVolumeRowView *> *_rows;
    NSString *_bootName;
}
- (instancetype)initWithFrame:(NSRect)frame {
    self = [super initWithFrame:frame];
    if (self) {
        NSURL *bootURL = [NSURL fileURLWithPath:@"/"];
        NSDictionary *vals = [bootURL resourceValuesForKeys:@[NSURLVolumeNameKey] error:NULL];
        id vn = vals[NSURLVolumeNameKey];
        _bootName = [vn isKindOfClass:NSString.class] && [(NSString *)vn length] > 0 ? [vn copy] : @"Macintosh HD";
        NSTextField *cap = PZCaptionLabel(PZLoc(@"disk.volumes"), nil);
        cap.frame = NSMakeRect(14, 8, 300, 14);
        [self addSubview:cap];
        _doc = [[PZPageView alloc] initWithFrame:NSMakeRect(0, 26, NSWidth(frame), 4.0 * PZVolumeRowHeight)];
        _doc.autoresizingMask = NSViewWidthSizable;
        [self addSubview:_doc];
        _rows = [NSMutableArray array];
        for (NSInteger i = 0; i < 32; i++) {
            PZVolumeRowView *row = [[PZVolumeRowView alloc] initWithFrame:NSMakeRect(0, i * PZVolumeRowHeight, NSWidth(frame), PZVolumeRowHeight)];
            row.autoresizingMask = NSViewWidthSizable;
            row.hidden = YES;
            [_doc addSubview:row];
            [_rows addObject:row];
        }
    }
    return self;
}
- (NSInteger)reloadWithVolumes:(NSArray *)volumes {
    NSArray *sorted = [volumes sortedArrayUsingComparator:^NSComparisonResult(NSDictionary *a, NSDictionary *b) {
        NSInteger ka = (NSInteger)PZNum(a, @"kind"), kb = (NSInteger)PZNum(b, @"kind");
        if (ka != kb) return ka < kb ? NSOrderedAscending : NSOrderedDescending;
        return [PZStr(a, @"name") localizedCaseInsensitiveCompare:PZStr(b, @"name")];
    }];
    NSInteger n = MIN((NSInteger)sorted.count, (NSInteger)_rows.count);
    for (NSInteger i = 0; i < (NSInteger)_rows.count; i++) {
        PZVolumeRowView *row = _rows[(NSUInteger)i];
        row.hidden = i >= n;
        if (i >= n) continue;
        NSDictionary *v = sorted[(NSUInteger)i];
        NSInteger kind = (NSInteger)PZNum(v, @"kind");
        NSString *fs = PZVolumeFSLabel(PZStr(v, @"fs"));
        NSString *mount = PZStr(v, @"mount");
        NSString *name = PZStr(v, @"name");
        if ([mount isEqualToString:@"/"]) name = _bootName;
        if (name.length == 0) name = mount.length > 0 ? [mount lastPathComponent] : @"—";
        double total = PZNum(v, @"total"), avail = PZNum(v, @"available");
        double used = MAX(0.0, total - avail);
        double fraction = total > 0.0 ? MIN(1.0, MAX(0.0, used / total)) : -1.0;
        BOOL apfsBoot = kind == 0 && [[PZStr(v, @"fs") lowercaseString] isEqualToString:@"apfs"];
        NSString *detail;
        if (total > 0.0) {
            if (apfsBoot) {
                // statfs("/") reports the whole APFS container, so label the
                // percentage explicitly as the container instead of implying
                // the boot volume itself uses hundreds of gigabytes.
                detail = [NSString stringWithFormat:@"%@ · %@", PZLoc(@"disk.kind.container"),
                          PZLocFormat(@"free.of", PZFormatStorageBytes(avail, NO), PZFormatStorageBytes(total, NO))];
            } else {
                detail = [NSString stringWithFormat:@"%@ · %@ · %@", fs, PZVolumeKindLabel(kind),
                          PZLocFormat(@"free.of", PZFormatStorageBytes(avail, NO), PZFormatStorageBytes(total, NO))];
            }
        } else {
            detail = apfsBoot
                ? [NSString stringWithFormat:@"%@ · —", PZLoc(@"disk.kind.container")]
                : [NSString stringWithFormat:@"%@ · %@ · —", fs, PZVolumeKindLabel(kind)];
        }
        NSString *percent = total > 0.0 ? PZFormatPercent(used * 100.0 / total) : @"—";
        NSColor *color = kind == 2 ? PZAccent(PZAccentNetwork) : PZAccent(PZAccentDisk);
        NSString *symbol = kind == 0 ? @"internaldrive" : (kind == 2 ? @"network" : @"externaldrive");
        [row configureName:name detail:detail percent:percent fraction:fraction color:color symbol:symbol];
        row.frame = NSMakeRect(0, i * PZVolumeRowHeight, NSWidth(self.bounds), PZVolumeRowHeight);
    }
    if (n == 0) {
        PZVolumeRowView *row = _rows[0];
        row.hidden = NO;
        [row configureName:@"—" detail:@"—" percent:@"—" fraction:-1.0 color:PZSecondaryText() symbol:@"internaldrive"];
    }
    NSInteger visible = MAX(n, 1);
    _doc.frame = NSMakeRect(0, 26, NSWidth(self.bounds), visible * PZVolumeRowHeight);
    return visible;
}
@end

@interface PZDriveHealthRowView : NSView
- (void)configureName:(NSString *)name detail:(NSString *)detail percent:(NSString *)percent
             fraction:(double)fraction color:(NSColor *)color symbol:(NSString *)symbol tooltip:(NSString *)tooltip;
@end
@implementation PZDriveHealthRowView {
    NSImageView *_icon;
    NSTextField *_nameLabel, *_detailLabel, *_percentLabel;
    PZStackedBarView *_bar;
}
- (BOOL)isFlipped { return YES; }
- (instancetype)initWithFrame:(NSRect)frame {
    self = [super initWithFrame:frame];
    if (self) {
        _icon = [[NSImageView alloc] initWithFrame:NSMakeRect(12, 8, 20, 20)];
        _icon.imageScaling = NSImageScaleProportionallyUpOrDown;
        _icon.accessibilityElement = NO;
        [self addSubview:_icon];
        _nameLabel = PZAddLabel(self, NSMakeRect(40, 4, 232, 16), @"", PZText(12.0, NSFontWeightSemibold), NSColor.labelColor);
        _nameLabel.lineBreakMode = NSLineBreakByTruncatingMiddle;
        _percentLabel = PZAddRightLabel(self, NSMakeRect(254, 4, 102, 16), @"", PZDigits(11.0, NSFontWeightSemibold), PZAccent(PZAccentDisk));
        _detailLabel = PZAddLabel(self, NSMakeRect(40, 20, 316, 13), @"", PZText(9.5, NSFontWeightRegular), PZSecondaryText());
        _detailLabel.lineBreakMode = NSLineBreakByTruncatingTail;
        _bar = [[PZStackedBarView alloc] initWithFrame:NSMakeRect(40, 36, 316, 4)];
        _bar.accessibilityElement = NO;
        [self addSubview:_bar];
    }
    return self;
}
- (void)configureName:(NSString *)name detail:(NSString *)detail percent:(NSString *)percent
             fraction:(double)fraction color:(NSColor *)color symbol:(NSString *)symbol tooltip:(NSString *)tooltip {
    _nameLabel.stringValue = name ?: @"";
    _detailLabel.stringValue = detail ?: @"";
    _percentLabel.stringValue = percent ?: @"";
    _percentLabel.textColor = color;
    _icon.contentTintColor = color;
    _icon.image = PZSymbol(symbol, 13.0, NSFontWeightMedium);
    if (fraction >= 0.0) {
        double clamped = MIN(1.0, MAX(0.0, fraction));
        [_bar setValues:@[@(clamped), @(MAX(0.0, 1.0 - clamped))] colors:@[color]];
    } else {
        [_bar setValues:@[] colors:@[]];
    }
    self.toolTip = tooltip;
    _nameLabel.accessibilityLabel = name;
    _detailLabel.accessibilityLabel = detail;
    _percentLabel.accessibilityLabel = [NSString stringWithFormat:@"%@, %@", percent, detail];
}
@end

@interface PZDriveHealthCard : PZCardView
- (instancetype)initWithFrame:(NSRect)frame;
- (NSInteger)reloadWithDrives:(NSArray *)drives;
@end
@implementation PZDriveHealthCard {
    PZPageView *_doc;
    NSMutableArray<PZDriveHealthRowView *> *_rows;
}
- (instancetype)initWithFrame:(NSRect)frame {
    self = [super initWithFrame:frame];
    if (self) {
        NSTextField *cap = PZCaptionLabel(PZLoc(@"nvme.health"), nil);
        cap.frame = NSMakeRect(14, 8, 300, 14);
        [self addSubview:cap];
        _doc = [[PZPageView alloc] initWithFrame:NSMakeRect(0, 26, NSWidth(frame), PZDriveHealthRowHeight)];
        _doc.autoresizingMask = NSViewWidthSizable;
        [self addSubview:_doc];
        _rows = [NSMutableArray array];
        for (NSInteger i = 0; i < 8; i++) {
            PZDriveHealthRowView *row = [[PZDriveHealthRowView alloc] initWithFrame:NSMakeRect(0, i * PZDriveHealthRowHeight, NSWidth(frame), PZDriveHealthRowHeight)];
            row.autoresizingMask = NSViewWidthSizable;
            row.hidden = YES;
            [_doc addSubview:row];
            [_rows addObject:row];
        }
    }
    return self;
}
- (NSInteger)reloadWithDrives:(NSArray *)drives {
    NSInteger n = MIN((NSInteger)drives.count, (NSInteger)_rows.count);
    for (NSInteger i = 0; i < (NSInteger)_rows.count; i++) {
        PZDriveHealthRowView *row = _rows[(NSUInteger)i];
        row.hidden = i >= n;
        if (i >= n) continue;
        NSDictionary *d = drives[(NSUInteger)i];
        if (![d isKindOfClass:NSDictionary.class]) { row.hidden = YES; continue; }
        NSString *name = PZStr(d, @"name");
        if (name.length == 0) name = @"NVMe SSD";
        BOOL internal = PZBool(d, @"internal");
        NSInteger usedPct = MAX(0, (NSInteger)llround(PZNum(d, @"used_pct")));
        NSInteger spare = (NSInteger)llround(PZNum(d, @"spare"));
        NSInteger threshold = (NSInteger)llround(PZNum(d, @"spare_threshold"));
        NSInteger critical = (NSInteger)llround(PZNum(d, @"critical"));
        double written = PZNum(d, @"written"), readBytes = PZNum(d, @"read");
        NSInteger life = MAX(0, 100 - usedPct);
        NSString *location = internal ? PZLoc(@"nvme.internal") : PZLoc(@"nvme.external");
        BOOL spareLow = threshold > 0 && spare < threshold;
        NSString *detail = [NSString stringWithFormat:@"%@ · %@ · %@ · %@", location,
            PZLocFormat(@"nvme.life_fmt", (int)life),
            PZLocFormat(@"nvme.written_fmt", PZFormatStorageBytes(written, NO)),
            PZLocFormat(@"nvme.read_fmt", PZFormatStorageBytes(readBytes, NO))];
        if (spareLow) detail = [detail stringByAppendingFormat:@" · %@", PZLocFormat(@"nvme.spare_fmt", (int)spare)];
        if (critical != 0) detail = [detail stringByAppendingFormat:@" · %@", PZLoc(@"pressure.warning")];
        NSString *percent = PZLocFormat(@"nvme.used_fmt", (int)usedPct);
        NSColor *color = PZAccent(PZAccentCharge);
        if (critical != 0 || usedPct >= 90) color = PZAccent(PZAccentTemperature);
        else if (usedPct >= 75 || spareLow) color = NSColor.systemOrangeColor;
        NSMutableArray<NSString *> *tips = [NSMutableArray arrayWithObject:name];
        [tips addObject:[NSString stringWithFormat:@"%@ · %@", location, percent]];
        [tips addObject:PZLocFormat(@"nvme.life_fmt", (int)life)];
        [tips addObject:[NSString stringWithFormat:@"%@: %@", PZLoc(@"nvme.written"), PZFormatStorageBytes(written, NO)]];
        [tips addObject:[NSString stringWithFormat:@"%@: %@", PZLoc(@"nvme.read"), PZFormatStorageBytes(readBytes, NO)]];
        [tips addObject:PZLocFormat(@"nvme.spare_fmt", (int)spare)];
        if (critical != 0) [tips addObject:PZLocFormat(@"nvme.critical_fmt", (unsigned int)critical)];
        NSString *symbol = internal ? @"internaldrive" : @"externaldrive";
        [row configureName:name detail:detail percent:percent fraction:usedPct / 100.0 color:color symbol:symbol tooltip:[tips componentsJoinedByString:@"\n"]];
        row.frame = NSMakeRect(0, i * PZDriveHealthRowHeight, NSWidth(self.bounds), PZDriveHealthRowHeight);
    }
    _doc.frame = NSMakeRect(0, 26, NSWidth(self.bounds), MAX(1, n) * PZDriveHealthRowHeight);
    return n;
}
@end

static NSString *PZNetInterfaceTypeLabel(NSInteger kind) {
    if (kind == 1) return PZLoc(@"net.type.wifi");
    if (kind == 2) return PZLoc(@"net.type.vpn");
    if (kind == 3) return PZLoc(@"net.type.bridge");
    return PZLoc(@"net.type.ethernet");
}

@interface PZNetInterfaceRowView : NSView
- (void)configureName:(NSString *)name detail:(NSString *)detail address:(NSString *)address
                symbol:(NSString *)symbol color:(NSColor *)color active:(BOOL)active tooltip:(NSString *)tooltip;
@end
@implementation PZNetInterfaceRowView {
    NSImageView *_icon;
    NSTextField *_nameLabel, *_detailLabel, *_addressLabel;
}
- (BOOL)isFlipped { return YES; }
- (instancetype)initWithFrame:(NSRect)frame {
    self = [super initWithFrame:frame];
    if (self) {
        _icon = [[NSImageView alloc] initWithFrame:NSMakeRect(12, 10, 20, 20)];
        _icon.imageScaling = NSImageScaleProportionallyUpOrDown;
        _icon.accessibilityElement = NO;
        [self addSubview:_icon];
        _nameLabel = PZAddLabel(self, NSMakeRect(40, 4, 172, 16), @"", PZText(12.0, NSFontWeightSemibold), NSColor.labelColor);
        _nameLabel.lineBreakMode = NSLineBreakByTruncatingMiddle;
        _addressLabel = PZAddRightLabel(self, NSMakeRect(214, 4, 142, 16), @"", PZDigits(10.5, NSFontWeightSemibold), PZAccent(PZAccentNetwork));
        _addressLabel.lineBreakMode = NSLineBreakByTruncatingMiddle;
        _detailLabel = PZAddLabel(self, NSMakeRect(40, 21, 316, 13), @"", PZText(9.5, NSFontWeightRegular), PZSecondaryText());
        _detailLabel.lineBreakMode = NSLineBreakByTruncatingMiddle;
    }
    return self;
}
- (void)configureName:(NSString *)name detail:(NSString *)detail address:(NSString *)address
                symbol:(NSString *)symbol color:(NSColor *)color active:(BOOL)active tooltip:(NSString *)tooltip {
    _nameLabel.stringValue = name ?: @"";
    _nameLabel.textColor = active ? NSColor.labelColor : PZSecondaryText();
    _detailLabel.stringValue = detail ?: @"";
    _addressLabel.stringValue = address ?: @"";
    _addressLabel.textColor = active ? (color ?: PZAccent(PZAccentNetwork)) : PZTertiaryText();
    _icon.contentTintColor = color ?: PZSecondaryText();
    _icon.image = PZSymbol(symbol, 13.0, NSFontWeightMedium);
    self.toolTip = tooltip;
    _nameLabel.accessibilityLabel = name;
    _detailLabel.accessibilityLabel = detail;
    _addressLabel.accessibilityLabel = address;
}
@end

@interface PZNetInterfacesCard : PZCardView
- (instancetype)initWithFrame:(NSRect)frame;
- (NSInteger)reloadWithInterfaces:(NSArray *)ifaces;
@end
@implementation PZNetInterfacesCard {
    PZPageView *_doc;
    NSMutableArray<PZNetInterfaceRowView *> *_rows;
}
- (instancetype)initWithFrame:(NSRect)frame {
    self = [super initWithFrame:frame];
    if (self) {
        NSTextField *cap = PZCaptionLabel(PZLoc(@"net.ifaces"), nil);
        cap.frame = NSMakeRect(14, 8, 300, 14);
        [self addSubview:cap];
        _doc = [[PZPageView alloc] initWithFrame:NSMakeRect(0, 26, NSWidth(frame), PZVolumeRowHeight)];
        _doc.autoresizingMask = NSViewWidthSizable;
        [self addSubview:_doc];
        _rows = [NSMutableArray array];
        for (NSInteger i = 0; i < 16; i++) {
            PZNetInterfaceRowView *row = [[PZNetInterfaceRowView alloc] initWithFrame:NSMakeRect(0, i * PZVolumeRowHeight, NSWidth(frame), PZVolumeRowHeight)];
            row.autoresizingMask = NSViewWidthSizable;
            row.hidden = YES;
            [_doc addSubview:row];
            [_rows addObject:row];
        }
    }
    return self;
}
- (NSInteger)reloadWithInterfaces:(NSArray *)ifaces {
    NSInteger n = MIN((NSInteger)ifaces.count, (NSInteger)_rows.count);
    for (NSInteger i = 0; i < (NSInteger)_rows.count; i++) {
        PZNetInterfaceRowView *row = _rows[(NSUInteger)i];
        row.hidden = i >= n;
        if (i >= n) continue;
        id item = ifaces[(NSUInteger)i];
        if (![item isKindOfClass:NSDictionary.class]) { row.hidden = YES; continue; }
        NSDictionary *d = item;
        NSInteger kind = (NSInteger)PZNum(d, @"kind");
        NSString *name = PZStr(d, @"name"), *bsd = PZStr(d, @"bsd");
        NSString *ipv4 = PZStr(d, @"ipv4"), *ipv6 = PZStr(d, @"ipv6");
        NSString *typeLabel = PZNetInterfaceTypeLabel(kind);
        if (name.length == 0) name = typeLabel;
        NSString *detail = bsd.length > 0 ? [NSString stringWithFormat:@"%@ · %@", typeLabel, bsd] : typeLabel;
        NSString *address = ipv4.length > 0 ? ipv4 : (ipv6.length > 0 ? ipv6 : PZLoc(@"net.noip"));
        NSColor *color = kind == 2 ? PZAccent(PZAccentDisk) : PZAccent(PZAccentNetwork);
        NSString *symbol = kind == 1 ? @"wifi" : (kind == 2 ? @"lock.shield" : (kind == 3 ? @"point.3.connected.trianglepath.dotted" : @"cable.connector"));
        NSMutableArray<NSString *> *tips = [NSMutableArray arrayWithObject:[NSString stringWithFormat:@"%@ · %@", name, detail]];
        if (ipv4.length > 0) [tips addObject:[@"IPv4: " stringByAppendingString:ipv4]];
        if (ipv6.length > 0) [tips addObject:[@"IPv6: " stringByAppendingString:ipv6]];
        [row configureName:name detail:detail address:address symbol:symbol color:color active:YES tooltip:[tips componentsJoinedByString:@"\n"]];
        row.frame = NSMakeRect(0, i * PZVolumeRowHeight, NSWidth(self.bounds), PZVolumeRowHeight);
    }
    if (n == 0) {
        PZNetInterfaceRowView *row = _rows[0];
        row.hidden = NO;
        [row configureName:PZLoc(@"net.noifaces") detail:@"" address:@"" symbol:@"network.slash" color:PZSecondaryText() active:NO tooltip:nil];
    }
    NSInteger visible = MAX(n, 1);
    _doc.frame = NSMakeRect(0, 26, NSWidth(self.bounds), visible * PZVolumeRowHeight);
    return visible;
}
@end

static NSView *PZMakeEmptyState(NSRect frame, NSString *symbol, NSString *title, NSString *subtitle, NSString *mono) {
    NSView *container = [[PZPageView alloc] initWithFrame:frame];
    container.autoresizingMask = NSViewWidthSizable | NSViewHeightSizable;
    CGFloat mid = NSHeight(frame) / 2.0;
    NSImageView *iv = [[NSImageView alloc] initWithFrame:NSMakeRect(0, mid - 92, NSWidth(frame), 46)];
    iv.image = PZSymbol(symbol, 34.0, NSFontWeightRegular);
    iv.contentTintColor = PZTertiaryText();
    iv.imageAlignment = NSImageAlignCenter;
    iv.imageScaling = NSImageScaleNone;
    [container addSubview:iv];
    NSTextField *t = PZAddLabel(container, NSMakeRect(20, mid - 36, NSWidth(frame) - 40, 22), title, PZText(15.0, NSFontWeightSemibold), PZSecondaryText());
    t.alignment = NSTextAlignmentCenter; t.tag = 901;
    NSTextField *s = PZAddLabel(container, NSMakeRect(20, mid - 10, NSWidth(frame) - 40, 18), subtitle, PZText(11.5, NSFontWeightRegular), PZTertiaryText());
    s.alignment = NSTextAlignmentCenter; s.tag = 902;
    if (mono.length > 0) {
        NSTextField *m = PZAddLabel(container, NSMakeRect(20, mid + 18, NSWidth(frame) - 40, 18), mono, PZDigits(11.5, NSFontWeightRegular), PZSecondaryText());
        m.alignment = NSTextAlignmentCenter; m.tag = 903;
    }
    return container;
}

typedef void (^PZApplyBlock)(NSDictionary *snap);

#pragma mark - Detailed page footer

static NSString *PZCompass(double deg);
static NSLocale *PZLocale(void);

static double PZDetailTemp(NSDictionary *snap, NSString *label) {
    for (id t in PZArr(PZDict(snap, @"sensors"), @"temps")) {
        if (![t isKindOfClass:NSDictionary.class]) continue;
        if ([PZStr(t, @"label") isEqualToString:label]) {
            double c = PZNum(t, @"celsius");
            return PZValidHardwareTemp(c) ? c : -1000.0;
        }
    }
    return -1000.0;
}

static NSString *PZDetailTempText(NSDictionary *snap, NSString *label) {
    double t = PZDetailTemp(snap, label);
    return PZValidHardwareTemp(t) ? PZFormatTemp(t, YES) : @"—";
}

static NSString *PZDetailFanText(NSDictionary *snap, NSUInteger index) {
    NSArray *fans = PZArr(PZDict(snap, @"sensors"), @"fans");
    if (index >= fans.count || ![fans[index] isKindOfClass:NSDictionary.class]) return @"—";
    double actual = PZNum(fans[index], @"actual");
    return actual > 0.0 ? PZFormatRPM(actual) : @"—";
}

static NSString *PZPowerValueText(NSDictionary *p, NSString *key) {
    if (!PZBool(p, @"available")) return @"—";
    double v = PZNum(p, key);
    BOOL nativePower = ![PZStr(p, @"source") isEqualToString:@"smc"];
    BOOL knownZero = nativePower && ([key isEqualToString:@"cpu_mw"] || [key isEqualToString:@"gpu_mw"] || [key isEqualToString:@"ane_mw"]);
    return (v > 0.0 || knownZero) ? PZFormatWatts(v) : @"—";
}

static NSString *PZDetailPowerText(NSDictionary *snap, NSString *key) {
    return PZPowerValueText(PZDict(snap, @"power"), key);
}

static NSString *PZDetailTopProc(NSDictionary *snap, NSString *section, NSString *field) {
    NSArray *top = PZArr(PZDict(snap, section), @"top");
    if (top.count == 0 || ![top[0] isKindOfClass:NSDictionary.class]) return @"—";
    NSString *name = PZStr(top[0], @"name");
    if (name.length == 0) return @"—";
    if (name.length > 14) name = [[name substringToIndex:14] stringByAppendingString:@"…"];
    return [NSString stringWithFormat:@"%@ %@", name, PZFormatPercent(PZNum(top[0], field))];
}

static NSString *PZDetailSwapText(NSDictionary *snap) {
    NSDictionary *m = PZDict(snap, @"memory");
    double used = PZNum(m, @"swap_used"), total = PZNum(m, @"swap_total");
    if (total <= 0.0 && used <= 0.0) return @"—";
    return [NSString stringWithFormat:@"%@ / %@", PZFormatBytes(used, NO), PZFormatBytes(total, NO)];
}

static double PZDetailArrExtreme(NSArray *arr, BOOL wantMax) {
    BOOL any = NO;
    double best = 0.0;
    for (id v in arr) {
        if (![v isKindOfClass:NSNumber.class]) continue;
        double d = [v doubleValue];
        if (!isfinite(d)) continue;
        if (!any) { best = d; any = YES; }
        else best = wantMax ? MAX(best, d) : MIN(best, d);
    }
    return any ? best : 0.0;
}

static double PZDetailArrAvg(NSArray *arr) {
    double sum = 0.0; NSUInteger n = 0;
    for (id v in arr) {
        if (![v isKindOfClass:NSNumber.class]) continue;
        double d = [v doubleValue];
        if (!isfinite(d)) continue;
        sum += d; n += 1;
    }
    return n > 0 ? sum / (double)n : 0.0;
}

static NSString *PZDetailBatteryPower(NSDictionary *snap) {
    NSDictionary *b = PZDict(snap, @"battery");
    if (!PZBool(b, @"present")) return @"—";
    return PZFormatBatteryPower(PZNum(b, @"power_mw"));
}

static NSString *PZDetailBatteryTemp(NSDictionary *snap) {
    NSDictionary *b = PZDict(snap, @"battery");
    if (!PZBool(b, @"present")) return @"—";
    double c = PZNum(b, @"temperature_c");
    return PZValidHardwareTemp(c) ? PZFormatTemp(c, YES) : @"—";
}

static NSArray<NSString *> *PZDetailFooterLabelKeys(NSInteger index) {
    switch (index) {
        case 0: return @[@"hover.cpu.temp", @"hover.gpu.temp", @"hover.fans", @"hover.chip",
                         @"detail.topcpu", @"detail.topmem", @"swap", @"detail.uptime"];
        case 1: return @[@"hover.cpu.temp", @"hover.gpu.temp", @"detail.fan1", @"hover.chip",
                         @"detail.topcpu", @"detail.topmem", @"swap", @"pressure"];
        case 2: return @[@"user", @"system", @"sensors.pcores", @"sensors.ecores",
                         @"hover.gpu.freq", @"hover.cpu.temp", @"hover.chip", @"detail.topcpu"];
        case 3: return @[@"app", @"wired", @"compressed", @"cached",
                         @"free", @"swap.used", @"swap", @"detail.topmem"];
        case 4: return @[@"capacity.total", @"used", @"available", @"smart",
                         @"read.total", @"write.total", @"detail.peakread", @"detail.peakwrite"];
        case 5: return @[@"ip.address", @"public.ip", @"ping", @"connection",
                         @"detail.peakdown", @"detail.peakup", @"received.total", @"sent.total"];
        case 6: return @[@"detail.device", @"detail.metal", @"cores", @"gpu.renderer",
                         @"gpu.tiler", @"gpu.temp", @"gpu.freq", @"hover.vram"];
        case 7: return @[@"health", @"cycles", @"battery.temperature", @"battery.power",
                         @"detail.min60", @"detail.max60", @"detail.avg60", @"battery.energy"];
        case 8: return @[@"hover.cpu.temp", @"hover.gpu.temp", @"detail.fan1", @"detail.fan2",
                         @"hover.chip", @"detail.syspower", @"ram", @"battery.temperature"];
        case 9: return @[@"cpu", @"gpu", @"ane", @"system",
                         @"ram", @"hover.chip", @"detail.dcpower", @"detail.adapter"];
        case 10: return @[@"detail.feels", @"wind", @"humidity", @"weather.pressure",
                          @"cloud.cover", @"precipitation", @"detail.sunrise", @"detail.sunset"];
        case 11: return @[@"detail.timezone", @"detail.utcoffset", @"detail.utctime", @"detail.locale",
                          @"detail.week", @"detail.dayyear", @"detail.epoch", @"detail.weekday"];
        case 12: return @[@"rule.thr.cpu", @"rule.thr.disk", @"rule.thr.battery", @"rule.thr.temp",
                          @"rule.thr.cooldown", @"detail.enabled", @"detail.active", @"detail.alerts"];
        default: return @[@"", @"", @"", @"", @"", @"", @"", @""];
    }
}

static NSString *PZDetailDcInText(NSDictionary *snap) {
    NSDictionary *p = PZDict(snap, @"power");
    double dcMw = PZNum(p, @"smc_dc_mw");
    return dcMw > 0.0 ? PZFormatWatts(dcMw) : @"—";
}

static NSString *PZDetailAdapterText(NSDictionary *snap) {
    NSDictionary *p = PZDict(snap, @"power");
    double v = PZNum(p, @"smc_adapter_v"), a = PZNum(p, @"smc_adapter_a");
    return (v > 0.0 || a > 0.0) ? [NSString stringWithFormat:@"%.1fV %.1fA", v, a] : @"—";
}

static NSArray<NSString *> *PZDetailFooterValues(NSInteger index, NSDictionary *snap) {
    NSDictionary *cpu = PZDict(snap, @"cpu");
    NSDictionary *mem = PZDict(snap, @"memory");
    NSDictionary *disk = PZDict(snap, @"disk");
    NSDictionary *net = PZDict(snap, @"network");
    NSDictionary *gpu = PZDict(snap, @"gpu");
    NSDictionary *batt = PZDict(snap, @"battery");
    NSDictionary *power = PZDict(snap, @"power");
    NSString *dash = @"—";
    switch (index) {
        case 0: {
            uint64_t up = PZU64(PZDict(snap, @"app"), @"uptime");
            uint64_t sleep = PZAppSleepSeconds(snap);
            NSString *upText = sleep > 0ULL ? [NSString stringWithFormat:@"%@ · %@ %@", PZFormatUptime(up), PZLoc(@"sleep"), PZFormatDuration(sleep)] : PZFormatUptime(up);
            return @[PZDetailTempText(snap, @"cpu"), PZDetailTempText(snap, @"gpu"), PZDetailFanText(snap, 0),
                     PZDetailPowerText(snap, @"chip_mw"), PZDetailTopProc(snap, @"cpu", @"cpu"),
                     PZDetailTopProc(snap, @"memory", @"mem"), PZDetailSwapText(snap), upText];
        }
        case 1:
            return @[PZDetailTempText(snap, @"cpu"), PZDetailTempText(snap, @"gpu"), PZDetailFanText(snap, 0),
                     PZDetailPowerText(snap, @"chip_mw"), PZDetailTopProc(snap, @"cpu", @"cpu"),
                     PZDetailTopProc(snap, @"memory", @"mem"), PZDetailSwapText(snap),
                     PZFormatPercent(PZNum(mem, @"pressure_pct"))];
        case 2:
            return @[PZFormatPercent(PZNum(cpu, @"user")), PZFormatPercent(PZNum(cpu, @"system")),
                     PZFormatFreq(PZNum(power, @"p_mhz")), PZFormatFreq(PZNum(power, @"e_mhz")),
                     PZFormatFreq(PZNum(power, @"gpu_mhz")), PZDetailTempText(snap, @"cpu"),
                     PZDetailPowerText(snap, @"chip_mw"), PZDetailTopProc(snap, @"cpu", @"cpu")];
        case 3:
            return @[PZFormatBytes(PZNum(mem, @"app"), NO), PZFormatBytes(PZNum(mem, @"wired"), NO),
                     PZFormatBytes(PZNum(mem, @"compressed"), NO), PZFormatBytes(PZNum(mem, @"cached"), NO),
                     PZFormatBytes(PZNum(mem, @"free"), NO), PZFormatBytes(PZNum(mem, @"swap_used"), NO),
                     PZFormatBytes(PZNum(mem, @"swap_total"), NO), PZDetailTopProc(snap, @"memory", @"mem")];
        case 4:
            return @[PZFormatStorageBytes(PZNum(disk, @"total"), NO), PZFormatStorageBytes(MAX(0.0, PZNum(disk, @"total") - PZNum(disk, @"available")), NO),
                     PZFormatStorageBytes(PZNum(disk, @"available"), NO), PZLoc(PZStr(disk, @"smart_key")),
                     PZFormatStorageBytes(PZNum(disk, @"read_total"), NO), PZFormatStorageBytes(PZNum(disk, @"write_total"), NO),
                     PZFormatStorageBytes(PZDetailArrExtreme(PZArr(disk, @"read_history"), YES), YES),
                     PZFormatStorageBytes(PZDetailArrExtreme(PZArr(disk, @"write_history"), YES), YES)];
        case 5: {
            NSString *status = PZStr(net, @"status_key");
            if (status.length == 0) status = @"net.checking";
            BOOL online = [status isEqualToString:@"net.online"];
            NSString *ip = PZStr(net, @"ip"), *pub = PZStr(net, @"public_ip");
            return @[ip.length > 0 ? ip : dash, pub.length > 0 ? pub : dash,
                     online ? [NSString stringWithFormat:@"%.1f ms", PZNum(net, @"ping_ms")] : dash,
                     PZLoc(status),
                     PZFormatBytes(PZDetailArrExtreme(PZArr(net, @"rx_history"), YES), YES),
                     PZFormatBytes(PZDetailArrExtreme(PZArr(net, @"tx_history"), YES), YES),
                     PZFormatBytes(PZNum(net, @"rx_total"), NO), PZFormatBytes(PZNum(net, @"tx_total"), NO)];
        }
        case 6: {
            BOOL ok = PZBool(gpu, @"available");
            NSString *name = PZStr(gpu, @"name"), *metal = PZStr(gpu, @"metal");
            double cores = PZNum(gpu, @"cores");
            return @[ok && name.length > 0 ? name : dash, ok && metal.length > 0 ? metal : dash,
                     ok && cores > 0.0 ? [NSString stringWithFormat:@"%.0f", cores] : dash,
                     ok ? PZFormatPercent(PZNum(gpu, @"renderer_util")) : dash,
                     ok ? PZFormatPercent(PZNum(gpu, @"tiler_util")) : dash,
                     (ok && PZValidHardwareTemp(PZNum(gpu, @"temp_c"))) ? PZFormatTemp(PZNum(gpu, @"temp_c"), YES) : dash,
                     ok ? PZFormatFreq(PZNum(gpu, @"freq_mhz")) : dash,
                     ok ? PZFormatBytes(PZNum(gpu, @"mem_in_use"), NO) : dash];
        }
        case 7: {
            BOOL present = PZBool(batt, @"present");
            double health = PZNum(batt, @"health"), cycles = PZNum(batt, @"cycles");
            NSArray *hist = PZArr(batt, @"history");
            BOOL low = PZBool(batt, @"low_power");
            if (!present) return @[dash, dash, dash, dash, dash, dash, dash, dash];
            return @[health > 0.0 ? PZFormatPercent(health) : dash,
                     cycles > 0.0 ? [NSString stringWithFormat:@"%.0f", cycles] : dash,
                     PZDetailBatteryTemp(snap), PZDetailBatteryPower(snap),
                     hist.count > 0 ? PZFormatPercent(PZDetailArrExtreme(hist, NO)) : dash,
                     hist.count > 0 ? PZFormatPercent(PZDetailArrExtreme(hist, YES)) : dash,
                     hist.count > 0 ? PZFormatPercent(PZDetailArrAvg(hist)) : dash,
                     low ? PZLoc(@"battery.energy.low") : PZLoc(@"battery.energy.auto")];
        }
        case 8:
            return @[PZDetailTempText(snap, @"cpu"), PZDetailTempText(snap, @"gpu"), PZDetailFanText(snap, 0),
                     PZDetailFanText(snap, 1), PZDetailPowerText(snap, @"chip_mw"),
                     PZDetailPowerText(snap, @"sys_mw"), PZDetailPowerText(snap, @"ram_mw"),
                     PZDetailBatteryTemp(snap)];
        case 9:
            return @[PZDetailPowerText(snap, @"cpu_mw"), PZDetailPowerText(snap, @"gpu_mw"),
                     PZDetailPowerText(snap, @"ane_mw"), PZDetailPowerText(snap, @"sys_mw"),
                     PZDetailPowerText(snap, @"ram_mw"), PZDetailPowerText(snap, @"chip_mw"),
                     PZDetailDcInText(snap), PZDetailAdapterText(snap)];
        case 10: {
            NSDictionary *w = PZDict(snap, @"weather");
            if (!PZBool(w, @"available")) return @[dash, dash, dash, dash, dash, dash, dash, dash];
            return @[PZFormatTemp(PZNum(w, @"feels_c"), YES),
                     [NSString stringWithFormat:@"%.0f km/h %@", PZNum(w, @"wind_kmh"), PZCompass(PZNum(w, @"wind_deg"))],
                     PZFormatPercent(PZNum(w, @"humidity")),
                     [NSString stringWithFormat:@"%.0f hPa", PZNum(w, @"pressure_hpa")],
                     PZFormatPercent(PZNum(w, @"cloud_pct")),
                     [NSString stringWithFormat:@"%.1f mm", PZNum(w, @"precip_mm")],
                     PZStr(w, @"sunrise").length > 0 ? PZStr(w, @"sunrise") : dash,
                     PZStr(w, @"sunset").length > 0 ? PZStr(w, @"sunset") : dash];
        }
        case 11: {
            NSDate *now = [NSDate date];
            NSTimeZone *local = [NSTimeZone localTimeZone];
            NSInteger off = [local secondsFromGMTForDate:now];
            NSDateFormatter *utcFmt = PZFormatterWithFormat(@"HH:mm:ss", nil, [NSTimeZone timeZoneWithAbbreviation:@"UTC"]);
            NSCalendar *cal = PZGregorianCalendar(PZLocale());
            NSInteger week = [cal component:NSCalendarUnitWeekOfYear fromDate:now];
            NSInteger dayOfYear = [cal ordinalityOfUnit:NSCalendarUnitDay inUnit:NSCalendarUnitYear forDate:now];
            NSDateFormatter *weekdayFmt = PZFormatterWithTemplate(@"EEEE", PZLocale(), nil);
            NSString *localeId = [PZLocale().localeIdentifier stringByReplacingOccurrencesOfString:@"_" withString:@"-"];
            NSRange atRange = [localeId rangeOfString:@"@"];
            if (atRange.location != NSNotFound) localeId = [localeId substringToIndex:atRange.location];
            return @[local.name ?: dash,
                     [NSString stringWithFormat:@"UTC%@%02ld:%02ld", off >= 0 ? @"+" : @"-", (long)(labs(off) / 3600), (long)((labs(off) % 3600) / 60)],
                     [utcFmt stringFromDate:now],
                     localeId.length > 0 ? localeId : dash,
                     [NSString stringWithFormat:@"W%02ld", (long)week],
                     [NSString stringWithFormat:@"%ld", (long)dayOfYear],
                     [NSString stringWithFormat:@"%.0f", floor(now.timeIntervalSince1970)],
                     [weekdayFmt stringFromDate:now]];
        }
        case 12: {
            NSArray *rules = PZArr(snap, @"rules");
            double cpuT = 90.0, diskT = 8.0, batT = 20.0, tempT = 95.0, coolS = 300.0;
            NSInteger enabled = 0, active = 0;
            for (id item in rules) {
                if (![item isKindOfClass:NSDictionary.class]) continue;
                NSDictionary *r = item;
                int kind = (int)PZNum(r, @"kind");
                double th = PZNum(r, @"threshold");
                if (kind == 1) { cpuT = th; coolS = PZNum(r, @"cooldown_s"); }
                else if (kind == 3) diskT = th;
                else if (kind == 4) batT = th;
                else if (kind == 5) tempT = th;
                id ev = r[@"enabled"];
                BOOL en = [ev isKindOfClass:NSNumber.class] ? [ev boolValue] : YES;
                if (en) enabled += 1;
                if (en && PZBool(r, @"active")) active += 1;
            }
            NSInteger total = (NSInteger)rules.count;
            NSUserDefaults *ud = [NSUserDefaults standardUserDefaults];
            id alertsValue = [ud objectForKey:@"PZAlertsEnabled"];
            BOOL alerts = alertsValue == nil ? YES : [alertsValue boolValue];
            if (total == 0) return @[dash, dash, dash, dash, dash, dash, dash, alerts ? PZLoc(@"detail.on") : PZLoc(@"detail.off")];
            return @[PZFormatPercent(cpuT), PZFormatPercent(diskT), PZFormatPercent(batT), PZFormatTemp(tempT, YES),
                     PZLocFormat(@"rule.minutes", (int)llround(coolS / 60.0)),
                     [NSString stringWithFormat:@"%ld / %ld", (long)enabled, (long)total],
                     [NSString stringWithFormat:@"%ld", (long)active],
                     alerts ? PZLoc(@"detail.on") : PZLoc(@"detail.off")];
        }
        default:
            return @[dash, dash, dash, dash, dash, dash, dash, dash];
    }
}


#pragma mark - Overview page

static PZPageView *PZBuildOverview(PZApplyBlock *outApply) {
    PZPageView *page = [[PZPageView alloc] initWithFrame:NSMakeRect(0, 0, 368, 476)];
    const CGFloat tw = 179.0, th = 152.0, gap = 10.0;
    NSRect tileFrames[6];
    for (int i = 0; i < 6; i++) {
        int col = i % 2, row = i / 2;
        tileFrames[i] = NSMakeRect(col * (tw + gap), row * (th + gap), tw, th);
    }

    // ── Tile 0: CPU ──
    PZCardView *cpuCard = [[PZCardView alloc] initWithFrame:tileFrames[0]];
    [page addSubview:cpuCard];
    NSTextField *cpuCap = PZCaptionLabel(PZLoc(@"cpu"), nil);
    cpuCap.frame = NSMakeRect(12, 10, 120, 14);
    [cpuCard addSubview:cpuCap];
    PZRingView *cpuRing = [[PZRingView alloc] initWithFrame:NSMakeRect(8, 38, 92, 92)];
    cpuRing.ringWidth = 7.5; cpuRing.valueFontSize = 19.0; cpuRing.captionText = @"";
    cpuRing.accent = PZAccent(PZAccentCPU);
    cpuRing.a11yTitle = PZLoc(@"cpu");
    [cpuCard addSubview:cpuRing];
    NSTextField *cpuLoadCap = PZAddLabel(cpuCard, NSMakeRect(104, 44, 68, 12), PZLoc(@"load.average"), PZText(8.5, NSFontWeightSemibold), PZTertiaryText());
    cpuLoadCap.attributedStringValue = [[NSAttributedString alloc] initWithString:[PZLoc(@"load.average") uppercaseString] attributes:@{
        NSFontAttributeName: PZText(8.5, NSFontWeightSemibold), NSForegroundColorAttributeName: PZTertiaryText(), NSKernAttributeName: @0.3 }];
    NSTextField *cpuLoadVal = PZAddLabel(cpuCard, NSMakeRect(104, 57, 68, 20), @"—", PZDigits(15.0, NSFontWeightSemibold), NSColor.labelColor);
    NSTextField *cpuCoresVal = PZAddLabel(cpuCard, NSMakeRect(104, 86, 68, 15), @"—", PZText(10.0, NSFontWeightMedium), PZSecondaryText());
    NSTextField *cpuSplitVal = PZAddLabel(cpuCard, NSMakeRect(104, 103, 68, 14), @"", PZText(9.5, NSFontWeightRegular), PZTertiaryText());

    // ── Tile 1: Memory ──
    PZCardView *memCard = [[PZCardView alloc] initWithFrame:tileFrames[1]];
    [page addSubview:memCard];
    NSTextField *memCap = PZCaptionLabel(PZLoc(@"memory"), nil);
    memCap.frame = NSMakeRect(12, 10, 130, 14);
    [memCard addSubview:memCap];
    PZRingView *memRing = [[PZRingView alloc] initWithFrame:NSMakeRect(8, 38, 92, 92)];
    memRing.ringWidth = 7.5; memRing.valueFontSize = 19.0; memRing.captionText = @"";
    memRing.accent = PZAccent(PZAccentMemory);
    memRing.a11yTitle = PZLoc(@"memory");
    [memCard addSubview:memRing];
    PZAddLabel(memCard, NSMakeRect(104, 44, 68, 12), PZLoc(@"used"), PZText(9.0, NSFontWeightMedium), PZTertiaryText());
    NSTextField *memUsedVal = PZAddLabel(memCard, NSMakeRect(104, 56, 68, 18), @"—", PZDigits(13.0, NSFontWeightSemibold), NSColor.labelColor);
    NSTextField *memTotalVal = PZAddLabel(memCard, NSMakeRect(104, 76, 68, 14), @"", PZText(9.5, NSFontWeightRegular), PZSecondaryText());
    PZDotView *memPressureDot = [[PZDotView alloc] initWithFrame:NSMakeRect(104, 102, 7, 7)];
    memPressureDot.color = PZAccent(PZAccentCPU);
    [memCard addSubview:memPressureDot];
    NSTextField *memPressureVal = PZAddLabel(memCard, NSMakeRect(115, 97, 58, 14), @"—", PZText(10.0, NSFontWeightMedium), PZSecondaryText());

    // ── Tile 2: Network ──
    PZCardView *netCard = [[PZCardView alloc] initWithFrame:tileFrames[2]];
    [page addSubview:netCard];
    NSTextField *netCap = PZCaptionLabel(PZLoc(@"network"), nil);
    netCap.frame = NSMakeRect(12, 10, 140, 14);
    [netCard addSubview:netCap];
    NSTextField *netRxVal = PZAddLabel(netCard, NSMakeRect(12, 34, 158, 20), @"↓ —", PZDigits(14.5, NSFontWeightSemibold), PZAccent(PZAccentNetwork));
    NSTextField *netTxVal = PZAddLabel(netCard, NSMakeRect(12, 54, 158, 15), @"↑ —", PZDigits(10.5, NSFontWeightMedium), PZSecondaryText());
    PZBarChartView *netChart = [[PZBarChartView alloc] initWithFrame:NSMakeRect(10, 78, 159, 64)];
    netChart.mirrored = YES; netChart.minScale = 1024.0; netChart.slotCount = 60;
    netChart.color = PZAccent(PZAccentNetwork); netChart.secondColor = PZSecondarySeriesColor();
    [netCard addSubview:netChart];

    // ── Tile 3: Disk ──
    PZCardView *diskCard = [[PZCardView alloc] initWithFrame:tileFrames[3]];
    [page addSubview:diskCard];
    NSTextField *diskCap = PZCaptionLabel(PZLoc(@"disk"), nil);
    diskCap.frame = NSMakeRect(12, 10, 140, 14);
    [diskCard addSubview:diskCap];
    NSTextField *diskReadVal = PZAddLabel(diskCard, NSMakeRect(12, 34, 158, 20), @"R —", PZDigits(14.5, NSFontWeightSemibold), PZAccent(PZAccentDisk));
    NSTextField *diskWriteVal = PZAddLabel(diskCard, NSMakeRect(12, 54, 158, 15), @"W —", PZDigits(10.5, NSFontWeightMedium), PZSecondaryText());
    PZBarChartView *diskChart = [[PZBarChartView alloc] initWithFrame:NSMakeRect(10, 78, 159, 64)];
    diskChart.mirrored = YES; diskChart.minScale = 1024.0; diskChart.slotCount = 60;
    diskChart.color = PZAccent(PZAccentDisk); diskChart.secondColor = PZSecondarySeriesColor();
    [diskCard addSubview:diskChart];

    // ── Tile 4: GPU ──
    PZCardView *gpuCard = [[PZCardView alloc] initWithFrame:tileFrames[4]];
    [page addSubview:gpuCard];
    NSTextField *gpuCap = PZCaptionLabel(PZLoc(@"gpu"), nil);
    gpuCap.frame = NSMakeRect(12, 10, 130, 14);
    [gpuCard addSubview:gpuCap];
    PZRingView *gpuRing = [[PZRingView alloc] initWithFrame:NSMakeRect(8, 38, 92, 92)];
    gpuRing.ringWidth = 7.5; gpuRing.valueFontSize = 19.0; gpuRing.captionText = @"";
    gpuRing.accent = PZAccent(PZAccentGPU);
    gpuRing.a11yTitle = PZLoc(@"gpu");
    [gpuCard addSubview:gpuRing];
    NSTextField *gpuCoresVal = PZAddLabel(gpuCard, NSMakeRect(104, 46, 68, 15), @"—", PZText(10.5, NSFontWeightMedium), PZSecondaryText());
    NSTextField *gpuTempVal = PZAddLabel(gpuCard, NSMakeRect(104, 64, 68, 20), @"—", PZDigits(15.0, NSFontWeightSemibold), PZAccent(PZAccentTemperature));
    NSTextField *gpuFreqVal = PZAddLabel(gpuCard, NSMakeRect(104, 88, 68, 15), @"", PZDigits(10.5, NSFontWeightMedium), PZSecondaryText());

    // ── Tile 5: Battery or Power ──
    PZCardView *lastCard = [[PZCardView alloc] initWithFrame:tileFrames[5]];
    [page addSubview:lastCard];
    NSTextField *lastCap = PZCaptionLabel(PZLoc(@"battery"), nil);
    lastCap.frame = NSMakeRect(12, 10, 150, 14);
    [lastCard addSubview:lastCap];
    PZRingView *lastRing = [[PZRingView alloc] initWithFrame:NSMakeRect(8, 38, 92, 92)];
    lastRing.ringWidth = 7.5; lastRing.valueFontSize = 18.0; lastRing.captionText = @"";
    lastRing.accent = PZAccent(PZAccentBattery);
    lastRing.a11yTitle = PZLoc(@"battery");
    [lastCard addSubview:lastRing];
    NSTextField *lastLine1 = PZAddLabel(lastCard, NSMakeRect(102, 46, 71, 16), @"—", PZDigits(10.0, NSFontWeightSemibold), NSColor.labelColor);
    NSTextField *lastLine2 = PZAddLabel(lastCard, NSMakeRect(102, 64, 71, 15), @"", PZDigits(9.5, NSFontWeightRegular), PZSecondaryText());
    NSTextField *lastLine3 = PZAddLabel(lastCard, NSMakeRect(102, 82, 71, 15), @"", PZDigits(9.5, NSFontWeightRegular), PZSecondaryText());

    *outApply = ^(NSDictionary *snap) {
        NSDictionary *cpu = PZDict(snap, @"cpu");
        NSDictionary *memory = PZDict(snap, @"memory");
        NSDictionary *net = PZDict(snap, @"network");
        NSDictionary *disk = PZDict(snap, @"disk");
        NSDictionary *gpu = PZDict(snap, @"gpu");
        NSDictionary *batt = PZDict(snap, @"battery");
        NSDictionary *power = PZDict(snap, @"power");
        NSArray *cpuHist = PZArr(cpu, @"history");
        NSArray *memHist = PZArr(memory, @"history");
        NSArray *netRx = PZArr(net, @"rx_history"), *netTx = PZArr(net, @"tx_history");
        NSArray *diskR = PZArr(disk, @"read_history"), *diskW = PZArr(disk, @"write_history");
        NSArray *gpuHist = PZArr(gpu, @"history");

        double usage = PZNum(cpu, @"usage");
        cpuRing.progress = usage / 100.0;
        cpuRing.valueText = PZFormatPercent(usage);
        cpuLoadVal.stringValue = [NSString stringWithFormat:@"%.2f", PZNum(cpu, @"load1")];
        unsigned long long cores = (unsigned long long)PZArr(cpu, @"cores").count, p = PZU64(cpu, @"p_cores"), e = PZU64(cpu, @"e_cores");
        cpuCoresVal.stringValue = [NSString stringWithFormat:PZLoc(@"cores.value"), cores];
        if (p > 0 && e > 0) {
            cpuSplitVal.stringValue = [NSString stringWithFormat:PZLoc(@"cores.split"), p, e];
        } else {
            cpuSplitVal.stringValue = @"";
        }
        cpuRing.accessibilityValue = @(usage);

        double memPct = PZNum(memory, @"percent");
        memRing.progress = memPct / 100.0;
        memRing.valueText = PZFormatPercent(memPct);
        memUsedVal.stringValue = PZFormatBytes(PZNum(memory, @"used"), NO);
        memTotalVal.stringValue = [NSString stringWithFormat:PZLoc(@"of.one"), PZFormatBytes(PZNum(memory, @"total"), NO)];
        int pressure = (int)PZNum(memory, @"pressure");
        NSString *pKey = pressure >= 4 ? @"pressure.critical" : (pressure >= 2 ? @"pressure.warning" : @"pressure.normal");
        memPressureVal.stringValue = PZLoc(pKey);
        memPressureDot.color = pressure >= 4 ? PZAccent(PZAccentTemperature) : (pressure >= 2 ? NSColor.systemOrangeColor : PZAccent(PZAccentCPU));
        memPressureVal.textColor = pressure >= 2 ? (pressure >= 4 ? PZAccent(PZAccentTemperature) : NSColor.systemOrangeColor) : PZSecondaryText();
        memRing.accessibilityValue = @(memPct);

        double rx = PZNum(net, @"rx_bps"), tx = PZNum(net, @"tx_bps");
        netRxVal.stringValue = [NSString stringWithFormat:@"↓ %@", PZFormatBytes(rx, YES)];
        netTxVal.stringValue = [NSString stringWithFormat:@"↑ %@", PZFormatBytes(tx, YES)];
        [netChart updateValues:netRx second:netTx];

        double rd = PZNum(disk, @"read_bps"), wr = PZNum(disk, @"write_bps");
        diskReadVal.stringValue = [NSString stringWithFormat:@"R %@", PZFormatBytes(rd, YES)];
        diskWriteVal.stringValue = [NSString stringWithFormat:@"W %@", PZFormatBytes(wr, YES)];
        [diskChart updateValues:diskR second:diskW];

        if (PZBool(gpu, @"available")) {
            double util = PZNum(gpu, @"device_util");
            gpuRing.progress = util / 100.0;
            gpuRing.valueText = PZFormatPercent(util);
            unsigned long long gpuCores = PZU64(gpu, @"cores");
            gpuCoresVal.stringValue = gpuCores > 0 ? [NSString stringWithFormat:@"%llu %@", gpuCores, PZLoc(@"unit.cores")] : @"";
            double t = PZNum(gpu, @"temp_c");
            gpuTempVal.stringValue = PZValidHardwareTemp(t) ? PZFormatTemp(t, NO) : @"—";
            double f = PZNum(gpu, @"freq_mhz");
            gpuFreqVal.stringValue = f > 0.0 ? PZFormatFreq(f) : @"";
        } else {
            gpuRing.progress = 0.0;
            gpuRing.valueText = @"—";
            gpuCoresVal.stringValue = @"—";
            gpuTempVal.stringValue = @"—";
            gpuFreqVal.stringValue = @"";
        }

        if (PZBool(batt, @"present")) {
            double pct = PZNum(batt, @"percent");
            lastCap.attributedStringValue = [[NSAttributedString alloc] initWithString:[PZLoc(@"battery") uppercaseString] attributes:@{
                NSFontAttributeName: PZText(10.0, NSFontWeightSemibold), NSForegroundColorAttributeName: PZSecondaryText(), NSKernAttributeName: @0.5 }];
            NSString *state = PZStr(batt, @"state");
            NSColor *battColor = PZAccentBatteryState(state);
            lastRing.accent = battColor;
            lastRing.progress = pct / 100.0;
            lastRing.valueText = PZFormatPercent(pct);
            lastRing.a11yTitle = PZLoc(@"battery");
            lastLine1.stringValue = PZLoc([@"battery." stringByAppendingString:(state.length > 0 ? state : @"unknown")]);
            lastLine1.textColor = battColor;
            NSInteger minutes = (NSInteger)PZNum(batt, @"minutes");
            lastLine2.stringValue = minutes >= 0 ? PZFormatMinutes(minutes) : @"";
            double health = PZNum(batt, @"health");
            lastLine3.stringValue = health > 0 ? [NSString stringWithFormat:@"%@ %@", PZLoc(@"health"), PZFormatPercent(health)] : @"";
        } else {
            lastLine1.textColor = NSColor.labelColor;
            lastCap.attributedStringValue = [[NSAttributedString alloc] initWithString:[PZLoc(@"power") uppercaseString] attributes:@{
                NSFontAttributeName: PZText(10.0, NSFontWeightSemibold), NSForegroundColorAttributeName: PZSecondaryText(), NSKernAttributeName: @0.5 }];
            lastRing.accent = PZAccent(PZAccentPower);
            double chip = PZNum(power, @"chip_mw");
            lastRing.progress = MIN(1.0, chip / 100000.0);
            lastRing.valueText = PZBool(power, @"available") ? PZFormatWatts(chip) : @"—";
            lastRing.a11yTitle = PZLoc(@"power");
            lastLine1.stringValue = PZBool(power, @"available") ? [NSString stringWithFormat:@"CPU %@", PZFormatWatts(PZNum(power, @"cpu_mw"))] : PZLoc(@"no.data");
            lastLine2.stringValue = PZBool(power, @"available") ? [NSString stringWithFormat:@"GPU %@", PZFormatWatts(PZNum(power, @"gpu_mw"))] : PZLoc([PZStr(power, @"status_key") stringByAppendingString:@".short"]);
            lastLine3.stringValue = PZBool(power, @"available") ? [NSString stringWithFormat:@"%@ %@", PZLoc(@"sys.short"), PZFormatWatts(PZNum(power, @"sys_mw"))] : @"";
        }
        (void)cpuHist; (void)memHist; (void)gpuHist;
    };
    return page;
}

#pragma mark - Compact combined dashboard

static PZPageView *PZBuildDashboard(PZApplyBlock *outApply) {
    PZPageView *page = [[PZPageView alloc] initWithFrame:NSMakeRect(0, 0, 368, 476)];

    // 1. CPU card: label, frequency/temperature, stacked user/system histogram, legend.
    PZCardView *cpuCard = [[PZCardView alloc] initWithFrame:NSMakeRect(0, 0, 368, 92)];
    [page addSubview:cpuCard];
    NSTextField *cpuCap = PZCaptionLabel(PZLoc(@"cpu"), nil);
    cpuCap.frame = NSMakeRect(12, 7, 80, 14);
    [cpuCard addSubview:cpuCap];
    NSTextField *cpuMeta = PZAddRightLabel(cpuCard, NSMakeRect(108, 8, 248, 14), @"—", PZDigits(10.0, NSFontWeightMedium), PZSecondaryText());
    PZBarChartView *cpuChart = [[PZBarChartView alloc] initWithFrame:NSMakeRect(12, 24, 344, 42)];
    cpuChart.stacked = YES;
    cpuChart.maxValue = 0.0;
    cpuChart.minScale = 25.0;
    cpuChart.slotCount = 60;
    cpuChart.color = PZAccent(PZAccentMemory);
    cpuChart.secondColor = PZAccent(PZAccentTemperature);
    cpuChart.accessibilityLabel = PZLoc(@"cpu");
    [cpuCard addSubview:cpuChart];
    PZDotView *dotUser = [[PZDotView alloc] initWithFrame:NSMakeRect(12, 75, 6, 6)];
    dotUser.color = PZAccent(PZAccentMemory);
    [cpuCard addSubview:dotUser];
    NSTextField *userLabel = PZAddLabel(cpuCard, NSMakeRect(22, 69, 150, 14), @"", PZDigits(9.5, NSFontWeightMedium), PZSecondaryText());
    PZDotView *dotSystem = [[PZDotView alloc] initWithFrame:NSMakeRect(190, 75, 6, 6)];
    dotSystem.color = PZAccent(PZAccentTemperature);
    [cpuCard addSubview:dotSystem];
    NSTextField *systemLabel = PZAddLabel(cpuCard, NSMakeRect(200, 69, 156, 14), @"", PZDigits(9.5, NSFontWeightMedium), PZSecondaryText());

    // 2. Pressure + memory rings.
    PZCardView *ringsCard = [[PZCardView alloc] initWithFrame:NSMakeRect(0, 100, 368, 92)];
    [page addSubview:ringsCard];
    PZRingView *pressureRing = [[PZRingView alloc] initWithFrame:NSMakeRect(52, 6, 80, 80)];
    pressureRing.ringWidth = 6.5;
    pressureRing.valueFontSize = 17.0;
    pressureRing.captionFontSize = 7.8;
    pressureRing.captionText = PZLoc(@"pressure");
    pressureRing.accent = PZAccent(PZAccentCPU);
    pressureRing.a11yTitle = PZLoc(@"pressure");
    [ringsCard addSubview:pressureRing];
    PZSegmentRingView *memoryRing = [[PZSegmentRingView alloc] initWithFrame:NSMakeRect(236, 6, 80, 80)];
    memoryRing.ringWidth = 6.5;
    memoryRing.valueFontSize = 17.0;
    memoryRing.captionFontSize = 7.8;
    memoryRing.captionText = PZLoc(@"memory");
    memoryRing.a11yTitle = PZLoc(@"memory");
    [ringsCard addSubview:memoryRing];

    // 3. Disk row: usage ring, volume name + available space, read/write activity dots.
    PZCardView *diskCard = [[PZCardView alloc] initWithFrame:NSMakeRect(0, 200, 368, 40)];
    [page addSubview:diskCard];
    PZRingView *diskRing = [[PZRingView alloc] initWithFrame:NSMakeRect(10, 4, 32, 32)];
    diskRing.ringWidth = 3.5;
    diskRing.valueFontSize = 9.0;
    diskRing.captionFontSize = 6.0;
    diskRing.captionText = @"";
    diskRing.accent = PZAccent(PZAccentDisk);
    diskRing.a11yTitle = PZLoc(@"disk");
    [diskCard addSubview:diskRing];
    NSURL *volumeURL = [NSURL fileURLWithPath:@"/"];
    NSDictionary *volumeValues = [volumeURL resourceValuesForKeys:@[NSURLVolumeNameKey] error:NULL];
    id volumeValue = volumeValues[NSURLVolumeNameKey];
    NSString *volumeName = [volumeValue isKindOfClass:NSString.class] && [(NSString *)volumeValue length] > 0 ? volumeValue : PZLoc(@"disk");
    PZAddLabel(diskCard, NSMakeRect(50, 5, 240, 15), volumeName, PZText(11.5, NSFontWeightSemibold), NSColor.labelColor);
    NSTextField *diskAvailable = PZAddLabel(diskCard, NSMakeRect(50, 21, 256, 14), @"—", PZText(9.8, NSFontWeightRegular), PZSecondaryText());
    PZDotView *readDot = [[PZDotView alloc] initWithFrame:NSMakeRect(338, 10, 7, 7)];
    readDot.color = PZAccent(PZAccentTemperature);
    readDot.accessibilityElement = YES;
    readDot.accessibilityRole = NSAccessibilityImageRole;
    readDot.accessibilityLabel = PZLoc(@"read");
    [diskCard addSubview:readDot];
    PZDotView *writeDot = [[PZDotView alloc] initWithFrame:NSMakeRect(338, 22, 7, 7)];
    writeDot.color = PZAccent(PZAccentMemory);
    writeDot.accessibilityElement = YES;
    writeDot.accessibilityRole = NSAccessibilityImageRole;
    writeDot.accessibilityLabel = PZLoc(@"write");
    [diskCard addSubview:writeDot];

    // 4. Network row: upload / download rates and a dual-series sparkline.
    PZCardView *netCard = [[PZCardView alloc] initWithFrame:NSMakeRect(0, 248, 368, 84)];
    [page addSubview:netCard];
    NSTextField *txVal = PZAddLabel(netCard, NSMakeRect(12, 7, 160, 18), @"—", PZDigits(14.0, NSFontWeightSemibold), NSColor.labelColor);
    PZDotView *txDot = [[PZDotView alloc] initWithFrame:NSMakeRect(12, 29, 6, 6)];
    txDot.color = PZAccent(PZAccentCPU);
    [netCard addSubview:txDot];
    PZAddLabel(netCard, NSMakeRect(22, 23, 140, 14), PZLoc(@"upload"), PZText(9.5, NSFontWeightMedium), PZSecondaryText());
    NSTextField *rxVal = PZAddLabel(netCard, NSMakeRect(190, 7, 166, 18), @"—", PZDigits(14.0, NSFontWeightSemibold), NSColor.labelColor);
    PZDotView *rxDot = [[PZDotView alloc] initWithFrame:NSMakeRect(190, 29, 6, 6)];
    rxDot.color = PZAccent(PZAccentMemory);
    [netCard addSubview:rxDot];
    PZAddLabel(netCard, NSMakeRect(200, 23, 150, 14), PZLoc(@"download"), PZText(9.5, NSFontWeightMedium), PZSecondaryText());
    PZBarChartView *netChart = [[PZBarChartView alloc] initWithFrame:NSMakeRect(12, 44, 344, 32)];
    netChart.sideBySide = YES;
    netChart.minScale = 1024.0;
    netChart.slotCount = 60;
    netChart.color = PZAccent(PZAccentCPU);
    netChart.secondColor = PZAccent(PZAccentMemory);
    netChart.accessibilityLabel = PZLoc(@"network.bandwidth");
    [netCard addSubview:netChart];

    // 5. Three mini rings: CPU temperature + frequency, GPU temperature + frequency, battery.
    PZCardView *miniCard = [[PZCardView alloc] initWithFrame:NSMakeRect(0, 340, 368, 80)];
    [page addSubview:miniCard];
    PZRingView *cpuMini = [[PZRingView alloc] initWithFrame:NSMakeRect(26, 5, 70, 70)];
    cpuMini.ringWidth = 5.0; cpuMini.titleFontSize = 7.2; cpuMini.valueFontSize = 13.5; cpuMini.captionFontSize = 7.2;
    cpuMini.titleText = PZLoc(@"cpu"); cpuMini.captionText = @"—"; cpuMini.captionUppercase = NO;
    cpuMini.accent = PZAccent(PZAccentCPU); cpuMini.a11yTitle = PZLoc(@"cpu");
    [miniCard addSubview:cpuMini];
    PZRingView *gpuMini = [[PZRingView alloc] initWithFrame:NSMakeRect(149, 5, 70, 70)];
    gpuMini.ringWidth = 5.0; gpuMini.titleFontSize = 7.2; gpuMini.valueFontSize = 13.5; gpuMini.captionFontSize = 7.2;
    gpuMini.titleText = PZLoc(@"gpu"); gpuMini.captionText = @"—"; gpuMini.captionUppercase = NO;
    gpuMini.accent = PZAccent(PZAccentGPU); gpuMini.a11yTitle = PZLoc(@"gpu");
    [miniCard addSubview:gpuMini];
    PZRingView *batMini = [[PZRingView alloc] initWithFrame:NSMakeRect(272, 5, 70, 70)];
    batMini.ringWidth = 5.0; batMini.titleFontSize = 7.2; batMini.valueFontSize = 13.5; batMini.captionFontSize = 7.2;
    batMini.titleText = PZLoc(@"bat.short"); batMini.captionText = @"—"; batMini.captionUppercase = NO;
    batMini.accent = PZAccent(PZAccentBattery); batMini.a11yTitle = PZLoc(@"battery");
    [miniCard addSubview:batMini];

    // 6. Battery bar.
    PZCardView *battCard = [[PZCardView alloc] initWithFrame:NSMakeRect(0, 428, 368, 48)];
    [page addSubview:battCard];
    NSTextField *battCap = PZCaptionLabel(PZLoc(@"battery"), nil);
    battCap.frame = NSMakeRect(12, 6, 130, 14);
    [battCard addSubview:battCap];
    NSTextField *battRight = PZAddRightLabel(battCard, NSMakeRect(144, 7, 212, 14), @"—", PZDigits(10.0, NSFontWeightMedium), PZSecondaryText());
    PZProgressBarView *battBar = [[PZProgressBarView alloc] initWithFrame:NSMakeRect(12, 28, 344, 8)];
    battBar.accent = PZAccent(PZAccentBattery);
    battBar.accessibilityLabel = PZLoc(@"battery");
    [battCard addSubview:battBar];

    *outApply = ^(NSDictionary *snap) {
        NSDictionary *cpu = PZDict(snap, @"cpu");
        NSDictionary *memory = PZDict(snap, @"memory");
        NSDictionary *disk = PZDict(snap, @"disk");
        NSDictionary *net = PZDict(snap, @"network");
        NSDictionary *gpu = PZDict(snap, @"gpu");
        NSDictionary *batt = PZDict(snap, @"battery");
        NSDictionary *power = PZDict(snap, @"power");
        NSDictionary *sensors = PZDict(snap, @"sensors");

        double cpuTemp = -999.0, gpuTemp = -999.0;
        for (NSDictionary *t in PZArr(sensors, @"temps")) {
            if (![t isKindOfClass:NSDictionary.class]) continue;
            NSString *label = PZStr(t, @"label");
            double v = PZNum(t, @"celsius");
            if (!PZValidHardwareTemp(v)) continue;
            if ([label isEqualToString:@"cpu"]) cpuTemp = v;
            if ([label isEqualToString:@"gpu"]) gpuTemp = v;
        }
        double pMhz = PZNum(power, @"p_mhz"), eMhz = PZNum(power, @"e_mhz");
        double cpuMhz = pMhz > 0.0 ? pMhz : eMhz;
        double gpuMhz = PZNum(gpu, @"freq_mhz");
        if (gpuMhz <= 0.0) gpuMhz = PZNum(power, @"gpu_mhz");

        NSMutableArray<NSString *> *metaParts = [NSMutableArray array];
        if (cpuMhz > 0.0) [metaParts addObject:PZFormatFreq(cpuMhz)];
        if (PZValidHardwareTemp(cpuTemp)) [metaParts addObject:PZFormatTemp(cpuTemp, NO)];
        cpuMeta.stringValue = metaParts.count > 0 ? [metaParts componentsJoinedByString:@", "] : @"—";
        cpuMeta.accessibilityLabel = [NSString stringWithFormat:@"%@ %@", PZLoc(@"cpu"), cpuMeta.stringValue];

        double user = PZNum(cpu, @"user"), system = PZNum(cpu, @"system");
        userLabel.stringValue = [NSString stringWithFormat:@"%@ %@", PZLoc(@"user"), PZFormatPercent(user)];
        systemLabel.stringValue = [NSString stringWithFormat:@"%@ %@", PZLoc(@"system"), PZFormatPercent(system)];
        [cpuChart updateValues:PZArr(cpu, @"user_history") second:PZArr(cpu, @"system_history")];
        cpuChart.accessibilityLabel = [NSString stringWithFormat:@"%@ — %@ %@, %@ %@", PZLoc(@"cpu"), PZLoc(@"user"), PZFormatPercent(user), PZLoc(@"system"), PZFormatPercent(system)];

        double pressurePct = MAX(0.0, MIN(100.0, PZNum(memory, @"pressure_pct")));
        pressureRing.progress = pressurePct / 100.0;
        pressureRing.valueText = PZFormatPercent(pressurePct);
        int pressure = (int)PZNum(memory, @"pressure");
        pressureRing.accent = pressure >= 4 ? PZAccent(PZAccentTemperature) : (pressure >= 2 ? NSColor.systemOrangeColor : PZAccent(PZAccentCPU));
        pressureRing.a11yTitle = [NSString stringWithFormat:@"%@ %@", PZLoc(@"pressure"), PZFormatPercent(pressurePct)];

        double memPct = PZNum(memory, @"percent");
        memoryRing.valueText = PZFormatPercent(memPct);
        double app = PZNum(memory, @"app"), wired = PZNum(memory, @"wired"), comp = PZNum(memory, @"compressed"), cached = PZNum(memory, @"cached");
        memoryRing.maxValue = PZNum(memory, @"total");
        [memoryRing setSegments:@[@(app), @(wired), @(comp), @(cached)] colors:@[
            PZAccent(PZAccentMemory), PZAccent(PZAccentDisk), PZAccent(PZAccentGPU), PZAccent(PZAccentNetwork)
        ]];
        memoryRing.a11yTitle = [NSString stringWithFormat:@"%@ %@", PZLoc(@"memory"), PZFormatPercent(memPct)];

        double dTotal = PZNum(disk, @"total"), dAvail = PZNum(disk, @"available");
        double dPct = dTotal > 0.0 ? (dTotal - dAvail) / dTotal * 100.0 : 0.0;
        dPct = MAX(0.0, MIN(100.0, dPct));
        diskRing.progress = dPct / 100.0;
        diskRing.valueText = [NSString stringWithFormat:@"%.0f", dPct];
        diskRing.a11yTitle = [NSString stringWithFormat:@"%@ %@", PZLoc(@"disk"), PZFormatPercent(dPct)];
        diskAvailable.stringValue = PZLocFormat(@"available.format", PZFormatStorageBytes(dAvail, NO));
        double rd = PZNum(disk, @"read_bps"), wr = PZNum(disk, @"write_bps");
        readDot.color = [PZAccent(PZAccentTemperature) colorWithAlphaComponent:rd > 512.0 ? 1.0 : 0.25];
        writeDot.color = [PZAccent(PZAccentMemory) colorWithAlphaComponent:wr > 512.0 ? 1.0 : 0.25];

        double rx = PZNum(net, @"rx_bps"), tx = PZNum(net, @"tx_bps");
        txVal.stringValue = PZFormatBytes(tx, YES);
        rxVal.stringValue = PZFormatBytes(rx, YES);
        [netChart updateValues:PZArr(net, @"tx_history") second:PZArr(net, @"rx_history")];
        netChart.accessibilityLabel = [NSString stringWithFormat:@"%@ — %@ %@, %@ %@", PZLoc(@"network"), PZLoc(@"upload"), PZFormatBytes(tx, YES), PZLoc(@"download"), PZFormatBytes(rx, YES)];

        cpuMini.progress = PZValidHardwareTemp(cpuTemp) ? MAX(0.0, MIN(1.0, cpuTemp / 100.0)) : 0.0;
        cpuMini.valueText = PZValidHardwareTemp(cpuTemp) ? PZFormatTemp(cpuTemp, NO) : @"—";
        cpuMini.captionText = cpuMhz > 0.0 ? PZFormatFreq(cpuMhz) : @"—";
        cpuMini.a11yTitle = [NSString stringWithFormat:@"%@ %@, %@", PZLoc(@"cpu"), cpuMini.valueText, cpuMini.captionText];

        gpuMini.progress = PZValidHardwareTemp(gpuTemp) ? MAX(0.0, MIN(1.0, gpuTemp / 100.0)) : 0.0;
        gpuMini.valueText = PZValidHardwareTemp(gpuTemp) ? PZFormatTemp(gpuTemp, NO) : @"—";
        gpuMini.captionText = gpuMhz > 0.0 ? PZFormatFreq(gpuMhz) : @"—";
        gpuMini.a11yTitle = [NSString stringWithFormat:@"%@ %@, %@", PZLoc(@"gpu"), gpuMini.valueText, gpuMini.captionText];

        BOOL battPresent = PZBool(batt, @"present");
        double battPct = PZNum(batt, @"percent");
        NSInteger minutes = (NSInteger)PZNum(batt, @"minutes");
        if (battPresent) {
            NSColor *battColor = PZAccentBatteryState(PZStr(batt, @"state"));
            batMini.accent = battColor;
            battBar.accent = battColor;
            batMini.progress = battPct / 100.0;
            batMini.valueText = PZFormatPercent(battPct);
            batMini.captionText = minutes >= 0 ? PZFormatClockMinutes(minutes) : PZLoc(@"battery.ac");
            battRight.stringValue = minutes >= 0 ? PZLocFormat(@"remaining.format", PZFormatClockMinutes(minutes)) : PZLoc(@"battery.none");
            battBar.progress = battPct / 100.0;
            battBar.hidden = NO;
        } else {
            batMini.progress = 0.0;
            batMini.valueText = @"—";
            batMini.captionText = @"—";
            battRight.stringValue = PZLoc(@"battery.none");
            battBar.progress = 0.0;
            battBar.hidden = NO;
        }
        batMini.a11yTitle = [NSString stringWithFormat:@"%@ %@ %@", PZLoc(@"battery"), batMini.valueText, batMini.captionText];
    };
    return page;
}

#pragma mark - Hover statistics card

@interface PZHoverBackgroundView : NSView
@property (nonatomic) BOOL transparent;
@end
@implementation PZHoverBackgroundView
- (BOOL)isFlipped { return YES; }
- (void)viewDidChangeEffectiveAppearance { [super viewDidChangeEffectiveAppearance]; self.needsDisplay = YES; }
- (void)drawRect:(NSRect)dirtyRect {
    (void)dirtyRect;
    if (self.transparent) return;
    NSAppearance *ap = self.effectiveAppearance;
    BOOL dark = [[ap bestMatchFromAppearancesWithNames:@[NSAppearanceNameAqua, NSAppearanceNameDarkAqua]] isEqualToString:NSAppearanceNameDarkAqua];
    NSRect r = NSInsetRect(self.bounds, 0.5, 0.5);
    NSBezierPath *p = [NSBezierPath bezierPathWithRoundedRect:r xRadius:16.0 yRadius:16.0];
    NSColor *bg = dark ? PZRGB(0.085, 0.085, 0.10, 0.985) : PZRGB(0.965, 0.965, 0.975, 0.985);
    [bg setFill];
    [p fill];
    NSColor *border = dark ? PZRGB(1, 1, 1, 0.14) : PZRGB(0, 0, 0, 0.12);
    [border setStroke];
    p.lineWidth = 1.0;
    [p stroke];
}
@end

static NSTextField *PZMicroLabel(NSString *text, NSColor *color) {
    NSMutableAttributedString *attr = [[NSMutableAttributedString alloc] initWithString:[text uppercaseString] attributes:@{
        NSFontAttributeName: PZText(8.0, NSFontWeightSemibold),
        NSForegroundColorAttributeName: color ?: PZTertiaryText(),
        NSKernAttributeName: @0.3,
    }];
    NSTextField *label = PZLabel(@"", PZText(8.0, NSFontWeightSemibold), color ?: PZTertiaryText());
    label.attributedStringValue = attr;
    return label;
}

/// iStat-style detailed statistics card shown while the pointer is over the
/// menu bar item. It does not take focus and is not interactive.
static PZPageView *PZBuildHoverCard(PZApplyBlock *outApply) {
    PZPageView *page = [[PZPageView alloc] initWithFrame:NSMakeRect(0, 0, 368, 632)];

    // 1. CPU: frequency/temperature, user+system histogram, load and uptime.
    PZCardView *cpuCard = [[PZCardView alloc] initWithFrame:NSMakeRect(0, 0, 368, 126)];
    [page addSubview:cpuCard];
    NSTextField *cpuCap = PZCaptionLabel(PZLoc(@"cpu"), nil);
    cpuCap.frame = NSMakeRect(12, 7, 80, 14);
    [cpuCard addSubview:cpuCap];
    NSTextField *cpuMeta = PZAddRightLabel(cpuCard, NSMakeRect(108, 8, 248, 14), @"—", PZDigits(10.0, NSFontWeightMedium), PZSecondaryText());
    PZBarChartView *cpuChart = [[PZBarChartView alloc] initWithFrame:NSMakeRect(12, 24, 344, 44)];
    cpuChart.stacked = YES;
    cpuChart.maxValue = 0.0;
    cpuChart.minScale = 25.0;
    cpuChart.slotCount = 60;
    cpuChart.color = PZAccent(PZAccentMemory);
    cpuChart.secondColor = PZAccent(PZAccentTemperature);
    cpuChart.accessibilityLabel = PZLoc(@"cpu");
    [cpuCard addSubview:cpuChart];
    PZDotView *dotUser = [[PZDotView alloc] initWithFrame:NSMakeRect(12, 80, 6, 6)];
    dotUser.color = PZAccent(PZAccentMemory);
    [cpuCard addSubview:dotUser];
    NSTextField *userLabel = PZAddLabel(cpuCard, NSMakeRect(22, 74, 150, 14), @"", PZDigits(9.5, NSFontWeightMedium), PZSecondaryText());
    PZDotView *dotSystem = [[PZDotView alloc] initWithFrame:NSMakeRect(190, 80, 6, 6)];
    dotSystem.color = PZAccent(PZAccentTemperature);
    [cpuCard addSubview:dotSystem];
    NSTextField *systemLabel = PZAddLabel(cpuCard, NSMakeRect(200, 74, 156, 14), @"", PZDigits(9.5, NSFontWeightMedium), PZSecondaryText());
    NSTextField *loadLabel = PZAddLabel(cpuCard, NSMakeRect(12, 103, 184, 14), @"", PZDigits(9.5, NSFontWeightRegular), PZSecondaryText());
    NSTextField *uptimeLabel = PZAddRightLabel(cpuCard, NSMakeRect(198, 103, 158, 14), @"", PZDigits(9.5, NSFontWeightRegular), PZSecondaryText());

    // 2. Memory: pressure + segmented composition rings, breakdown, swap.
    PZCardView *memCard = [[PZCardView alloc] initWithFrame:NSMakeRect(0, 134, 368, 124)];
    [page addSubview:memCard];
    PZRingView *pressureRing = [[PZRingView alloc] initWithFrame:NSMakeRect(16, 10, 78, 78)];
    pressureRing.ringWidth = 6.2; pressureRing.valueFontSize = 16.0; pressureRing.captionFontSize = 7.2;
    pressureRing.captionText = PZLoc(@"pressure");
    pressureRing.accent = PZAccent(PZAccentCPU);
    pressureRing.a11yTitle = PZLoc(@"pressure");
    [memCard addSubview:pressureRing];
    PZSegmentRingView *memoryRing = [[PZSegmentRingView alloc] initWithFrame:NSMakeRect(108, 10, 78, 78)];
    memoryRing.ringWidth = 6.2; memoryRing.valueFontSize = 16.0; memoryRing.captionFontSize = 7.2;
    memoryRing.captionText = PZLoc(@"memory");
    memoryRing.a11yTitle = PZLoc(@"memory");
    [memCard addSubview:memoryRing];
    NSArray<NSString *> *breakKeys = @[@"app", @"wired", @"compressed", @"cached", @"free"];
    NSArray<NSColor *> *(^breakColors)(void) = ^NSArray<NSColor *> *{
        return @[PZAccent(PZAccentMemory), PZAccent(PZAccentDisk), PZAccent(PZAccentGPU), PZAccent(PZAccentNetwork), PZSecondaryText()];
    };
    NSMutableArray<NSTextField *> *breakVals = [NSMutableArray array];
    for (int i = 0; i < 5; i++) {
        CGFloat y = 8 + i * 17;
        PZDotView *dot = [[PZDotView alloc] initWithFrame:NSMakeRect(202, y + 4, 6, 6)];
        dot.color = breakColors()[i];
        [memCard addSubview:dot];
        PZAddLabel(memCard, NSMakeRect(212, y, 66, 14), PZLoc(breakKeys[i]), PZText(9.5, NSFontWeightRegular), PZSecondaryText());
        NSTextField *v = PZAddRightLabel(memCard, NSMakeRect(278, y, 78, 14), @"", PZDigits(9.5, NSFontWeightMedium), NSColor.labelColor);
        [breakVals addObject:v];
    }
    PZAddLabel(memCard, NSMakeRect(14, 100, 70, 14), PZLoc(@"swap"), PZText(9.5, NSFontWeightMedium), PZSecondaryText());
    NSTextField *swapVal = PZAddRightLabel(memCard, NSMakeRect(88, 100, 266, 14), @"", PZDigits(9.5, NSFontWeightMedium), PZSecondaryText());

    // 3. Disk and network, side by side.
    PZCardView *diskCard = [[PZCardView alloc] initWithFrame:NSMakeRect(0, 266, 180, 110)];
    [page addSubview:diskCard];
    NSTextField *diskCap = PZCaptionLabel(PZLoc(@"disk"), nil);
    diskCap.frame = NSMakeRect(12, 6, 120, 14);
    [diskCard addSubview:diskCap];
    NSURL *volumeURL = [NSURL fileURLWithPath:@"/"];
    NSDictionary *volumeValues = [volumeURL resourceValuesForKeys:@[NSURLVolumeNameKey] error:NULL];
    id volumeValue = volumeValues[NSURLVolumeNameKey];
    NSString *volumeName = [volumeValue isKindOfClass:NSString.class] && [(NSString *)volumeValue length] > 0 ? volumeValue : PZLoc(@"disk");
    PZAddLabel(diskCard, NSMakeRect(12, 22, 156, 15), volumeName, PZText(11.0, NSFontWeightSemibold), NSColor.labelColor);
    NSTextField *diskAvailable = PZAddLabel(diskCard, NSMakeRect(12, 39, 156, 13), @"—", PZText(9.0, NSFontWeightRegular), PZSecondaryText());
    NSTextField *diskRead = PZAddLabel(diskCard, NSMakeRect(12, 57, 76, 14), @"R —", PZDigits(9.5, NSFontWeightSemibold), PZAccent(PZAccentGPU));
    NSTextField *diskWrite = PZAddLabel(diskCard, NSMakeRect(92, 57, 76, 14), @"W —", PZDigits(9.5, NSFontWeightSemibold), PZAccent(PZAccentMemory));
    PZBarChartView *diskChart = [[PZBarChartView alloc] initWithFrame:NSMakeRect(12, 77, 156, 23)];
    diskChart.sideBySide = YES;
    diskChart.minScale = 1024.0;
    diskChart.slotCount = 60;
    diskChart.color = PZAccent(PZAccentGPU);
    diskChart.secondColor = PZAccent(PZAccentMemory);
    diskChart.accessibilityLabel = PZLoc(@"disk.history");
    [diskCard addSubview:diskChart];

    PZCardView *netCard = [[PZCardView alloc] initWithFrame:NSMakeRect(188, 266, 180, 110)];
    [page addSubview:netCard];
    NSTextField *netCap = PZCaptionLabel(PZLoc(@"network"), nil);
    netCap.frame = NSMakeRect(12, 6, 120, 14);
    [netCard addSubview:netCap];
    NSTextField *txVal = PZAddLabel(netCard, NSMakeRect(12, 22, 78, 16), @"—", PZDigits(11.5, NSFontWeightSemibold), NSColor.labelColor);
    PZDotView *txDot = [[PZDotView alloc] initWithFrame:NSMakeRect(12, 41, 6, 6)];
    txDot.color = PZAccent(PZAccentCPU);
    [netCard addSubview:txDot];
    PZAddLabel(netCard, NSMakeRect(21, 35, 70, 14), PZLoc(@"upload"), PZText(8.5, NSFontWeightMedium), PZSecondaryText());
    NSTextField *rxVal = PZAddLabel(netCard, NSMakeRect(96, 22, 72, 16), @"—", PZDigits(11.5, NSFontWeightSemibold), NSColor.labelColor);
    PZDotView *rxDot = [[PZDotView alloc] initWithFrame:NSMakeRect(96, 41, 6, 6)];
    rxDot.color = PZAccent(PZAccentMemory);
    [netCard addSubview:rxDot];
    PZAddLabel(netCard, NSMakeRect(105, 35, 68, 14), PZLoc(@"download"), PZText(8.5, NSFontWeightMedium), PZSecondaryText());
    PZBarChartView *netChart = [[PZBarChartView alloc] initWithFrame:NSMakeRect(12, 56, 156, 42)];
    netChart.sideBySide = YES;
    netChart.minScale = 1024.0;
    netChart.slotCount = 60;
    netChart.color = PZAccent(PZAccentCPU);
    netChart.secondColor = PZAccent(PZAccentMemory);
    netChart.accessibilityLabel = PZLoc(@"network.bandwidth");
    [netCard addSubview:netChart];

    // 4. Sensors, power and clocks.
    PZCardView *sensorCard = [[PZCardView alloc] initWithFrame:NSMakeRect(0, 384, 368, 88)];
    [page addSubview:sensorCard];
    NSTextField *sensorCap = PZCaptionLabel(PZLoc(@"hover.sensors"), nil);
    sensorCap.frame = NSMakeRect(12, 6, 300, 14);
    [sensorCard addSubview:sensorCap];
    NSArray<NSString *> *sensorKeys = @[@"hover.cpu.temp", @"hover.gpu.temp", @"hover.fans", @"hover.chip", @"hover.cpu.freq", @"hover.gpu.freq", @"hover.gpu.util", @"hover.vram"];
    NSMutableArray<NSTextField *> *sensorVals = [NSMutableArray array];
    for (int i = 0; i < 8; i++) {
        int col = i % 4, row = i / 4;
        CGFloat x = 12 + col * 87;
        CGFloat y = row == 0 ? 23 : 53;
        NSTextField *lab = PZMicroLabel(PZLoc(sensorKeys[i]), nil);
        lab.frame = NSMakeRect(x, y, 83, 12);
        [sensorCard addSubview:lab];
        NSTextField *val = PZAddLabel(sensorCard, NSMakeRect(x, y + 11, 83, 16), @"—", PZDigits(11.5, NSFontWeightSemibold), NSColor.labelColor);
        [sensorVals addObject:val];
    }

    // 5. Top CPU and memory processes.
    PZCardView *procCard = [[PZCardView alloc] initWithFrame:NSMakeRect(0, 480, 368, 152)];
    [page addSubview:procCard];
    NSTextField *cpuProcCap = PZCaptionLabel(PZLoc(@"hover.procs.cpu"), nil);
    cpuProcCap.frame = NSMakeRect(12, 8, 166, 14);
    [procCard addSubview:cpuProcCap];
    NSTextField *memProcCap = PZCaptionLabel(PZLoc(@"hover.procs.mem"), nil);
    memProcCap.frame = NSMakeRect(190, 8, 166, 14);
    [procCard addSubview:memProcCap];
    NSMutableArray<NSTextField *> *cpuProcNames = [NSMutableArray array], *cpuProcVals = [NSMutableArray array];
    NSMutableArray<NSTextField *> *memProcNames = [NSMutableArray array], *memProcVals = [NSMutableArray array];
    for (int i = 0; i < 5; i++) {
        CGFloat y = 30 + i * 22;
        [cpuProcNames addObject:PZAddLabel(procCard, NSMakeRect(12, y, 112, 15), @"", PZText(10.5, NSFontWeightRegular), PZSecondaryText())];
        [cpuProcVals addObject:PZAddRightLabel(procCard, NSMakeRect(126, y, 52, 15), @"", PZDigits(10.5, NSFontWeightMedium), NSColor.labelColor)];
        [memProcNames addObject:PZAddLabel(procCard, NSMakeRect(190, y, 112, 15), @"", PZText(10.5, NSFontWeightRegular), PZSecondaryText())];
        [memProcVals addObject:PZAddRightLabel(procCard, NSMakeRect(304, y, 52, 15), @"", PZDigits(10.5, NSFontWeightMedium), NSColor.labelColor)];
    }
    NSTextField *cpuProcEmpty = PZAddLabel(procCard, NSMakeRect(12, 32, 150, 15), PZLoc(@"no.processes"), PZText(10.0, NSFontWeightRegular), PZTertiaryText());
    NSTextField *memProcEmpty = PZAddLabel(procCard, NSMakeRect(190, 32, 150, 15), PZLoc(@"no.processes"), PZText(10.0, NSFontWeightRegular), PZTertiaryText());

    *outApply = ^(NSDictionary *snap) {
        NSDictionary *app = PZDict(snap, @"app");
        NSDictionary *cpu = PZDict(snap, @"cpu");
        NSDictionary *memory = PZDict(snap, @"memory");
        NSDictionary *disk = PZDict(snap, @"disk");
        NSDictionary *net = PZDict(snap, @"network");
        NSDictionary *gpu = PZDict(snap, @"gpu");
        NSDictionary *power = PZDict(snap, @"power");
        NSDictionary *sensors = PZDict(snap, @"sensors");

        double cpuTemp = -999.0, gpuTemp = -999.0;
        for (NSDictionary *t in PZArr(sensors, @"temps")) {
            if (![t isKindOfClass:NSDictionary.class]) continue;
            NSString *label = PZStr(t, @"label");
            double v = PZNum(t, @"celsius");
            if (!PZValidHardwareTemp(v)) continue;
            if ([label isEqualToString:@"cpu"]) cpuTemp = v;
            if ([label isEqualToString:@"gpu"]) gpuTemp = v;
        }
        double pMhz = PZNum(power, @"p_mhz"), eMhz = PZNum(power, @"e_mhz");
        double cpuMhz = pMhz > 0.0 ? pMhz : eMhz;
        double gpuMhz = PZNum(gpu, @"freq_mhz");
        if (gpuMhz <= 0.0) gpuMhz = PZNum(power, @"gpu_mhz");

        NSMutableArray<NSString *> *metaParts = [NSMutableArray array];
        if (cpuMhz > 0.0) [metaParts addObject:PZFormatFreq(cpuMhz)];
        if (PZValidHardwareTemp(cpuTemp)) [metaParts addObject:PZFormatTemp(cpuTemp, NO)];
        cpuMeta.stringValue = metaParts.count > 0 ? [metaParts componentsJoinedByString:@", "] : @"—";
        cpuMeta.accessibilityLabel = [NSString stringWithFormat:@"%@ %@", PZLoc(@"cpu"), cpuMeta.stringValue];
        double user = PZNum(cpu, @"user"), system = PZNum(cpu, @"system");
        userLabel.stringValue = [NSString stringWithFormat:@"%@ %@", PZLoc(@"user"), PZFormatPercent(user)];
        systemLabel.stringValue = [NSString stringWithFormat:@"%@ %@", PZLoc(@"system"), PZFormatPercent(system)];
        [cpuChart updateValues:PZArr(cpu, @"user_history") second:PZArr(cpu, @"system_history")];
        cpuChart.accessibilityLabel = [NSString stringWithFormat:@"%@ — %@ %@, %@ %@", PZLoc(@"cpu"), PZLoc(@"user"), PZFormatPercent(user), PZLoc(@"system"), PZFormatPercent(system)];
        loadLabel.stringValue = [NSString stringWithFormat:@"%@ %.2f · %.2f · %.2f", PZLoc(@"hover.load"), PZNum(cpu, @"load1"), PZNum(cpu, @"load5"), PZNum(cpu, @"load15")];
        uptimeLabel.stringValue = PZFormatUptimeSleepCompact(PZU64(app, @"uptime"), PZAppSleepSeconds(snap));

        double pressurePct = MAX(0.0, MIN(100.0, PZNum(memory, @"pressure_pct")));
        pressureRing.progress = pressurePct / 100.0;
        pressureRing.valueText = PZFormatPercent(pressurePct);
        int pressure = (int)PZNum(memory, @"pressure");
        pressureRing.accent = pressure >= 4 ? PZAccent(PZAccentTemperature) : (pressure >= 2 ? NSColor.systemOrangeColor : PZAccent(PZAccentCPU));
        pressureRing.a11yTitle = [NSString stringWithFormat:@"%@ %@", PZLoc(@"pressure"), PZFormatPercent(pressurePct)];
        double memPct = PZNum(memory, @"percent");
        memoryRing.valueText = PZFormatPercent(memPct);
        double appB = PZNum(memory, @"app"), wired = PZNum(memory, @"wired"), comp = PZNum(memory, @"compressed"), cached = PZNum(memory, @"cached"), freeB = PZNum(memory, @"free");
        memoryRing.maxValue = PZNum(memory, @"total");
        [memoryRing setSegments:@[@(appB), @(wired), @(comp), @(cached), @(freeB)] colors:breakColors()];
        memoryRing.a11yTitle = [NSString stringWithFormat:@"%@ %@", PZLoc(@"memory"), PZFormatPercent(memPct)];
        NSArray<NSNumber *> *vals = @[@(appB), @(wired), @(comp), @(cached), @(freeB)];
        for (int i = 0; i < 5; i++) breakVals[i].stringValue = PZFormatBytes(vals[i].doubleValue, NO);
        swapVal.stringValue = [NSString stringWithFormat:@"%@ / %@", PZFormatBytes(PZNum(memory, @"swap_used"), NO), PZFormatBytes(PZNum(memory, @"swap_total"), NO)];

        double dAvail = PZNum(disk, @"available");
        diskAvailable.stringValue = PZLocFormat(@"available.format", PZFormatStorageBytes(dAvail, NO));
        double rd = PZNum(disk, @"read_bps"), wr = PZNum(disk, @"write_bps");
        diskRead.stringValue = [NSString stringWithFormat:@"R %@", PZFormatBytes(rd, YES)];
        diskWrite.stringValue = [NSString stringWithFormat:@"W %@", PZFormatBytes(wr, YES)];
        [diskChart updateValues:PZArr(disk, @"read_history") second:PZArr(disk, @"write_history")];

        double rx = PZNum(net, @"rx_bps"), tx = PZNum(net, @"tx_bps");
        txVal.stringValue = PZFormatBytes(tx, YES);
        rxVal.stringValue = PZFormatBytes(rx, YES);
        [netChart updateValues:PZArr(net, @"tx_history") second:PZArr(net, @"rx_history")];

        NSArray *fans = PZArr(sensors, @"fans");
        double fanRPM = 0.0;
        if (fans.count > 0 && [fans[0] isKindOfClass:NSDictionary.class]) fanRPM = PZNum(fans[0], @"actual");
        BOOL pwrOK = PZBool(power, @"available");
        BOOL gpuOK = PZBool(gpu, @"available");
        sensorVals[0].stringValue = PZValidHardwareTemp(cpuTemp) ? PZFormatTemp(cpuTemp, YES) : @"—";
        sensorVals[1].stringValue = PZValidHardwareTemp(gpuTemp) ? PZFormatTemp(gpuTemp, YES) : @"—";
        sensorVals[2].stringValue = fanRPM > 0.0 ? PZFormatRPM(fanRPM) : @"—";
        sensorVals[3].stringValue = pwrOK ? PZFormatWatts(PZNum(power, @"chip_mw")) : @"—";
        sensorVals[4].stringValue = cpuMhz > 0.0 ? PZFormatFreq(cpuMhz) : @"—";
        sensorVals[5].stringValue = gpuMhz > 0.0 ? PZFormatFreq(gpuMhz) : @"—";
        sensorVals[6].stringValue = gpuOK ? PZFormatPercent(PZNum(gpu, @"device_util")) : @"—";
        sensorVals[7].stringValue = gpuOK ? PZFormatBytes(PZNum(gpu, @"mem_in_use"), NO) : @"—";

        NSArray *cpuTop = PZArr(cpu, @"top"), *memTop = PZArr(memory, @"top");
        cpuProcEmpty.hidden = cpuTop.count > 0;
        memProcEmpty.hidden = memTop.count > 0;
        for (int i = 0; i < 5; i++) {
            if (i < (int)cpuTop.count && [cpuTop[i] isKindOfClass:NSDictionary.class]) {
                NSDictionary *p = cpuTop[i];
                cpuProcNames[i].stringValue = PZStr(p, @"name");
                cpuProcVals[i].stringValue = [NSString stringWithFormat:@"%.1f%%", PZNum(p, @"cpu")];
                cpuProcNames[i].hidden = NO; cpuProcVals[i].hidden = NO;
            } else {
                cpuProcNames[i].hidden = YES; cpuProcVals[i].hidden = YES;
            }
            if (i < (int)memTop.count && [memTop[i] isKindOfClass:NSDictionary.class]) {
                NSDictionary *p = memTop[i];
                memProcNames[i].stringValue = PZStr(p, @"name");
                memProcVals[i].stringValue = [NSString stringWithFormat:@"%.1f%%", PZNum(p, @"mem")];
                memProcNames[i].hidden = NO; memProcVals[i].hidden = NO;
            } else {
                memProcNames[i].hidden = YES; memProcVals[i].hidden = YES;
            }
        }
    };
    return page;
}

#pragma mark - CPU page

static PZPageView *PZBuildCPU(PZApplyBlock *outApply) {
    PZPageView *page = [[PZPageView alloc] initWithFrame:NSMakeRect(0, 0, 368, 476)];
    PZCardView *top = [[PZCardView alloc] initWithFrame:NSMakeRect(0, 0, 368, 150)];
    [page addSubview:top];
    PZRingView *ring = [[PZRingView alloc] initWithFrame:NSMakeRect(18, 26, 100, 100)];
    ring.ringWidth = 9.0; ring.valueFontSize = 25.0; ring.captionText = @"";
    ring.accent = PZAccent(PZAccentCPU); ring.a11yTitle = PZLoc(@"cpu");
    [top addSubview:ring];
    NSTextField *loadCap = PZCaptionLabel(PZLoc(@"load.average"), nil);
    loadCap.frame = NSMakeRect(136, 24, 218, 14);
    [top addSubview:loadCap];
    NSTextField *loadVal = PZAddLabel(top, NSMakeRect(136, 40, 218, 22), @"—", PZDigits(17.0, NSFontWeightSemibold), NSColor.labelColor);
    PZAddLabel(top, NSMakeRect(136, 64, 218, 14), @"1m · 5m · 15m", PZText(10.0, NSFontWeightRegular), PZTertiaryText());
    NSTextField *coresCap = PZCaptionLabel(PZLoc(@"cores"), nil);
    coresCap.frame = NSMakeRect(136, 86, 218, 14);
    [top addSubview:coresCap];
    NSTextField *coresVal = PZAddLabel(top, NSMakeRect(136, 102, 218, 18), @"—", PZDigits(13.5, NSFontWeightMedium), NSColor.labelColor);

    PZCardView *histCard = [[PZCardView alloc] initWithFrame:NSMakeRect(0, 160, 368, 140)];
    [page addSubview:histCard];
    NSTextField *histCap = PZCaptionLabel(PZLoc(@"cpu.history"), nil);
    histCap.frame = NSMakeRect(14, 10, 250, 14);
    [histCard addSubview:histCap];
    NSTextField *histVal = PZAddRightLabel(histCard, NSMakeRect(262, 8, 92, 18), @"—", PZDigits(13.0, NSFontWeightSemibold), PZAccent(PZAccentCPU));
    PZBarChartView *chart = [[PZBarChartView alloc] initWithFrame:NSMakeRect(14, 32, 340, 94)];
    chart.maxValue = 100.0; chart.grid = YES; chart.color = PZAccent(PZAccentCPU); chart.slotCount = 60;
    chart.accessibilityLabel = PZLoc(@"cpu.history");
    [histCard addSubview:chart];

    PZCardView *coreCard = [[PZCardView alloc] initWithFrame:NSMakeRect(0, 310, 368, 84)];
    [page addSubview:coreCard];
    NSTextField *coreCap = PZCaptionLabel(PZLoc(@"percore"), nil);
    coreCap.frame = NSMakeRect(14, 10, 250, 14);
    [coreCard addSubview:coreCap];
    PZBarChartView *coreChart = [[PZBarChartView alloc] initWithFrame:NSMakeRect(14, 28, 340, 46)];
    coreChart.maxValue = 100.0; coreChart.color = PZAccent(PZAccentCPU); coreChart.showZeroTicks = YES;
    coreChart.accessibilityLabel = PZLoc(@"percore");
    [coreCard addSubview:coreChart];

    PZCardView *procCard = [[PZCardView alloc] initWithFrame:NSMakeRect(0, 404, 368, 72)];
    [page addSubview:procCard];
    NSTextField *procCap = PZCaptionLabel(PZLoc(@"top.cpu"), nil);
    procCap.frame = NSMakeRect(14, 8, 300, 14);
    [procCard addSubview:procCap];
    NSMutableArray<NSTextField *> *procNames = [NSMutableArray array];
    NSMutableArray<NSTextField *> *procVals = [NSMutableArray array];
    for (int i = 0; i < 3; i++) {
        NSTextField *n = PZAddLabel(procCard, NSMakeRect(14, 24 + i * 15, 250, 14), @"", PZText(11.0, NSFontWeightRegular), PZSecondaryText());
        NSTextField *v = PZAddRightLabel(procCard, NSMakeRect(270, 24 + i * 15, 84, 14), @"", PZDigits(11.0, NSFontWeightMedium), NSColor.labelColor);
        [procNames addObject:n]; [procVals addObject:v];
    }
    NSTextField *procEmpty = PZAddLabel(procCard, NSMakeRect(14, 26, 300, 16), PZLoc(@"no.processes"), PZText(11.0, NSFontWeightRegular), PZTertiaryText());

    *outApply = ^(NSDictionary *snap) {
        NSDictionary *cpu = PZDict(snap, @"cpu");
        double usage = PZNum(cpu, @"usage");
        ring.progress = usage / 100.0; ring.valueText = PZFormatPercent(usage);
        loadVal.stringValue = [NSString stringWithFormat:@"%.2f · %.2f · %.2f", PZNum(cpu, @"load1"), PZNum(cpu, @"load5"), PZNum(cpu, @"load15")];
        unsigned long long cores = (unsigned long long)PZArr(cpu, @"cores").count, p = PZU64(cpu, @"p_cores"), e = PZU64(cpu, @"e_cores");
        NSString *coresText = [NSString stringWithFormat:PZLoc(@"cores.value"), cores];
        if (p > 0 && e > 0) coresText = [coresText stringByAppendingString:[NSString stringWithFormat:@" · %@", [NSString stringWithFormat:PZLoc(@"cores.split"), p, e]]];
        coresVal.stringValue = coresText;
        histVal.stringValue = PZFormatPercent(usage);
        [chart updateValues:PZArr(cpu, @"history") second:nil];
        [coreChart updateValues:PZArr(cpu, @"cores") second:nil];
        chart.accessibilityLabel = [NSString stringWithFormat:@"%@ %@", PZLoc(@"cpu.history"), PZFormatPercent(usage)];
        NSArray *top = PZArr(cpu, @"top");
        procEmpty.hidden = top.count > 0;
        for (int i = 0; i < 3; i++) {
            NSTextField *n = procNames[i], *v = procVals[i];
            if (i < (int)top.count && [top[i] isKindOfClass:NSDictionary.class]) {
                NSDictionary *p = top[i];
                n.stringValue = PZStr(p, @"name");
                v.stringValue = PZFormatPercent(PZNum(p, @"cpu"));
                n.hidden = NO; v.hidden = NO;
            } else {
                n.hidden = YES; v.hidden = YES;
            }
        }
    };
    return page;
}

#pragma mark - Memory page

static PZPageView *PZBuildMemory(PZApplyBlock *outApply) {
    PZPageView *page = [[PZPageView alloc] initWithFrame:NSMakeRect(0, 0, 368, 476)];
    PZCardView *top = [[PZCardView alloc] initWithFrame:NSMakeRect(0, 0, 368, 150)];
    [page addSubview:top];
    PZRingView *memRing = [[PZRingView alloc] initWithFrame:NSMakeRect(16, 28, 96, 96)];
    memRing.ringWidth = 8.5; memRing.valueFontSize = 22.0; memRing.captionText = PZLoc(@"memory"); memRing.captionFontSize = 8.5;
    memRing.accent = PZAccent(PZAccentMemory); memRing.a11yTitle = PZLoc(@"memory");
    [top addSubview:memRing];
    PZRingView *swapRing = [[PZRingView alloc] initWithFrame:NSMakeRect(124, 28, 96, 96)];
    swapRing.ringWidth = 8.5; swapRing.valueFontSize = 22.0; swapRing.captionText = PZLoc(@"swap"); swapRing.captionFontSize = 8.5;
    swapRing.accent = PZAccent(PZAccentDisk); swapRing.a11yTitle = PZLoc(@"swap");
    [top addSubview:swapRing];
    NSTextField *usedVal = PZAddLabel(top, NSMakeRect(238, 42, 118, 26), @"—", PZDigits(20.0, NSFontWeightSemibold), NSColor.labelColor);
    NSTextField *totalVal = PZAddLabel(top, NSMakeRect(238, 70, 118, 16), @"", PZText(11.0, NSFontWeightRegular), PZSecondaryText());
    PZDotView *pressureDot = [[PZDotView alloc] initWithFrame:NSMakeRect(238, 104, 8, 8)];
    pressureDot.color = PZAccent(PZAccentCPU);
    [top addSubview:pressureDot];
    NSTextField *pressureVal = PZAddLabel(top, NSMakeRect(252, 99, 104, 16), @"—", PZText(11.5, NSFontWeightMedium), PZSecondaryText());

    PZCardView *breakCard = [[PZCardView alloc] initWithFrame:NSMakeRect(0, 160, 368, 124)];
    [page addSubview:breakCard];
    NSTextField *breakCap = PZCaptionLabel(PZLoc(@"memory.breakdown"), nil);
    breakCap.frame = NSMakeRect(14, 8, 300, 14);
    [breakCard addSubview:breakCap];
    PZStackedBarView *stack = [[PZStackedBarView alloc] initWithFrame:NSMakeRect(14, 28, 340, 10)];
    [breakCard addSubview:stack];
    NSArray<NSString *> *itemKeys = @[@"app", @"wired", @"compressed", @"cached", @"free"];
    NSArray<NSColor *> *(^itemColors)(void) = ^NSArray<NSColor *> *{
        return @[PZAccent(PZAccentMemory), PZAccent(PZAccentDisk), PZAccent(PZAccentGPU), PZAccent(PZAccentNetwork)];
    };
    NSMutableArray<NSView *> *dots = [NSMutableArray array];
    NSMutableArray<NSTextField *> *labels = [NSMutableArray array];
    NSMutableArray<NSTextField *> *values = [NSMutableArray array];
    for (int i = 0; i < 5; i++) {
        int col = i < 3 ? 0 : 1;
        int row = i < 3 ? i : i - 3;
        CGFloat x = col == 0 ? 14 : 194;
        CGFloat y = 48 + row * 22;
        PZDotView *dot = [[PZDotView alloc] initWithFrame:NSMakeRect(x, y + 4, 7, 7)];
        dot.color = i < 4 ? itemColors()[i] : PZSecondaryText();
        [breakCard addSubview:dot];
        [dots addObject:dot];
        NSTextField *l = PZAddLabel(breakCard, NSMakeRect(x + 12, y, 86, 15), PZLoc(itemKeys[i]), PZText(11.0, NSFontWeightRegular), PZSecondaryText());
        NSTextField *v = PZAddRightLabel(breakCard, NSMakeRect(x + 96, y, 62, 15), @"", PZDigits(11.0, NSFontWeightMedium), NSColor.labelColor);
        [labels addObject:l]; [values addObject:v];
    }
    values[1].textColor = NSColor.labelColor;

    PZCardView *histCard = [[PZCardView alloc] initWithFrame:NSMakeRect(0, 294, 368, 112)];
    [page addSubview:histCard];
    NSTextField *histCap = PZCaptionLabel(PZLoc(@"memory.history"), nil);
    histCap.frame = NSMakeRect(14, 8, 250, 14);
    [histCard addSubview:histCap];
    NSTextField *histVal = PZAddRightLabel(histCard, NSMakeRect(262, 6, 92, 18), @"—", PZDigits(13.0, NSFontWeightSemibold), PZAccent(PZAccentMemory));
    PZBarChartView *chart = [[PZBarChartView alloc] initWithFrame:NSMakeRect(14, 28, 340, 74)];
    chart.maxValue = 100.0; chart.grid = YES; chart.color = PZAccent(PZAccentMemory); chart.slotCount = 60;
    [histCard addSubview:chart];

    PZCardView *procCard = [[PZCardView alloc] initWithFrame:NSMakeRect(0, 416, 368, 60)];
    [page addSubview:procCard];
    NSTextField *procCap = PZCaptionLabel(PZLoc(@"top.memory"), nil);
    procCap.frame = NSMakeRect(14, 7, 300, 14);
    [procCard addSubview:procCap];
    NSMutableArray<NSTextField *> *procNames = [NSMutableArray array];
    NSMutableArray<NSTextField *> *procVals = [NSMutableArray array];
    for (int i = 0; i < 2; i++) {
        NSTextField *n = PZAddLabel(procCard, NSMakeRect(14, 24 + i * 16, 260, 14), @"", PZText(11.0, NSFontWeightRegular), PZSecondaryText());
        NSTextField *v = PZAddRightLabel(procCard, NSMakeRect(278, 24 + i * 16, 76, 14), @"", PZDigits(11.0, NSFontWeightMedium), NSColor.labelColor);
        [procNames addObject:n]; [procVals addObject:v];
    }

    *outApply = ^(NSDictionary *snap) {
        NSDictionary *m = PZDict(snap, @"memory");
        double pct = PZNum(m, @"percent");
        memRing.progress = pct / 100.0; memRing.valueText = PZFormatPercent(pct);
        double swapTotal = PZNum(m, @"swap_total"), swapUsed = PZNum(m, @"swap_used");
        double swapPct = swapTotal > 0 ? swapUsed / swapTotal * 100.0 : 0.0;
        swapRing.progress = swapPct / 100.0; swapRing.valueText = PZFormatPercent(swapPct);
        swapRing.a11yTitle = [NSString stringWithFormat:@"%@ %@", PZLoc(@"swap"), PZFormatBytes(swapUsed, NO)];
        usedVal.stringValue = PZFormatBytes(PZNum(m, @"used"), NO);
        totalVal.stringValue = [NSString stringWithFormat:PZLoc(@"of.one"), PZFormatBytes(PZNum(m, @"total"), NO)];
        int pressure = (int)PZNum(m, @"pressure");
        NSString *pKey = pressure >= 4 ? @"pressure.critical" : (pressure >= 2 ? @"pressure.warning" : @"pressure.normal");
        pressureVal.stringValue = PZLoc(pKey);
        pressureDot.color = pressure >= 4 ? PZAccent(PZAccentTemperature) : (pressure >= 2 ? NSColor.systemOrangeColor : PZAccent(PZAccentCPU));
        pressureVal.textColor = pressure >= 2 ? (pressure >= 4 ? PZAccent(PZAccentTemperature) : NSColor.systemOrangeColor) : PZSecondaryText();
        double app = PZNum(m, @"app"), wired = PZNum(m, @"wired"), comp = PZNum(m, @"compressed"), cached = PZNum(m, @"cached"), freeB = PZNum(m, @"free");
        [stack setValues:@[@(app), @(wired), @(comp), @(cached), @(freeB)] colors:itemColors()];
        NSArray<NSNumber *> *vals = @[@(app), @(wired), @(comp), @(cached), @(freeB)];
        for (int i = 0; i < 5; i++) values[i].stringValue = PZFormatBytes(vals[i].doubleValue, NO);
        histVal.stringValue = PZFormatPercent(pct);
        [chart updateValues:PZArr(m, @"history") second:nil];
        NSArray *top = PZArr(m, @"top");
        for (int i = 0; i < 2; i++) {
            NSTextField *n = procNames[i], *v = procVals[i];
            if (i < (int)top.count && [top[i] isKindOfClass:NSDictionary.class]) {
                NSDictionary *p = top[i];
                n.stringValue = PZStr(p, @"name");
                v.stringValue = [NSString stringWithFormat:@"%.1f%%", PZNum(p, @"mem")];
                n.hidden = NO; v.hidden = NO;
            } else { n.hidden = YES; v.hidden = YES; }
        }
        (void)labels; (void)dots;
    };
    return page;
}

#pragma mark - Disk page

static PZPageView *PZBuildDisk(PZApplyBlock *outApply) {
    PZPageView *page = [[PZPageView alloc] initWithFrame:NSMakeRect(0, 0, 368, 476)];
    PZVolumesCard *volCard = [[PZVolumesCard alloc] initWithFrame:NSMakeRect(0, 0, 368, 34.0 + 4.0 * PZVolumeRowHeight)];
    [page addSubview:volCard];
    PZDriveHealthCard *healthCard = [[PZDriveHealthCard alloc] initWithFrame:NSMakeRect(0, 486, 368, 34.0 + PZDriveHealthRowHeight)];
    healthCard.hidden = YES;
    [page addSubview:healthCard];

    PZCardView *actCard = [[PZCardView alloc] initWithFrame:NSMakeRect(0, 204, 368, 142)];
    [page addSubview:actCard];
    NSTextField *actCap = PZCaptionLabel(PZLoc(@"disk.activity"), nil);
    actCap.frame = NSMakeRect(14, 6, 300, 14);
    [actCard addSubview:actCap];
    PZDotView *readDot = [[PZDotView alloc] initWithFrame:NSMakeRect(14, 34, 7, 7)]; readDot.color = PZAccent(PZAccentDisk);
    [actCard addSubview:readDot];
    PZAddLabel(actCard, NSMakeRect(26, 29, 110, 15), PZLoc(@"read"), PZText(10.5, NSFontWeightMedium), PZSecondaryText());
    NSTextField *readVal = PZAddLabel(actCard, NSMakeRect(14, 44, 170, 28), @"—", PZDigits(21.0, NSFontWeightSemibold), PZAccent(PZAccentDisk));
    PZDotView *writeDot = [[PZDotView alloc] initWithFrame:NSMakeRect(190, 34, 7, 7)]; writeDot.color = PZSecondarySeriesColor();
    [actCard addSubview:writeDot];
    PZAddLabel(actCard, NSMakeRect(202, 29, 110, 15), PZLoc(@"write"), PZText(10.5, NSFontWeightMedium), PZSecondaryText());
    NSTextField *writeVal = PZAddLabel(actCard, NSMakeRect(190, 44, 164, 28), @"—", PZDigits(21.0, NSFontWeightSemibold), NSColor.labelColor);
    PZBarChartView *chart = [[PZBarChartView alloc] initWithFrame:NSMakeRect(14, 82, 340, 50)];
    chart.mirrored = YES; chart.minScale = 1024.0; chart.color = PZAccent(PZAccentDisk); chart.secondColor = PZSecondarySeriesColor(); chart.slotCount = 60;
    [actCard addSubview:chart];

    PZCardView *totCard = [[PZCardView alloc] initWithFrame:NSMakeRect(0, 356, 368, 120)];
    [page addSubview:totCard];
    NSTextField *totCap = PZCaptionLabel(PZLoc(@"io.totals"), nil);
    totCap.frame = NSMakeRect(14, 6, 300, 14);
    [totCard addSubview:totCap];
    NSArray<NSString *> *rowKeys = @[@"smart", @"read.total", @"write.total", @"capacity.total", @"available"];
    NSMutableArray<PZKeyValueRow *> *rows = [NSMutableArray array];
    for (int i = 0; i < 5; i++) {
        PZKeyValueRow *row = [[PZKeyValueRow alloc] initWithTitle:PZLoc(rowKeys[i]) value:@"—" valueWidth:140];
        row.frame = NSMakeRect(14, 23 + i * 19, 340, 19);
        [totCard addSubview:row];
        [rows addObject:row];
    }

    *outApply = ^(NSDictionary *snap) {
        NSDictionary *d = PZDict(snap, @"disk");
        NSInteger visible = [volCard reloadWithVolumes:PZArr(d, @"volumes")];
        CGFloat volH = 34.0 + visible * PZVolumeRowHeight;
        volCard.frame = NSMakeRect(0, 0, 368, volH);
        CGFloat actY = volH + 10.0;
        CGFloat actH = visible <= 4 ? MAX(96.0, 346.0 - actY) : 142.0;
        actCard.frame = NSMakeRect(0, actY, 368, actH);
        chart.frame = NSMakeRect(14, 82, 340, MAX(18.0, actH - 90.0));
        CGFloat totY = actY + actH + 10.0;
        totCard.frame = NSMakeRect(0, totY, 368, 120);
        NSInteger nvmeCount = [healthCard reloadWithDrives:PZArr(d, @"nvme")];
        healthCard.hidden = nvmeCount <= 0;
        CGFloat healthY = totY + 120.0 + 10.0;
        CGFloat healthH = 34.0 + (CGFloat)nvmeCount * PZDriveHealthRowHeight;
        healthCard.frame = NSMakeRect(0, healthY, 368, healthH);
        double rd = PZNum(d, @"read_bps"), wr = PZNum(d, @"write_bps");
        readVal.stringValue = PZFormatBytes(rd, YES);
        writeVal.stringValue = PZFormatBytes(wr, YES);
        [chart updateValues:PZArr(d, @"read_history") second:PZArr(d, @"write_history")];
        NSString *smartKey = PZStr(d, @"smart_key");
        rows[0].valueLabel.stringValue = PZLoc(smartKey);
        rows[0].valueLabel.textColor = [smartKey isEqualToString:@"smart.verified"] ? PZAccent(PZAccentCPU) : ([smartKey isEqualToString:@"smart.failing"] ? PZAccent(PZAccentTemperature) : PZSecondaryText());
        rows[1].valueLabel.stringValue = PZFormatStorageBytes(PZNum(d, @"read_total"), NO);
        rows[2].valueLabel.stringValue = PZFormatStorageBytes(PZNum(d, @"write_total"), NO);
        rows[3].valueLabel.stringValue = PZFormatStorageBytes(PZNum(d, @"total"), NO);
        rows[4].valueLabel.stringValue = PZFormatStorageBytes(PZNum(d, @"available"), NO);
    };
    return page;
}

#pragma mark - Network page

static PZPageView *PZBuildNetwork(PZApplyBlock *outApply) {
    PZPageView *page = [[PZPageView alloc] initWithFrame:NSMakeRect(0, 0, 368, 476)];
    PZCardView *top = [[PZCardView alloc] initWithFrame:NSMakeRect(0, 0, 368, 140)];
    [page addSubview:top];
    NSTextField *cap = PZCaptionLabel(PZLoc(@"network"), nil);
    cap.frame = NSMakeRect(14, 10, 300, 14);
    [top addSubview:cap];
    PZDotView *rxDot = [[PZDotView alloc] initWithFrame:NSMakeRect(14, 34, 7, 7)]; rxDot.color = PZAccent(PZAccentNetwork);
    [top addSubview:rxDot];
    PZAddLabel(top, NSMakeRect(26, 29, 140, 15), PZLoc(@"download"), PZText(11.0, NSFontWeightMedium), PZSecondaryText());
    NSTextField *rxVal = PZAddLabel(top, NSMakeRect(14, 44, 174, 30), @"—", PZDigits(23.0, NSFontWeightSemibold), PZAccent(PZAccentNetwork));
    PZDotView *txDot = [[PZDotView alloc] initWithFrame:NSMakeRect(194, 34, 7, 7)]; txDot.color = PZSecondarySeriesColor();
    [top addSubview:txDot];
    PZAddLabel(top, NSMakeRect(206, 29, 140, 15), PZLoc(@"upload"), PZText(11.0, NSFontWeightMedium), PZSecondaryText());
    NSTextField *txVal = PZAddLabel(top, NSMakeRect(194, 44, 160, 30), @"—", PZDigits(23.0, NSFontWeightSemibold), NSColor.labelColor);
    NSTextField *sub = PZAddLabel(top, NSMakeRect(14, 88, 340, 18), @"", PZDigits(11.0, NSFontWeightRegular), PZTertiaryText());

    PZCardView *chartCard = [[PZCardView alloc] initWithFrame:NSMakeRect(0, 150, 368, 150)];
    [page addSubview:chartCard];
    NSTextField *chartCap = PZCaptionLabel(PZLoc(@"network.bandwidth"), nil);
    chartCap.frame = NSMakeRect(14, 10, 300, 14);
    [chartCard addSubview:chartCap];
    PZBarChartView *chart = [[PZBarChartView alloc] initWithFrame:NSMakeRect(14, 30, 340, 108)];
    chart.mirrored = YES; chart.minScale = 1024.0; chart.grid = YES; chart.slotCount = 60;
    chart.color = PZAccent(PZAccentNetwork); chart.secondColor = PZSecondarySeriesColor();
    [chartCard addSubview:chart];

    PZNetInterfacesCard *ifaceCard = [[PZNetInterfacesCard alloc] initWithFrame:NSMakeRect(0, 310, 368, 34.0 + PZVolumeRowHeight)];
    [page addSubview:ifaceCard];
    PZCardView *detCard = [[PZCardView alloc] initWithFrame:NSMakeRect(0, 394, 368, 166)];
    [page addSubview:detCard];
    NSTextField *detCap = PZCaptionLabel(PZLoc(@"network.details"), nil);
    detCap.frame = NSMakeRect(14, 10, 300, 14);
    [detCard addSubview:detCap];
    NSArray<NSString *> *rowKeys = @[@"ip.address", @"public.ip", @"ping", @"connection", @"received.total", @"sent.total"];
    NSMutableArray<PZKeyValueRow *> *rows = [NSMutableArray array];
    for (int i = 0; i < 6; i++) {
        PZKeyValueRow *row = [[PZKeyValueRow alloc] initWithTitle:PZLoc(rowKeys[i]) value:@"—" valueWidth:170];
        row.frame = NSMakeRect(14, 30 + i * 20, 340, 20);
        [detCard addSubview:row];
        [rows addObject:row];
    }

    *outApply = ^(NSDictionary *snap) {
        NSDictionary *n = PZDict(snap, @"network");
        double rx = PZNum(n, @"rx_bps"), tx = PZNum(n, @"tx_bps");
        rxVal.stringValue = [NSString stringWithFormat:@"↓ %@", PZFormatBytes(rx, YES)];
        txVal.stringValue = [NSString stringWithFormat:@"↑ %@", PZFormatBytes(tx, YES)];
        sub.stringValue = [NSString stringWithFormat:@"%@ ↓ %@   ↑ %@", PZLoc(@"total"), PZFormatBytes(PZNum(n, @"rx_total"), NO), PZFormatBytes(PZNum(n, @"tx_total"), NO)];
        [chart updateValues:PZArr(n, @"rx_history") second:PZArr(n, @"tx_history")];
        NSInteger nIf = [ifaceCard reloadWithInterfaces:PZArr(n, @"ifaces")];
        CGFloat ifaceH = 34.0 + (CGFloat)nIf * PZVolumeRowHeight;
        ifaceCard.frame = NSMakeRect(0, 310, 368, ifaceH);
        detCard.frame = NSMakeRect(0, 310.0 + ifaceH + 10.0, 368, 166);
        NSString *ip = PZStr(n, @"ip");
        rows[0].valueLabel.stringValue = ip.length > 0 ? ip : @"—";
        NSString *pub = PZStr(n, @"public_ip");
        rows[1].valueLabel.stringValue = pub.length > 0 ? pub : @"—";
        NSString *status = PZStr(n, @"status_key");
        if (status.length == 0) status = @"net.checking";
        BOOL online = [status isEqualToString:@"net.online"];
        rows[2].valueLabel.stringValue = online ? [NSString stringWithFormat:@"%.1f ms", PZNum(n, @"ping_ms")] : @"—";
        rows[3].valueLabel.stringValue = PZLoc(status);
        rows[3].valueLabel.textColor = online ? PZAccent(PZAccentCPU) : ([status isEqualToString:@"net.offline"] ? PZAccent(PZAccentTemperature) : PZSecondaryText());
        rows[4].valueLabel.stringValue = PZFormatBytes(PZNum(n, @"rx_total"), NO);
        rows[5].valueLabel.stringValue = PZFormatBytes(PZNum(n, @"tx_total"), NO);
    };
    return page;
}

#pragma mark - GPU page

static PZPageView *PZBuildGPU(PZApplyBlock *outApply) {
    PZPageView *page = [[PZPageView alloc] initWithFrame:NSMakeRect(0, 0, 368, 476)];
    NSMutableArray<NSView *> *content = [NSMutableArray array];
    PZCardView *top = [[PZCardView alloc] initWithFrame:NSMakeRect(0, 0, 368, 170)];
    [page addSubview:top]; [content addObject:top];
    PZRingView *ring = [[PZRingView alloc] initWithFrame:NSMakeRect(18, 34, 100, 100)];
    ring.ringWidth = 9.0; ring.valueFontSize = 25.0; ring.captionText = PZLoc(@"gpu");
    ring.accent = PZAccent(PZAccentGPU); ring.a11yTitle = PZLoc(@"gpu");
    [top addSubview:ring];
    NSTextField *nameVal = PZAddLabel(top, NSMakeRect(136, 26, 218, 20), @"—", PZText(14.0, NSFontWeightSemibold), NSColor.labelColor);
    NSArray<NSString *> *rowKeys = @[@"gpu.renderer", @"gpu.tiler", @"gpu.temp", @"gpu.freq"];
    NSMutableArray<PZKeyValueRow *> *rows = [NSMutableArray array];
    for (int i = 0; i < 4; i++) {
        PZKeyValueRow *row = [[PZKeyValueRow alloc] initWithTitle:PZLoc(rowKeys[i]) value:@"—" valueWidth:78];
        row.frame = NSMakeRect(136, 52 + i * 23, 218, 22);
        [top addSubview:row];
        [rows addObject:row];
    }
    PZCardView *histCard = [[PZCardView alloc] initWithFrame:NSMakeRect(0, 180, 368, 140)];
    [page addSubview:histCard]; [content addObject:histCard];
    NSTextField *histCap = PZCaptionLabel(PZLoc(@"gpu.history"), nil);
    histCap.frame = NSMakeRect(14, 10, 250, 14);
    [histCard addSubview:histCap];
    NSTextField *histVal = PZAddRightLabel(histCard, NSMakeRect(262, 8, 92, 18), @"—", PZDigits(13.0, NSFontWeightSemibold), PZAccent(PZAccentGPU));
    PZBarChartView *chart = [[PZBarChartView alloc] initWithFrame:NSMakeRect(14, 32, 340, 94)];
    chart.maxValue = 100.0; chart.grid = YES; chart.color = PZAccent(PZAccentGPU); chart.slotCount = 60;
    [histCard addSubview:chart];
    PZCardView *memCard = [[PZCardView alloc] initWithFrame:NSMakeRect(0, 330, 368, 146)];
    [page addSubview:memCard]; [content addObject:memCard];
    NSTextField *memCap = PZCaptionLabel(PZLoc(@"gpu.memory"), nil);
    memCap.frame = NSMakeRect(14, 10, 300, 14);
    [memCard addSubview:memCap];
    PZStackedBarView *memBar = [[PZStackedBarView alloc] initWithFrame:NSMakeRect(14, 34, 340, 10)];
    [memCard addSubview:memBar];
    NSArray<NSString *> *memKeys = @[@"gpu.inuse", @"gpu.allocated"];
    NSMutableArray<PZKeyValueRow *> *memRows = [NSMutableArray array];
    for (int i = 0; i < 2; i++) {
        PZKeyValueRow *row = [[PZKeyValueRow alloc] initWithTitle:PZLoc(memKeys[i]) value:@"—" valueWidth:140];
        row.frame = NSMakeRect(14, 56 + i * 24, 340, 22);
        [memCard addSubview:row];
        [memRows addObject:row];
    }
    PZKeyValueRow *metalRow = [[PZKeyValueRow alloc] initWithTitle:@"Metal" value:@"—" valueWidth:220];
    metalRow.frame = NSMakeRect(14, 104, 340, 22);
    [memCard addSubview:metalRow]; [memRows addObject:metalRow];

    NSView *empty = PZMakeEmptyState(NSMakeRect(0, 0, 368, 476), @"display", PZLoc(@"gpu.unavailable"), PZLoc(@"gpu.unavailable.sub"), @"");
    empty.hidden = YES;
    [page addSubview:empty];

    *outApply = ^(NSDictionary *snap) {
        NSDictionary *g = PZDict(snap, @"gpu");
        BOOL available = PZBool(g, @"available");
        empty.hidden = available;
        for (NSView *v in content) v.hidden = !available;
        if (!available) return;
        double util = PZNum(g, @"device_util");
        ring.progress = util / 100.0; ring.valueText = PZFormatPercent(util);
        nameVal.stringValue = PZStr(g, @"name");
        rows[0].valueLabel.stringValue = PZFormatPercent(PZNum(g, @"renderer_util"));
        rows[1].valueLabel.stringValue = PZFormatPercent(PZNum(g, @"tiler_util"));
        double temp = PZNum(g, @"temp_c");
        rows[2].valueLabel.stringValue = PZValidHardwareTemp(temp) ? PZFormatTemp(temp, YES) : @"—";
        double freq = PZNum(g, @"freq_mhz");
        rows[3].valueLabel.stringValue = freq > 0.0 ? PZFormatFreq(freq) : @"—";
        histVal.stringValue = PZFormatPercent(util);
        [chart updateValues:PZArr(g, @"history") second:nil];
        double inUse = PZNum(g, @"mem_in_use"), alloc = PZNum(g, @"mem_allocated");
        double other = MAX(0.0, alloc - inUse);
        [memBar setValues:@[@(inUse), @(other)] colors:@[PZAccent(PZAccentGPU)]];
        memRows[0].valueLabel.stringValue = PZFormatBytes(inUse, NO);
        memRows[1].valueLabel.stringValue = PZFormatBytes(alloc, NO);
        NSString *metal = PZStr(g, @"metal");
        memRows[2].valueLabel.stringValue = metal.length > 0 ? metal : @"—";
        memRows[2].valueLabel.font = PZDigits(11.0, NSFontWeightMedium);
    };
    return page;
}

#pragma mark - Battery page

static NSString *PZFormatBatteryCurrentSigned(double ma) {
    if (!isfinite(ma) || fabs(ma) < 0.5) return @"—";
    double amps = fabs(ma) / 1000.0;
    NSString *num = amps >= 1.0 ? [NSString stringWithFormat:@"%.2f A", amps]
                                : [NSString stringWithFormat:@"%.0f mA", fabs(ma)];
    return ma > 0.0 ? [@"+" stringByAppendingString:num] : [@"−" stringByAppendingString:num];
}

static NSString *PZFormatBatteryAge(NSString *dateStr) {
    if (dateStr.length == 0) return @"—";
    NSDateFormatter *fmt = PZFormatterWithFormat(@"yyyy-MM-dd", [NSLocale localeWithLocaleIdentifier:@"en_US_POSIX"], [NSTimeZone timeZoneWithAbbreviation:@"UTC"]);
    NSDate *date = [fmt dateFromString:dateStr];
    if (date == nil) return @"—";
    NSCalendar *cal = PZGregorianCalendar(nil);
    NSDateComponents *comp = [cal components:NSCalendarUnitDay fromDate:date toDate:[NSDate date] options:0];
    NSInteger days = comp.day;
    if (days < 0) return @"—";
    return PZLocFormat(@"battery.age.days", (int)days);
}

static NSString *PZBatteryConditionLabel(NSDictionary *b) {
    NSString *raw = PZStr(b, @"condition");
    NSString *lower = [raw lowercaseString];
    if (lower.length > 0) {
        if ([lower containsString:@"service"] || [lower containsString:@"check"] ||
            [lower containsString:@"replace"] || [lower containsString:@"poor"]) {
            return PZLoc(@"battery.condition.service");
        }
        if ([lower containsString:@"normal"] || [lower containsString:@"good"]) {
            return PZLoc(@"battery.condition.normal");
        }
        return raw;
    }
    double health = PZNum(b, @"health");
    if (health <= 0.0) return @"—";
    return PZLoc(health >= 80.0 ? @"battery.condition.normal" : @"battery.condition.service");
}

static NSString *PZBatteryHealthLabel(NSDictionary *b) {
    NSString *raw = PZStr(b, @"health_text");
    NSString *lower = [raw lowercaseString];
    if ([lower containsString:@"good"]) return PZLoc(@"battery.health.good");
    if ([lower containsString:@"fair"]) return PZLoc(@"battery.health.fair");
    if ([lower containsString:@"poor"]) return PZLoc(@"battery.health.poor");
    if (raw.length > 0) return raw;
    double health = PZNum(b, @"health");
    if (health <= 0.0) return @"—";
    return PZLoc(health >= 80.0 ? @"battery.health.good" : (health >= 60.0 ? @"battery.health.fair" : @"battery.health.poor"));
}

/// Transparent click target placed over the Battery top card: gives the card a
/// pointing-hand cursor, hover outline and an info glyph, and opens the report.
@protocol PZBatteryReportTarget <NSObject>
- (void)batteryReportClicked:(id)sender;
@end

@interface PZCardClickOverlay : NSView
@property (nonatomic, copy) void (^onClick)(void);
@end
@implementation PZCardClickOverlay {
    BOOL _hovered;
    NSTrackingArea *_tracking;
    NSImageView *_hint;
}
- (BOOL)isFlipped { return YES; }
- (instancetype)initWithFrame:(NSRect)frame {
    self = [super initWithFrame:frame];
    if (self) {
        self.wantsLayer = YES;
        _hint = [[NSImageView alloc] initWithFrame:NSMakeRect(NSWidth(frame) - 30.0, NSHeight(frame) - 26.0, 16.0, 16.0)];
        _hint.image = PZSymbol(@"info.circle", 12.0, NSFontWeightMedium);
        _hint.contentTintColor = PZTertiaryText();
        _hint.accessibilityElement = NO;
        [self addSubview:_hint];
        self.toolTip = PZLoc(@"battery.report.open");
        self.accessibilityElement = YES;
        self.accessibilityRole = NSAccessibilityButtonRole;
        self.accessibilityLabel = PZLoc(@"battery.report.open");
    }
    return self;
}
- (void)updateTrackingAreas {
    [super updateTrackingAreas];
    if (_tracking) [self removeTrackingArea:_tracking];
    _tracking = [[NSTrackingArea alloc] initWithRect:self.bounds
                                             options:(NSTrackingMouseEnteredAndExited | NSTrackingActiveAlways | NSTrackingInVisibleRect)
                                               owner:self userInfo:nil];
    [self addTrackingArea:_tracking];
}
- (void)mouseEntered:(NSEvent *)event {
    (void)event;
    _hovered = YES;
    _hint.contentTintColor = PZAccent(PZAccentBattery);
    [self setNeedsDisplay:YES];
}
- (void)mouseExited:(NSEvent *)event {
    (void)event;
    _hovered = NO;
    _hint.contentTintColor = PZTertiaryText();
    [self setNeedsDisplay:YES];
}
- (void)viewDidChangeEffectiveAppearance {
    [super viewDidChangeEffectiveAppearance];
    _hint.contentTintColor = _hovered ? PZAccent(PZAccentBattery) : PZTertiaryText();
    [self setNeedsDisplay:YES];
}
- (void)viewDidHide {
    [super viewDidHide];
    _hovered = NO;
    _hint.contentTintColor = PZTertiaryText();
    [self setNeedsDisplay:YES];
}
- (BOOL)acceptsFirstMouse:(NSEvent *)event { (void)event; return YES; }
- (NSView *)hitTest:(NSPoint)point {
    if (self.hidden || self.isHiddenOrHasHiddenAncestor) return nil;
    NSPoint local = [self convertPoint:point fromView:self.superview];
    return NSPointInRect(local, self.bounds) ? self : nil;
}
- (void)mouseDown:(NSEvent *)event {
    (void)event;
    if (self.onClick) self.onClick();
}
- (void)scrollWheel:(NSEvent *)event {
    NSScrollView *scroll = [self enclosingScrollView];
    if (scroll) [scroll scrollWheel:event];
    else [super scrollWheel:event];
}
- (void)resetCursorRects {
    [self addCursorRect:self.bounds cursor:NSCursor.pointingHandCursor];
}
- (BOOL)accessibilityPerformPress {
    if (self.onClick) self.onClick();
    return YES;
}
- (void)drawRect:(NSRect)dirtyRect {
    (void)dirtyRect;
    if (!_hovered) return;
    NSRect r = NSInsetRect(self.bounds, 1.0, 1.0);
    NSBezierPath *p = [NSBezierPath bezierPathWithRoundedRect:r xRadius:11.0 yRadius:11.0];
    [[PZAccent(PZAccentBattery) colorWithAlphaComponent:0.55] setStroke];
    p.lineWidth = 1.5;
    [p stroke];
}
@end

static PZPageView *PZBuildBattery(id target, PZApplyBlock *outApply) {
    PZPageView *page = [[PZPageView alloc] initWithFrame:NSMakeRect(0, 0, 368, 476)];
    NSMutableArray<NSView *> *batteryContent = [NSMutableArray array];
    PZCardView *top = [[PZCardView alloc] initWithFrame:NSMakeRect(0, 0, 368, 120)];
    [page addSubview:top]; [batteryContent addObject:top];
    PZRingView *ring = [[PZRingView alloc] initWithFrame:NSMakeRect(12, 14, 92, 92)];
    ring.ringWidth = 8.5; ring.titleFontSize = 8.2; ring.valueFontSize = 22.0; ring.captionFontSize = 8.2;
    ring.titleText = [PZLoc(@"battery") uppercaseString]; ring.captionText = @"—";
    ring.accent = PZAccentBatteryState(@"discharging"); ring.a11yTitle = PZLoc(@"battery");
    [top addSubview:ring];
    PZRingView *healthRing = [[PZRingView alloc] initWithFrame:NSMakeRect(110, 14, 92, 92)];
    healthRing.ringWidth = 8.5; healthRing.titleFontSize = 8.2; healthRing.valueFontSize = 22.0; healthRing.captionFontSize = 8.2;
    healthRing.titleText = [PZLoc(@"health") uppercaseString]; healthRing.captionText = @"";
    healthRing.accent = PZAccentBatteryHealth(100.0); healthRing.a11yTitle = PZLoc(@"health");
    [top addSubview:healthRing];
    NSTextField *stateVal = PZAddLabel(top, NSMakeRect(204, 16, 152, 24), @"—", PZDigits(19.0, NSFontWeightSemibold), NSColor.labelColor);
    NSTextField *stateSub = PZAddLabel(top, NSMakeRect(204, 44, 152, 16), @"", PZText(11.0, NSFontWeightRegular), PZSecondaryText());
    NSTextField *stateSub2 = PZAddLabel(top, NSMakeRect(204, 64, 152, 16), @"", PZText(10.5, NSFontWeightRegular), PZTertiaryText());
    NSTextField *stateSub3 = PZAddLabel(top, NSMakeRect(204, 84, 152, 16), @"", PZText(10.5, NSFontWeightMedium), PZAccentBatteryState(@"discharging"));
    __weak id weakTarget = target;
    PZCardClickOverlay *click = [[PZCardClickOverlay alloc] initWithFrame:top.bounds];
    click.onClick = ^{
        id<PZBatteryReportTarget> strongTarget = (id<PZBatteryReportTarget>)weakTarget;
        if ([strongTarget respondsToSelector:@selector(batteryReportClicked:)]) [strongTarget batteryReportClicked:nil];
    };
    [top addSubview:click];

    PZCardView *histCard = [[PZCardView alloc] initWithFrame:NSMakeRect(0, 128, 368, 90)];
    [page addSubview:histCard]; [batteryContent addObject:histCard];
    NSTextField *histCap = PZCaptionLabel(PZLoc(@"battery.history"), nil);
    histCap.frame = NSMakeRect(14, 7, 270, 14);
    [histCard addSubview:histCap];
    NSTextField *histVal = PZAddRightLabel(histCard, NSMakeRect(272, 5, 82, 18), @"—", PZDigits(13.0, NSFontWeightSemibold), PZAccentBatteryState(@"discharging"));
    PZBarChartView *chart = [[PZBarChartView alloc] initWithFrame:NSMakeRect(14, 25, 340, 56)];
    chart.maxValue = 100.0; chart.grid = YES; chart.color = PZAccentBatteryState(@"discharging"); chart.slotCount = 60;
    [histCard addSubview:chart];

    PZCardView *detCard = [[PZCardView alloc] initWithFrame:NSMakeRect(0, 226, 368, 182)];
    [page addSubview:detCard]; [batteryContent addObject:detCard];
    NSTextField *detCap = PZCaptionLabel(PZLoc(@"battery.details"), nil);
    detCap.frame = NSMakeRect(14, 7, 300, 14);
    [detCard addSubview:detCap];
    NSArray<NSString *> *rowKeys = @[@"source", @"state", @"time.remaining", @"battery.power", @"battery.energy",
                                     @"battery.temperature", @"health", @"cycles", @"battery.capacity"];
    NSMutableArray<PZKeyValueRow *> *rows = [NSMutableArray array];
    for (int i = 0; i < 9; i++) {
        PZKeyValueRow *row = [[PZKeyValueRow alloc] initWithTitle:PZLoc(rowKeys[i]) value:@"—" valueWidth:185];
        row.frame = NSMakeRect(14, 24 + i * 17, 340, 17);
        [detCard addSubview:row];
        [rows addObject:row];
    }

    PZCardView *btCard = [[PZCardView alloc] initWithFrame:NSMakeRect(0, 416, 368, 60)];
    [page addSubview:btCard]; [batteryContent addObject:btCard];
    NSTextField *btCap = PZCaptionLabel(PZLoc(@"bt.accessories"), nil);
    btCap.frame = NSMakeRect(14, 6, 300, 14);
    [btCard addSubview:btCap];
    NSTextField *btNone = PZAddLabel(btCard, NSMakeRect(14, 22, 340, 16), PZLoc(@"bt.none"), PZText(11.0, NSFontWeightRegular), PZTertiaryText());
    NSMutableArray<NSTextField *> *btNames = [NSMutableArray array];
    NSMutableArray<NSTextField *> *btVals = [NSMutableArray array];
    for (int i = 0; i < 2; i++) {
        NSTextField *n = PZAddLabel(btCard, NSMakeRect(14, 21 + i * 17, 250, 16), @"", PZText(11.0, NSFontWeightMedium), NSColor.labelColor);
        NSTextField *v = PZAddRightLabel(btCard, NSMakeRect(274, 21 + i * 17, 80, 16), @"", PZDigits(11.0, NSFontWeightSemibold), PZAccent(PZAccentBattery));
        [btNames addObject:n]; [btVals addObject:v];
    }

    NSView *empty = PZMakeEmptyState(NSMakeRect(0, 0, 368, 264), @"powerplug", PZLoc(@"battery.none"), PZLoc(@"battery.none.sub"), @"");
    empty.hidden = YES;
    [page addSubview:empty];

    *outApply = ^(NSDictionary *snap) {
        NSDictionary *b = PZDict(snap, @"battery");
        BOOL present = PZBool(b, @"present");
        empty.hidden = present;
        for (NSView *v in batteryContent) v.hidden = !present;
        if (present) {
            double pct = PZNum(b, @"percent");
            double health = PZNum(b, @"health");
            BOOL onAC = PZBool(b, @"on_ac");
            BOOL charging = PZBool(b, @"charging");
            NSString *state = PZStr(b, @"state");
            NSString *stateKey = [@"battery." stringByAppendingString:(state.length > 0 ? state : @"unknown")];
            NSColor *stateColor = PZAccentBatteryState(state);
            NSColor *healthColor = PZAccentBatteryHealth(health);
            NSInteger minutes = (NSInteger)PZNum(b, @"minutes");
            double powerMw = PZNum(b, @"power_mw");
            double tempC = PZNum(b, @"temperature_c");
            double fullMah = PZNum(b, @"full_mah"), designMah = PZNum(b, @"design_mah");
            BOOL lowPower = PZBool(b, @"low_power");

            ring.accent = stateColor;
            ring.progress = pct / 100.0;
            ring.valueText = PZFormatPercent(pct);
            ring.captionText = minutes >= 0 ? PZFormatClockMinutes(minutes) : (onAC ? PZLoc(@"battery.ac") : @"—");
            ring.a11yTitle = [NSString stringWithFormat:@"%@ %@", PZLoc(@"battery"), ring.valueText];

            NSString *condition = PZBatteryConditionLabel(b);
            if ([condition isEqualToString:@"—"]) condition = @"";
            healthRing.accent = healthColor;
            healthRing.progress = health > 0.0 ? health / 100.0 : 0.0;
            healthRing.valueText = health > 0.0 ? PZFormatPercent(health) : @"—";
            healthRing.captionText = condition;
            healthRing.a11yTitle = [NSString stringWithFormat:@"%@ %@", PZLoc(@"health"), healthRing.valueText];

            stateVal.stringValue = PZLoc(stateKey);
            stateVal.textColor = stateColor;
            stateSub.stringValue = onAC ? PZLoc(@"battery.acpower") : PZLoc(@"battery.battpower");
            NSString *timeText = @"";
            if (minutes >= 0) {
                timeText = charging ? PZLocFormat(@"battery.tofull.fmt", PZFormatMinutes(minutes))
                                    : PZLocFormat(@"battery.remaining.fmt", PZFormatMinutes(minutes));
            }
            stateSub2.stringValue = timeText;
            NSString *powerText = PZFormatBatteryPower(powerMw);
            stateSub3.stringValue = powerMw != 0.0 ? PZLocFormat(@"battery.power.short", powerText) : @"";
            stateSub3.textColor = stateColor;

            histVal.stringValue = PZFormatPercent(pct);
            histVal.textColor = stateColor;
            chart.color = stateColor;
            NSArray *values = PZArr(b, @"history");
            NSArray *states = PZArr(b, @"history_state");
            NSMutableArray<NSColor *> *barColors = [NSMutableArray arrayWithCapacity:values.count];
            for (NSUInteger i = 0; i < values.count; i++) {
                double s = i < states.count ? [states[i] doubleValue] : (charging ? 1.0 : (onAC ? 0.0 : 2.0));
                NSColor *c = s == 1.0 ? PZAccent(PZAccentCharge) : (s == 2.0 ? PZAccent(PZAccentDischarge) : PZAccent(PZAccentMemory));
                [barColors addObject:c];
            }
            chart.barColors = barColors;
            [chart updateValues:values second:nil];

            rows[0].valueLabel.stringValue = onAC ? PZLoc(@"battery.acpower") : PZLoc(@"battery.battpower");
            rows[0].valueLabel.textColor = NSColor.labelColor;
            rows[1].valueLabel.stringValue = PZLoc(stateKey);
            rows[1].valueLabel.textColor = stateColor;
            rows[2].titleLabel.stringValue = charging ? PZLoc(@"time.full") : PZLoc(@"time.remaining");
            rows[2].valueLabel.stringValue = minutes >= 0 ? PZFormatMinutes(minutes) : @"—";
            rows[2].valueLabel.textColor = NSColor.labelColor;
            rows[3].valueLabel.stringValue = powerText;
            rows[3].valueLabel.textColor = powerMw != 0.0 ? stateColor : NSColor.labelColor;
            rows[4].valueLabel.stringValue = lowPower ? PZLoc(@"battery.energy.low") : PZLoc(@"battery.energy.auto");
            rows[4].valueLabel.textColor = lowPower ? PZAccent(PZAccentBattery) : NSColor.labelColor;
            rows[5].valueLabel.stringValue = PZValidHardwareTemp(tempC) ? PZFormatTemp(tempC, YES) : @"—";
            rows[5].valueLabel.textColor = NSColor.labelColor;
            rows[6].valueLabel.stringValue = health > 0.0 ? (condition.length > 0 ? [NSString stringWithFormat:@"%@ · %@", PZFormatPercent(health), condition] : PZFormatPercent(health)) : @"—";
            rows[6].valueLabel.textColor = health > 0.0 ? healthColor : NSColor.labelColor;
            double cycles = PZNum(b, @"cycles");
            rows[7].valueLabel.stringValue = cycles > 0.0 ? [NSString stringWithFormat:@"%.0f", cycles] : @"—";
            rows[7].valueLabel.textColor = NSColor.labelColor;
            if (fullMah > 0.0 && designMah > 0.0) rows[8].valueLabel.stringValue = [NSString stringWithFormat:@"%.0f / %.0f mAh", fullMah, designMah];
            else if (fullMah > 0.0) rows[8].valueLabel.stringValue = [NSString stringWithFormat:@"%.0f mAh", fullMah];
            else rows[8].valueLabel.stringValue = @"—";
            rows[8].valueLabel.textColor = NSColor.labelColor;
        }
        NSArray *bt = PZArr(b, @"bt");
        btNone.hidden = bt.count > 0;
        for (int i = 0; i < 2; i++) {
            if (i < (int)bt.count && [bt[i] isKindOfClass:NSDictionary.class]) {
                NSDictionary *d = bt[i];
                btNames[i].stringValue = PZStr(d, @"name");
                btVals[i].stringValue = PZFormatPercent(PZNum(d, @"battery"));
                btNames[i].hidden = NO; btVals[i].hidden = NO;
            } else {
                btNames[i].hidden = YES; btVals[i].hidden = YES;
            }
        }
    };
    return page;
}

#pragma mark - Sensors page

static PZPageView *PZBuildSensors(id target, PZApplyBlock *outApply) {
    PZPageView *page = [[PZPageView alloc] initWithFrame:NSMakeRect(0, 0, 368, 476)];
    PZCardView *tempCard = [[PZCardView alloc] initWithFrame:NSMakeRect(0, 0, 368, 96)];
    [page addSubview:tempCard];
    NSTextField *tempCap = PZCaptionLabel(PZLoc(@"temps"), nil);
    tempCap.frame = NSMakeRect(14, 8, 300, 14);
    [tempCard addSubview:tempCap];
    NSTextField *cpuTempTitle = PZAddLabel(tempCard, NSMakeRect(14, 28, 160, 15), PZLoc(@"cpu.avg"), PZText(11.0, NSFontWeightMedium), PZSecondaryText());
    NSTextField *cpuTempVal = PZAddLabel(tempCard, NSMakeRect(14, 43, 160, 26), @"—", PZDigits(20.0, NSFontWeightSemibold), PZAccent(PZAccentTemperature));
    NSTextField *gpuTempTitle = PZAddLabel(tempCard, NSMakeRect(190, 28, 160, 15), PZLoc(@"gpu.avg"), PZText(11.0, NSFontWeightMedium), PZSecondaryText());
    NSTextField *gpuTempVal = PZAddLabel(tempCard, NSMakeRect(190, 43, 160, 26), @"—", PZDigits(20.0, NSFontWeightSemibold), PZAccent(PZAccentTemperature));
    NSTextField *tempNote = PZAddLabel(tempCard, NSMakeRect(14, 36, 340, 18), PZLoc(@"temps.no.smc"), PZText(12.0, NSFontWeightMedium), PZSecondaryText());

    NSMutableArray<PZCardView *> *fanCards = [NSMutableArray array];
    NSMutableArray<NSTextField *> *fanCapLabels = [NSMutableArray array];
    NSMutableArray<NSTextField *> *fanActualLabels = [NSMutableArray array];
    NSMutableArray<NSTextField *> *fanSubLabels = [NSMutableArray array];
    NSMutableArray<NSView *> *fanMinLabels = [NSMutableArray array];
    NSMutableArray<NSView *> *fanMaxLabels = [NSMutableArray array];
    NSMutableArray<PZRangeBarView *> *fanBars = [NSMutableArray array];
    NSMutableArray<NSSegmentedControl *> *fanControls = [NSMutableArray array];
    NSMutableArray<PZFanSlider *> *fanSliders = [NSMutableArray array];
    NSMutableArray<NSTextField *> *fanPctLabels = [NSMutableArray array];
    for (int i = 0; i < 2; i++) {
        PZCardView *card = [[PZCardView alloc] initWithFrame:NSMakeRect(0, 104 + i * 126, 368, 118)];
        card.hidden = YES;
        [page addSubview:card];
        NSTextField *cap = PZCaptionLabel(PZLocFormat(@"fans", i + 1), nil);
        cap.frame = NSMakeRect(14, 6, 110, 12);
        [card addSubview:cap];
        NSTextField *sub = PZAddRightLabel(card, NSMakeRect(118, 6, 236, 12), @"", PZDigits(9.0, NSFontWeightRegular), PZSecondaryText());
        [card addSubview:sub];
        NSTextField *actual = PZAddLabel(card, NSMakeRect(14, 19, 200, 24), @"—", PZDigits(19.0, NSFontWeightSemibold), NSColor.labelColor);
        [card addSubview:actual];
        PZRangeBarView *bar = [[PZRangeBarView alloc] initWithFrame:NSMakeRect(14, 44, 340, 8)];
        bar.accent = PZAccent(PZAccentCPU);
        [card addSubview:bar];
        PZFanSlider *slider = [[PZFanSlider alloc] initWithFrame:NSMakeRect(14, 55, 280, 18)];
        slider.minValue = 20.0; slider.maxValue = 100.0; slider.doubleValue = 20.0;
        slider.continuous = YES;
        slider.controlSize = NSControlSizeSmall;
        slider.tag = i;
        slider.target = target;
        slider.action = @selector(fanSliderChanged:);
        slider.toolTip = PZLoc(@"fan.safe.hint");
        slider.accessibilityLabel = [NSString stringWithFormat:@"%@ — %@", PZLocFormat(@"fans", i + 1), PZLoc(@"fan.speed")];
        [card addSubview:slider];
        NSTextField *pct = PZAddRightLabel(card, NSMakeRect(300, 57, 54, 15), @"20%", PZDigits(10.5, NSFontWeightSemibold), NSColor.labelColor);
        pct.tag = 1200 + i;
        [card addSubview:pct];
        NSTextField *minL = PZAddLabel(card, NSMakeRect(14, 76, 160, 11), @"", PZDigits(8.5, NSFontWeightRegular), PZTertiaryText());
        NSTextField *maxL = PZAddRightLabel(card, NSMakeRect(194, 76, 160, 11), @"", PZDigits(8.5, NSFontWeightRegular), PZTertiaryText());
        NSSegmentedControl *seg = [NSSegmentedControl segmentedControlWithLabels:@[PZLoc(@"fan.auto"), PZLoc(@"fan.quiet"), PZLoc(@"fan.balanced"), PZLoc(@"fan.max")] trackingMode:NSSegmentSwitchTrackingSelectOne target:target action:@selector(fanPresetClicked:)];
        seg.frame = NSMakeRect(14, 90, 340, 20);
        seg.tag = i;
        seg.selectedSegment = -1;
        seg.font = PZText(10.0, NSFontWeightMedium);
        seg.accessibilityLabel = PZLocFormat(@"fans", i + 1);
        [card addSubview:seg];
        [fanCards addObject:card]; [fanCapLabels addObject:cap]; [fanActualLabels addObject:actual];
        [fanSubLabels addObject:sub]; [fanBars addObject:bar]; [fanControls addObject:seg];
        [fanMinLabels addObject:minL]; [fanMaxLabels addObject:maxL];
        [fanSliders addObject:slider]; [fanPctLabels addObject:pct];
    }

    // Compact extra sensor grid: clocks, activity and total board power.
    PZCardView *miniCard = [[PZCardView alloc] initWithFrame:NSMakeRect(0, 356, 368, 80)];
    [page addSubview:miniCard];
    NSTextField *miniCap = PZCaptionLabel(PZLoc(@"sensors.extra"), nil);
    miniCap.frame = NSMakeRect(14, 6, 300, 12);
    [miniCard addSubview:miniCap];
    NSArray<NSString *> *miniKeys = @[@"sensors.pcores", @"sensors.ecores", @"sensors.gpuclock", @"sensors.cpuactive", @"sensors.gpuactive", @"sensors.allpower"];
    NSMutableArray<NSTextField *> *miniVals = [NSMutableArray array];
    for (int i = 0; i < 6; i++) {
        int col = i % 3, row = i / 3;
        CGFloat x = 14 + col * 118;
        CGFloat y = 21 + row * 28;
        PZAddLabel(miniCard, NSMakeRect(x, y, 110, 11), [PZLoc(miniKeys[i]) uppercaseString], PZText(8.0, NSFontWeightSemibold), PZTertiaryText());
        NSTextField *v = PZAddLabel(miniCard, NSMakeRect(x, y + 11, 110, 15), @"—", PZDigits(11.5, NSFontWeightSemibold), NSColor.labelColor);
        [miniVals addObject:v];
    }

    NSTextField *statusLabel = PZAddLabel(page, NSMakeRect(4, 442, 360, 16), @"", PZText(11.0, NSFontWeightMedium), PZSecondaryText());
    statusLabel.alignment = NSTextAlignmentCenter;
    NSTextField *statusSub = PZAddLabel(page, NSMakeRect(4, 458, 360, 14), @"", PZText(10.0, NSFontWeightRegular), PZTertiaryText());
    statusSub.alignment = NSTextAlignmentCenter;

    *outApply = ^(NSDictionary *snap) {
        NSDictionary *s = PZDict(snap, @"sensors");
        NSDictionary *power = PZDict(snap, @"power");
        NSArray *temps = PZArr(s, @"temps");
        double cpuT = -999.0, gpuT = -999.0;
        for (NSDictionary *t in temps) {
            if (![t isKindOfClass:NSDictionary.class]) continue;
            NSString *label = PZStr(t, @"label");
            double v = PZNum(t, @"celsius");
            if (!PZValidHardwareTemp(v)) continue;
            if ([label isEqualToString:@"cpu"]) cpuT = v;
            if ([label isEqualToString:@"gpu"]) gpuT = v;
        }
        BOOL haveTemps = PZValidHardwareTemp(cpuT) || PZValidHardwareTemp(gpuT);
        PZAssignHidden(cpuTempTitle, !haveTemps);
        PZAssignHidden(cpuTempVal, !haveTemps);
        PZAssignHidden(gpuTempTitle, !haveTemps);
        PZAssignHidden(gpuTempVal, !haveTemps);
        PZAssignHidden(tempNote, haveTemps);
        if (haveTemps) {
            PZAssignText(cpuTempVal, PZValidHardwareTemp(cpuT) ? PZFormatTemp(cpuT, YES) : @"—");
            PZAssignText(gpuTempVal, PZValidHardwareTemp(gpuT) ? PZFormatTemp(gpuT, YES) : @"—");
        }
        NSArray *fans = PZArr(s, @"fans");
        BOOL canControl = PZBool(s, @"can_control");
        for (int i = 0; i < 2; i++) {
            PZCardView *card = fanCards[i];
            if (i < (int)fans.count && [fans[i] isKindOfClass:NSDictionary.class]) {
                NSDictionary *f = fans[i];
                PZAssignHidden(card, NO);
                double actual = PZNum(f, @"actual"), target = PZNum(f, @"target"), mn = PZNum(f, @"min"), mx = PZNum(f, @"max");
                PZAssignText(fanActualLabels[i], PZFormatRPM(actual));
                PZAssignA11yLabel(fanActualLabels[i], fanActualLabels[i].stringValue);
                PZAssignText(fanSubLabels[i], [NSString stringWithFormat:@"%@ · %@", PZLocFormat(@"fan.target", (int)round(target)), PZLocFormat(@"fan.range", (int)round(mn), (int)round(mx))]);
                PZRangeBarView *bar = fanBars[i];
                bar.minValue = mn; bar.maxValue = mx; bar.actual = actual; bar.target = target;
                PZAssignA11yLabel(bar, PZLocFormat(@"fans", i + 1));
                PZAssignA11yValue(bar, @(actual));
                PZAssignText((NSTextField *)fanMinLabels[i], PZFormatRPM(mn));
                PZAssignText((NSTextField *)fanMaxLabels[i], PZFormatRPM(mx));
                NSSegmentedControl *seg = fanControls[i];
                BOOL usable = canControl && mx > mn && mx > 0.0;
                if (seg.enabled != usable) seg.enabled = usable;
                CGFloat dim = usable ? 1.0 : 0.55;
                if (seg.alphaValue != dim) seg.alphaValue = dim;
                PZFanSlider *slider = fanSliders[i];
                BOOL dragging = slider.userDragging || (NSEvent.pressedMouseButtons & 1u) != 0u;
                double pct = dragging ? round(slider.doubleValue) : PZFanSliderPercent(target, mn, mx);
                if (!isfinite(pct) || pct < 20.0) pct = 20.0;
                if (pct > 100.0) pct = 100.0;
                if (slider.minValue != 20.0) slider.minValue = 20.0;
                if (slider.maxValue != 100.0) slider.maxValue = 100.0;
                if (!dragging && fabs(slider.doubleValue - pct) > 0.0005) slider.doubleValue = pct;
                if (slider.enabled != usable) slider.enabled = usable;
                if (slider.alphaValue != dim) slider.alphaValue = dim;
                NSTextField *pctLabel = fanPctLabels[i];
                BOOL manual = PZBool(f, @"manual");
                PZAssignText(pctLabel, usable ? ((manual || dragging) ? [NSString stringWithFormat:@"%.0f%%", pct] : PZLoc(@"fan.auto")) : @"—");
                PZAssignTextColor(pctLabel, usable ? NSColor.labelColor : PZTertiaryText());
            } else {
                PZAssignHidden(card, YES);
            }
        }
        BOOL pwrOK = PZBool(power, @"available");
        BOOL clockOK = pwrOK && [PZStr(power, @"source") isEqualToString:@"ioreport"];
        PZAssignText(miniVals[0], clockOK ? PZFormatFreq(PZNum(power, @"p_mhz")) : @"—");
        PZAssignText(miniVals[1], clockOK ? PZFormatFreq(PZNum(power, @"e_mhz")) : @"—");
        PZAssignText(miniVals[2], clockOK ? PZFormatFreq(PZNum(power, @"gpu_mhz")) : @"—");
        PZAssignText(miniVals[3], clockOK ? PZFormatPercent(PZNum(power, @"cpu_active")) : @"—");
        PZAssignText(miniVals[4], clockOK ? PZFormatPercent(PZNum(power, @"gpu_active")) : @"—");
        double chipMw = PZNum(power, @"chip_mw");
        PZAssignText(miniVals[5], pwrOK && chipMw > 0.0 ? PZFormatWatts(chipMw) : @"—");

        NSString *statusKey = PZStr(s, @"status_key");
        PZAssignText(statusLabel, PZLoc(statusKey));
        BOOL bad = [statusKey isEqualToString:@"fan.write_failed"] || [statusKey isEqualToString:@"fan.unsupported"] || [statusKey isEqualToString:@"fan.no_sensor"] || [statusKey isEqualToString:@"fan.range_unknown"];
        PZAssignTextColor(statusLabel, bad ? PZAccent(PZAccentTemperature) : PZSecondaryText());
        PZAssignText(statusSub, [statusKey isEqualToString:@"fan.write_failed"] ? PZLoc(@"fan.readonly.hint") : @"");
        (void)fanCapLabels;
    };
    return page;
}

#pragma mark - UPS card

typedef void (^PZUpsApplyBlock)(NSDictionary *snap);

static NSString *PZUpsStatusKey(NSDictionary *u) {
    if (!PZBool(u, @"on_ac")) return @"ups.status.battery";
    if (PZBool(u, @"charging")) return @"ups.status.charging";
    return @"ups.status.online";
}

static NSColor *PZUpsStatusColor(NSDictionary *u) {
    return PZBool(u, @"on_ac") ? PZAccent(PZAccentCharge) : PZAccent(PZAccentDischarge);
}

// External UPS card shared by the detailed and minimal Power pages. Shows the
// device name and line voltage (from IOPowerSources/macOS HID UPS support),
// state, charge bar, runtime, current and the Mac's DC-in/adapter readings.
static PZCardView *PZBuildUpsCard(PZUpsApplyBlock *outApply) {
    PZCardView *card = [[PZCardView alloc] initWithFrame:NSMakeRect(0, 0, 368, 170)];
    card.hidden = YES;
    NSColor *voltColor = PZAccent(PZAccentMemory);
    NSTextField *cap = PZCaptionLabel(PZLoc(@"ups"), nil);
    cap.frame = NSMakeRect(12, 7, 120, 14);
    [card addSubview:cap];
    NSTextField *status = PZAddRightLabel(card, NSMakeRect(150, 6, 206, 15), @"", PZText(10.0, NSFontWeightSemibold), PZSecondaryText());
    NSTextField *voltCap = PZCaptionLabel(PZLoc(@"ups.voltage"), voltColor);
    voltCap.frame = NSMakeRect(12, 30, 160, 13);
    [card addSubview:voltCap];
    NSTextField *voltVal = PZAddRightLabel(card, NSMakeRect(190, 23, 166, 34), @"—", PZDigits(25.0, NSFontWeightSemibold), voltColor);
    NSTextField *device = PZAddLabel(card, NSMakeRect(12, 45, 198, 18), @"—", PZText(12.5, NSFontWeightSemibold), NSColor.labelColor);
    NSTextField *chargeCap = PZMicroLabel(PZLoc(@"ups.charge"), nil);
    chargeCap.frame = NSMakeRect(12, 80, 150, 11);
    [card addSubview:chargeCap];
    NSTextField *chargeVal = PZAddRightLabel(card, NSMakeRect(226, 76, 130, 16), @"—", PZDigits(11.5, NSFontWeightSemibold), NSColor.labelColor);
    PZProgressBarView *bar = [[PZProgressBarView alloc] initWithFrame:NSMakeRect(12, 94, 344, 6)];
    bar.accent = PZAccent(PZAccentCharge);
    [card addSubview:bar];
    PZHairlineView *line = [[PZHairlineView alloc] initWithFrame:NSMakeRect(12, 109, 344, 1)];
    [card addSubview:line];
    NSArray<NSString *> *labelKeys = @[@"ups.runtime", @"ups.current", @"detail.dcpower", @"detail.adapter"];
    NSMutableArray<NSTextField *> *metricVals = [NSMutableArray arrayWithCapacity:4];
    const CGFloat cellW = 81.0;
    for (int i = 0; i < 4; i++) {
        CGFloat x = 12.0 + (CGFloat)i * (cellW + 6.0);
        NSTextField *lab = PZMicroLabel(PZLoc(labelKeys[(NSUInteger)i]), nil);
        lab.frame = NSMakeRect(x, 118, cellW, 11);
        [card addSubview:lab];
        NSTextField *v = PZAddLabel(card, NSMakeRect(x, 131, cellW, 18), @"—", PZDigits(11.5, NSFontWeightSemibold), NSColor.labelColor);
        v.lineBreakMode = NSLineBreakByTruncatingTail;
        [metricVals addObject:v];
    }
    *outApply = ^(NSDictionary *snap) {
        NSDictionary *u = PZDict(snap, @"ups");
        NSString *name = PZStr(u, @"name");
        if (name.length == 0) name = PZLoc(@"ups");
        device.stringValue = name;
        NSString *transport = PZStr(u, @"transport");
        device.toolTip = transport.length > 0 ? [NSString stringWithFormat:@"%@ · %@", name, transport] : name;
        voltVal.stringValue = PZFormatVoltage(PZNum(u, @"voltage_v"));
        double pct = PZNum(u, @"percent");
        BOOL pctKnown = pct >= 0.0;
        chargeVal.stringValue = pctKnown ? PZFormatPercent(pct) : @"—";
        bar.progress = pctKnown ? MAX(0.0, MIN(1.0, pct / 100.0)) : 0.0;
        NSColor *statusColor = PZUpsStatusColor(u);
        bar.accent = statusColor;
        status.stringValue = PZLoc(PZUpsStatusKey(u));
        status.textColor = statusColor;
        chargeVal.textColor = statusColor;
        NSInteger minutes = (NSInteger)PZNum(u, @"minutes");
        NSInteger minutesFull = (NSInteger)PZNum(u, @"minutes_full");
        if (minutes < 0 && PZBool(u, @"charging") && minutesFull >= 0) minutes = minutesFull;
        metricVals[0].stringValue = minutes >= 0 ? PZFormatMinutes(minutes) : @"—";
        metricVals[1].stringValue = PZFormatAmps(PZNum(u, @"current_a"));
        metricVals[2].stringValue = PZDetailDcInText(snap);
        metricVals[3].stringValue = PZDetailAdapterText(snap);
        card.accessibilityLabel = [NSString stringWithFormat:@"%@, %@, %@", PZLoc(@"ups"), name, voltVal.stringValue];
    };
    return card;
}

static BOOL PZUpsCardVisibleInPage(NSView *page) {
    for (NSView *card in page.subviews) {
        if (![card isKindOfClass:PZCardView.class] || card.hidden) continue;
        BOOL name = NO, volt = NO;
        for (NSView *v in card.subviews) {
            if (![v isKindOfClass:NSTextField.class]) continue;
            NSString *s = ((NSTextField *)v).stringValue;
            if ([s isEqualToString:@"Eaton 5E"]) name = YES;
            if ([s isEqualToString:@"235 V"]) volt = YES;
        }
        if (name && volt) return YES;
    }
    return NO;
}

#pragma mark - Power page

static PZPageView *PZBuildPower(PZApplyBlock *outApply) {
    PZPageView *page = [[PZPageView alloc] initWithFrame:NSMakeRect(0, 0, 368, 476)];
    NSMutableArray<NSView *> *content = [NSMutableArray array];
    PZCardView *top = [[PZCardView alloc] initWithFrame:NSMakeRect(0, 0, 368, 164)];
    [page addSubview:top]; [content addObject:top];
    PZRingView *ring = [[PZRingView alloc] initWithFrame:NSMakeRect(18, 30, 100, 100)];
    ring.ringWidth = 9.0; ring.valueFontSize = 19.0; ring.captionText = PZLoc(@"power.chip"); ring.captionFontSize = 8.0;
    ring.accent = PZAccent(PZAccentPower); ring.a11yTitle = PZLoc(@"power");
    [top addSubview:ring];
    NSArray<NSString *> *rowKeys = @[@"cpu", @"gpu", @"ane", @"system", @"ram"];
    NSMutableArray<PZKeyValueRow *> *rows = [NSMutableArray array];
    for (int i = 0; i < 5; i++) {
        PZKeyValueRow *row = [[PZKeyValueRow alloc] initWithTitle:PZLoc(rowKeys[i]) value:@"—" valueWidth:100];
        row.frame = NSMakeRect(136, 16 + i * 25, 218, 22);
        [top addSubview:row];
        [rows addObject:row];
    }
    PZCardView *clockCard = [[PZCardView alloc] initWithFrame:NSMakeRect(0, 174, 368, 112)];
    [page addSubview:clockCard]; [content addObject:clockCard];
    NSTextField *clockCap = PZCaptionLabel(PZLoc(@"power.clock"), nil);
    clockCap.frame = NSMakeRect(14, 10, 150, 14);
    [clockCard addSubview:clockCap];
    NSTextField *energyVal = PZAddRightLabel(clockCard, NSMakeRect(160, 10, 194, 14), @"", PZText(9.0, NSFontWeightMedium), PZSecondaryText());
    [clockCard addSubview:energyVal];
    NSArray<NSString *> *clockKeys = @[@"pcores", @"ecores", @"gpu"];
    NSMutableArray<NSTextField *> *clockVals = [NSMutableArray array];
    for (int i = 0; i < 3; i++) {
        CGFloat x = 14 + i * 118;
        PZAddLabel(clockCard, NSMakeRect(x, 34, 112, 15), PZLoc(clockKeys[i]), PZText(10.5, NSFontWeightMedium), PZSecondaryText());
        NSTextField *v = PZAddLabel(clockCard, NSMakeRect(x, 50, 112, 24), @"—", PZDigits(17.0, NSFontWeightSemibold), NSColor.labelColor);
        [clockVals addObject:v];
    }
    NSTextField *activityVal = PZAddLabel(clockCard, NSMakeRect(14, 84, 340, 16), @"", PZText(10.5, NSFontWeightRegular), PZTertiaryText());

    PZCardView *histCard = [[PZCardView alloc] initWithFrame:NSMakeRect(0, 296, 368, 180)];
    [page addSubview:histCard]; [content addObject:histCard];
    NSTextField *histCap = PZCaptionLabel(PZLoc(@"power.history"), nil);
    histCap.frame = NSMakeRect(14, 10, 280, 14);
    [histCard addSubview:histCap];
    NSTextField *histVal = PZAddRightLabel(histCard, NSMakeRect(280, 8, 74, 18), @"—", PZDigits(13.0, NSFontWeightSemibold), PZAccent(PZAccentPower));
    PZBarChartView *chart = [[PZBarChartView alloc] initWithFrame:NSMakeRect(14, 32, 340, 132)];
    chart.minScale = 1.0; chart.grid = YES; chart.color = PZAccent(PZAccentPower); chart.slotCount = 60;
    [histCard addSubview:chart];

    PZUpsApplyBlock upsApply = nil;
    PZCardView *upsCard = PZBuildUpsCard(&upsApply);
    upsCard.frame = NSMakeRect(0, 484, 368, 170);
    [page addSubview:upsCard];

    NSView *empty = PZMakeEmptyState(NSMakeRect(0, 0, 368, 476), @"bolt.slash", PZLoc(@"power.unavailable"), PZLoc(@"power.empty.body"), @"");
    empty.hidden = YES;
    [page addSubview:empty];

    *outApply = ^(NSDictionary *snap) {
        NSDictionary *p = PZDict(snap, @"power");
        BOOL available = PZBool(p, @"available");
        BOOL upsPresent = PZBool(PZDict(snap, @"ups"), @"present");
        upsCard.hidden = !upsPresent;
        if (upsPresent) upsApply(snap);
        empty.hidden = available;
        for (NSView *v in content) v.hidden = !available;
        if (!available) {
            NSString *statusKey = PZStr(p, @"status_key");
            NSString *subtitle = [statusKey isEqualToString:@"power.waiting"] || [statusKey isEqualToString:@"power.idle"]
                ? PZLoc(statusKey) : PZLoc(@"power.empty.body");
            for (NSView *v in empty.subviews) {
                if ([v isKindOfClass:NSTextField.class] && v.tag == 902) ((NSTextField *)v).stringValue = subtitle;
            }
            return;
        }
        double chip = PZNum(p, @"chip_mw");
        BOOL smcSource = [PZStr(p, @"source") isEqualToString:@"smc"];
        ring.captionText = smcSource ? PZLoc(@"detail.syspower") : PZLoc(@"power.chip");
        histCap.stringValue = smcSource ? PZLoc(@"power.system.history") : PZLoc(@"power.history");
        ring.progress = MIN(1.0, chip / 100000.0);
        ring.valueText = PZFormatWatts(chip);
        rows[0].valueLabel.stringValue = PZPowerValueText(p, @"cpu_mw");
        rows[1].valueLabel.stringValue = PZPowerValueText(p, @"gpu_mw");
        rows[2].valueLabel.stringValue = PZPowerValueText(p, @"ane_mw");
        rows[3].valueLabel.stringValue = PZPowerValueText(p, @"sys_mw");
        rows[4].valueLabel.stringValue = PZPowerValueText(p, @"ram_mw");
        clockVals[0].stringValue = smcSource ? @"—" : PZFormatFreq(PZNum(p, @"p_mhz"));
        clockVals[1].stringValue = smcSource ? @"—" : PZFormatFreq(PZNum(p, @"e_mhz"));
        clockVals[2].stringValue = smcSource ? @"—" : PZFormatFreq(PZNum(p, @"gpu_mhz"));
        activityVal.stringValue = smcSource ? @"" : [NSString stringWithFormat:@"%@ %@ · %@ %@", PZLoc(@"cpu.active"), PZFormatPercent(PZNum(p, @"cpu_active")), PZLoc(@"gpu.active"), PZFormatPercent(PZNum(p, @"gpu_active"))];
        BOOL lowPower = PZBool(PZDict(snap, @"battery"), @"low_power");
        energyVal.stringValue = [NSString stringWithFormat:@"%@: %@", PZLoc(@"battery.energy"), lowPower ? PZLoc(@"battery.energy.low") : PZLoc(@"battery.energy.auto")];
        energyVal.textColor = lowPower ? [NSColor systemOrangeColor] : PZSecondaryText();
        histVal.stringValue = PZFormatWatts(chip);
        [chart updateValues:PZArr(p, @"history") second:nil];
        for (int i = 0; i < 4; i++) (void)rows[i];
    };
    return page;
}

#pragma mark - Weather, Clock and Rules pages

static NSLocale *PZLocale(void) {
    return PZIsHungarian() ? [NSLocale localeWithLocaleIdentifier:@"hu_HU"] : [NSLocale currentLocale];
}

static NSString *PZWeatherKey(int code) {
    if (code == 0) return @"wmo.clear";
    if (code == 1 || code == 2) return @"wmo.partly";
    if (code == 3) return @"wmo.overcast";
    if (code == 45 || code == 48) return @"wmo.fog";
    if (code >= 51 && code <= 57) return @"wmo.drizzle";
    if (code >= 61 && code <= 67) return @"wmo.rain";
    if (code >= 71 && code <= 77) return @"wmo.snow";
    if (code >= 80 && code <= 82) return @"wmo.showers";
    if (code == 85 || code == 86) return @"wmo.snow_showers";
    if (code >= 95) return @"wmo.storm";
    return @"wmo.unknown";
}

static NSString *PZWeatherSymbolName(int code) {
    if (code == 0) return @"sun.max.fill";
    if (code <= 2) return @"cloud.sun.fill";
    if (code == 3) return @"cloud.fill";
    if (code == 45 || code == 48) return @"cloud.fog.fill";
    if (code >= 51 && code <= 57) return @"cloud.drizzle.fill";
    if (code >= 61 && code <= 67) return @"cloud.rain.fill";
    if ((code >= 71 && code <= 77) || code == 85 || code == 86) return @"cloud.snow.fill";
    if (code >= 80 && code <= 82) return @"cloud.heavyrain.fill";
    if (code >= 95) return @"cloud.bolt.rain.fill";
    return @"cloud.fill";
}

static NSColor *PZWeatherTint(int code) {
    if (code == 0) return PZAccent(PZAccentBattery);
    if (code >= 95) return PZAccent(PZAccentDisk);
    if ((code >= 51 && code <= 67) || (code >= 80 && code <= 82)) return PZAccent(PZAccentNetwork);
    if ((code >= 71 && code <= 77) || code == 85 || code == 86) return NSColor.labelColor;
    return PZSecondaryText();
}

static NSString *PZCompass(double deg) {
    static NSArray<NSString *> *en = nil;
    static NSArray<NSString *> *hu = nil;
    static dispatch_once_t once;
    dispatch_once(&once, ^{
        en = @[@"N", @"NE", @"E", @"SE", @"S", @"SW", @"W", @"NW"];
        hu = @[@"É", @"ÉK", @"K", @"DK", @"D", @"DNY", @"NY", @"ÉNY"];
    });
    long idx = lround(deg / 45.0);
    idx = ((idx % 8) + 8) % 8;
    return (PZIsHungarian() ? hu : en)[idx];
}

static PZPageView *PZBuildWeather(PZApplyBlock *outApply) {
    PZPageView *page = [[PZPageView alloc] initWithFrame:NSMakeRect(0, 0, 368, 476)];
    NSMutableArray<NSView *> *content = [NSMutableArray array];

    // Current conditions + merged sun/moon line.
    PZCardView *cur = [[PZCardView alloc] initWithFrame:NSMakeRect(0, 0, 368, 176)];
    [page addSubview:cur]; [content addObject:cur];
    NSTextField *curCap = PZCaptionLabel(PZLoc(@"weather"), nil);
    curCap.frame = NSMakeRect(14, 10, 200, 14);
    [cur addSubview:curCap];
    NSTextField *place = PZAddRightLabel(cur, NSMakeRect(210, 9, 144, 14), @"Budapest", PZText(10.0, NSFontWeightMedium), PZSecondaryText());
    NSImageView *icon = [[NSImageView alloc] initWithFrame:NSMakeRect(16, 36, 84, 84)];
    icon.imageScaling = NSImageScaleProportionallyUpOrDown;
    icon.imageAlignment = NSImageAlignCenter;
    [cur addSubview:icon];
    NSTextField *tempLabel = PZAddLabel(cur, NSMakeRect(108, 24, 246, 52), @"—", PZDigits(38.0, NSFontWeightSemibold), NSColor.labelColor);
    NSTextField *condLabel = PZAddLabel(cur, NSMakeRect(112, 76, 240, 20), @"", PZText(14.5, NSFontWeightMedium), NSColor.labelColor);
    NSTextField *feelsLabel = PZAddLabel(cur, NSMakeRect(112, 98, 240, 16), @"", PZText(11.0, NSFontWeightRegular), PZSecondaryText());
    NSTextField *hlLabel = PZAddLabel(cur, NSMakeRect(112, 116, 240, 16), @"", PZText(11.0, NSFontWeightRegular), PZSecondaryText());
    NSTextField *astroLine = PZAddLabel(cur, NSMakeRect(14, 144, 340, 18), @"", PZText(10.5, NSFontWeightMedium), PZSecondaryText());

    // Six mini condition cells in two rows of three.
    PZCardView *condCard = [[PZCardView alloc] initWithFrame:NSMakeRect(0, 186, 368, 94)];
    [page addSubview:condCard]; [content addObject:condCard];
    NSTextField *condCap = PZCaptionLabel(PZLoc(@"weather.conditions"), nil);
    condCap.frame = NSMakeRect(14, 8, 300, 14);
    [condCard addSubview:condCap];
    NSArray<NSString *> *condKeys = @[@"wind", @"humidity", @"weather.pressure", @"cloud.cover", @"precipitation", @"rain.chance"];
    NSMutableArray<NSTextField *> *condVals = [NSMutableArray array];
    for (int i = 0; i < 6; i++) {
        int col = i % 3, row = i / 3;
        CGFloat x = 14 + col * 118;
        CGFloat y = 28 + row * 32;
        NSTextField *l = PZAddLabel(condCard, NSMakeRect(x, y, 112, 11), [PZLoc(condKeys[i]) uppercaseString], PZText(8.5, NSFontWeightSemibold), PZTertiaryText());
        NSTextField *v = PZAddLabel(condCard, NSMakeRect(x, y + 12, 112, 17), @"—", PZDigits(12.5, NSFontWeightSemibold), NSColor.labelColor);
        [condVals addObject:v];
        (void)l;
    }

    // Hourly (next 5 hours) and daily (next 4 days) forecast.
    PZCardView *fc = [[PZCardView alloc] initWithFrame:NSMakeRect(0, 290, 368, 186)];
    [page addSubview:fc]; [content addObject:fc];
    NSTextField *fcCap = PZCaptionLabel(PZLoc(@"forecast"), nil);
    fcCap.frame = NSMakeRect(14, 8, 300, 14);
    [fc addSubview:fcCap];
    NSTextField *hoursCap = PZAddLabel(fc, NSMakeRect(14, 24, 200, 11), PZLoc(@"weather.next.hours"), PZText(8.5, NSFontWeightSemibold), PZTertiaryText());
    (void)hoursCap;
    const CGFloat colW5 = 340.0 / 5.0;
    NSMutableArray<NSImageView *> *hourIcons = [NSMutableArray array];
    NSMutableArray<NSTextField *> *hourTimes = [NSMutableArray array];
    NSMutableArray<NSTextField *> *hourTemps = [NSMutableArray array];
    NSMutableArray<NSTextField *> *hourPrecips = [NSMutableArray array];
    for (int i = 0; i < 5; i++) {
        CGFloat x = 14 + i * colW5;
        NSImageView *iv = [[NSImageView alloc] initWithFrame:NSMakeRect(x + (colW5 - 24) / 2, 52, 24, 24)];
        iv.imageScaling = NSImageScaleProportionallyUpOrDown;
        iv.imageAlignment = NSImageAlignCenter;
        [fc addSubview:iv];
        NSTextField *t = PZAddLabel(fc, NSMakeRect(x, 38, colW5, 12), @"", PZText(9.5, NSFontWeightMedium), PZSecondaryText());
        t.alignment = NSTextAlignmentCenter;
        NSTextField *tv = PZAddLabel(fc, NSMakeRect(x, 76, colW5, 15), @"", PZDigits(12.0, NSFontWeightSemibold), NSColor.labelColor);
        tv.alignment = NSTextAlignmentCenter;
        NSTextField *pv = PZAddLabel(fc, NSMakeRect(x, 92, colW5, 11), @"", PZDigits(8.5, NSFontWeightRegular), PZAccent(PZAccentNetwork));
        pv.alignment = NSTextAlignmentCenter;
        [hourIcons addObject:iv]; [hourTimes addObject:t]; [hourTemps addObject:tv]; [hourPrecips addObject:pv];
    }
    PZHairlineView *sep = [[PZHairlineView alloc] initWithFrame:NSMakeRect(14, 106, 340, 1)];
    [fc addSubview:sep];
    NSTextField *daysCap = PZAddLabel(fc, NSMakeRect(14, 110, 200, 11), PZLoc(@"weather.next.days"), PZText(8.5, NSFontWeightSemibold), PZTertiaryText());
    (void)daysCap;
    const CGFloat colW4 = 340.0 / 4.0;
    NSMutableArray<NSImageView *> *dayIcons = [NSMutableArray array];
    NSMutableArray<NSTextField *> *dayNames = [NSMutableArray array];
    NSMutableArray<NSTextField *> *dayTemps = [NSMutableArray array];
    for (int i = 0; i < 4; i++) {
        CGFloat x = 14 + i * colW4;
        NSTextField *d = PZAddLabel(fc, NSMakeRect(x, 124, colW4, 14), @"", PZText(10.0, NSFontWeightMedium), PZSecondaryText());
        d.alignment = NSTextAlignmentCenter;
        NSImageView *iv = [[NSImageView alloc] initWithFrame:NSMakeRect(x + (colW4 - 22) / 2, 139, 22, 22)];
        iv.imageScaling = NSImageScaleProportionallyUpOrDown;
        iv.imageAlignment = NSImageAlignCenter;
        [fc addSubview:iv];
        NSTextField *tv = PZAddLabel(fc, NSMakeRect(x, 162, colW4, 14), @"", PZDigits(10.5, NSFontWeightSemibold), NSColor.labelColor);
        tv.alignment = NSTextAlignmentCenter;
        [dayNames addObject:d]; [dayIcons addObject:iv]; [dayTemps addObject:tv];
    }

    NSView *empty = PZMakeEmptyState(NSMakeRect(0, 0, 368, 476), @"cloud.slash", PZLoc(@"weather.unavailable"), @"", @"");
    empty.hidden = YES;
    [page addSubview:empty];

    *outApply = ^(NSDictionary *snap) {
        NSDictionary *w = PZDict(snap, @"weather");
        BOOL available = PZBool(w, @"available");
        empty.hidden = available;
        for (NSView *v in content) v.hidden = !available;
        if (!available) {
            NSString *statusKey = PZStr(w, @"status_key");
            for (NSView *v in empty.subviews) {
                if ([v isKindOfClass:NSTextField.class] && v.tag == 902) {
                    ((NSTextField *)v).stringValue = PZLoc(statusKey.length > 0 ? statusKey : @"weather.idle");
                }
            }
            return;
        }
        int code = (int)PZNum(w, @"code");
        icon.image = PZSymbol(PZWeatherSymbolName(code), 56.0, NSFontWeightRegular);
        icon.contentTintColor = PZWeatherTint(code);
        tempLabel.stringValue = PZFormatTemp(PZNum(w, @"temp_c"), YES);
        condLabel.stringValue = PZLoc(PZWeatherKey(code));
        feelsLabel.stringValue = PZLocFormat(@"feels.like", PZFormatTemp(PZNum(w, @"feels_c"), YES));
        hlLabel.stringValue = PZLocFormat(@"high.low", PZFormatTemp(PZNum(w, @"high_c"), YES), PZFormatTemp(PZNum(w, @"low_c"), YES));
        NSString *locName = PZStr(w, @"location");
        place.stringValue = locName.length > 0 ? locName : @"Budapest";
        NSString *rise = PZStr(w, @"sunrise"), *set = PZStr(w, @"sunset");
        NSString *moon = PZLoc(PZStr(w, @"moon_phase_key"));
        astroLine.stringValue = [NSString stringWithFormat:@"↑ %@   ↓ %@   ☾ %@ %@", rise.length > 0 ? rise : @"—", set.length > 0 ? set : @"—", moon, PZFormatPercent(PZNum(w, @"moon_illum"))];

        condVals[0].stringValue = [NSString stringWithFormat:@"%.0f km/h %@", PZNum(w, @"wind_kmh"), PZCompass(PZNum(w, @"wind_deg"))];
        condVals[1].stringValue = PZFormatPercent(PZNum(w, @"humidity"));
        condVals[2].stringValue = [NSString stringWithFormat:@"%.0f hPa", PZNum(w, @"pressure_hpa")];
        condVals[3].stringValue = PZFormatPercent(PZNum(w, @"cloud_pct"));
        condVals[4].stringValue = [NSString stringWithFormat:@"%.1f mm", PZNum(w, @"precip_mm")];
        condVals[5].stringValue = PZFormatPercent(PZNum(w, @"precip_prob"));

        NSArray *hourly = PZArr(w, @"hourly");
        for (int i = 0; i < 5; i++) {
            BOOL show = i < (int)hourly.count && [hourly[i] isKindOfClass:NSDictionary.class];
            hourIcons[i].hidden = !show; hourTimes[i].hidden = !show; hourTemps[i].hidden = !show; hourPrecips[i].hidden = !show;
            if (!show) continue;
            NSDictionary *h = hourly[i];
            int hc = (int)PZNum(h, @"code");
            hourIcons[i].image = PZSymbol(PZWeatherSymbolName(hc), 18.0, NSFontWeightRegular);
            hourIcons[i].contentTintColor = PZWeatherTint(hc);
            hourTimes[i].stringValue = PZStr(h, @"time");
            hourTemps[i].stringValue = PZFormatTemp(PZNum(h, @"temp_c"), NO);
            double hp = PZNum(h, @"precip_prob");
            hourPrecips[i].stringValue = hp >= 5.0 ? [NSString stringWithFormat:@"☂ %.0f%%", hp] : @"";
        }
        NSArray *daily = PZArr(w, @"daily");
        NSDateFormatter *df = PZFormatterWithFormat(@"yyyy-MM-dd", PZLocale(), nil);
        NSDateFormatter *outFmt = PZFormatterWithTemplate(@"EEE", PZLocale(), nil);
        for (int i = 0; i < 4; i++) {
            BOOL show = i < (int)daily.count && [daily[i] isKindOfClass:NSDictionary.class];
            dayIcons[i].hidden = !show; dayNames[i].hidden = !show; dayTemps[i].hidden = !show;
            if (!show) continue;
            NSDictionary *d = daily[i];
            NSDate *date = [df dateFromString:PZStr(d, @"date")];
            dayNames[i].stringValue = date ? [outFmt stringFromDate:date] : PZStr(d, @"date");
            int dc = (int)PZNum(d, @"code");
            dayIcons[i].image = PZSymbol(PZWeatherSymbolName(dc), 17.0, NSFontWeightRegular);
            dayIcons[i].contentTintColor = PZWeatherTint(dc);
            dayTemps[i].stringValue = [NSString stringWithFormat:@"%@ / %@", PZFormatTemp(PZNum(d, @"high_c"), NO), PZFormatTemp(PZNum(d, @"low_c"), NO)];
        }
    };
    return page;
}

/// Month grid with locale-aware first weekday and today highlighted.
@interface PZCalendarView : NSView
@property (nonatomic, strong) NSDate *date;
@end
@implementation PZCalendarView
- (instancetype)initWithFrame:(NSRect)frame {
    self = [super initWithFrame:frame];
    if (self) {
        _date = [NSDate date];
        self.accessibilityElement = YES;
        self.accessibilityRole = NSAccessibilityGroupRole;
    }
    return self;
}
- (BOOL)isFlipped { return YES; }
- (void)setDate:(NSDate *)date {
    _date = date;
    self.needsDisplay = YES;
}
- (void)viewDidChangeEffectiveAppearance { [super viewDidChangeEffectiveAppearance]; self.needsDisplay = YES; }
- (void)drawRect:(NSRect)dirtyRect {
    (void)dirtyRect;
    NSDate *date = self.date ?: [NSDate date];
    NSLocale *locale = PZLocale();
    NSCalendar *cal = PZGregorianCalendar(locale);
    NSDateFormatter *fmt = PZFormatterWithTemplate(@"MMMM yyyy", locale, nil);
    NSMutableParagraphStyle *left = [[NSMutableParagraphStyle alloc] init];
    left.alignment = NSTextAlignmentLeft;
    NSMutableParagraphStyle *center = [[NSMutableParagraphStyle alloc] init];
    center.alignment = NSTextAlignmentCenter;
    CGFloat w = NSWidth(self.bounds), h = NSHeight(self.bounds);
    NSString *title = [[fmt stringFromDate:date] uppercaseString];
    self.accessibilityLabel = title;
    [title drawInRect:NSMakeRect(0, 0, w, 16) withAttributes:@{
        NSFontAttributeName: PZText(10.0, NSFontWeightSemibold),
        NSForegroundColorAttributeName: PZSecondaryText(),
        NSKernAttributeName: @0.5,
        NSParagraphStyleAttributeName: left,
    }];
    NSArray<NSString *> *weekdays = fmt.shortStandaloneWeekdaySymbols;
    NSInteger firstWeekday = cal.firstWeekday;
    CGFloat cellW = w / 7.0;
    CGFloat headerY = 22.0;
    for (int c = 0; c < 7; c++) {
        NSInteger idx = ((firstWeekday - 1 + c) % 7);
        NSString *sym = [weekdays[idx] uppercaseString];
        [sym drawInRect:NSMakeRect(c * cellW, headerY, cellW, 12) withAttributes:@{
            NSFontAttributeName: PZText(8.5, NSFontWeightSemibold),
            NSForegroundColorAttributeName: PZTertiaryText(),
            NSParagraphStyleAttributeName: center,
        }];
    }
    NSDateComponents *comp = [cal components:(NSCalendarUnitYear | NSCalendarUnitMonth) fromDate:date];
    NSDate *first = [cal dateFromComponents:comp];
    NSRange days = [cal rangeOfUnit:NSCalendarUnitDay inUnit:NSCalendarUnitMonth forDate:first];
    NSInteger weekday = [cal component:NSCalendarUnitWeekday fromDate:first];
    NSInteger offset = (weekday - firstWeekday + 7) % 7;
    NSDateComponents *todayComp = [cal components:(NSCalendarUnitYear | NSCalendarUnitMonth | NSCalendarUnitDay) fromDate:[NSDate date]];
    NSDateComponents *dcomp = [cal components:(NSCalendarUnitYear | NSCalendarUnitMonth | NSCalendarUnitDay) fromDate:date];
    CGFloat rowH = (h - headerY - 13.0) / 6.0;
    for (NSInteger day = 1; day <= (NSInteger)days.length; day++) {
        NSInteger slot = offset + day - 1;
        NSInteger r = slot / 7, c = slot % 7;
        CGFloat cx = c * cellW + cellW / 2.0;
        CGFloat cy = headerY + 13.0 + r * rowH + rowH / 2.0;
        BOOL isToday = (todayComp.year == dcomp.year && todayComp.month == dcomp.month && todayComp.day == day);
        if (isToday) {
            NSRect circle = NSMakeRect(cx - 7.5, cy - 7.5, 15.0, 15.0);
            NSBezierPath *p = [NSBezierPath bezierPathWithOvalInRect:circle];
            [PZAccent(PZAccentMemory) setFill];
            [p fill];
        }
        NSString *num = [NSString stringWithFormat:@"%ld", (long)day];
        [num drawInRect:NSMakeRect(c * cellW, cy - 6.0, cellW, 12.5) withAttributes:@{
            NSFontAttributeName: PZDigits(9.5, isToday ? NSFontWeightSemibold : NSFontWeightRegular),
            NSForegroundColorAttributeName: isToday ? NSColor.whiteColor : NSColor.labelColor,
            NSParagraphStyleAttributeName: center,
        }];
    }
}
@end

static PZPageView *PZBuildClock(PZApplyBlock *outApply) {
    PZPageView *page = [[PZPageView alloc] initWithFrame:NSMakeRect(0, 0, 368, 476)];
    PZCardView *timeCard = [[PZCardView alloc] initWithFrame:NSMakeRect(0, 0, 368, 150)];
    [page addSubview:timeCard];
    NSTextField *timeCap = PZCaptionLabel(PZLoc(@"date.time"), nil);
    timeCap.frame = NSMakeRect(14, 10, 300, 14);
    [timeCard addSubview:timeCap];
    NSTextField *timeVal = PZAddLabel(timeCard, NSMakeRect(14, 30, 340, 48), @"--:--:--", PZDigits(40.0, NSFontWeightSemibold), NSColor.labelColor);
    NSTextField *dateVal = PZAddLabel(timeCard, NSMakeRect(14, 84, 340, 20), @"", PZText(14.0, NSFontWeightRegular), PZSecondaryText());
    NSTextField *tzVal = PZAddLabel(timeCard, NSMakeRect(14, 110, 340, 16), @"", PZText(11.0, NSFontWeightRegular), PZTertiaryText());

    PZCardView *worldCard = [[PZCardView alloc] initWithFrame:NSMakeRect(0, 160, 368, 170)];
    [page addSubview:worldCard];
    NSTextField *worldCap = PZCaptionLabel(PZLoc(@"world.clocks"), nil);
    worldCap.frame = NSMakeRect(14, 10, 300, 14);
    [worldCard addSubview:worldCap];
    NSArray<NSString *> *cityKeys = @[@"city.london", @"city.newyork", @"city.losangeles", @"city.tokyo", @"city.sydney"];
    NSMutableArray<NSTextField *> *cityNames = [NSMutableArray array];
    NSMutableArray<NSTextField *> *cityTimes = [NSMutableArray array];
    for (int i = 0; i < 5; i++) {
        CGFloat y = 34 + i * 26;
        NSTextField *n = PZAddLabel(worldCard, NSMakeRect(14, y, 190, 18), PZLoc(cityKeys[i]), PZText(12.5, NSFontWeightMedium), NSColor.labelColor);
        NSTextField *t = PZAddRightLabel(worldCard, NSMakeRect(204, y, 150, 18), @"—", PZDigits(13.5, NSFontWeightMedium), PZSecondaryText());
        [cityNames addObject:n]; [cityTimes addObject:t];
    }

    PZCardView *calCard = [[PZCardView alloc] initWithFrame:NSMakeRect(0, 340, 368, 136)];
    [page addSubview:calCard];
    PZCalendarView *calView = [[PZCalendarView alloc] initWithFrame:NSMakeRect(14, 10, 340, 116)];
    [calCard addSubview:calView];

    *outApply = ^(NSDictionary *snap) {
        (void)snap;
        NSDate *now = [NSDate date];
        NSLocale *locale = PZLocale();
        NSDateFormatter *tf = PZFormatterWithFormat(@"HH:mm:ss", locale, nil);
        timeVal.stringValue = [tf stringFromDate:now];
        NSDateFormatter *df = PZFormatterWithTemplate(@"EEEE d MMMM yyyy", locale, nil);
        dateVal.stringValue = [df stringFromDate:now];
        NSTimeZone *local = [NSTimeZone localTimeZone];
        NSInteger offMin = [local secondsFromGMTForDate:now] / 60;
        tzVal.stringValue = [NSString stringWithFormat:@"%@ · %@ · UTC%@%02ld:%02ld", local.name, [local abbreviationForDate:now] ?: @"", offMin >= 0 ? @"+" : @"-", (long)labs(offMin) / 60, (long)labs(offMin) % 60];
        NSArray<NSString *> *zones = @[@"Europe/London", @"America/New_York", @"America/Los_Angeles", @"Asia/Tokyo", @"Australia/Sydney"];
        for (int i = 0; i < 5; i++) {
            NSTimeZone *tz = [NSTimeZone timeZoneWithName:zones[i]] ?: local;
            NSDateFormatter *wf = PZFormatterWithTemplate(@"EEE HH:mm", locale, tz);
            cityTimes[i].stringValue = [wf stringFromDate:now];
        }
        calView.date = now;
    };
    return page;
}

static PZPageView *PZBuildRules(PZApplyBlock *outApply, id target) {
    PZPageView *page = [[PZPageView alloc] initWithFrame:NSMakeRect(0, 0, 368, 476)];
    PZCardView *intro = [[PZCardView alloc] initWithFrame:NSMakeRect(0, 0, 368, 66)];
    [page addSubview:intro];
    NSTextField *cap = PZCaptionLabel(PZLoc(@"alerts.rules"), nil);
    cap.frame = NSMakeRect(14, 10, 300, 14);
    [intro addSubview:cap];
    NSTextField *sub = PZAddLabel(intro, NSMakeRect(14, 28, 340, 32), PZLoc(@"alerts.sub"), PZText(11.0, NSFontWeightRegular), PZSecondaryText());
    sub.maximumNumberOfLines = 2;
    sub.lineBreakMode = NSLineBreakByWordWrapping;

    PZCardView *list = [[PZCardView alloc] initWithFrame:NSMakeRect(0, 76, 368, 400)];
    [page addSubview:list];
    NSArray<NSString *> *nameKeys = @[@"rule.cpu", @"rule.memory", @"rule.disk", @"rule.battery", @"rule.temperature"];
    NSArray<NSString *> *descKeys = @[@"rule.cpu.desc", @"rule.memory.desc", @"rule.disk.desc", @"rule.battery.desc", @"rule.temperature.desc"];
    NSMutableArray<NSTextField *> *nameLabels = [NSMutableArray array];
    NSMutableArray<NSTextField *> *descLabels = [NSMutableArray array];
    NSMutableArray<NSTextField *> *valueLabels = [NSMutableArray array];
    NSMutableArray<NSTextField *> *statusLabels = [NSMutableArray array];
    NSMutableArray<NSButton *> *toggleButtons = [NSMutableArray array];
    for (int i = 0; i < 5; i++) {
        CGFloat y = 10 + i * 76;
        NSButton *toggle = [NSButton checkboxWithTitle:@"" target:target action:@selector(toggleRuleButton:)];
        toggle.frame = NSMakeRect(12, y + 1, 18, 18);
        toggle.controlSize = NSControlSizeSmall;
        toggle.tag = i + 1;
        toggle.state = NSControlStateValueOn;
        toggle.toolTip = PZLoc(@"rule.toggle.hint");
        toggle.accessibilityLabel = PZLoc(nameKeys[i]);
        [list addSubview:toggle];
        [toggleButtons addObject:toggle];
        NSTextField *name = PZAddLabel(list, NSMakeRect(36, y, 190, 18), PZLoc(nameKeys[i]), PZText(13.0, NSFontWeightSemibold), NSColor.labelColor);
        [nameLabels addObject:name];
        NSTextField *d = PZAddLabel(list, NSMakeRect(36, y + 21, 190, 30), PZLoc(descKeys[i]), PZText(10.5, NSFontWeightRegular), PZSecondaryText());
        d.maximumNumberOfLines = 2;
        d.lineBreakMode = NSLineBreakByWordWrapping;
        [descLabels addObject:d];
        NSTextField *v = PZAddRightLabel(list, NSMakeRect(232, y - 2, 122, 26), @"—", PZDigits(20.0, NSFontWeightSemibold), NSColor.labelColor);
        NSTextField *s = PZAddRightLabel(list, NSMakeRect(232, y + 27, 122, 16), PZLoc(@"rule.ok"), PZText(10.5, NSFontWeightSemibold), PZSecondaryText());
        [valueLabels addObject:v]; [statusLabels addObject:s];
        if (i < 4) {
            PZHairlineView *line = [[PZHairlineView alloc] initWithFrame:NSMakeRect(14, y + 63, 340, 1)];
            [list addSubview:line];
        }
    }

    *outApply = ^(NSDictionary *snap) {
        NSArray *rules = PZArr(snap, @"rules");
        BOOL batteryPresent = PZBool(PZDict(snap, @"battery"), @"present");
        for (NSDictionary *r in rules) {
            if (![r isKindOfClass:NSDictionary.class]) continue;
            int kind = (int)PZNum(r, @"kind");
            if (kind < 1 || kind > 5) continue;
            double v = PZNum(r, @"value");
            BOOL active = PZBool(r, @"active");
            id enabledValue = r[@"enabled"];
            BOOL enabled = [enabledValue isKindOfClass:NSNumber.class] ? [enabledValue boolValue] : YES;
            NSString *vt = @"—";
            switch (kind) {
                case 1: vt = PZFormatPercent(v); break;
                case 2: {
                    int p = (int)v;
                    vt = PZLoc(p >= 4 ? @"pressure.critical" : (p >= 2 ? @"pressure.warning" : @"pressure.normal"));
                    break;
                }
                case 3: vt = PZLocFormat(@"rule.value.free", PZFormatPercent(v)); break;
                case 4: vt = batteryPresent ? PZFormatPercent(v) : @"—"; break;
                case 5: vt = v > 0.0 ? PZFormatTemp(v, YES) : @"—"; break;
                default: break;
            }
            NSTextField *nl = nameLabels[kind - 1];
            NSTextField *dl = descLabels[kind - 1];
            NSTextField *vl = valueLabels[kind - 1];
            NSTextField *sl = statusLabels[kind - 1];
            NSButton *tb = toggleButtons[kind - 1];
            tb.state = enabled ? NSControlStateValueOn : NSControlStateValueOff;
            vl.stringValue = vt;
            if (!enabled) {
                sl.stringValue = PZLoc(@"rule.off");
            } else {
                sl.stringValue = active ? PZLoc(@"rule.active") : PZLoc(@"rule.ok");
            }
            BOOL alerting = enabled && active;
            nl.textColor = enabled ? NSColor.labelColor : PZSecondaryText();
            dl.textColor = enabled ? PZSecondaryText() : PZTertiaryText();
            vl.textColor = alerting ? PZAccent(PZAccentTemperature) : (enabled ? NSColor.labelColor : PZSecondaryText());
            sl.textColor = alerting ? PZAccent(PZAccentTemperature) : (enabled ? PZSecondaryText() : PZTertiaryText());
            double threshold = PZNum(r, @"threshold");
            unsigned long long hold = (unsigned long long)PZNum(r, @"hold_s");
            NSString *desc = @"";
            switch (kind) {
                case 1: desc = PZLocFormat(@"rule.cpu.desc.fmt", PZFormatPercent(threshold), hold); break;
                case 2: desc = PZLocFormat(@"rule.mem.desc.fmt", hold); break;
                case 3: desc = PZLocFormat(@"rule.disk.desc.fmt", PZFormatPercent(threshold), hold); break;
                case 4: desc = PZLocFormat(@"rule.bat.desc.fmt", PZFormatPercent(threshold), hold); break;
                case 5: desc = PZLocFormat(@"rule.temp.desc.fmt", PZFormatTemp(threshold, YES), hold); break;
                default: break;
            }
            dl.stringValue = desc;
            if (kind == 1 && rules.count > 0) {
                double coolS = PZNum(rules[0], @"cooldown_s");
                NSString *cool = [NSString stringWithFormat:@"%ld", (long)llround(coolS / 60.0)];
                sub.stringValue = PZLocFormat(@"alerts.sub.fmt", cool);
            }
        }
        if (rules.count == 0) sub.stringValue = PZLoc(@"alerts.sub");
    };
    return page;
}

#pragma mark - Detailed rich page layouts

// Dense metric grid card used across the detailed pages (4 columns by default).
static NSMutableArray<NSTextField *> *PZAddMetricGrid(PZPageView *page, CGFloat y, CGFloat h, NSString *captionKey,
                                                      NSArray<NSString *> *labelKeys, NSInteger cols) {
    PZCardView *card = [[PZCardView alloc] initWithFrame:NSMakeRect(0, y, 368, h)];
    [page addSubview:card];
    NSTextField *cap = PZCaptionLabel(PZLoc(captionKey), nil);
    cap.frame = NSMakeRect(12, 6, 300, 14);
    [card addSubview:cap];
    NSInteger n = (NSInteger)labelKeys.count;
    NSInteger rows = (n + cols - 1) / cols;
    CGFloat cellW = floor((344.0 - (CGFloat)(cols - 1) * 6.0) / (CGFloat)cols);
    CGFloat rowH = (h - 32.0) / (CGFloat)rows;
    NSMutableArray<NSTextField *> *vals = [NSMutableArray arrayWithCapacity:(NSUInteger)n];
    for (NSInteger i = 0; i < n; i++) {
        NSInteger col = i % cols, row = i / cols;
        CGFloat x = 12 + (CGFloat)col * (cellW + 6.0);
        CGFloat yy = 24 + (CGFloat)row * rowH;
        NSTextField *lab = PZMicroLabel(PZLoc(labelKeys[(NSUInteger)i]), nil);
        lab.frame = NSMakeRect(x, yy, cellW, 11);
        [card addSubview:lab];
        NSTextField *v = PZAddLabel(card, NSMakeRect(x, yy + 11, cellW, MAX(14.0, rowH - 13.0)), @"—",
                                    PZDigits(11.5, NSFontWeightSemibold), NSColor.labelColor);
        v.lineBreakMode = NSLineBreakByTruncatingTail;
        [vals addObject:v];
    }
    return vals;
}

static void PZApplyMetricValues(NSMutableArray<NSTextField *> *vals, NSArray<NSString *> *values) {
    for (NSUInteger i = 0; i < vals.count && i < values.count; i++) {
        vals[i].stringValue = values[i];
        vals[i].toolTip = values[i];
    }
}

static PZPageView *PZBuildDetailedDashboard(PZApplyBlock *outApply) {
    PZPageView *page = [[PZPageView alloc] initWithFrame:NSMakeRect(0, 0, 368, 632)];
    PZCardView *top = [[PZCardView alloc] initWithFrame:NSMakeRect(0, 0, 368, 132)];
    [page addSubview:top];
    PZRingView *cpuRing = [[PZRingView alloc] initWithFrame:NSMakeRect(18, 16, 92, 92)];
    cpuRing.ringWidth = 8.0; cpuRing.valueFontSize = 22.0; cpuRing.captionFontSize = 8.5;
    cpuRing.captionText = PZLoc(@"cpu"); cpuRing.accent = PZAccent(PZAccentCPU); cpuRing.a11yTitle = PZLoc(@"cpu");
    [top addSubview:cpuRing];
    PZRingView *memRing = [[PZRingView alloc] initWithFrame:NSMakeRect(118, 16, 92, 92)];
    memRing.ringWidth = 8.0; memRing.valueFontSize = 22.0; memRing.captionFontSize = 8.5;
    memRing.captionText = PZLoc(@"memory"); memRing.accent = PZAccent(PZAccentMemory); memRing.a11yTitle = PZLoc(@"memory");
    [top addSubview:memRing];
    NSTextField *loadText = PZAddLabel(top, NSMakeRect(222, 18, 134, 16), @"—", PZDigits(10.5, NSFontWeightMedium), PZSecondaryText());
    NSTextField *coresText = PZAddLabel(top, NSMakeRect(222, 40, 134, 16), @"—", PZDigits(10.5, NSFontWeightRegular), PZSecondaryText());
    NSTextField *memText = PZAddLabel(top, NSMakeRect(222, 62, 134, 16), @"—", PZDigits(10.5, NSFontWeightRegular), PZSecondaryText());
    NSTextField *pressureText = PZAddLabel(top, NSMakeRect(222, 84, 134, 16), @"—", PZDigits(10.5, NSFontWeightSemibold), PZSecondaryText());
    NSTextField *uptimeText = PZAddLabel(top, NSMakeRect(222, 106, 134, 14), @"—", PZDigits(9.5, NSFontWeightRegular), PZTertiaryText());

    PZCardView *diskCard = [[PZCardView alloc] initWithFrame:NSMakeRect(0, 140, 180, 132)];
    [page addSubview:diskCard];
    NSTextField *diskCap = PZCaptionLabel(PZLoc(@"disk"), nil);
    diskCap.frame = NSMakeRect(12, 6, 120, 14); [diskCard addSubview:diskCap];
    NSURL *volumeURL = [NSURL fileURLWithPath:@"/"];
    NSDictionary *volumeValues = [volumeURL resourceValuesForKeys:@[NSURLVolumeNameKey] error:NULL];
    id volumeValue = volumeValues[NSURLVolumeNameKey];
    NSString *volumeName = [volumeValue isKindOfClass:NSString.class] && [(NSString *)volumeValue length] > 0 ? volumeValue : PZLoc(@"disk");
    PZAddLabel(diskCard, NSMakeRect(12, 23, 156, 15), volumeName, PZText(11.0, NSFontWeightSemibold), NSColor.labelColor);
    NSTextField *diskAvailable = PZAddLabel(diskCard, NSMakeRect(12, 41, 156, 13), @"—", PZText(9.0, NSFontWeightRegular), PZSecondaryText());
    NSTextField *diskRead = PZAddLabel(diskCard, NSMakeRect(12, 60, 78, 14), @"R —", PZDigits(9.5, NSFontWeightSemibold), PZAccent(PZAccentGPU));
    NSTextField *diskWrite = PZAddLabel(diskCard, NSMakeRect(92, 60, 78, 14), @"W —", PZDigits(9.5, NSFontWeightSemibold), PZAccent(PZAccentMemory));
    PZBarChartView *diskChart = [[PZBarChartView alloc] initWithFrame:NSMakeRect(12, 82, 156, 40)];
    diskChart.sideBySide = YES; diskChart.minScale = 1024.0; diskChart.slotCount = 60;
    diskChart.color = PZAccent(PZAccentGPU); diskChart.secondColor = PZAccent(PZAccentMemory);
    [diskCard addSubview:diskChart];

    PZCardView *netCard = [[PZCardView alloc] initWithFrame:NSMakeRect(188, 140, 180, 132)];
    [page addSubview:netCard];
    NSTextField *netCap = PZCaptionLabel(PZLoc(@"network"), nil);
    netCap.frame = NSMakeRect(12, 6, 120, 14); [netCard addSubview:netCap];
    NSTextField *txVal = PZAddLabel(netCard, NSMakeRect(12, 23, 78, 16), @"—", PZDigits(11.5, NSFontWeightSemibold), NSColor.labelColor);
    PZDotView *txDot = [[PZDotView alloc] initWithFrame:NSMakeRect(12, 42, 6, 6)]; txDot.color = PZAccent(PZAccentCPU); [netCard addSubview:txDot];
    PZAddLabel(netCard, NSMakeRect(21, 36, 70, 14), PZLoc(@"upload"), PZText(8.5, NSFontWeightMedium), PZSecondaryText());
    NSTextField *rxVal = PZAddLabel(netCard, NSMakeRect(96, 23, 74, 16), @"—", PZDigits(11.5, NSFontWeightSemibold), NSColor.labelColor);
    PZDotView *rxDot = [[PZDotView alloc] initWithFrame:NSMakeRect(96, 42, 6, 6)]; rxDot.color = PZAccent(PZAccentMemory); [netCard addSubview:rxDot];
    PZAddLabel(netCard, NSMakeRect(105, 36, 68, 14), PZLoc(@"download"), PZText(8.5, NSFontWeightMedium), PZSecondaryText());
    PZBarChartView *netChart = [[PZBarChartView alloc] initWithFrame:NSMakeRect(12, 60, 156, 62)];
    netChart.sideBySide = YES; netChart.minScale = 1024.0; netChart.slotCount = 60;
    netChart.color = PZAccent(PZAccentCPU); netChart.secondColor = PZAccent(PZAccentMemory);
    [netCard addSubview:netChart];

    PZCardView *miniCard = [[PZCardView alloc] initWithFrame:NSMakeRect(0, 280, 368, 116)];
    [page addSubview:miniCard];
    PZRingView *gpuMini = [[PZRingView alloc] initWithFrame:NSMakeRect(22, 16, 84, 84)];
    gpuMini.ringWidth = 6.0; gpuMini.titleFontSize = 7.2; gpuMini.valueFontSize = 15.0; gpuMini.captionFontSize = 7.2;
    gpuMini.titleText = PZLoc(@"gpu"); gpuMini.captionText = @"—"; gpuMini.captionUppercase = NO;
    gpuMini.accent = PZAccent(PZAccentGPU); gpuMini.a11yTitle = PZLoc(@"gpu"); [miniCard addSubview:gpuMini];
    PZRingView *batMini = [[PZRingView alloc] initWithFrame:NSMakeRect(142, 16, 84, 84)];
    batMini.ringWidth = 6.0; batMini.titleFontSize = 7.2; batMini.valueFontSize = 15.0; batMini.captionFontSize = 7.2;
    batMini.titleText = PZLoc(@"bat.short"); batMini.captionText = @"—"; batMini.captionUppercase = NO;
    batMini.accent = PZAccentBatteryState(@"discharging"); batMini.a11yTitle = PZLoc(@"battery"); [miniCard addSubview:batMini];
    PZRingView *pwrMini = [[PZRingView alloc] initWithFrame:NSMakeRect(262, 16, 84, 84)];
    pwrMini.ringWidth = 6.0; pwrMini.titleFontSize = 7.2; pwrMini.valueFontSize = 15.0; pwrMini.captionFontSize = 7.2;
    pwrMini.titleText = PZLoc(@"power"); pwrMini.captionText = @"—"; pwrMini.captionUppercase = NO;
    pwrMini.accent = PZAccent(PZAccentPower); pwrMini.a11yTitle = PZLoc(@"power"); [miniCard addSubview:pwrMini];

    NSArray<NSString *> *sensorKeys = @[@"hover.cpu.temp", @"hover.gpu.temp", @"hover.fans", @"hover.chip", @"hover.cpu.freq", @"hover.gpu.freq", @"hover.gpu.util", @"hover.vram"];
    NSMutableArray<NSTextField *> *sensorVals = PZAddMetricGrid(page, 404, 102, @"hover.sensors", sensorKeys, 4);

    PZCardView *procCard = [[PZCardView alloc] initWithFrame:NSMakeRect(0, 514, 368, 118)];
    [page addSubview:procCard];
    NSTextField *cpuProcCap = PZCaptionLabel(PZLoc(@"hover.procs.cpu"), nil);
    cpuProcCap.frame = NSMakeRect(12, 6, 166, 14); [procCard addSubview:cpuProcCap];
    NSTextField *memProcCap = PZCaptionLabel(PZLoc(@"hover.procs.mem"), nil);
    memProcCap.frame = NSMakeRect(190, 6, 166, 14); [procCard addSubview:memProcCap];
    NSMutableArray<NSTextField *> *cpuNames = [NSMutableArray array], *cpuVals = [NSMutableArray array];
    NSMutableArray<NSTextField *> *memNames = [NSMutableArray array], *memVals = [NSMutableArray array];
    for (int i = 0; i < 4; i++) {
        CGFloat y = 26 + i * 20;
        [cpuNames addObject:PZAddLabel(procCard, NSMakeRect(12, y, 112, 15), @"", PZText(10.5, NSFontWeightRegular), PZSecondaryText())];
        [cpuVals addObject:PZAddRightLabel(procCard, NSMakeRect(126, y, 52, 15), @"", PZDigits(10.5, NSFontWeightMedium), NSColor.labelColor)];
        [memNames addObject:PZAddLabel(procCard, NSMakeRect(190, y, 112, 15), @"", PZText(10.5, NSFontWeightRegular), PZSecondaryText())];
        [memVals addObject:PZAddRightLabel(procCard, NSMakeRect(304, y, 52, 15), @"", PZDigits(10.5, NSFontWeightMedium), NSColor.labelColor)];
    }
    NSTextField *cpuEmpty = PZAddLabel(procCard, NSMakeRect(12, 28, 150, 15), PZLoc(@"no.processes"), PZText(10.0, NSFontWeightRegular), PZTertiaryText());
    NSTextField *memEmpty = PZAddLabel(procCard, NSMakeRect(190, 28, 150, 15), PZLoc(@"no.processes"), PZText(10.0, NSFontWeightRegular), PZTertiaryText());

    *outApply = ^(NSDictionary *snap) {
        NSDictionary *cpu = PZDict(snap, @"cpu"), *mem = PZDict(snap, @"memory"), *disk = PZDict(snap, @"disk");
        NSDictionary *net = PZDict(snap, @"network"), *gpu = PZDict(snap, @"gpu"), *batt = PZDict(snap, @"battery");
        NSDictionary *power = PZDict(snap, @"power"), *sensors = PZDict(snap, @"sensors");
        double usage = PZNum(cpu, @"usage"), memPct = PZNum(mem, @"percent");
        double memUsed = PZNum(mem, @"used"), memTotal = PZNum(mem, @"total");
        cpuRing.progress = usage / 100.0; cpuRing.valueText = PZFormatPercent(usage);
        memRing.progress = memPct / 100.0; memRing.valueText = PZFormatPercent(memPct);
        loadText.stringValue = [NSString stringWithFormat:@"%@ %.2f · %.2f · %.2f", PZLoc(@"hover.load"), PZNum(cpu, @"load1"), PZNum(cpu, @"load5"), PZNum(cpu, @"load15")];
        unsigned long long cores = (unsigned long long)PZArr(cpu, @"cores").count, p = PZU64(cpu, @"p_cores"), e = PZU64(cpu, @"e_cores");
        NSString *coresStr = [NSString stringWithFormat:PZLoc(@"cores.value"), cores];
        if (p > 0 && e > 0) coresStr = [coresStr stringByAppendingString:[NSString stringWithFormat:@" · %@", [NSString stringWithFormat:PZLoc(@"cores.split"), p, e]]];
        coresText.stringValue = coresStr;
        memText.stringValue = [NSString stringWithFormat:@"%@ / %@", PZFormatBytes(memUsed, NO), PZFormatBytes(memTotal, NO)];
        int pressure = (int)PZNum(mem, @"pressure");
        NSString *pKey = pressure >= 4 ? @"pressure.critical" : (pressure >= 2 ? @"pressure.warning" : @"pressure.normal");
        pressureText.stringValue = PZLoc(pKey);
        pressureText.textColor = pressure >= 4 ? PZAccent(PZAccentTemperature) : (pressure >= 2 ? NSColor.systemOrangeColor : PZAccent(PZAccentCPU));
        uptimeText.stringValue = PZFormatUptimeSleepCompact(PZU64(PZDict(snap, @"app"), @"uptime"), PZAppSleepSeconds(snap));
        double dAvail = PZNum(disk, @"available");
        diskAvailable.stringValue = PZLocFormat(@"available.format", PZFormatStorageBytes(dAvail, NO));
        double rd = PZNum(disk, @"read_bps"), wr = PZNum(disk, @"write_bps");
        diskRead.stringValue = [NSString stringWithFormat:@"R %@", PZFormatBytes(rd, YES)];
        diskWrite.stringValue = [NSString stringWithFormat:@"W %@", PZFormatBytes(wr, YES)];
        [diskChart updateValues:PZArr(disk, @"read_history") second:PZArr(disk, @"write_history")];
        double rx = PZNum(net, @"rx_bps"), tx = PZNum(net, @"tx_bps");
        txVal.stringValue = PZFormatBytes(tx, YES); rxVal.stringValue = PZFormatBytes(rx, YES);
        [netChart updateValues:PZArr(net, @"tx_history") second:PZArr(net, @"rx_history")];
        BOOL gpuOK = PZBool(gpu, @"available");
        gpuMini.progress = gpuOK ? PZNum(gpu, @"device_util") / 100.0 : 0.0;
        gpuMini.valueText = gpuOK ? PZFormatPercent(PZNum(gpu, @"device_util")) : @"—";
        gpuMini.captionText = gpuOK && PZNum(gpu, @"freq_mhz") > 0 ? PZFormatFreq(PZNum(gpu, @"freq_mhz")) : @"—";
        BOOL battOK = PZBool(batt, @"present");
        double battPct = PZNum(batt, @"percent");
        batMini.progress = battOK ? battPct / 100.0 : 0.0;
        batMini.valueText = battOK ? PZFormatPercent(battPct) : @"—";
        NSInteger battMin = (NSInteger)PZNum(batt, @"minutes");
        batMini.captionText = battOK ? (battMin >= 0 ? PZFormatClockMinutes(battMin) : PZLoc(@"battery.ac")) : @"—";
        batMini.accent = PZAccentBatteryState(PZStr(batt, @"state"));
        BOOL pwrOK = PZBool(power, @"available");
        double chip = PZNum(power, @"chip_mw");
        pwrMini.progress = pwrOK ? MIN(1.0, chip / 100000.0) : 0.0;
        pwrMini.valueText = pwrOK ? PZFormatWatts(chip) : @"—";
        pwrMini.captionText = pwrOK ? PZFormatWatts(PZNum(power, @"cpu_mw")) : @"—";
        NSArray *fans = PZArr(sensors, @"fans");
        double fanRPM = fans.count > 0 && [fans[0] isKindOfClass:NSDictionary.class] ? PZNum(fans[0], @"actual") : 0.0;
        PZApplyMetricValues(sensorVals, @[
            PZDetailTempText(snap, @"cpu"), PZDetailTempText(snap, @"gpu"),
            fanRPM > 0 ? PZFormatRPM(fanRPM) : @"—", pwrOK ? PZFormatWatts(chip) : @"—",
            PZFormatFreq(PZNum(power, @"p_mhz")), PZFormatFreq(PZNum(power, @"e_mhz")),
            gpuOK ? PZFormatPercent(PZNum(gpu, @"device_util")) : @"—",
            gpuOK ? PZFormatBytes(PZNum(gpu, @"mem_in_use"), NO) : @"—"
        ]);
        NSArray *cpuTop = PZArr(cpu, @"top"), *memTop = PZArr(mem, @"top");
        cpuEmpty.hidden = cpuTop.count > 0; memEmpty.hidden = memTop.count > 0;
        for (int i = 0; i < 4; i++) {
            if (i < (int)cpuTop.count && [cpuTop[i] isKindOfClass:NSDictionary.class]) {
                NSDictionary *pr = cpuTop[i];
                cpuNames[i].stringValue = PZStr(pr, @"name");
                cpuVals[i].stringValue = [NSString stringWithFormat:@"%.1f%%", PZNum(pr, @"cpu")];
                cpuNames[i].hidden = NO; cpuVals[i].hidden = NO;
            } else { cpuNames[i].hidden = YES; cpuVals[i].hidden = YES; }
            if (i < (int)memTop.count && [memTop[i] isKindOfClass:NSDictionary.class]) {
                NSDictionary *pr = memTop[i];
                memNames[i].stringValue = PZStr(pr, @"name");
                memVals[i].stringValue = [NSString stringWithFormat:@"%.1f%%", PZNum(pr, @"mem")];
                memNames[i].hidden = NO; memVals[i].hidden = NO;
            } else { memNames[i].hidden = YES; memVals[i].hidden = YES; }
        }
    };
    return page;
}

static PZPageView *PZBuildDetailedCPU(PZApplyBlock *outApply) {
    PZPageView *page = [[PZPageView alloc] initWithFrame:NSMakeRect(0, 0, 368, 632)];
    PZCardView *top = [[PZCardView alloc] initWithFrame:NSMakeRect(0, 0, 368, 136)];
    [page addSubview:top];
    PZRingView *ring = [[PZRingView alloc] initWithFrame:NSMakeRect(18, 20, 96, 96)];
    ring.ringWidth = 9.0; ring.valueFontSize = 24.0; ring.captionText = @"";
    ring.accent = PZAccent(PZAccentCPU); ring.a11yTitle = PZLoc(@"cpu"); [top addSubview:ring];
    NSTextField *loadCap = PZCaptionLabel(PZLoc(@"load.average"), nil);
    loadCap.frame = NSMakeRect(134, 16, 220, 14); [top addSubview:loadCap];
    NSTextField *loadVal = PZAddLabel(top, NSMakeRect(134, 32, 220, 22), @"—", PZDigits(17.0, NSFontWeightSemibold), NSColor.labelColor);
    PZAddLabel(top, NSMakeRect(134, 56, 220, 13), @"1m · 5m · 15m", PZText(9.5, NSFontWeightRegular), PZTertiaryText());
    NSTextField *coresCap = PZCaptionLabel(PZLoc(@"cores"), nil);
    coresCap.frame = NSMakeRect(134, 76, 220, 14); [top addSubview:coresCap];
    NSTextField *coresVal = PZAddLabel(top, NSMakeRect(134, 92, 220, 18), @"—", PZText(12.0, NSFontWeightSemibold), NSColor.labelColor);
    NSTextField *metaVal = PZAddLabel(top, NSMakeRect(134, 114, 220, 14), @"—", PZDigits(9.5, NSFontWeightRegular), PZSecondaryText());

    PZCardView *histCard = [[PZCardView alloc] initWithFrame:NSMakeRect(0, 144, 368, 142)];
    [page addSubview:histCard];
    NSTextField *histCap = PZCaptionLabel(PZLoc(@"cpu.history"), nil);
    histCap.frame = NSMakeRect(12, 6, 260, 14); [histCard addSubview:histCap];
    NSTextField *histVal = PZAddRightLabel(histCard, NSMakeRect(262, 4, 94, 18), @"—", PZDigits(13.0, NSFontWeightSemibold), PZAccent(PZAccentCPU));
    PZBarChartView *chart = [[PZBarChartView alloc] initWithFrame:NSMakeRect(12, 24, 344, 94)];
    chart.stacked = YES; chart.maxValue = 0.0; chart.minScale = 25.0; chart.slotCount = 60;
    chart.color = PZAccent(PZAccentMemory); chart.secondColor = PZAccent(PZAccentTemperature); [histCard addSubview:chart];
    PZDotView *du = [[PZDotView alloc] initWithFrame:NSMakeRect(12, 124, 6, 6)]; du.color = PZAccent(PZAccentMemory); [histCard addSubview:du];
    NSTextField *userLabel = PZAddLabel(histCard, NSMakeRect(22, 119, 150, 14), @"", PZDigits(9.5, NSFontWeightMedium), PZSecondaryText());
    PZDotView *ds = [[PZDotView alloc] initWithFrame:NSMakeRect(190, 124, 6, 6)]; ds.color = PZAccent(PZAccentTemperature); [histCard addSubview:ds];
    NSTextField *sysLabel = PZAddLabel(histCard, NSMakeRect(200, 119, 156, 14), @"", PZDigits(9.5, NSFontWeightMedium), PZSecondaryText());

    PZCardView *coreCard = [[PZCardView alloc] initWithFrame:NSMakeRect(0, 294, 368, 100)];
    [page addSubview:coreCard];
    NSTextField *coreCap = PZCaptionLabel(PZLoc(@"percore"), nil);
    coreCap.frame = NSMakeRect(12, 6, 280, 14); [coreCard addSubview:coreCap];
    PZBarChartView *coreChart = [[PZBarChartView alloc] initWithFrame:NSMakeRect(12, 24, 344, 64)];
    coreChart.maxValue = 100.0; coreChart.color = PZAccent(PZAccentCPU); coreChart.showZeroTicks = YES; [coreCard addSubview:coreChart];

    NSMutableArray<NSTextField *> *gridVals = PZAddMetricGrid(page, 402, 102, @"detail.cap.cpu", PZDetailFooterLabelKeys(2), 4);

    PZCardView *procCard = [[PZCardView alloc] initWithFrame:NSMakeRect(0, 512, 368, 120)];
    [page addSubview:procCard];
    NSTextField *procCap = PZCaptionLabel(PZLoc(@"top.cpu"), nil);
    procCap.frame = NSMakeRect(12, 6, 300, 14); [procCard addSubview:procCap];
    NSMutableArray<NSTextField *> *pNames = [NSMutableArray array], *pVals = [NSMutableArray array];
    for (int i = 0; i < 5; i++) {
        CGFloat y = 25 + i * 18;
        [pNames addObject:PZAddLabel(procCard, NSMakeRect(12, y, 250, 14), @"", PZText(10.5, NSFontWeightRegular), PZSecondaryText())];
        [pVals addObject:PZAddRightLabel(procCard, NSMakeRect(270, y, 86, 14), @"", PZDigits(10.5, NSFontWeightMedium), NSColor.labelColor)];
    }
    NSTextField *procEmpty = PZAddLabel(procCard, NSMakeRect(12, 28, 300, 15), PZLoc(@"no.processes"), PZText(10.5, NSFontWeightRegular), PZTertiaryText());

    *outApply = ^(NSDictionary *snap) {
        NSDictionary *cpu = PZDict(snap, @"cpu"), *power = PZDict(snap, @"power");
        double usage = PZNum(cpu, @"usage");
        ring.progress = usage / 100.0; ring.valueText = PZFormatPercent(usage);
        loadVal.stringValue = [NSString stringWithFormat:@"%.2f · %.2f · %.2f", PZNum(cpu, @"load1"), PZNum(cpu, @"load5"), PZNum(cpu, @"load15")];
        unsigned long long cores = (unsigned long long)PZArr(cpu, @"cores").count, p = PZU64(cpu, @"p_cores"), e = PZU64(cpu, @"e_cores");
        NSString *coresStr = [NSString stringWithFormat:PZLoc(@"cores.value"), cores];
        if (p > 0 && e > 0) coresStr = [coresStr stringByAppendingString:[NSString stringWithFormat:@" · %@", [NSString stringWithFormat:PZLoc(@"cores.split"), p, e]]];
        coresVal.stringValue = coresStr;
        double pMhz = PZNum(power, @"p_mhz"), eMhz = PZNum(power, @"e_mhz");
        NSString *meta = [NSString stringWithFormat:@"%@ · %@", PZDetailTempText(snap, @"cpu"), PZFormatFreq(pMhz > 0 ? pMhz : eMhz)];
        metaVal.stringValue = meta;
        double user = PZNum(cpu, @"user"), system = PZNum(cpu, @"system");
        histVal.stringValue = PZFormatPercent(usage);
        userLabel.stringValue = [NSString stringWithFormat:@"%@ %@", PZLoc(@"user"), PZFormatPercent(user)];
        sysLabel.stringValue = [NSString stringWithFormat:@"%@ %@", PZLoc(@"system"), PZFormatPercent(system)];
        [chart updateValues:PZArr(cpu, @"user_history") second:PZArr(cpu, @"system_history")];
        [coreChart updateValues:PZArr(cpu, @"cores") second:nil];
        PZApplyMetricValues(gridVals, PZDetailFooterValues(2, snap));
        NSArray *top = PZArr(cpu, @"top");
        procEmpty.hidden = top.count > 0;
        for (int i = 0; i < 5; i++) {
            if (i < (int)top.count && [top[i] isKindOfClass:NSDictionary.class]) {
                NSDictionary *pr = top[i];
                pNames[i].stringValue = PZStr(pr, @"name"); pVals[i].stringValue = PZFormatPercent(PZNum(pr, @"cpu"));
                pNames[i].hidden = NO; pVals[i].hidden = NO;
            } else { pNames[i].hidden = YES; pVals[i].hidden = YES; }
        }
    };
    return page;
}

static PZPageView *PZBuildDetailedMemory(PZApplyBlock *outApply) {
    PZPageView *page = [[PZPageView alloc] initWithFrame:NSMakeRect(0, 0, 368, 632)];
    PZCardView *top = [[PZCardView alloc] initWithFrame:NSMakeRect(0, 0, 368, 132)];
    [page addSubview:top];
    PZRingView *pressureRing = [[PZRingView alloc] initWithFrame:NSMakeRect(18, 18, 90, 90)];
    pressureRing.ringWidth = 7.0; pressureRing.valueFontSize = 18.0; pressureRing.captionFontSize = 7.5;
    pressureRing.captionText = PZLoc(@"pressure"); pressureRing.accent = PZAccent(PZAccentCPU); [top addSubview:pressureRing];
    PZSegmentRingView *memoryRing = [[PZSegmentRingView alloc] initWithFrame:NSMakeRect(114, 18, 90, 90)];
    memoryRing.ringWidth = 7.0; memoryRing.valueFontSize = 18.0; memoryRing.captionFontSize = 7.5;
    memoryRing.captionText = PZLoc(@"memory"); [top addSubview:memoryRing];
    NSTextField *usedVal = PZAddLabel(top, NSMakeRect(222, 20, 134, 24), @"—", PZDigits(19.0, NSFontWeightSemibold), NSColor.labelColor);
    NSTextField *totalVal = PZAddLabel(top, NSMakeRect(222, 46, 134, 15), @"—", PZText(10.5, NSFontWeightRegular), PZSecondaryText());
    NSTextField *pressureVal = PZAddLabel(top, NSMakeRect(222, 68, 134, 16), @"—", PZText(11.0, NSFontWeightSemibold), PZSecondaryText());
    NSTextField *swapVal = PZAddLabel(top, NSMakeRect(222, 90, 134, 15), @"—", PZDigits(10.0, NSFontWeightRegular), PZTertiaryText());
    NSTextField *swapSub = PZAddLabel(top, NSMakeRect(222, 108, 134, 14), @"—", PZDigits(9.5, NSFontWeightRegular), PZSecondaryText());

    PZCardView *breakCard = [[PZCardView alloc] initWithFrame:NSMakeRect(0, 140, 368, 118)];
    [page addSubview:breakCard];
    NSTextField *breakCap = PZCaptionLabel(PZLoc(@"memory.breakdown"), nil);
    breakCap.frame = NSMakeRect(12, 6, 300, 14); [breakCard addSubview:breakCap];
    PZStackedBarView *stack = [[PZStackedBarView alloc] initWithFrame:NSMakeRect(12, 25, 344, 10)];
    [breakCard addSubview:stack];
    NSArray<NSString *> *itemKeys = @[@"app", @"wired", @"compressed", @"cached", @"free"];
    NSArray<NSColor *> *(^itemColors)(void) = ^NSArray<NSColor *> *{
        return @[PZAccent(PZAccentMemory), PZAccent(PZAccentDisk), PZAccent(PZAccentGPU), PZAccent(PZAccentNetwork), PZSecondaryText()];
    };
    NSMutableArray<NSTextField *> *itemVals = [NSMutableArray array];
    for (int i = 0; i < 5; i++) {
        CGFloat y = 44 + i * 14;
        PZDotView *dot = [[PZDotView alloc] initWithFrame:NSMakeRect(12, y + 4, 6, 6)];
        dot.color = itemColors()[i]; [breakCard addSubview:dot];
        PZAddLabel(breakCard, NSMakeRect(22, y, 160, 13), PZLoc(itemKeys[i]), PZText(10.0, NSFontWeightRegular), PZSecondaryText());
        NSTextField *v = PZAddRightLabel(breakCard, NSMakeRect(200, y, 156, 13), @"", PZDigits(10.0, NSFontWeightMedium), NSColor.labelColor);
        [itemVals addObject:v];
    }

    PZCardView *histCard = [[PZCardView alloc] initWithFrame:NSMakeRect(0, 266, 368, 126)];
    [page addSubview:histCard];
    NSTextField *histCap = PZCaptionLabel(PZLoc(@"memory.history"), nil);
    histCap.frame = NSMakeRect(12, 6, 270, 14); [histCard addSubview:histCap];
    NSTextField *histVal = PZAddRightLabel(histCard, NSMakeRect(270, 4, 86, 18), @"—", PZDigits(13.0, NSFontWeightSemibold), PZAccent(PZAccentMemory));
    PZBarChartView *chart = [[PZBarChartView alloc] initWithFrame:NSMakeRect(12, 26, 344, 86)];
    chart.maxValue = 100.0; chart.grid = YES; chart.color = PZAccent(PZAccentMemory); chart.slotCount = 60; [histCard addSubview:chart];

    NSMutableArray<NSTextField *> *gridVals = PZAddMetricGrid(page, 400, 96, @"detail.cap.memory", PZDetailFooterLabelKeys(3), 4);

    PZCardView *procCard = [[PZCardView alloc] initWithFrame:NSMakeRect(0, 504, 368, 128)];
    [page addSubview:procCard];
    NSTextField *procCap = PZCaptionLabel(PZLoc(@"top.memory"), nil);
    procCap.frame = NSMakeRect(12, 6, 300, 14); [procCard addSubview:procCap];
    NSMutableArray<NSTextField *> *pNames = [NSMutableArray array], *pVals = [NSMutableArray array];
    for (int i = 0; i < 5; i++) {
        CGFloat y = 26 + i * 18;
        [pNames addObject:PZAddLabel(procCard, NSMakeRect(12, y, 250, 14), @"", PZText(10.5, NSFontWeightRegular), PZSecondaryText())];
        [pVals addObject:PZAddRightLabel(procCard, NSMakeRect(270, y, 86, 14), @"", PZDigits(10.5, NSFontWeightMedium), NSColor.labelColor)];
    }
    NSTextField *procEmpty = PZAddLabel(procCard, NSMakeRect(12, 28, 300, 15), PZLoc(@"no.processes"), PZText(10.5, NSFontWeightRegular), PZTertiaryText());

    *outApply = ^(NSDictionary *snap) {
        NSDictionary *mem = PZDict(snap, @"memory");
        double pressurePct = MAX(0.0, MIN(100.0, PZNum(mem, @"pressure_pct")));
        pressureRing.progress = pressurePct / 100.0;
        pressureRing.valueText = PZFormatPercent(pressurePct);
        int pressure = (int)PZNum(mem, @"pressure");
        pressureRing.accent = pressure >= 4 ? PZAccent(PZAccentTemperature) : (pressure >= 2 ? NSColor.systemOrangeColor : PZAccent(PZAccentCPU));
        double memPct = PZNum(mem, @"percent");
        memoryRing.valueText = PZFormatPercent(memPct);
        double app = PZNum(mem, @"app"), wired = PZNum(mem, @"wired"), comp = PZNum(mem, @"compressed"), cached = PZNum(mem, @"cached"), freeB = PZNum(mem, @"free");
        memoryRing.maxValue = PZNum(mem, @"total");
        [memoryRing setSegments:@[@(app), @(wired), @(comp), @(cached), @(freeB)] colors:itemColors()];
        usedVal.stringValue = PZFormatBytes(PZNum(mem, @"used"), NO);
        totalVal.stringValue = [NSString stringWithFormat:PZLoc(@"of.one"), PZFormatBytes(PZNum(mem, @"total"), NO)];
        NSString *pKey = pressure >= 4 ? @"pressure.critical" : (pressure >= 2 ? @"pressure.warning" : @"pressure.normal");
        pressureVal.stringValue = PZLoc(pKey);
        pressureVal.textColor = pressure >= 4 ? PZAccent(PZAccentTemperature) : (pressure >= 2 ? NSColor.systemOrangeColor : PZAccent(PZAccentCPU));
        swapVal.stringValue = [NSString stringWithFormat:@"%@ / %@", PZFormatBytes(PZNum(mem, @"swap_used"), NO), PZFormatBytes(PZNum(mem, @"swap_total"), NO)];
        swapSub.stringValue = PZLoc(@"swap");
        [stack setValues:@[@(app), @(wired), @(comp), @(cached), @(freeB)] colors:itemColors()];
        NSArray<NSNumber *> *vals = @[@(app), @(wired), @(comp), @(cached), @(freeB)];
        for (int i = 0; i < 5; i++) itemVals[i].stringValue = PZFormatBytes(vals[i].doubleValue, NO);
        histVal.stringValue = PZFormatPercent(memPct);
        [chart updateValues:PZArr(mem, @"history") second:nil];
        PZApplyMetricValues(gridVals, PZDetailFooterValues(3, snap));
        NSArray *top = PZArr(mem, @"top");
        procEmpty.hidden = top.count > 0;
        for (int i = 0; i < 5; i++) {
            if (i < (int)top.count && [top[i] isKindOfClass:NSDictionary.class]) {
                NSDictionary *pr = top[i];
                pNames[i].stringValue = PZStr(pr, @"name"); pVals[i].stringValue = PZFormatPercent(PZNum(pr, @"mem"));
                pNames[i].hidden = NO; pVals[i].hidden = NO;
            } else { pNames[i].hidden = YES; pVals[i].hidden = YES; }
        }
    };
    return page;
}

static PZPageView *PZBuildDetailedDisk(PZApplyBlock *outApply) {
    PZPageView *page = [[PZPageView alloc] initWithFrame:NSMakeRect(0, 0, 368, 632)];
    PZVolumesCard *volCard = [[PZVolumesCard alloc] initWithFrame:NSMakeRect(0, 0, 368, 34.0 + 5.0 * PZVolumeRowHeight)];
    [page addSubview:volCard];
    PZDriveHealthCard *healthCard = [[PZDriveHealthCard alloc] initWithFrame:NSMakeRect(0, 642, 368, 34.0 + PZDriveHealthRowHeight)];
    healthCard.hidden = YES;
    [page addSubview:healthCard];

    PZCardView *actCard = [[PZCardView alloc] initWithFrame:NSMakeRect(0, 204, 368, 322)];
    [page addSubview:actCard];
    NSTextField *actCap = PZCaptionLabel(PZLoc(@"disk.activity"), nil);
    actCap.frame = NSMakeRect(12, 6, 300, 14); [actCard addSubview:actCap];
    PZDotView *readDot = [[PZDotView alloc] initWithFrame:NSMakeRect(12, 34, 7, 7)]; readDot.color = PZAccent(PZAccentDisk); [actCard addSubview:readDot];
    PZAddLabel(actCard, NSMakeRect(24, 29, 110, 15), PZLoc(@"read"), PZText(11.0, NSFontWeightMedium), PZSecondaryText());
    NSTextField *readVal = PZAddLabel(actCard, NSMakeRect(12, 46, 170, 30), @"—", PZDigits(23.0, NSFontWeightSemibold), PZAccent(PZAccentDisk));
    PZDotView *writeDot = [[PZDotView alloc] initWithFrame:NSMakeRect(190, 34, 7, 7)]; writeDot.color = PZSecondarySeriesColor(); [actCard addSubview:writeDot];
    PZAddLabel(actCard, NSMakeRect(202, 29, 110, 15), PZLoc(@"write"), PZText(11.0, NSFontWeightMedium), PZSecondaryText());
    NSTextField *writeVal = PZAddLabel(actCard, NSMakeRect(190, 46, 166, 30), @"—", PZDigits(23.0, NSFontWeightSemibold), NSColor.labelColor);
    PZBarChartView *ioChart = [[PZBarChartView alloc] initWithFrame:NSMakeRect(12, 86, 344, 226)];
    ioChart.mirrored = YES; ioChart.minScale = 1024.0; ioChart.slotCount = 60; ioChart.grid = YES;
    ioChart.color = PZAccent(PZAccentDisk); ioChart.secondColor = PZSecondarySeriesColor(); [actCard addSubview:ioChart];

    NSMutableArray<NSTextField *> *gridVals = PZAddMetricGrid(page, 536, 96, @"detail.cap.disk", PZDetailFooterLabelKeys(4), 4);
    PZCardView *gridCard = (PZCardView *)gridVals.firstObject.superview;

    *outApply = ^(NSDictionary *snap) {
        NSDictionary *d = PZDict(snap, @"disk");
        NSInteger visible = [volCard reloadWithVolumes:PZArr(d, @"volumes")];
        CGFloat volH = 34.0 + visible * PZVolumeRowHeight;
        volCard.frame = NSMakeRect(0, 0, 368, volH);
        CGFloat actY = volH + 10.0;
        CGFloat actH = visible <= 5 ? MAX(96.0, 526.0 - actY) : 282.0;
        actCard.frame = NSMakeRect(0, actY, 368, actH);
        ioChart.frame = NSMakeRect(12, 86, 344, MAX(18.0, actH - 96.0));
        CGFloat gridY = actY + actH + 10.0;
        if (gridCard) gridCard.frame = NSMakeRect(0, gridY, 368, 96);
        NSInteger nvmeCount = [healthCard reloadWithDrives:PZArr(d, @"nvme")];
        healthCard.hidden = nvmeCount <= 0;
        CGFloat healthY = gridY + 96.0 + 10.0;
        CGFloat healthH = 34.0 + (CGFloat)nvmeCount * PZDriveHealthRowHeight;
        healthCard.frame = NSMakeRect(0, healthY, 368, healthH);
        double rd = PZNum(d, @"read_bps"), wr = PZNum(d, @"write_bps");
        readVal.stringValue = PZFormatBytes(rd, YES); writeVal.stringValue = PZFormatBytes(wr, YES);
        [ioChart updateValues:PZArr(d, @"read_history") second:PZArr(d, @"write_history")];
        PZApplyMetricValues(gridVals, PZDetailFooterValues(4, snap));
    };
    return page;
}

static PZPageView *PZBuildDetailedNetwork(PZApplyBlock *outApply) {
    PZPageView *page = [[PZPageView alloc] initWithFrame:NSMakeRect(0, 0, 368, 632)];
    PZCardView *top = [[PZCardView alloc] initWithFrame:NSMakeRect(0, 0, 368, 156)];
    [page addSubview:top];
    NSTextField *cap = PZCaptionLabel(PZLoc(@"network"), nil);
    cap.frame = NSMakeRect(12, 6, 300, 14); [top addSubview:cap];
    PZDotView *rxDot = [[PZDotView alloc] initWithFrame:NSMakeRect(12, 36, 7, 7)]; rxDot.color = PZAccent(PZAccentNetwork); [top addSubview:rxDot];
    PZAddLabel(top, NSMakeRect(24, 31, 140, 15), PZLoc(@"download"), PZText(11.0, NSFontWeightMedium), PZSecondaryText());
    NSTextField *rxVal = PZAddLabel(top, NSMakeRect(12, 48, 170, 32), @"—", PZDigits(24.0, NSFontWeightSemibold), PZAccent(PZAccentNetwork));
    PZDotView *txDot = [[PZDotView alloc] initWithFrame:NSMakeRect(190, 36, 7, 7)]; txDot.color = PZSecondarySeriesColor(); [top addSubview:txDot];
    PZAddLabel(top, NSMakeRect(202, 31, 140, 15), PZLoc(@"upload"), PZText(11.0, NSFontWeightMedium), PZSecondaryText());
    NSTextField *txVal = PZAddLabel(top, NSMakeRect(190, 48, 166, 32), @"—", PZDigits(24.0, NSFontWeightSemibold), NSColor.labelColor);
    NSTextField *sub = PZAddLabel(top, NSMakeRect(12, 94, 344, 17), @"", PZDigits(11.0, NSFontWeightRegular), PZTertiaryText());
    NSTextField *sub2 = PZAddLabel(top, NSMakeRect(12, 116, 344, 16), @"", PZDigits(10.0, NSFontWeightRegular), PZSecondaryText());

    PZCardView *chartCard = [[PZCardView alloc] initWithFrame:NSMakeRect(0, 164, 368, 198)];
    [page addSubview:chartCard];
    NSTextField *chartCap = PZCaptionLabel(PZLoc(@"network.bandwidth"), nil);
    chartCap.frame = NSMakeRect(12, 6, 300, 14); [chartCard addSubview:chartCap];
    PZBarChartView *chart = [[PZBarChartView alloc] initWithFrame:NSMakeRect(12, 26, 344, 156)];
    chart.mirrored = YES; chart.minScale = 1024.0; chart.grid = YES; chart.slotCount = 60;
    chart.color = PZAccent(PZAccentNetwork); chart.secondColor = PZSecondarySeriesColor(); [chartCard addSubview:chart];

    PZNetInterfacesCard *ifaceCard = [[PZNetInterfacesCard alloc] initWithFrame:NSMakeRect(0, 370, 368, 34.0 + PZVolumeRowHeight)];
    [page addSubview:ifaceCard];

    NSMutableArray<NSTextField *> *gridVals = PZAddMetricGrid(page, 506, 100, @"detail.cap.network", PZDetailFooterLabelKeys(5), 4);
    PZCardView *gridCard = (PZCardView *)gridVals.firstObject.superview;

    PZCardView *detCard = [[PZCardView alloc] initWithFrame:NSMakeRect(0, 616, 368, 154)];
    [page addSubview:detCard];
    NSTextField *detCap = PZCaptionLabel(PZLoc(@"network.details"), nil);
    detCap.frame = NSMakeRect(12, 6, 300, 14); [detCard addSubview:detCap];
    NSArray<NSString *> *rowKeys = @[@"ip.address", @"public.ip", @"ping", @"connection", @"interfaces", @"received.total", @"sent.total"];
    NSMutableArray<PZKeyValueRow *> *rows = [NSMutableArray array];
    for (int i = 0; i < 7; i++) {
        PZKeyValueRow *row = [[PZKeyValueRow alloc] initWithTitle:PZLoc(rowKeys[i]) value:@"—" valueWidth:150];
        row.frame = NSMakeRect(12, 24 + i * 17, 344, 17); [detCard addSubview:row]; [rows addObject:row];
    }

    *outApply = ^(NSDictionary *snap) {
        NSDictionary *n = PZDict(snap, @"network");
        double rx = PZNum(n, @"rx_bps"), tx = PZNum(n, @"tx_bps");
        rxVal.stringValue = [NSString stringWithFormat:@"↓ %@", PZFormatBytes(rx, YES)];
        txVal.stringValue = [NSString stringWithFormat:@"↑ %@", PZFormatBytes(tx, YES)];
        sub.stringValue = [NSString stringWithFormat:@"%@ ↓ %@   ↑ %@", PZLoc(@"total"), PZFormatBytes(PZNum(n, @"rx_total"), NO), PZFormatBytes(PZNum(n, @"tx_total"), NO)];
        NSString *ip = PZStr(n, @"ip"), *pub = PZStr(n, @"public_ip");
        NSString *status = PZStr(n, @"status_key"); if (status.length == 0) status = @"net.checking";
        sub2.stringValue = [NSString stringWithFormat:@"%@ · %@ · %@", PZLoc(status), ip.length > 0 ? ip : @"—", pub.length > 0 ? pub : @"—"];
        [chart updateValues:PZArr(n, @"rx_history") second:PZArr(n, @"tx_history")];
        NSInteger nIf = [ifaceCard reloadWithInterfaces:PZArr(n, @"ifaces")];
        CGFloat ifaceH = 34.0 + (CGFloat)nIf * PZVolumeRowHeight;
        ifaceCard.frame = NSMakeRect(0, 370, 368, ifaceH);
        CGFloat gridY = 370.0 + ifaceH + 10.0;
        if (gridCard) gridCard.frame = NSMakeRect(0, gridY, 368, 100);
        detCard.frame = NSMakeRect(0, gridY + 110.0, 368, 154);
        PZApplyMetricValues(gridVals, PZDetailFooterValues(5, snap));
        BOOL online = [status isEqualToString:@"net.online"];
        rows[0].valueLabel.stringValue = ip.length > 0 ? ip : @"—";
        rows[1].valueLabel.stringValue = pub.length > 0 ? pub : @"—";
        rows[2].valueLabel.stringValue = online ? [NSString stringWithFormat:@"%.1f ms", PZNum(n, @"ping_ms")] : @"—";
        rows[3].valueLabel.stringValue = PZLoc(status);
        rows[3].valueLabel.textColor = online ? PZAccent(PZAccentCPU) : ([status isEqualToString:@"net.offline"] ? PZAccent(PZAccentTemperature) : PZSecondaryText());
        rows[4].valueLabel.stringValue = [NSString stringWithFormat:@"%.0f", PZNum(n, @"interfaces")];
        rows[5].valueLabel.stringValue = PZFormatBytes(PZNum(n, @"rx_total"), NO);
        rows[6].valueLabel.stringValue = PZFormatBytes(PZNum(n, @"tx_total"), NO);
    };
    return page;
}

static PZPageView *PZBuildDetailedGPU(PZApplyBlock *outApply) {
    PZPageView *page = [[PZPageView alloc] initWithFrame:NSMakeRect(0, 0, 368, 632)];
    PZCardView *top = [[PZCardView alloc] initWithFrame:NSMakeRect(0, 0, 368, 156)];
    [page addSubview:top];
    PZRingView *ring = [[PZRingView alloc] initWithFrame:NSMakeRect(18, 24, 104, 104)];
    ring.ringWidth = 9.0; ring.valueFontSize = 23.0; ring.captionFontSize = 8.5;
    ring.captionText = PZLoc(@"gpu"); ring.accent = PZAccent(PZAccentGPU); ring.a11yTitle = PZLoc(@"gpu"); [top addSubview:ring];
    NSTextField *deviceVal = PZAddLabel(top, NSMakeRect(136, 20, 220, 20), @"—", PZText(13.0, NSFontWeightSemibold), NSColor.labelColor);
    deviceVal.lineBreakMode = NSLineBreakByTruncatingTail;
    NSTextField *metalVal = PZAddLabel(top, NSMakeRect(136, 44, 220, 15), @"—", PZText(10.5, NSFontWeightRegular), PZSecondaryText());
    NSTextField *coresVal = PZAddLabel(top, NSMakeRect(136, 64, 220, 15), @"—", PZText(10.5, NSFontWeightRegular), PZSecondaryText());
    NSTextField *tempVal = PZAddLabel(top, NSMakeRect(136, 88, 108, 20), @"—", PZDigits(15.0, NSFontWeightSemibold), PZAccent(PZAccentTemperature));
    NSTextField *freqVal = PZAddLabel(top, NSMakeRect(244, 88, 112, 20), @"—", PZDigits(13.0, NSFontWeightSemibold), PZSecondaryText());
    NSTextField *noteVal = PZAddLabel(top, NSMakeRect(136, 114, 220, 16), @"—", PZText(10.0, NSFontWeightRegular), PZTertiaryText());

    PZCardView *histCard = [[PZCardView alloc] initWithFrame:NSMakeRect(0, 164, 368, 190)];
    [page addSubview:histCard];
    NSTextField *histCap = PZCaptionLabel(PZLoc(@"gpu.history"), nil);
    histCap.frame = NSMakeRect(12, 6, 270, 14); [histCard addSubview:histCap];
    NSTextField *histVal = PZAddRightLabel(histCard, NSMakeRect(270, 4, 86, 18), @"—", PZDigits(13.0, NSFontWeightSemibold), PZAccent(PZAccentGPU));
    PZBarChartView *chart = [[PZBarChartView alloc] initWithFrame:NSMakeRect(12, 26, 344, 142)];
    chart.maxValue = 100.0; chart.grid = YES; chart.color = PZAccent(PZAccentGPU); chart.slotCount = 60; [histCard addSubview:chart];

    NSMutableArray<NSTextField *> *gridVals = PZAddMetricGrid(page, 362, 108, @"detail.cap.gpu", PZDetailFooterLabelKeys(6), 4);

    PZCardView *memCard = [[PZCardView alloc] initWithFrame:NSMakeRect(0, 478, 368, 154)];
    [page addSubview:memCard];
    NSTextField *memCap = PZCaptionLabel(PZLoc(@"gpu.memory"), nil);
    memCap.frame = NSMakeRect(12, 6, 300, 14); [memCard addSubview:memCap];
    NSTextField *inLabel = PZAddLabel(memCard, NSMakeRect(12, 30, 160, 15), PZLoc(@"gpu.inuse"), PZText(11.0, NSFontWeightMedium), PZSecondaryText());
    NSTextField *inVal = PZAddRightLabel(memCard, NSMakeRect(190, 30, 166, 16), @"—", PZDigits(11.5, NSFontWeightSemibold), PZAccent(PZAccentGPU));
    PZProgressBarView *inBar = [[PZProgressBarView alloc] initWithFrame:NSMakeRect(12, 50, 344, 8)];
    inBar.accent = PZAccent(PZAccentGPU); [memCard addSubview:inBar];
    NSTextField *alLabel = PZAddLabel(memCard, NSMakeRect(12, 70, 160, 15), PZLoc(@"gpu.allocated"), PZText(11.0, NSFontWeightMedium), PZSecondaryText());
    NSTextField *alVal = PZAddRightLabel(memCard, NSMakeRect(190, 70, 166, 16), @"—", PZDigits(11.5, NSFontWeightSemibold), PZAccent(PZAccentMemory));
    PZProgressBarView *alBar = [[PZProgressBarView alloc] initWithFrame:NSMakeRect(12, 90, 344, 8)];
    alBar.accent = PZAccent(PZAccentMemory); [memCard addSubview:alBar];
    NSTextField *memNote = PZAddLabel(memCard, NSMakeRect(12, 112, 344, 30), @"", PZText(10.0, NSFontWeightRegular), PZSecondaryText());
    memNote.maximumNumberOfLines = 2;
    memNote.lineBreakMode = NSLineBreakByWordWrapping;
    (void)inLabel; (void)alLabel;

    *outApply = ^(NSDictionary *snap) {
        NSDictionary *gpu = PZDict(snap, @"gpu");
        BOOL ok = PZBool(gpu, @"available");
        double util = PZNum(gpu, @"device_util");
        ring.progress = ok ? util / 100.0 : 0.0;
        ring.valueText = ok ? PZFormatPercent(util) : @"—";
        deviceVal.stringValue = ok && PZStr(gpu, @"name").length > 0 ? PZStr(gpu, @"name") : @"—";
        metalVal.stringValue = ok && PZStr(gpu, @"metal").length > 0 ? PZStr(gpu, @"metal") : @"—";
        double cores = PZNum(gpu, @"cores");
        coresVal.stringValue = ok && cores > 0.0 ? [NSString stringWithFormat:@"%.0f %@", cores, PZLoc(@"unit.cores")] : @"—";
        double gtemp = PZNum(gpu, @"temp_c");
        tempVal.stringValue = (ok && PZValidHardwareTemp(gtemp)) ? PZFormatTemp(gtemp, YES) : @"—";
        freqVal.stringValue = ok ? PZFormatFreq(PZNum(gpu, @"freq_mhz")) : @"—";
        noteVal.stringValue = ok ? [NSString stringWithFormat:@"%@ %@ · %@ %@", PZLoc(@"gpu.renderer"), PZFormatPercent(PZNum(gpu, @"renderer_util")), PZLoc(@"gpu.tiler"), PZFormatPercent(PZNum(gpu, @"tiler_util"))] : PZLoc(@"gpu.unavailable");
        histVal.stringValue = ok ? PZFormatPercent(util) : @"—";
        [chart updateValues:PZArr(gpu, @"history") second:nil];
        PZApplyMetricValues(gridVals, PZDetailFooterValues(6, snap));
        double inUse = PZNum(gpu, @"mem_in_use"), alloc = PZNum(gpu, @"mem_allocated");
        double scale = MAX(MAX(inUse, alloc), 1.0);
        inBar.progress = ok ? MIN(1.0, inUse / scale) : 0.0;
        alBar.progress = ok ? MIN(1.0, alloc / scale) : 0.0;
        inVal.stringValue = ok ? PZFormatBytes(inUse, NO) : @"—";
        alVal.stringValue = ok ? PZFormatBytes(alloc, NO) : @"—";
        memNote.stringValue = ok ? [NSString stringWithFormat:@"%@ · %@", PZLoc(@"gpu"), deviceVal.stringValue] : PZLoc(@"gpu.unavailable.sub");
    };
    return page;
}

static PZPageView *PZBuildDetailedBattery(id target, PZApplyBlock *outApply) {
    PZPageView *page = [[PZPageView alloc] initWithFrame:NSMakeRect(0, 0, 368, 632)];
    NSMutableArray<NSView *> *content = [NSMutableArray array];
    PZCardView *top = [[PZCardView alloc] initWithFrame:NSMakeRect(0, 0, 368, 136)];
    [page addSubview:top]; [content addObject:top];
    PZRingView *ring = [[PZRingView alloc] initWithFrame:NSMakeRect(14, 20, 96, 96)];
    ring.ringWidth = 8.5; ring.titleFontSize = 8.2; ring.valueFontSize = 22.0; ring.captionFontSize = 8.2;
    ring.titleText = [PZLoc(@"battery") uppercaseString]; ring.captionText = @"—";
    ring.accent = PZAccentBatteryState(@"discharging"); ring.a11yTitle = PZLoc(@"battery"); [top addSubview:ring];
    PZRingView *healthRing = [[PZRingView alloc] initWithFrame:NSMakeRect(112, 20, 96, 96)];
    healthRing.ringWidth = 8.5; healthRing.titleFontSize = 8.2; healthRing.valueFontSize = 22.0; healthRing.captionFontSize = 8.2;
    healthRing.titleText = [PZLoc(@"health") uppercaseString]; healthRing.captionText = @"";
    healthRing.accent = PZAccentBatteryHealth(100.0); healthRing.a11yTitle = PZLoc(@"health"); [top addSubview:healthRing];
    NSTextField *stateVal = PZAddLabel(top, NSMakeRect(214, 20, 142, 24), @"—", PZDigits(18.0, NSFontWeightSemibold), NSColor.labelColor);
    NSTextField *stateSub = PZAddLabel(top, NSMakeRect(214, 48, 142, 16), @"", PZText(11.0, NSFontWeightRegular), PZSecondaryText());
    NSTextField *stateSub2 = PZAddLabel(top, NSMakeRect(214, 68, 142, 16), @"", PZText(10.5, NSFontWeightRegular), PZTertiaryText());
    NSTextField *stateSub3 = PZAddLabel(top, NSMakeRect(214, 88, 142, 16), @"", PZText(10.5, NSFontWeightMedium), PZAccentBatteryState(@"discharging"));
    __weak id weakTarget = target;
    PZCardClickOverlay *click = [[PZCardClickOverlay alloc] initWithFrame:top.bounds];
    click.onClick = ^{
        id<PZBatteryReportTarget> strongTarget = (id<PZBatteryReportTarget>)weakTarget;
        if ([strongTarget respondsToSelector:@selector(batteryReportClicked:)]) [strongTarget batteryReportClicked:nil];
    };
    [top addSubview:click];

    PZCardView *histCard = [[PZCardView alloc] initWithFrame:NSMakeRect(0, 144, 368, 108)];
    [page addSubview:histCard]; [content addObject:histCard];
    NSTextField *histCap = PZCaptionLabel(PZLoc(@"battery.history"), nil);
    histCap.frame = NSMakeRect(12, 6, 270, 14); [histCard addSubview:histCap];
    NSTextField *histVal = PZAddRightLabel(histCard, NSMakeRect(270, 4, 86, 18), @"—", PZDigits(13.0, NSFontWeightSemibold), PZAccentBatteryState(@"discharging"));
    PZBarChartView *chart = [[PZBarChartView alloc] initWithFrame:NSMakeRect(12, 26, 344, 72)];
    chart.maxValue = 100.0; chart.grid = YES; chart.color = PZAccentBatteryState(@"discharging"); chart.slotCount = 60; [histCard addSubview:chart];

    PZCardView *detCard = [[PZCardView alloc] initWithFrame:NSMakeRect(0, 260, 368, 208)];
    [page addSubview:detCard]; [content addObject:detCard];
    NSTextField *detCap = PZCaptionLabel(PZLoc(@"battery.details"), nil);
    detCap.frame = NSMakeRect(12, 6, 300, 14); [detCard addSubview:detCap];
    NSArray<NSString *> *rowKeys = @[@"source", @"state", @"time.remaining", @"battery.power", @"battery.energy",
                                     @"battery.temperature", @"health", @"cycles", @"battery.capacity"];
    NSMutableArray<PZKeyValueRow *> *rows = [NSMutableArray array];
    for (int i = 0; i < 9; i++) {
        PZKeyValueRow *row = [[PZKeyValueRow alloc] initWithTitle:PZLoc(rowKeys[i]) value:@"—" valueWidth:190];
        row.frame = NSMakeRect(12, 25 + i * 19, 344, 18); [detCard addSubview:row]; [rows addObject:row];
    }

    NSMutableArray<NSTextField *> *gridVals = PZAddMetricGrid(page, 476, 96, @"detail.cap.battery", PZDetailFooterLabelKeys(7), 4);
    PZCardView *gridCard = (PZCardView *)gridVals.firstObject.superview;
    if (gridCard) [content addObject:gridCard];

    PZCardView *btCard = [[PZCardView alloc] initWithFrame:NSMakeRect(0, 580, 368, 52)];
    [page addSubview:btCard]; [content addObject:btCard];
    NSTextField *btCap = PZCaptionLabel(PZLoc(@"bt.accessories"), nil);
    btCap.frame = NSMakeRect(12, 4, 300, 14); [btCard addSubview:btCap];
    NSTextField *btNone = PZAddLabel(btCard, NSMakeRect(12, 20, 344, 15), PZLoc(@"bt.none"), PZText(10.5, NSFontWeightRegular), PZTertiaryText());
    NSMutableArray<NSTextField *> *btNames = [NSMutableArray array], *btVals = [NSMutableArray array];
    for (int i = 0; i < 2; i++) {
        NSTextField *n = PZAddLabel(btCard, NSMakeRect(12, 19 + i * 15, 260, 14), @"", PZText(10.5, NSFontWeightMedium), NSColor.labelColor);
        NSTextField *v = PZAddRightLabel(btCard, NSMakeRect(276, 19 + i * 15, 80, 14), @"", PZDigits(10.5, NSFontWeightSemibold), PZAccent(PZAccentBattery));
        [btNames addObject:n]; [btVals addObject:v];
    }

    NSView *empty = PZMakeEmptyState(NSMakeRect(0, 0, 368, 300), @"powerplug", PZLoc(@"battery.none"), PZLoc(@"battery.none.sub"), @"");
    empty.hidden = YES; [page addSubview:empty];

    *outApply = ^(NSDictionary *snap) {
        NSDictionary *b = PZDict(snap, @"battery");
        BOOL present = PZBool(b, @"present");
        empty.hidden = present;
        for (NSView *v in content) v.hidden = !present;
        if (present) {
            double pct = PZNum(b, @"percent"), health = PZNum(b, @"health");
            BOOL onAC = PZBool(b, @"on_ac"), charging = PZBool(b, @"charging");
            NSString *state = PZStr(b, @"state");
            NSString *stateKey = [@"battery." stringByAppendingString:(state.length > 0 ? state : @"unknown")];
            NSColor *stateColor = PZAccentBatteryState(state);
            NSColor *healthColor = PZAccentBatteryHealth(health);
            NSInteger minutes = (NSInteger)PZNum(b, @"minutes");
            double powerMw = PZNum(b, @"power_mw"), tempC = PZNum(b, @"temperature_c");
            double fullMah = PZNum(b, @"full_mah"), designMah = PZNum(b, @"design_mah");
            BOOL lowPower = PZBool(b, @"low_power");
            ring.accent = stateColor; ring.progress = pct / 100.0; ring.valueText = PZFormatPercent(pct);
            ring.captionText = minutes >= 0 ? PZFormatClockMinutes(minutes) : (onAC ? PZLoc(@"battery.ac") : @"—");
            NSString *condition = PZBatteryConditionLabel(b);
            if ([condition isEqualToString:@"—"]) condition = @"";
            healthRing.accent = healthColor; healthRing.progress = health > 0.0 ? health / 100.0 : 0.0;
            healthRing.valueText = health > 0.0 ? PZFormatPercent(health) : @"—"; healthRing.captionText = condition;
            stateVal.stringValue = PZLoc(stateKey); stateVal.textColor = stateColor;
            stateSub.stringValue = onAC ? PZLoc(@"battery.acpower") : PZLoc(@"battery.battpower");
            stateSub2.stringValue = minutes >= 0 ? (charging ? PZLocFormat(@"battery.tofull.fmt", PZFormatMinutes(minutes)) : PZLocFormat(@"battery.remaining.fmt", PZFormatMinutes(minutes))) : @"";
            NSString *powerText = PZFormatBatteryPower(powerMw);
            stateSub3.stringValue = powerMw != 0.0 ? PZLocFormat(@"battery.power.short", powerText) : @"";
            stateSub3.textColor = stateColor;
            histVal.stringValue = PZFormatPercent(pct); histVal.textColor = stateColor; chart.color = stateColor;
            NSArray *values = PZArr(b, @"history"), *states = PZArr(b, @"history_state");
            NSMutableArray<NSColor *> *barColors = [NSMutableArray arrayWithCapacity:values.count];
            for (NSUInteger i = 0; i < values.count; i++) {
                double s = i < states.count ? [states[i] doubleValue] : (charging ? 1.0 : (onAC ? 0.0 : 2.0));
                [barColors addObject:(s == 1.0 ? PZAccent(PZAccentCharge) : (s == 2.0 ? PZAccent(PZAccentDischarge) : PZAccent(PZAccentMemory)))];
            }
            chart.barColors = barColors; [chart updateValues:values second:nil];
            rows[0].valueLabel.stringValue = onAC ? PZLoc(@"battery.acpower") : PZLoc(@"battery.battpower");
            rows[0].valueLabel.textColor = NSColor.labelColor;
            rows[1].valueLabel.stringValue = PZLoc(stateKey); rows[1].valueLabel.textColor = stateColor;
            rows[2].titleLabel.stringValue = charging ? PZLoc(@"time.full") : PZLoc(@"time.remaining");
            rows[2].valueLabel.stringValue = minutes >= 0 ? PZFormatMinutes(minutes) : @"—";
            rows[2].valueLabel.textColor = NSColor.labelColor;
            rows[3].valueLabel.stringValue = powerText; rows[3].valueLabel.textColor = powerMw != 0.0 ? stateColor : NSColor.labelColor;
            rows[4].valueLabel.stringValue = lowPower ? PZLoc(@"battery.energy.low") : PZLoc(@"battery.energy.auto");
            rows[4].valueLabel.textColor = lowPower ? PZAccent(PZAccentBattery) : NSColor.labelColor;
            rows[5].valueLabel.stringValue = PZValidHardwareTemp(tempC) ? PZFormatTemp(tempC, YES) : @"—"; rows[5].valueLabel.textColor = NSColor.labelColor;
            rows[6].valueLabel.stringValue = health > 0.0 ? (condition.length > 0 ? [NSString stringWithFormat:@"%@ · %@", PZFormatPercent(health), condition] : PZFormatPercent(health)) : @"—";
            rows[6].valueLabel.textColor = health > 0.0 ? healthColor : NSColor.labelColor;
            double cycles = PZNum(b, @"cycles");
            rows[7].valueLabel.stringValue = cycles > 0.0 ? [NSString stringWithFormat:@"%.0f", cycles] : @"—"; rows[7].valueLabel.textColor = NSColor.labelColor;
            if (fullMah > 0.0 && designMah > 0.0) rows[8].valueLabel.stringValue = [NSString stringWithFormat:@"%.0f / %.0f mAh", fullMah, designMah];
            else if (fullMah > 0.0) rows[8].valueLabel.stringValue = [NSString stringWithFormat:@"%.0f mAh", fullMah];
            else rows[8].valueLabel.stringValue = @"—";
            rows[8].valueLabel.textColor = NSColor.labelColor;
            PZApplyMetricValues(gridVals, PZDetailFooterValues(7, snap));
        }
        NSArray *bt = PZArr(b, @"bt");
        btNone.hidden = bt.count > 0;
        for (int i = 0; i < 2; i++) {
            if (i < (int)bt.count && [bt[i] isKindOfClass:NSDictionary.class]) {
                NSDictionary *d = bt[i];
                btNames[i].stringValue = PZStr(d, @"name"); btVals[i].stringValue = PZFormatPercent(PZNum(d, @"battery"));
                btNames[i].hidden = NO; btVals[i].hidden = NO;
            } else { btNames[i].hidden = YES; btVals[i].hidden = YES; }
        }
    };
    return page;
}

static NSString *PZFormatTempShort(double celsius) {
    if (!PZValidHardwareTemp(celsius)) return @"—";
    double shown = PZFahrenheit() ? celsius * 9.0 / 5.0 + 32.0 : celsius;
    return [NSString stringWithFormat:@"%.0f°", shown];
}

static NSColor *PZSensorCoolColor(void) {
    return PZDynamic(^NSColor *(BOOL dark) {
        return dark ? PZRGB(0.42, 0.68, 1.0, 1.0) : PZRGB(0.10, 0.42, 0.84, 1.0);
    });
}

static NSString *PZSensorRowName(NSDictionary *t) {
    NSString *kind = PZStr(t, @"kind");
    NSInteger index = (NSInteger)PZNum(t, @"index");
    if ([kind isEqualToString:@"cpu.e"]) return PZLocFormat(@"sensor.cpue", (int)index);
    if ([kind isEqualToString:@"cpu.p"]) return PZLocFormat(@"sensor.cpup", (int)index);
    if ([kind isEqualToString:@"gpu"]) return PZLoc(@"sensor.gpu");
    if ([kind isEqualToString:@"ssd"]) return PZLoc(@"sensor.ssd");
    if ([kind isEqualToString:@"ssd.external"]) {
        NSString *label = PZStr(t, @"label");
        return label.length > 0 ? label : PZLoc(@"sensor.ssd.external");
    }
    if ([kind isEqualToString:@"memory"]) return PZLoc(@"sensor.memory");
    if ([kind isEqualToString:@"airflow"]) return PZLoc(@"sensor.airflow");
    if ([kind isEqualToString:@"wifi"]) return PZLoc(@"sensor.wifi");
    if ([kind isEqualToString:@"battery"]) return PZLoc(@"sensor.battery");
    if ([kind isEqualToString:@"cpu"]) return PZLoc(@"cpu");
    NSString *fallback = PZStr(t, @"label");
    return fallback.length > 0 ? [fallback uppercaseString] : @"—";
}

typedef NS_ENUM(NSInteger, PZTempCategory) {
    PZTempCategoryCPU = 0, PZTempCategoryGPU, PZTempCategoryStorage, PZTempCategoryMemory,
    PZTempCategoryWiFi, PZTempCategoryAirflow, PZTempCategoryBattery, PZTempCategoryOther,
    PZTempCategoryCount
};

static const CGFloat PZTemperatureRowHeight = 19.0;
static const CGFloat PZTemperatureHeaderHeight = 24.0;
static const NSInteger PZTemperatureMaxRows = 64;

static NSInteger PZTempCategoryForKind(NSString *kind) {
    if ([kind isEqualToString:@"cpu.p"] || [kind isEqualToString:@"cpu.e"] || [kind isEqualToString:@"cpu"]) return PZTempCategoryCPU;
    if ([kind isEqualToString:@"gpu"]) return PZTempCategoryGPU;
    if ([kind isEqualToString:@"ssd"] || [kind isEqualToString:@"ssd.external"]) return PZTempCategoryStorage;
    if ([kind isEqualToString:@"memory"]) return PZTempCategoryMemory;
    if ([kind isEqualToString:@"wifi"]) return PZTempCategoryWiFi;
    if ([kind isEqualToString:@"airflow"]) return PZTempCategoryAirflow;
    if ([kind isEqualToString:@"battery"]) return PZTempCategoryBattery;
    return PZTempCategoryOther;
}

static NSString *PZTempCategoryTitle(NSInteger cat) {
    switch (cat) {
        case PZTempCategoryCPU: return PZLoc(@"sensor.cat.cpu");
        case PZTempCategoryGPU: return PZLoc(@"sensor.cat.gpu");
        case PZTempCategoryStorage: return PZLoc(@"sensor.cat.storage");
        case PZTempCategoryMemory: return PZLoc(@"sensor.cat.memory");
        case PZTempCategoryWiFi: return PZLoc(@"sensor.cat.wifi");
        case PZTempCategoryAirflow: return PZLoc(@"sensor.cat.airflow");
        case PZTempCategoryBattery: return PZLoc(@"sensor.cat.battery");
        default: return PZLoc(@"sensor.cat.other");
    }
}

static NSString *PZTempCategorySymbol(NSInteger cat) {
    switch (cat) {
        case PZTempCategoryCPU: return @"cpu";
        case PZTempCategoryGPU: return @"display";
        case PZTempCategoryStorage: return @"internaldrive";
        case PZTempCategoryMemory: return @"memorychip";
        case PZTempCategoryWiFi: return @"wifi";
        case PZTempCategoryAirflow: return @"wind";
        case PZTempCategoryBattery: return @"battery.100";
        default: return @"thermometer.medium";
    }
}

static NSColor *PZTempCategoryColor(NSInteger cat) {
    switch (cat) {
        case PZTempCategoryCPU: return PZAccent(PZAccentCPU);
        case PZTempCategoryGPU: return PZAccent(PZAccentGPU);
        case PZTempCategoryStorage: return PZAccent(PZAccentDisk);
        case PZTempCategoryMemory: return PZAccent(PZAccentMemory);
        case PZTempCategoryWiFi: return PZAccent(PZAccentNetwork);
        case PZTempCategoryAirflow: return PZSensorCoolColor();
        case PZTempCategoryBattery: return PZAccent(PZAccentBattery);
        default: return PZSecondaryText();
    }
}

static NSColor *PZTemperatureRingColor(double celsius) {
    if (!PZValidHardwareTemp(celsius)) return PZSensorCoolColor();
    if (celsius >= 88.0) return PZAccent(PZAccentTemperature);
    if (celsius >= 78.0) return [NSColor systemOrangeColor];
    return PZSensorCoolColor();
}

static NSInteger PZTemperatureExpandedMask(void) {
    NSInteger mask = [[NSUserDefaults standardUserDefaults] integerForKey:@"PZTemperatureExpandedGroups"];
    return mask & ((1LL << PZTempCategoryCount) - 1);
}

static void PZSetTemperatureExpandedMask(NSInteger mask) {
    [[NSUserDefaults standardUserDefaults] setInteger:(mask & ((1LL << PZTempCategoryCount) - 1)) forKey:@"PZTemperatureExpandedGroups"];
}

static void PZTemperatureGroupStats(NSDictionary *snap, NSInteger *outHeaders, NSInteger *outVisibleRows) {
    NSInteger counts[PZTempCategoryCount] = { 0 };
    NSArray *rows = PZArr(PZDict(snap, @"sensors"), @"temp_rows");
    for (id item in rows) {
        if (![item isKindOfClass:NSDictionary.class]) continue;
        NSInteger cat = PZTempCategoryForKind(PZStr(item, @"kind"));
        if (cat >= 0 && cat < PZTempCategoryCount) counts[cat] += 1;
    }
    NSInteger expanded = PZTemperatureExpandedMask();
    NSInteger headers = 0, visible = 0;
    for (NSInteger c = 0; c < PZTempCategoryCount; c++) {
        if (counts[c] <= 0) continue;
        if (counts[c] == 1) {
            visible += 1;
        } else {
            headers += 1;
            if ((expanded & (1LL << c)) != 0) visible += counts[c];
        }
    }
    if (outHeaders) *outHeaders = headers;
    if (outVisibleRows) *outVisibleRows = visible;
}

@interface PZTinyRingView : NSView
@property (nonatomic) double progress;
@property (nonatomic, strong) NSColor *accent;
@end
@implementation PZTinyRingView
@synthesize progress = _progress, accent = _accent;
- (instancetype)initWithFrame:(NSRect)frame {
    self = [super initWithFrame:frame];
    if (self) {
        _progress = 0.0;
        _accent = PZSensorCoolColor();
        self.accessibilityElement = YES;
        self.accessibilityRole = NSAccessibilityProgressIndicatorRole;
    }
    return self;
}
- (void)setProgress:(double)progress {
    double clamped = MAX(0.0, MIN(1.0, progress));
    if (_progress != clamped) {
        _progress = clamped;
        self.needsDisplay = YES;
    }
    NSNumber *value = @(_progress * 100.0);
    if (![self.accessibilityValue isEqual:value]) self.accessibilityValue = value;
}
- (void)setAccent:(NSColor *)accent {
    if (_accent == accent || [_accent isEqual:accent]) return;
    _accent = accent;
    self.needsDisplay = YES;
}
- (void)viewDidChangeEffectiveAppearance { [super viewDidChangeEffectiveAppearance]; self.needsDisplay = YES; }
- (void)drawRect:(NSRect)dirtyRect {
    (void)dirtyRect;
    NSRect b = self.bounds;
    CGFloat side = MIN(NSWidth(b), NSHeight(b));
    NSRect square = NSMakeRect(NSMidX(b) - side / 2.0, NSMidY(b) - side / 2.0, side, side);
    CGFloat lw = 2.4;
    NSRect circle = NSInsetRect(square, lw / 2.0 + 0.4, lw / 2.0 + 0.4);
    NSBezierPath *track = [NSBezierPath bezierPathWithOvalInRect:circle];
    track.lineWidth = lw;
    [PZTrackColor() setStroke];
    [track stroke];
    if (_progress > 0.001) {
        NSPoint center = NSMakePoint(NSMidX(square), NSMidY(square));
        NSBezierPath *arc = [NSBezierPath bezierPath];
        [arc appendBezierPathWithArcWithCenter:center radius:NSWidth(circle) / 2.0 startAngle:90.0 endAngle:90.0 - _progress * 360.0 clockwise:YES];
        arc.lineWidth = lw;
        arc.lineCapStyle = NSLineCapStyleRound;
        [(_accent ?: PZSensorCoolColor()) setStroke];
        [arc stroke];
    }
}
@end

@protocol PZSensorsGroupsTarget <NSObject>
- (void)temperatureGroupsChanged;
@end

/// Collapsible category summary row for the temperature list: chevron, icon,
/// name, sensor count, average temperature and a ring gauge. Clicking toggles
/// expansion; when collapsed only this average row remains.
@interface PZTemperatureCategoryHeaderView : NSView
@property (nonatomic, copy) void (^onToggle)(void);
- (void)configureTitle:(NSString *)title symbol:(NSString *)symbol color:(NSColor *)color
                 count:(NSInteger)count avg:(double)avg expanded:(BOOL)expanded tooltip:(NSString *)tooltip;
@end
@implementation PZTemperatureCategoryHeaderView {
    NSImageView *_chevron, *_icon;
    NSTextField *_titleLabel, *_countLabel, *_avgLabel;
    PZTinyRingView *_ring;
    BOOL _hovered;
    NSTrackingArea *_tracking;
    BOOL _configured;
    NSInteger _lastExpanded;
    NSString *_lastSymbol;
    NSString *_lastTooltip;
}
- (BOOL)isFlipped { return YES; }
- (instancetype)initWithFrame:(NSRect)frame {
    self = [super initWithFrame:frame];
    if (self) {
        _chevron = [[NSImageView alloc] initWithFrame:NSMakeRect(2, 7, 10, 10)];
        _chevron.imageScaling = NSImageScaleProportionallyUpOrDown;
        _chevron.accessibilityElement = NO;
        [self addSubview:_chevron];
        _icon = [[NSImageView alloc] initWithFrame:NSMakeRect(18, 5, 14, 14)];
        _icon.imageScaling = NSImageScaleProportionallyUpOrDown;
        _icon.accessibilityElement = NO;
        [self addSubview:_icon];
        _titleLabel = PZAddLabel(self, NSMakeRect(38, 4, 106, 16), @"", PZText(10.5, NSFontWeightSemibold), NSColor.labelColor);
        _titleLabel.lineBreakMode = NSLineBreakByTruncatingTail;
        _countLabel = PZAddLabel(self, NSMakeRect(148, 5, 34, 15), @"", PZDigits(9.5, NSFontWeightMedium), PZTertiaryText());
        _avgLabel = PZAddRightLabel(self, NSMakeRect(214, 4, 100, 16), @"", PZDigits(10.5, NSFontWeightSemibold), NSColor.labelColor);
        _ring = [[PZTinyRingView alloc] initWithFrame:NSMakeRect(330, 5, 14, 14)];
        [self addSubview:_ring];
        self.accessibilityElement = YES;
        self.accessibilityRole = NSAccessibilityButtonRole;
        self.wantsLayer = YES;
    }
    return self;
}
- (void)configureTitle:(NSString *)title symbol:(NSString *)symbol color:(NSColor *)color
                 count:(NSInteger)count avg:(double)avg expanded:(BOOL)expanded tooltip:(NSString *)tooltip {
    NSString *titleText = title ?: @"";
    PZAssignText(_titleLabel, titleText);
    PZAssignText(_countLabel, [NSString stringWithFormat:@"%ld", (long)count]);
    PZAssignText(_avgLabel, [NSString stringWithFormat:@"%@ %@", PZLoc(@"sensor.avg"), PZFormatTempShort(avg)]);
    NSInteger expandedBit = expanded ? 1 : 0;
    if (!_configured || _lastExpanded != expandedBit) {
        _lastExpanded = expandedBit;
        _chevron.image = PZSymbol(expanded ? @"chevron.down" : @"chevron.right", 8.5, NSFontWeightSemibold);
    }
    PZAssignTint(_chevron, PZTertiaryText());
    if (!_configured || _lastSymbol == nil || ![_lastSymbol isEqualToString:symbol]) {
        _lastSymbol = [symbol copy];
        _icon.image = PZSymbol(symbol, 12.0, NSFontWeightMedium);
    }
    PZAssignTint(_icon, color ?: PZSecondaryText());
    _ring.progress = PZValidHardwareTemp(avg) ? MAX(0.03, MIN(1.0, avg / 100.0)) : 0.0;
    _ring.accent = PZTemperatureRingColor(avg);
    PZAssignA11yLabel(_ring, titleText);
    PZAssignA11yValue(_ring, PZValidHardwareTemp(avg) ? PZFormatTemp(avg, YES) : @"—");
    if (!_configured || _lastTooltip == nil || ![_lastTooltip isEqualToString:tooltip]) {
        _lastTooltip = [tooltip copy];
        self.toolTip = tooltip;
        self.accessibilityLabel = tooltip;
    }
    _configured = YES;
}
- (void)updateTrackingAreas {
    [super updateTrackingAreas];
    if (_tracking) [self removeTrackingArea:_tracking];
    _tracking = [[NSTrackingArea alloc] initWithRect:self.bounds
                                             options:(NSTrackingMouseEnteredAndExited | NSTrackingActiveAlways | NSTrackingInVisibleRect)
                                               owner:self userInfo:nil];
    [self addTrackingArea:_tracking];
}
- (void)mouseEntered:(NSEvent *)event { (void)event; _hovered = YES; [self setNeedsDisplay:YES]; }
- (void)mouseExited:(NSEvent *)event { (void)event; _hovered = NO; [self setNeedsDisplay:YES]; }
- (void)viewDidHide { [super viewDidHide]; _hovered = NO; [self setNeedsDisplay:YES]; }
- (BOOL)acceptsFirstMouse:(NSEvent *)event { (void)event; return YES; }
- (NSView *)hitTest:(NSPoint)point {
    // Hidden category headers share default frames, so they must never swallow
    // clicks intended for a visible header. NSView passes `point` in the
    // superview's coordinate space; convert it into local bounds.
    if (self.hidden || self.isHiddenOrHasHiddenAncestor) return nil;
    NSPoint local = [self convertPoint:point fromView:self.superview];
    return NSPointInRect(local, self.bounds) ? self : nil;
}
- (void)mouseDown:(NSEvent *)event { (void)event; if (self.onToggle) self.onToggle(); }
- (void)scrollWheel:(NSEvent *)event {
    NSScrollView *scroll = [self enclosingScrollView];
    if (scroll) [scroll scrollWheel:event];
    else [super scrollWheel:event];
}
- (void)resetCursorRects { [self addCursorRect:self.bounds cursor:NSCursor.pointingHandCursor]; }
- (BOOL)accessibilityPerformPress { if (self.onToggle) self.onToggle(); return YES; }
- (void)viewDidChangeEffectiveAppearance { [super viewDidChangeEffectiveAppearance]; [self setNeedsDisplay:YES]; }
- (void)drawRect:(NSRect)dirtyRect {
    (void)dirtyRect;
    if (!_hovered) return;
    NSRect r = NSInsetRect(self.bounds, 0.0, 0.5);
    NSBezierPath *p = [NSBezierPath bezierPathWithRoundedRect:r xRadius:6.0 yRadius:6.0];
    NSColor *fill = PZDynamic(^NSColor *(BOOL dark) {
        return dark ? PZRGB(1, 1, 1, 0.055) : PZRGB(0, 0, 0, 0.045);
    });
    [fill setFill];
    [p fill];
}
@end

static CGFloat PZSensorsPageHeightForSnapshot(NSDictionary *snap) {
    NSInteger headers = 0, visible = 0;
    PZTemperatureGroupStats(snap, &headers, &visible);
    CGFloat tempH = (headers > 0 || visible > 0)
        ? (36.0 + (CGFloat)headers * PZTemperatureHeaderHeight + (CGFloat)visible * PZTemperatureRowHeight)
        : 64.0;
    NSInteger fans = (NSInteger)PZArr(PZDict(snap, @"sensors"), @"fans").count;
    if (fans > 2) fans = 2;
    CGFloat y = tempH + 10.0 + (CGFloat)fans * 126.0;
    return MAX(260.0, y + 32.0);
}

static CGFloat PZNetworkPageHeightForInterfaces(NSInteger count, BOOL detailed) {
    NSInteger n = MAX(1, MIN(count, (NSInteger)16));
    if (detailed) return MAX(632.0, 678.0 + (CGFloat)n * PZVolumeRowHeight);
    return MAX(476.0, 520.0 + (CGFloat)n * PZVolumeRowHeight);
}

static CGFloat PZDiskPageHeightForVolumes(NSInteger volumes, NSInteger nvme, BOOL detailed) {
    NSInteger n = MAX(1, MIN(volumes, (NSInteger)32));
    NSInteger d = MAX(0, MIN(nvme, (NSInteger)8));
    CGFloat health = d > 0 ? 10.0 + 34.0 + (CGFloat)d * PZDriveHealthRowHeight : 0.0;
    if (detailed) return MAX(632.0, 432.0 + (CGFloat)n * PZVolumeRowHeight) + health;
    return MAX(476.0, 316.0 + (CGFloat)n * PZVolumeRowHeight) + health;
}

static PZPageView *PZBuildDetailedSensors(id target, PZApplyBlock *outApply) {
    PZPageView *page = [[PZPageView alloc] initWithFrame:NSMakeRect(0, 0, 368, 632)];
    const NSInteger maxRows = PZTemperatureMaxRows;
    const CGFloat rowH = PZTemperatureRowHeight;
    const CGFloat headerH = PZTemperatureHeaderHeight;
    PZCardView *tempCard = [[PZCardView alloc] initWithFrame:NSMakeRect(0, 0, 368, 36.0 + 4.0 * rowH)];
    [page addSubview:tempCard];
    NSTextField *tempCap = PZAddLabel(tempCard, NSMakeRect(14, 9, 300, 14), @"", PZText(10.0, NSFontWeightSemibold), PZSensorCoolColor());
    tempCap.attributedStringValue = [[NSAttributedString alloc] initWithString:[PZLoc(@"temps") uppercaseString] attributes:@{
        NSFontAttributeName: PZText(10.0, NSFontWeightSemibold),
        NSForegroundColorAttributeName: PZSensorCoolColor(),
        NSKernAttributeName: @0.5,
    }];
    NSMutableArray<NSTextField *> *rowNames = [NSMutableArray array];
    NSMutableArray<NSTextField *> *rowVals = [NSMutableArray array];
    NSMutableArray<PZTinyRingView *> *rowRings = [NSMutableArray array];
    NSMutableArray<NSImageView *> *rowIcons = [NSMutableArray array];
    for (NSInteger i = 0; i < maxRows; i++) {
        CGFloat y = 28.0 + i * rowH;
        NSImageView *ri = [[NSImageView alloc] initWithFrame:NSMakeRect(14, y + 3.0, 13, 13)];
        ri.imageScaling = NSImageScaleProportionallyUpOrDown;
        ri.accessibilityElement = NO;
        ri.hidden = YES;
        [tempCard addSubview:ri];
        NSTextField *nl = PZAddLabel(tempCard, NSMakeRect(32, y, 226, 16), @"", PZText(11.3, NSFontWeightRegular), NSColor.labelColor);
        nl.lineBreakMode = NSLineBreakByTruncatingTail;
        nl.hidden = YES;
        NSTextField *vl = PZAddRightLabel(tempCard, NSMakeRect(262, y, 60, 16), @"", PZDigits(11.0, NSFontWeightSemibold), NSColor.labelColor);
        vl.hidden = YES;
        PZTinyRingView *ring = [[PZTinyRingView alloc] initWithFrame:NSMakeRect(340, y + 1.5, 14, 14)];
        ring.hidden = YES;
        [tempCard addSubview:nl]; [tempCard addSubview:vl]; [tempCard addSubview:ring];
        [rowNames addObject:nl]; [rowVals addObject:vl]; [rowRings addObject:ring]; [rowIcons addObject:ri];
    }
    NSMutableArray<PZTemperatureCategoryHeaderView *> *categoryHeaders = [NSMutableArray arrayWithCapacity:PZTempCategoryCount];
    __weak id weakTarget = target;
    for (NSInteger c = 0; c < PZTempCategoryCount; c++) {
        PZTemperatureCategoryHeaderView *header = [[PZTemperatureCategoryHeaderView alloc] initWithFrame:NSMakeRect(10, 28, 348, headerH)];
        header.hidden = YES;
        NSInteger cat = c;
        header.onToggle = ^{
            NSInteger mask = PZTemperatureExpandedMask();
            mask ^= (1LL << cat);
            PZSetTemperatureExpandedMask(mask);
            id<PZSensorsGroupsTarget> t = (id<PZSensorsGroupsTarget>)weakTarget;
            if ([t respondsToSelector:@selector(temperatureGroupsChanged)]) [t temperatureGroupsChanged];
        };
        [tempCard addSubview:header];
        [categoryHeaders addObject:header];
    }
    NSTextField *emptyLabel = PZAddLabel(tempCard, NSMakeRect(14, 26, 340, 18), PZLoc(@"no.data"), PZText(11.0, NSFontWeightMedium), PZSecondaryText());
    emptyLabel.hidden = YES;

    NSMutableArray<PZCardView *> *fanCards = [NSMutableArray array];
    NSMutableArray<NSTextField *> *fanActualLabels = [NSMutableArray array];
    NSMutableArray<NSTextField *> *fanSubLabels = [NSMutableArray array];
    NSMutableArray<PZRangeBarView *> *fanBars = [NSMutableArray array];
    NSMutableArray<NSSegmentedControl *> *fanControls = [NSMutableArray array];
    NSMutableArray<PZFanSlider *> *fanSliders = [NSMutableArray array];
    NSMutableArray<NSTextField *> *fanPctLabels = [NSMutableArray array];
    for (int i = 0; i < 2; i++) {
        PZCardView *card = [[PZCardView alloc] initWithFrame:NSMakeRect(0, 0, 368, 118)];
        card.hidden = YES;
        [page addSubview:card];
        NSTextField *cap = PZCaptionLabel(PZLocFormat(@"fans", i + 1), nil);
        cap.frame = NSMakeRect(12, 6, 120, 12);
        [card addSubview:cap];
        NSTextField *sub = PZAddRightLabel(card, NSMakeRect(120, 6, 236, 12), @"", PZDigits(9.0, NSFontWeightRegular), PZSecondaryText());
        [card addSubview:sub];
        NSTextField *actual = PZAddLabel(card, NSMakeRect(12, 19, 220, 24), @"—", PZDigits(19.0, NSFontWeightSemibold), NSColor.labelColor);
        [card addSubview:actual];
        PZFanSlider *slider = [[PZFanSlider alloc] initWithFrame:NSMakeRect(12, 48, 286, 18)];
        slider.minValue = 20.0; slider.maxValue = 100.0; slider.doubleValue = 20.0;
        slider.continuous = YES;
        slider.controlSize = NSControlSizeSmall;
        slider.tag = i;
        slider.target = target;
        slider.action = @selector(fanSliderChanged:);
        slider.toolTip = PZLoc(@"fan.safe.hint");
        slider.accessibilityLabel = [NSString stringWithFormat:@"%@ — %@", PZLocFormat(@"fans", i + 1), PZLoc(@"fan.speed")];
        [card addSubview:slider];
        NSTextField *pct = PZAddRightLabel(card, NSMakeRect(304, 50, 52, 15), @"20%", PZDigits(10.5, NSFontWeightSemibold), NSColor.labelColor);
        pct.tag = 1200 + i;
        [card addSubview:pct];
        PZRangeBarView *bar = [[PZRangeBarView alloc] initWithFrame:NSMakeRect(12, 74, 344, 8)];
        bar.accent = PZAccent(PZAccentCPU);
        [card addSubview:bar];
        NSSegmentedControl *seg = [NSSegmentedControl segmentedControlWithLabels:@[PZLoc(@"fan.auto"), PZLoc(@"fan.quiet"), PZLoc(@"fan.balanced"), PZLoc(@"fan.max")]
            trackingMode:NSSegmentSwitchTrackingSelectOne target:target action:@selector(fanPresetClicked:)];
        seg.frame = NSMakeRect(12, 88, 344, 21);
        seg.tag = i; seg.selectedSegment = -1; seg.font = PZText(10.0, NSFontWeightMedium);
        seg.accessibilityLabel = PZLocFormat(@"fans", i + 1);
        [card addSubview:seg];
        [fanCards addObject:card]; [fanActualLabels addObject:actual]; [fanSubLabels addObject:sub];
        [fanBars addObject:bar]; [fanControls addObject:seg];
        [fanSliders addObject:slider]; [fanPctLabels addObject:pct];
    }
    NSTextField *fanStatusLabel = PZAddLabel(page, NSMakeRect(12, 600, 344, 14), @"", PZText(9.5, NSFontWeightMedium), PZSecondaryText());
    fanStatusLabel.alignment = NSTextAlignmentCenter;

    *outApply = ^(NSDictionary *snap) {
        NSDictionary *s = PZDict(snap, @"sensors");
        NSArray *rows = PZArr(s, @"temp_rows");
        NSMutableArray<NSMutableArray<NSDictionary *> *> *byCat = [NSMutableArray arrayWithCapacity:PZTempCategoryCount];
        for (NSInteger c = 0; c < PZTempCategoryCount; c++) [byCat addObject:[NSMutableArray array]];
        for (id item in rows) {
            if (![item isKindOfClass:NSDictionary.class]) continue;
            NSInteger cat = PZTempCategoryForKind(PZStr(item, @"kind"));
            if (cat >= 0 && cat < PZTempCategoryCount) [byCat[(NSUInteger)cat] addObject:item];
        }

        NSInteger expanded = PZTemperatureExpandedMask();
        CGFloat y = 28.0;
        NSInteger rowIdx = 0, headerCount = 0, visibleRowCount = 0;
        NSUInteger visibleHeaderMask = 0u;
        for (NSInteger c = 0; c < PZTempCategoryCount; c++) {
            NSArray<NSDictionary *> *group = byCat[(NSUInteger)c];
            NSInteger count = (NSInteger)group.count;
            if (count <= 0) continue;
            NSString *title = PZTempCategoryTitle(c);
            NSString *symbol = PZTempCategorySymbol(c);
            NSColor *color = PZTempCategoryColor(c);
            if (count == 1) {
                if (rowIdx >= maxRows) continue;
                NSDictionary *t = group[0];
                double celsius = PZNum(t, @"celsius");
                NSString *name = PZSensorRowName(t);
                BOOL validTemp = PZValidHardwareTemp(celsius);
                NSImageView *ri = rowIcons[(NSUInteger)rowIdx];
                PZAssignHidden(ri, NO);
                PZAssignFrame(ri, NSMakeRect(14, y + 3.0, 13, 13));
                PZAssignImage(ri, PZSymbol(symbol, 11.0, NSFontWeightMedium));
                PZAssignTint(ri, color);
                NSTextField *nl = rowNames[(NSUInteger)rowIdx];
                PZAssignHidden(nl, NO);
                PZAssignFrame(nl, NSMakeRect(32, y, 226, 16));
                PZAssignText(nl, name);
                NSTextField *vl = rowVals[(NSUInteger)rowIdx];
                PZAssignHidden(vl, NO);
                PZAssignFrame(vl, NSMakeRect(262, y, 60, 16));
                PZAssignText(vl, PZFormatTempShort(celsius));
                PZTinyRingView *ring = rowRings[(NSUInteger)rowIdx];
                PZAssignHidden(ring, NO);
                PZAssignFrame(ring, NSMakeRect(340, y + 1.5, 14, 14));
                ring.progress = validTemp ? MAX(0.03, MIN(1.0, celsius / 100.0)) : 0.0;
                ring.accent = PZTemperatureRingColor(celsius);
                PZAssignA11yLabel(ring, name);
                PZAssignA11yValue(ring, validTemp ? PZFormatTemp(celsius, YES) : @"—");
                rowIdx++; visibleRowCount++; y += rowH;
                continue;
            }
            headerCount++;
            BOOL isExpanded = (expanded & (1LL << c)) != 0;
            double sum = 0.0;
            NSInteger valid = 0;
            for (NSDictionary *t in group) {
                double celsius = PZNum(t, @"celsius");
                if (PZValidHardwareTemp(celsius)) { sum += celsius; ++valid; }
            }
            double avg = valid > 0 ? sum / (double)valid : -1000.0;
            PZTemperatureCategoryHeaderView *header = categoryHeaders[(NSUInteger)c];
            PZAssignHidden(header, NO);
            PZAssignFrame(header, NSMakeRect(10, y, 348, headerH));
            visibleHeaderMask |= (1u << c);
            NSString *summary = [NSString stringWithFormat:@"%@ %@ · %@", title, PZFormatTempShort(avg), [NSString stringWithFormat:@"%ld", (long)count]];
            NSString *tooltip = [NSString stringWithFormat:@"%@ — %@", summary, PZLocFormat(isExpanded ? @"sensor.group.hide" : @"sensor.group.show", title)];
            [header configureTitle:title symbol:symbol color:color count:count avg:avg expanded:isExpanded tooltip:tooltip];
            y += headerH;
            if (!isExpanded) continue;
            for (NSDictionary *t in group) {
                if (rowIdx >= maxRows) break;
                double celsius = PZNum(t, @"celsius");
                NSString *name = PZSensorRowName(t);
                BOOL validTemp = PZValidHardwareTemp(celsius);
                PZAssignHidden(rowIcons[(NSUInteger)rowIdx], YES);
                NSTextField *nl = rowNames[(NSUInteger)rowIdx];
                PZAssignHidden(nl, NO);
                PZAssignFrame(nl, NSMakeRect(48, y, 210, 16));
                PZAssignText(nl, name);
                NSTextField *vl = rowVals[(NSUInteger)rowIdx];
                PZAssignHidden(vl, NO);
                PZAssignFrame(vl, NSMakeRect(262, y, 60, 16));
                PZAssignText(vl, PZFormatTempShort(celsius));
                PZTinyRingView *ring = rowRings[(NSUInteger)rowIdx];
                PZAssignHidden(ring, NO);
                PZAssignFrame(ring, NSMakeRect(340, y + 1.5, 14, 14));
                ring.progress = validTemp ? MAX(0.03, MIN(1.0, celsius / 100.0)) : 0.0;
                ring.accent = PZTemperatureRingColor(celsius);
                PZAssignA11yLabel(ring, name);
                PZAssignA11yValue(ring, validTemp ? PZFormatTemp(celsius, YES) : @"—");
                rowIdx++; visibleRowCount++; y += rowH;
            }
        }
        // Hide stale rows/headers from a previous layout without toggling the
        // currently visible ones hidden/visible on every tick.
        for (NSInteger i = rowIdx; i < maxRows; i++) {
            PZAssignHidden(rowNames[(NSUInteger)i], YES);
            PZAssignHidden(rowVals[(NSUInteger)i], YES);
            PZAssignHidden(rowRings[(NSUInteger)i], YES);
            PZAssignHidden(rowIcons[(NSUInteger)i], YES);
        }
        for (NSInteger c = 0; c < PZTempCategoryCount; c++) {
            if ((visibleHeaderMask & (1u << c)) == 0u) PZAssignHidden(categoryHeaders[(NSUInteger)c], YES);
        }
        BOOL hasTemps = headerCount > 0 || visibleRowCount > 0;
        CGFloat tempH = hasTemps ? (36.0 + (CGFloat)headerCount * headerH + (CGFloat)visibleRowCount * rowH) : 64.0;
        PZAssignFrame(tempCard, NSMakeRect(0, 0, 368, tempH));
        PZAssignHidden(emptyLabel, hasTemps);
        NSArray *fans = PZArr(s, @"fans");
        BOOL canControl = PZBool(s, @"can_control");
        CGFloat fy = tempH + 10.0;
        for (int i = 0; i < 2; i++) {
            PZCardView *card = fanCards[i];
            if (i < (int)fans.count && [fans[i] isKindOfClass:NSDictionary.class]) {
                NSDictionary *f = fans[i];
                PZAssignHidden(card, NO);
                PZAssignFrame(card, NSMakeRect(0, fy, 368, 118));
                fy += 126.0;
                double actual = PZNum(f, @"actual"), target = PZNum(f, @"target"), mn = PZNum(f, @"min"), mx = PZNum(f, @"max");
                PZAssignText(fanActualLabels[i], PZFormatRPM(actual));
                PZAssignText(fanSubLabels[i], [NSString stringWithFormat:@"%@ · %@", PZLocFormat(@"fan.target", (int)round(target)), PZLocFormat(@"fan.range", (int)round(mn), (int)round(mx))]);
                PZRangeBarView *bar = fanBars[i];
                bar.minValue = mn; bar.maxValue = mx; bar.actual = actual; bar.target = target;
                PZAssignA11yLabel(bar, PZLocFormat(@"fans", i + 1));
                PZAssignA11yValue(bar, @(actual));
                NSSegmentedControl *seg = fanControls[i];
                BOOL usable = canControl && mx > mn && mx > 0.0;
                if (seg.enabled != usable) seg.enabled = usable;
                CGFloat dim = usable ? 1.0 : 0.55;
                if (seg.alphaValue != dim) seg.alphaValue = dim;
                PZFanSlider *slider = fanSliders[i];
                BOOL dragging = slider.userDragging || (NSEvent.pressedMouseButtons & 1u) != 0u;
                double pct = dragging ? round(slider.doubleValue) : PZFanSliderPercent(target, mn, mx);
                if (!isfinite(pct) || pct < 20.0) pct = 20.0;
                if (pct > 100.0) pct = 100.0;
                if (slider.minValue != 20.0) slider.minValue = 20.0;
                if (slider.maxValue != 100.0) slider.maxValue = 100.0;
                if (!dragging && fabs(slider.doubleValue - pct) > 0.0005) slider.doubleValue = pct;
                if (slider.enabled != usable) slider.enabled = usable;
                if (slider.alphaValue != dim) slider.alphaValue = dim;
                NSTextField *pctLabel = fanPctLabels[i];
                BOOL manual = PZBool(f, @"manual");
                PZAssignText(pctLabel, usable ? ((manual || dragging) ? [NSString stringWithFormat:@"%.0f%%", pct] : PZLoc(@"fan.auto")) : @"—");
                PZAssignTextColor(pctLabel, usable ? NSColor.labelColor : PZTertiaryText());
            } else {
                PZAssignHidden(card, YES);
            }
        }
        PZAssignFrame(fanStatusLabel, NSMakeRect(12, fy + 4.0, 344, 14));
        NSString *fanKey = PZStr(s, @"status_key");
        PZAssignText(fanStatusLabel, fanKey.length > 0 ? PZLoc(fanKey) : @"");
        BOOL warn = [fanKey isEqualToString:@"fan.auth_needed"] || [fanKey isEqualToString:@"fan.write_failed"];
        BOOL ok = [fanKey isEqualToString:@"fan.ready"] || [fanKey isEqualToString:@"fan.updated"];
        PZAssignTextColor(fanStatusLabel, warn ? PZAccent(PZAccentTemperature) : (ok ? NSColor.systemGreenColor : PZSecondaryText()));
    };
    return page;
}
static PZPageView *PZBuildDetailedPower(PZApplyBlock *outApply) {
    PZPageView *page = [[PZPageView alloc] initWithFrame:NSMakeRect(0, 0, 368, 632)];
    NSMutableArray<NSView *> *content = [NSMutableArray array];
    PZCardView *top = [[PZCardView alloc] initWithFrame:NSMakeRect(0, 0, 368, 156)];
    [page addSubview:top]; [content addObject:top];
    PZRingView *ring = [[PZRingView alloc] initWithFrame:NSMakeRect(16, 28, 100, 100)];
    ring.ringWidth = 9.0; ring.valueFontSize = 19.0; ring.captionFontSize = 8.0;
    ring.captionText = PZLoc(@"power.chip"); ring.accent = PZAccent(PZAccentPower); ring.a11yTitle = PZLoc(@"power"); [top addSubview:ring];
    NSArray<NSString *> *rowKeys = @[@"cpu", @"gpu", @"ane", @"system", @"ram"];
    NSMutableArray<PZKeyValueRow *> *rows = [NSMutableArray array];
    for (int i = 0; i < 5; i++) {
        PZKeyValueRow *row = [[PZKeyValueRow alloc] initWithTitle:PZLoc(rowKeys[i]) value:@"—" valueWidth:100];
        row.frame = NSMakeRect(132, 14 + i * 24, 224, 20); [top addSubview:row]; [rows addObject:row];
    }
    PZCardView *clockCard = [[PZCardView alloc] initWithFrame:NSMakeRect(0, 164, 368, 112)];
    [page addSubview:clockCard]; [content addObject:clockCard];
    NSTextField *clockCap = PZCaptionLabel(PZLoc(@"power.clock"), nil);
    clockCap.frame = NSMakeRect(12, 8, 150, 14); [clockCard addSubview:clockCap];
    NSTextField *energyVal = PZAddRightLabel(clockCard, NSMakeRect(160, 8, 196, 14), @"", PZText(9.0, NSFontWeightMedium), PZSecondaryText());
    [clockCard addSubview:energyVal];
    NSArray<NSString *> *clockKeys = @[@"pcores", @"ecores", @"gpu"];
    NSMutableArray<NSTextField *> *clockVals = [NSMutableArray array];
    for (int i = 0; i < 3; i++) {
        CGFloat x = 12 + i * 118;
        PZAddLabel(clockCard, NSMakeRect(x, 32, 112, 15), PZLoc(clockKeys[i]), PZText(10.5, NSFontWeightMedium), PZSecondaryText());
        NSTextField *v = PZAddLabel(clockCard, NSMakeRect(x, 48, 112, 24), @"—", PZDigits(17.0, NSFontWeightSemibold), NSColor.labelColor);
        [clockVals addObject:v];
    }
    NSTextField *activityVal = PZAddLabel(clockCard, NSMakeRect(12, 84, 344, 16), @"", PZText(10.5, NSFontWeightRegular), PZTertiaryText());

    PZCardView *histCard = [[PZCardView alloc] initWithFrame:NSMakeRect(0, 284, 368, 170)];
    [page addSubview:histCard]; [content addObject:histCard];
    NSTextField *histCap = PZCaptionLabel(PZLoc(@"power.history"), nil);
    histCap.frame = NSMakeRect(12, 8, 280, 14); [histCard addSubview:histCap];
    NSTextField *histVal = PZAddRightLabel(histCard, NSMakeRect(280, 6, 76, 18), @"—", PZDigits(13.0, NSFontWeightSemibold), PZAccent(PZAccentPower));
    PZBarChartView *chart = [[PZBarChartView alloc] initWithFrame:NSMakeRect(12, 28, 344, 128)];
    chart.minScale = 1.0; chart.grid = YES; chart.color = PZAccent(PZAccentPower); chart.slotCount = 60; [histCard addSubview:chart];

    NSMutableArray<NSTextField *> *gridVals = PZAddMetricGrid(page, 462, 170, @"detail.cap.power", PZDetailFooterLabelKeys(9), 4);
    for (NSTextField *v in gridVals) { /* values updated in apply */ (void)v; }
    PZCardView *gridCard = (PZCardView *)gridVals.firstObject.superview;
    if (gridCard) { gridCard.hidden = YES; [content addObject:gridCard]; }

    PZUpsApplyBlock upsApply = nil;
    PZCardView *upsCard = PZBuildUpsCard(&upsApply);
    upsCard.frame = NSMakeRect(0, 462, 368, 170);
    [page addSubview:upsCard];

    NSView *empty = PZMakeEmptyState(NSMakeRect(0, 0, 368, 632), @"bolt.slash", PZLoc(@"power.unavailable"), PZLoc(@"power.empty.body"), @"");
    empty.hidden = YES; [page addSubview:empty];

    *outApply = ^(NSDictionary *snap) {
        NSDictionary *p = PZDict(snap, @"power");
        BOOL available = PZBool(p, @"available");
        BOOL upsPresent = PZBool(PZDict(snap, @"ups"), @"present");
        empty.hidden = available;
        for (NSView *v in content) v.hidden = !available;
        if (gridCard) gridCard.hidden = !available || upsPresent;
        upsCard.hidden = !upsPresent;
        if (upsPresent) upsApply(snap);
        if (!available) {
            NSString *statusKey = PZStr(p, @"status_key");
            NSString *subtitle = [statusKey isEqualToString:@"power.waiting"] || [statusKey isEqualToString:@"power.idle"]
                ? PZLoc(statusKey) : PZLoc(@"power.empty.body");
            for (NSView *v in empty.subviews) {
                if ([v isKindOfClass:NSTextField.class] && v.tag == 902) ((NSTextField *)v).stringValue = subtitle;
            }
            return;
        }
        double chip = PZNum(p, @"chip_mw");
        BOOL smcSource = [PZStr(p, @"source") isEqualToString:@"smc"];
        ring.captionText = smcSource ? PZLoc(@"detail.syspower") : PZLoc(@"power.chip");
        histCap.stringValue = smcSource ? PZLoc(@"power.system.history") : PZLoc(@"power.history");
        ring.progress = MIN(1.0, chip / 100000.0); ring.valueText = PZFormatWatts(chip);
        rows[0].valueLabel.stringValue = PZPowerValueText(p, @"cpu_mw");
        rows[1].valueLabel.stringValue = PZPowerValueText(p, @"gpu_mw");
        rows[2].valueLabel.stringValue = PZPowerValueText(p, @"ane_mw");
        rows[3].valueLabel.stringValue = PZPowerValueText(p, @"sys_mw");
        rows[4].valueLabel.stringValue = PZPowerValueText(p, @"ram_mw");
        clockVals[0].stringValue = smcSource ? @"—" : PZFormatFreq(PZNum(p, @"p_mhz"));
        clockVals[1].stringValue = smcSource ? @"—" : PZFormatFreq(PZNum(p, @"e_mhz"));
        clockVals[2].stringValue = smcSource ? @"—" : PZFormatFreq(PZNum(p, @"gpu_mhz"));
        activityVal.stringValue = smcSource ? @"" : [NSString stringWithFormat:@"%@ %@ · %@ %@", PZLoc(@"cpu.active"), PZFormatPercent(PZNum(p, @"cpu_active")), PZLoc(@"gpu.active"), PZFormatPercent(PZNum(p, @"gpu_active"))];
        BOOL lowPower = PZBool(PZDict(snap, @"battery"), @"low_power");
        energyVal.stringValue = [NSString stringWithFormat:@"%@: %@", PZLoc(@"battery.energy"), lowPower ? PZLoc(@"battery.energy.low") : PZLoc(@"battery.energy.auto")];
        energyVal.textColor = lowPower ? [NSColor systemOrangeColor] : PZSecondaryText();
        histVal.stringValue = PZFormatWatts(chip);
        [chart updateValues:PZArr(p, @"history") second:nil];
        PZApplyMetricValues(gridVals, PZDetailFooterValues(9, snap));
    };
    return page;
}

static PZPageView *PZBuildDetailedWeather(PZApplyBlock *outApply) {
    PZPageView *page = [[PZPageView alloc] initWithFrame:NSMakeRect(0, 0, 368, 632)];
    NSMutableArray<NSView *> *content = [NSMutableArray array];
    PZCardView *cur = [[PZCardView alloc] initWithFrame:NSMakeRect(0, 0, 368, 158)];
    [page addSubview:cur]; [content addObject:cur];
    NSTextField *curCap = PZCaptionLabel(PZLoc(@"weather"), nil);
    curCap.frame = NSMakeRect(12, 8, 200, 14); [cur addSubview:curCap];
    NSTextField *place = PZAddRightLabel(cur, NSMakeRect(200, 7, 156, 14), @"Budapest", PZText(10.0, NSFontWeightMedium), PZSecondaryText());
    NSImageView *icon = [[NSImageView alloc] initWithFrame:NSMakeRect(14, 32, 78, 78)];
    icon.imageScaling = NSImageScaleProportionallyUpOrDown; icon.imageAlignment = NSImageAlignCenter; [cur addSubview:icon];
    NSTextField *tempLabel = PZAddLabel(cur, NSMakeRect(104, 18, 250, 48), @"—", PZDigits(36.0, NSFontWeightSemibold), NSColor.labelColor);
    NSTextField *condLabel = PZAddLabel(cur, NSMakeRect(108, 68, 248, 20), @"", PZText(14.0, NSFontWeightMedium), NSColor.labelColor);
    NSTextField *feelsLabel = PZAddLabel(cur, NSMakeRect(108, 90, 248, 16), @"", PZText(11.0, NSFontWeightRegular), PZSecondaryText());
    NSTextField *hlLabel = PZAddLabel(cur, NSMakeRect(108, 108, 248, 16), @"", PZText(11.0, NSFontWeightRegular), PZSecondaryText());
    NSTextField *astroLine = PZAddLabel(cur, NSMakeRect(12, 132, 344, 18), @"", PZText(10.5, NSFontWeightMedium), PZSecondaryText());

    PZCardView *condCard = [[PZCardView alloc] initWithFrame:NSMakeRect(0, 166, 368, 112)];
    [page addSubview:condCard]; [content addObject:condCard];
    NSTextField *condCap = PZCaptionLabel(PZLoc(@"weather.conditions"), nil);
    condCap.frame = NSMakeRect(12, 6, 300, 14); [condCard addSubview:condCap];
    NSArray<NSString *> *condKeys = @[@"wind", @"humidity", @"weather.pressure", @"cloud.cover", @"precipitation", @"rain.chance"];
    NSMutableArray<NSTextField *> *condVals = [NSMutableArray array];
    for (int i = 0; i < 6; i++) {
        int col = i % 3, row = i / 3;
        CGFloat x = 12 + col * 120;
        CGFloat y = 26 + row * 42;
        PZAddLabel(condCard, NSMakeRect(x, y, 114, 11), [PZLoc(condKeys[i]) uppercaseString], PZText(8.5, NSFontWeightSemibold), PZTertiaryText());
        NSTextField *v = PZAddLabel(condCard, NSMakeRect(x, y + 12, 114, 18), @"—", PZDigits(12.5, NSFontWeightSemibold), NSColor.labelColor);
        [condVals addObject:v];
    }

    PZCardView *fc = [[PZCardView alloc] initWithFrame:NSMakeRect(0, 286, 368, 198)];
    [page addSubview:fc]; [content addObject:fc];
    NSTextField *fcCap = PZCaptionLabel(PZLoc(@"forecast"), nil);
    fcCap.frame = NSMakeRect(12, 8, 300, 14); [fc addSubview:fcCap];
    PZAddLabel(fc, NSMakeRect(12, 24, 200, 11), PZLoc(@"weather.next.hours"), PZText(8.5, NSFontWeightSemibold), PZTertiaryText());
    const CGFloat colW5 = 344.0 / 5.0;
    NSMutableArray<NSImageView *> *hourIcons = [NSMutableArray array];
    NSMutableArray<NSTextField *> *hourTimes = [NSMutableArray array], *hourTemps = [NSMutableArray array], *hourPrecips = [NSMutableArray array];
    for (int i = 0; i < 5; i++) {
        CGFloat x = 12 + i * colW5;
        NSImageView *iv = [[NSImageView alloc] initWithFrame:NSMakeRect(x + (colW5 - 24) / 2, 52, 24, 24)];
        iv.imageScaling = NSImageScaleProportionallyUpOrDown; iv.imageAlignment = NSImageAlignCenter; [fc addSubview:iv];
        NSTextField *t = PZAddLabel(fc, NSMakeRect(x, 38, colW5, 12), @"", PZText(9.5, NSFontWeightMedium), PZSecondaryText());
        t.alignment = NSTextAlignmentCenter;
        NSTextField *tv = PZAddLabel(fc, NSMakeRect(x, 76, colW5, 15), @"", PZDigits(12.0, NSFontWeightSemibold), NSColor.labelColor);
        tv.alignment = NSTextAlignmentCenter;
        NSTextField *pv = PZAddLabel(fc, NSMakeRect(x, 92, colW5, 11), @"", PZDigits(8.5, NSFontWeightRegular), PZAccent(PZAccentNetwork));
        pv.alignment = NSTextAlignmentCenter;
        [hourIcons addObject:iv]; [hourTimes addObject:t]; [hourTemps addObject:tv]; [hourPrecips addObject:pv];
    }
    PZHairlineView *sep = [[PZHairlineView alloc] initWithFrame:NSMakeRect(12, 108, 344, 1)]; [fc addSubview:sep];
    PZAddLabel(fc, NSMakeRect(12, 112, 200, 11), PZLoc(@"weather.next.days"), PZText(8.5, NSFontWeightSemibold), PZTertiaryText());
    const CGFloat colW4 = 344.0 / 4.0;
    NSMutableArray<NSImageView *> *dayIcons = [NSMutableArray array];
    NSMutableArray<NSTextField *> *dayNames = [NSMutableArray array], *dayTemps = [NSMutableArray array];
    for (int i = 0; i < 4; i++) {
        CGFloat x = 12 + i * colW4;
        NSTextField *d = PZAddLabel(fc, NSMakeRect(x, 126, colW4, 14), @"", PZText(10.0, NSFontWeightMedium), PZSecondaryText());
        d.alignment = NSTextAlignmentCenter;
        NSImageView *iv = [[NSImageView alloc] initWithFrame:NSMakeRect(x + (colW4 - 22) / 2, 142, 22, 22)];
        iv.imageScaling = NSImageScaleProportionallyUpOrDown; iv.imageAlignment = NSImageAlignCenter; [fc addSubview:iv];
        NSTextField *tv = PZAddLabel(fc, NSMakeRect(x, 166, colW4, 14), @"", PZDigits(10.5, NSFontWeightSemibold), NSColor.labelColor);
        tv.alignment = NSTextAlignmentCenter;
        [dayNames addObject:d]; [dayIcons addObject:iv]; [dayTemps addObject:tv];
    }

    NSMutableArray<NSTextField *> *gridVals = PZAddMetricGrid(page, 492, 140, @"detail.cap.weather", PZDetailFooterLabelKeys(10), 4);
    PZCardView *gridCard = (PZCardView *)gridVals.firstObject.superview;
    if (gridCard) [content addObject:gridCard];
    NSView *empty = PZMakeEmptyState(NSMakeRect(0, 0, 368, 632), @"cloud.slash", PZLoc(@"weather.unavailable"), @"", @"");
    empty.hidden = YES; [page addSubview:empty];

    *outApply = ^(NSDictionary *snap) {
        NSDictionary *w = PZDict(snap, @"weather");
        BOOL available = PZBool(w, @"available");
        empty.hidden = available;
        for (NSView *v in content) v.hidden = !available;
        if (!available) {
            NSString *statusKey = PZStr(w, @"status_key");
            for (NSView *v in empty.subviews) {
                if ([v isKindOfClass:NSTextField.class] && v.tag == 902) ((NSTextField *)v).stringValue = PZLoc(statusKey.length > 0 ? statusKey : @"weather.idle");
            }
            return;
        }
        int code = (int)PZNum(w, @"code");
        icon.image = PZSymbol(PZWeatherSymbolName(code), 54.0, NSFontWeightRegular);
        icon.contentTintColor = PZWeatherTint(code);
        tempLabel.stringValue = PZFormatTemp(PZNum(w, @"temp_c"), YES);
        condLabel.stringValue = PZLoc(PZWeatherKey(code));
        feelsLabel.stringValue = PZLocFormat(@"feels.like", PZFormatTemp(PZNum(w, @"feels_c"), YES));
        hlLabel.stringValue = PZLocFormat(@"high.low", PZFormatTemp(PZNum(w, @"high_c"), YES), PZFormatTemp(PZNum(w, @"low_c"), YES));
        NSString *locName = PZStr(w, @"location");
        place.stringValue = locName.length > 0 ? locName : @"Budapest";
        NSString *rise = PZStr(w, @"sunrise"), *set = PZStr(w, @"sunset");
        astroLine.stringValue = [NSString stringWithFormat:@"↑ %@   ↓ %@   ☾ %@ %@", rise.length > 0 ? rise : @"—", set.length > 0 ? set : @"—", PZLoc(PZStr(w, @"moon_phase_key")), PZFormatPercent(PZNum(w, @"moon_illum"))];
        condVals[0].stringValue = [NSString stringWithFormat:@"%.0f km/h %@", PZNum(w, @"wind_kmh"), PZCompass(PZNum(w, @"wind_deg"))];
        condVals[1].stringValue = PZFormatPercent(PZNum(w, @"humidity"));
        condVals[2].stringValue = [NSString stringWithFormat:@"%.0f hPa", PZNum(w, @"pressure_hpa")];
        condVals[3].stringValue = PZFormatPercent(PZNum(w, @"cloud_pct"));
        condVals[4].stringValue = [NSString stringWithFormat:@"%.1f mm", PZNum(w, @"precip_mm")];
        condVals[5].stringValue = PZFormatPercent(PZNum(w, @"precip_prob"));
        NSArray *hourly = PZArr(w, @"hourly");
        for (int i = 0; i < 5; i++) {
            BOOL show = i < (int)hourly.count && [hourly[i] isKindOfClass:NSDictionary.class];
            hourIcons[i].hidden = !show; hourTimes[i].hidden = !show; hourTemps[i].hidden = !show; hourPrecips[i].hidden = !show;
            if (!show) continue;
            NSDictionary *h = hourly[i];
            int hc = (int)PZNum(h, @"code");
            hourIcons[i].image = PZSymbol(PZWeatherSymbolName(hc), 18.0, NSFontWeightRegular);
            hourIcons[i].contentTintColor = PZWeatherTint(hc);
            hourTimes[i].stringValue = PZStr(h, @"time");
            hourTemps[i].stringValue = PZFormatTemp(PZNum(h, @"temp_c"), NO);
            double hp = PZNum(h, @"precip_prob");
            hourPrecips[i].stringValue = hp >= 5.0 ? [NSString stringWithFormat:@"☂ %.0f%%", hp] : @"";
        }
        NSArray *daily = PZArr(w, @"daily");
        NSDateFormatter *df = PZFormatterWithFormat(@"yyyy-MM-dd", PZLocale(), nil);
        NSDateFormatter *outFmt = PZFormatterWithTemplate(@"EEE", PZLocale(), nil);
        for (int i = 0; i < 4; i++) {
            BOOL show = i < (int)daily.count && [daily[i] isKindOfClass:NSDictionary.class];
            dayIcons[i].hidden = !show; dayNames[i].hidden = !show; dayTemps[i].hidden = !show;
            if (!show) continue;
            NSDictionary *d = daily[i];
            NSDate *date = [df dateFromString:PZStr(d, @"date")];
            dayNames[i].stringValue = date ? [outFmt stringFromDate:date] : PZStr(d, @"date");
            int dc = (int)PZNum(d, @"code");
            dayIcons[i].image = PZSymbol(PZWeatherSymbolName(dc), 17.0, NSFontWeightRegular);
            dayIcons[i].contentTintColor = PZWeatherTint(dc);
            dayTemps[i].stringValue = [NSString stringWithFormat:@"%@ / %@", PZFormatTemp(PZNum(d, @"high_c"), NO), PZFormatTemp(PZNum(d, @"low_c"), NO)];
        }
        PZApplyMetricValues(gridVals, PZDetailFooterValues(10, snap));
    };
    return page;
}

static PZPageView *PZBuildDetailedClock(PZApplyBlock *outApply) {
    PZPageView *page = [[PZPageView alloc] initWithFrame:NSMakeRect(0, 0, 368, 632)];
    PZCardView *timeCard = [[PZCardView alloc] initWithFrame:NSMakeRect(0, 0, 368, 156)];
    [page addSubview:timeCard];
    NSTextField *timeCap = PZCaptionLabel(PZLoc(@"date.time"), nil);
    timeCap.frame = NSMakeRect(12, 8, 300, 14); [timeCard addSubview:timeCap];
    NSTextField *timeVal = PZAddLabel(timeCard, NSMakeRect(12, 28, 344, 50), @"--:--:--", PZDigits(42.0, NSFontWeightSemibold), NSColor.labelColor);
    NSTextField *dateVal = PZAddLabel(timeCard, NSMakeRect(12, 84, 344, 22), @"", PZText(14.5, NSFontWeightRegular), PZSecondaryText());
    NSTextField *tzVal = PZAddLabel(timeCard, NSMakeRect(12, 116, 344, 16), @"", PZText(10.5, NSFontWeightRegular), PZTertiaryText());
    NSTextField *sunVal = PZAddLabel(timeCard, NSMakeRect(12, 136, 344, 14), @"", PZDigits(9.5, NSFontWeightRegular), PZTertiaryText());

    PZCardView *worldCard = [[PZCardView alloc] initWithFrame:NSMakeRect(0, 164, 368, 180)];
    [page addSubview:worldCard];
    NSTextField *worldCap = PZCaptionLabel(PZLoc(@"world.clocks"), nil);
    worldCap.frame = NSMakeRect(12, 8, 300, 14); [worldCard addSubview:worldCap];
    NSArray<NSString *> *cityKeys = @[@"city.london", @"city.newyork", @"city.losangeles", @"city.tokyo", @"city.sydney"];
    NSMutableArray<NSTextField *> *cityNames = [NSMutableArray array], *cityTimes = [NSMutableArray array];
    for (int i = 0; i < 5; i++) {
        CGFloat y = 34 + i * 27;
        NSTextField *n = PZAddLabel(worldCard, NSMakeRect(12, y, 200, 18), PZLoc(cityKeys[i]), PZText(12.5, NSFontWeightMedium), NSColor.labelColor);
        NSTextField *t = PZAddRightLabel(worldCard, NSMakeRect(204, y, 152, 18), @"—", PZDigits(13.5, NSFontWeightMedium), PZSecondaryText());
        [cityNames addObject:n]; [cityTimes addObject:t];
    }

    PZCardView *calCard = [[PZCardView alloc] initWithFrame:NSMakeRect(0, 352, 368, 152)];
    [page addSubview:calCard];
    PZCalendarView *calView = [[PZCalendarView alloc] initWithFrame:NSMakeRect(12, 8, 344, 136)];
    [calCard addSubview:calView];

    NSMutableArray<NSTextField *> *gridVals = PZAddMetricGrid(page, 512, 120, @"detail.cap.clock", PZDetailFooterLabelKeys(11), 4);
    (void)cityNames;

    *outApply = ^(NSDictionary *snap) {
        NSDate *now = [NSDate date];
        NSLocale *locale = PZLocale();
        NSDateFormatter *tf = PZFormatterWithFormat(@"HH:mm:ss", locale, nil);
        timeVal.stringValue = [tf stringFromDate:now];
        NSDateFormatter *df = PZFormatterWithTemplate(@"EEEE d MMMM yyyy", locale, nil);
        dateVal.stringValue = [df stringFromDate:now];
        NSTimeZone *local = [NSTimeZone localTimeZone];
        NSInteger offMin = [local secondsFromGMTForDate:now] / 60;
        tzVal.stringValue = [NSString stringWithFormat:@"%@ · %@ · UTC%@%02ld:%02ld", local.name, [local abbreviationForDate:now] ?: @"", offMin >= 0 ? @"+" : @"-", (long)labs(offMin) / 60, (long)labs(offMin) % 60];
        NSCalendar *cal = PZGregorianCalendar(locale);
        sunVal.stringValue = [NSString stringWithFormat:@"%@: %ld", PZLoc(@"detail.dayyear"), (long)[cal ordinalityOfUnit:NSCalendarUnitDay inUnit:NSCalendarUnitYear forDate:now]];
        NSArray<NSString *> *zones = @[@"Europe/London", @"America/New_York", @"America/Los_Angeles", @"Asia/Tokyo", @"Australia/Sydney"];
        for (int i = 0; i < 5; i++) {
            NSTimeZone *tz = [NSTimeZone timeZoneWithName:zones[i]] ?: local;
            NSDateFormatter *wf = PZFormatterWithTemplate(@"EEE HH:mm", locale, tz);
            cityTimes[i].stringValue = [wf stringFromDate:now];
        }
        calView.date = now;
        PZApplyMetricValues(gridVals, PZDetailFooterValues(11, snap));
    };
    return page;
}

static PZPageView *PZBuildDetailedRules(PZApplyBlock *outApply, id target) {
    PZPageView *page = [[PZPageView alloc] initWithFrame:NSMakeRect(0, 0, 368, 632)];
    PZCardView *intro = [[PZCardView alloc] initWithFrame:NSMakeRect(0, 0, 368, 72)];
    [page addSubview:intro];
    NSTextField *cap = PZCaptionLabel(PZLoc(@"alerts.rules"), nil);
    cap.frame = NSMakeRect(12, 7, 300, 14); [intro addSubview:cap];
    NSTextField *sub = PZAddLabel(intro, NSMakeRect(12, 25, 344, 38), PZLoc(@"alerts.sub"), PZText(10.5, NSFontWeightRegular), PZSecondaryText());
    sub.maximumNumberOfLines = 2; sub.lineBreakMode = NSLineBreakByWordWrapping;

    PZCardView *list = [[PZCardView alloc] initWithFrame:NSMakeRect(0, 80, 368, 420)];
    [page addSubview:list];
    NSArray<NSString *> *nameKeys = @[@"rule.cpu", @"rule.memory", @"rule.disk", @"rule.battery", @"rule.temperature"];
    NSArray<NSString *> *descKeys = @[@"rule.cpu.desc", @"rule.memory.desc", @"rule.disk.desc", @"rule.battery.desc", @"rule.temperature.desc"];
    NSMutableArray<NSTextField *> *nameLabels = [NSMutableArray array], *descLabels = [NSMutableArray array];
    NSMutableArray<NSTextField *> *valueLabels = [NSMutableArray array], *statusLabels = [NSMutableArray array];
    NSMutableArray<NSButton *> *toggleButtons = [NSMutableArray array];
    for (int i = 0; i < 5; i++) {
        CGFloat y = 6 + i * 82;
        NSButton *toggle = [NSButton checkboxWithTitle:@"" target:target action:@selector(toggleRuleButton:)];
        toggle.frame = NSMakeRect(12, y + 1, 18, 18); toggle.controlSize = NSControlSizeSmall; toggle.tag = i + 1;
        toggle.state = NSControlStateValueOn; toggle.toolTip = PZLoc(@"rule.toggle.hint"); toggle.accessibilityLabel = PZLoc(nameKeys[i]);
        [list addSubview:toggle]; [toggleButtons addObject:toggle];
        NSTextField *name = PZAddLabel(list, NSMakeRect(34, y, 186, 18), PZLoc(nameKeys[i]), PZText(12.5, NSFontWeightSemibold), NSColor.labelColor);
        [nameLabels addObject:name];
        NSTextField *d = PZAddLabel(list, NSMakeRect(34, y + 20, 186, 32), PZLoc(descKeys[i]), PZText(10.0, NSFontWeightRegular), PZSecondaryText());
        d.maximumNumberOfLines = 2; d.lineBreakMode = NSLineBreakByWordWrapping; [descLabels addObject:d];
        NSTextField *v = PZAddRightLabel(list, NSMakeRect(226, y - 2, 128, 26), @"—", PZDigits(19.0, NSFontWeightSemibold), NSColor.labelColor);
        NSTextField *s = PZAddRightLabel(list, NSMakeRect(226, y + 25, 128, 16), PZLoc(@"rule.ok"), PZText(10.5, NSFontWeightSemibold), PZSecondaryText());
        [valueLabels addObject:v]; [statusLabels addObject:s];
        if (i < 4) {
            PZHairlineView *line = [[PZHairlineView alloc] initWithFrame:NSMakeRect(12, y + 76, 344, 1)];
            [list addSubview:line];
        }
    }
    NSMutableArray<NSTextField *> *gridVals = PZAddMetricGrid(page, 508, 124, @"detail.cap.rules", PZDetailFooterLabelKeys(12), 4);
    (void)nameLabels;

    *outApply = ^(NSDictionary *snap) {
        NSArray *rules = PZArr(snap, @"rules");
        BOOL batteryPresent = PZBool(PZDict(snap, @"battery"), @"present");
        for (NSDictionary *r in rules) {
            if (![r isKindOfClass:NSDictionary.class]) continue;
            int kind = (int)PZNum(r, @"kind");
            if (kind < 1 || kind > 5) continue;
            double v = PZNum(r, @"value");
            BOOL active = PZBool(r, @"active");
            id enabledValue = r[@"enabled"];
            BOOL enabled = [enabledValue isKindOfClass:NSNumber.class] ? [enabledValue boolValue] : YES;
            NSString *vt = @"—";
            switch (kind) {
                case 1: vt = PZFormatPercent(v); break;
                case 2: { int p = (int)v; vt = PZLoc(p >= 4 ? @"pressure.critical" : (p >= 2 ? @"pressure.warning" : @"pressure.normal")); break; }
                case 3: vt = PZLocFormat(@"rule.value.free", PZFormatPercent(v)); break;
                case 4: vt = batteryPresent ? PZFormatPercent(v) : @"—"; break;
                case 5: vt = v > 0.0 ? PZFormatTemp(v, YES) : @"—"; break;
                default: break;
            }
            NSTextField *nl = nameLabels[kind - 1], *dl = descLabels[kind - 1], *vl = valueLabels[kind - 1], *sl = statusLabels[kind - 1];
            NSButton *tb = toggleButtons[kind - 1];
            tb.state = enabled ? NSControlStateValueOn : NSControlStateValueOff;
            vl.stringValue = vt;
            if (!enabled) sl.stringValue = PZLoc(@"rule.off");
            else sl.stringValue = active ? PZLoc(@"rule.active") : PZLoc(@"rule.ok");
            BOOL alerting = enabled && active;
            nl.textColor = enabled ? NSColor.labelColor : PZSecondaryText();
            dl.textColor = enabled ? PZSecondaryText() : PZTertiaryText();
            vl.textColor = alerting ? PZAccent(PZAccentTemperature) : (enabled ? NSColor.labelColor : PZSecondaryText());
            sl.textColor = alerting ? PZAccent(PZAccentTemperature) : (enabled ? PZSecondaryText() : PZTertiaryText());
            double threshold = PZNum(r, @"threshold");
            unsigned long long hold = (unsigned long long)PZNum(r, @"hold_s");
            NSString *desc = @"";
            switch (kind) {
                case 1: desc = PZLocFormat(@"rule.cpu.desc.fmt", PZFormatPercent(threshold), hold); break;
                case 2: desc = PZLocFormat(@"rule.mem.desc.fmt", hold); break;
                case 3: desc = PZLocFormat(@"rule.disk.desc.fmt", PZFormatPercent(threshold), hold); break;
                case 4: desc = PZLocFormat(@"rule.bat.desc.fmt", PZFormatPercent(threshold), hold); break;
                case 5: desc = PZLocFormat(@"rule.temp.desc.fmt", PZFormatTemp(threshold, YES), hold); break;
                default: break;
            }
            dl.stringValue = desc;
            if (kind == 1 && rules.count > 0) {
                double coolS = PZNum(rules[0], @"cooldown_s");
                sub.stringValue = PZLocFormat(@"alerts.sub.fmt", [NSString stringWithFormat:@"%ld", (long)llround(coolS / 60.0)]);
            }
        }
        if (rules.count == 0) sub.stringValue = PZLoc(@"alerts.sub");
        PZApplyMetricValues(gridVals, PZDetailFooterValues(12, snap));
    };
    return page;
}

static NSArray<NSString *> *PZTabSymbols(void) {
    return @[@"square.grid.2x2", @"rectangle.stack", @"cpu", @"memorychip", @"internaldrive", @"network", @"display", @"battery.100", @"thermometer.medium", @"bolt.fill", @"cloud.sun.fill", @"clock", @"bell.badge"];
}

static NSArray<NSString *> *PZTabKeys(void) {
    return @[@"overview", @"dashboard", @"cpu", @"memory", @"disk", @"network", @"gpu", @"battery", @"sensors", @"power", @"weather", @"clock", @"rules"];
}

#pragma mark - Controller

static volatile sig_atomic_t pz_terminate_requested = 0;
static void PZSignalHandler(int sig) { (void)sig; pz_terminate_requested = 1; }

@interface PZRootView : NSView
@end
@implementation PZRootView
- (BOOL)isFlipped { return YES; }
@end

@interface PZBackdropView : NSView
@property (nonatomic) BOOL dark;
@end
@implementation PZBackdropView
- (void)drawRect:(NSRect)dirtyRect {
    (void)dirtyRect;
    NSRect r = NSInsetRect(self.bounds, 1, 1);
    NSBezierPath *p = [NSBezierPath bezierPathWithRoundedRect:r xRadius:18 yRadius:18];
    NSColor *bg = self.dark ? PZRGB(0.10, 0.10, 0.115, 1.0) : PZRGB(0.955, 0.955, 0.97, 1.0);
    [bg setFill];
    [p fill];
    NSColor *border = self.dark ? PZRGB(1, 1, 1, 0.11) : PZRGB(0, 0, 0, 0.10);
    [border setStroke];
    p.lineWidth = 1.0;
    [p stroke];
}
@end

static BOOL PZReduceMotionEnabled(void) {
    return [NSWorkspace sharedWorkspace].accessibilityDisplayShouldReduceMotion;
}

static CAMediaTimingFunction *PZEaseOutTiming(void) {
    static CAMediaTimingFunction *fn = nil;
    static dispatch_once_t once;
    dispatch_once(&once, ^{
        // Strong ease-out: cubic-bezier(0.23, 1, 0.32, 1).
        fn = [CAMediaTimingFunction functionWithControlPoints:0.23f :1.0f :0.32f :1.0f];
    });
    return fn;
}

@interface PZPanel : NSPanel
@end
@implementation PZPanel
- (BOOL)canBecomeKeyWindow { return YES; }
- (BOOL)canBecomeMainWindow { return NO; }
@end

#define PZ_WAKE_EVENT_SUBTYPE ((short)0x574B)

static NSString *PZEmbeddedChangelog(void) {
    if (PZIsHungarian()) {
        return @"## Prism 1.7.7\n"
               "- Blood 0.0.30 toolchain: a build script, dokumentáció és a kiadás is 0.0.30-ra állt át; forráskód-migráció nem kellett (a rewrite 0 fájlt érintett), a bináris ~10%-kal kisebb, mindkét szelet macOS 15.0-t céloz.\n"
               "- Teljes kódellenőrzés és hibajavítások: időjárás hiba/üres válasz elutasítása, egyedi koordináta-validálás és geocode-gyorsítótár; split HTTP/TIME és EOF-kezelés a próbáknál; SMC PD0R fallback és placeholder mag-hőmérséklet javítás; IOReport E-core/DVFS, újrapróbálkozó inicializálás és macOS 27+ CLPC; 32 kötetes, PATH_MAX kulcsú, 15 s-os szabadhely-gyorsítótár, hálózati kötetek statfs-sel; link-local IPv4 háttérbe szorítása; CFString NUL-lezárás; fanhelper v4 biztonságosabb lock/socket létrehozással, signal-takarítással és root-only CLI-vel; UI wake-esemény, nyitási animáció/resize, elavult érzékelő-ikon, üres akkumulátor-kártyák, Retina skálázás, formatter/ikon cache és retain cycle-ok javítása; Blood induló időbélyegek, hiba utáni rate-baseline, fan státusz helyreállítás, szabály-validálás, snapshot-paritás és 16k folyamat-korlát.\n"
               "- Gyorsabb zárt/nyitott útvonal: a zárt gyűjtő kihagyja a csak oldalakhoz kellő köteteket/magokat/swapot/top folyamatokat; a szabálykonfiguráció cache-elt, a szabály-státuszok csak teljes snapshothoz készülnek; a zárt SMC-olvasás előre, háttérszálon fut a 10 s-os frissítés előtt; a szabadhely 15 s-os cache-t használ; a snapshot-építés kevesebb clone-tallal jár. Ugyanazon gépen, azonos sessionben zárt paneles A/B mérés (2×18 s, 5 s bemelegítés): 1.7.7 1,74% átlagos CPU a 1.7.6 2,48%-a helyett, p95 2,10% vs 5,76%, footprint 69,0 MB vs 74,3 MB; ellenőrzött nyitott Érzékelők futásban 2,04% CPU / p95 3,21% volt, és egy 5 s-os sample nem mutatott főszálas SMC hőmérséklet/energia olvasást, CFURL lekérést vagy status-item replicant frissítést.\n"
               "- Tesztek: 54 Blood egységteszt és 43 natív önellenőrzés arm64 és x86_64 futtatáson.\n\n"
        @"## Prism 1.7.6\n"
               "- Javítva (#13): a ventilátor-csúszka egyedi, összevont egérmozgás-követéssel a legfrissebb mutatópozícióra ugrik, megtartva a fogási eltolást és a 20–100% biztonsági határt; a főszál késése után nem halad végig az elavult eseményeken, elengedés után pedig a jelentett SMC-célra áll be.\n"
               "- Javítva (#13): nyitott felületen az SMC hőmérséklet-összegzés, a részletes érzékelősorok és az SMC energiasínek háttérszálon frissülnek, a főszál gyorsítótárból olvassa őket; a zárt 10 s-os SMC ütem és a nyitott 1 Hz-es hőmérsékletfrissítés megmarad. Az Érzékelők oldal csak a változott sorokat/értékeket frissíti, az SF Symbol képek gyorsítótárazottak; nyitott panel/hover kártya/akkumulátor-jelentés mellett a menüsáv ikon nem rajzolódik újra másodpercenként, záráskor azonnal frissül.\n"
               "- Javítva (#13): a szabad hely a Finder/macOS értékét követi (`kCFURLVolumeAvailableCapacityForImportantUsageKey`), 0 érték esetén (pl. SMB, exFAT) `statfs` fallbackkel; a kötetenkénti lekérés 5 s-os gyorsítótárral és háttérszálas frissítéssel fut, így a főszál nem akad meg a CacheDelete/CFURL híváson.\n"
               "- Tesztek: 52 Blood egységteszt és 43 natív önellenőrzés arm64 és x86_64 futtatáson.\n\n"
        @"## Prism 1.7.5\n"
               "- Javítva: a ventilátor-csúszka húzása közben a képernyőfrissítés többé nem írja vissza a lemaradó SMC-célértéket a csúszkára, és a húzás nem kerekíti egész százalékra a csúszka pozícióját. A fogantyú simán követi a mutatót, a százalékfelirat élőben frissül, elengedés után pedig beáll a jelentett célértékre.\n"
               "- Tesztek: 52 Blood egységteszt és 41 natív önellenőrzés arm64 és x86_64 futtatáson.\n\n"
        @"## Prism 1.7.4\n"
               "- A menüsáv PWR modulja mostantól a rendszer teljes fogyasztását (System) mutatja a chip teljesítménye helyett; a Power oldal köre továbbra is a chip teljesítményt mutatja. A kompakt státusz snapshot is hordozza a sys_mw értéket.\n"
               "- Az Energiamód (Automatikus / Energiatakarékos) mostantól a Power oldal CLOCK & ACTIVITY kártyájának fejlécében is látszik, asztali Macen is, ahol nincs akkumulátor; a low_power állapot akkor is begyűjtésre kerül, ha nincs akkumulátor.\n"
               "- A README megkapta a BloodPkg jelvényt (PR #11).\n"
               "- Tesztek: 52 Blood egységteszt és 41 natív önellenőrzés arm64 és x86_64 futtatáson.\n\n"
        @"## Prism 1.7.3\n"
               "- Precíz ventilátor-csúszka: a kézi fordulatszám 20–100% között, 1%-os pontossággal állítható minden ventilátorhoz, a megszokott Auto / Halk / Közepes / Max gombok megtartásával. A biztonsági alsó határ 20% (a Halk preset szintje), és három rétegben érvényesül: a csúszka, a Blood motor és az SMC/helper írási clamp.\n"
               "- Javítva: nyitott panelen a hőmérséklet-oldal mostantól ismét 1 Hz-en frissül (SMC hőmérsékletek, sorok és ventilátorok); zárt panelen marad a 10 s-os kímélő ütem. A nyitott felületű SMC-frissítés gyorsítótárazott SMC-kulcsmetaadatokat használ.\n"
               "- Tesztek: 51 Blood egységteszt és 41 natív önellenőrzés arm64 és x86_64 futtatáson.\n\n"
        @"## Prism 1.7.2\n"
               "- Javítva: a GPU hőmérséklet a natív IOReport-váltás után -1,0 °C-ot mutatott. A közvetlen SMC GPU-átlag mostantól betölti a GPU hőmérséklet mezőt, a hiányzó vagy parkolt sentinel értékeket (-1, negatív, 0) pedig minden snapshot- és UI-útvonal elutasítja, így elérhetetlen érzékelőnél „—” látszik.\n"
               "- Javítva: az USB-SATA külső SSD-k eltűntek az Érzékelők listájáról, ha a USB-híd nem adott Medium Type értéket. A külső SMART-képes (ATA vagy NVMe) meghajtók üres Medium Type mellett is bekerülnek, a meglévő ATA 194/190 és NVMe SMART olvasással.\n"
               "- Tesztek: 50 Blood egységteszt és 41 natív önellenőrzés arm64 és x86_64 futtatáson.\n\n"
        @"## Prism 1.7.1\n"
               "- Bughunt és további optimalizálás: a menüsáv címke/grafikon kapcsolói azonnal újrarajzolják a kapszulát; a hover kártya, a panel és az akkumulátor-jelentés nyitása/zárása azonnal értesíti a magot és frissíti az adatokat; az SMC hőmérséklet-átlag súlyozva követi az összes élő érzékelőt; az alkalmazás változásnaplója minden verziót mutat; az SMC-alapú energiaelőzmény nem nullázódik; a Névjegy és az üres Energia oldal állapotszövege pontos.\n"
               "- Teljesítmény: 1 s alapértelmezett hover-fallback (60 ms a státuszelem közelében), gyorsítótárazott szövegszélességek a menüsáv képéhez, az ismételt induló SMC-olvasás eltávolítva.\n"
               "- Benchmark (M4 Max, macOS 27.4): 1,44% átlagos CPU zárt panellel (1.6.0: 2,49%), 7,8 wakeup/s (1.6.0: 22,7), ~55 MB footprint, 0 gyermekfolyamat.\n"
               "- Tesztek: 48 Blood egységteszt és 41 natív önellenőrzés arm64 és x86_64 futtatáson.\n\n"
        @"## Prism 1.7.0\n"
               "- Natív energia-mintavétel: nincs külső segédprogram vagy gyermekfolyamat. A CPU/GPU/ANE/DRAM/DCS/csomag teljesítmény, a P/E/GPU órajelek és a CPU/GPU aktivitás folyamaton belül, IOReporton keresztül olvasódik (macOS 27 AppleCLPC energiaszámlálókkal és SMC fallbackkel).\n"
               "- Sokkal alacsonyabb idle CPU: zárt panel, hover kártya és akkumulátor-jelentés mellett csak egy kompakt menüsáv-snapshot megy másodpercenként; a részletes oldalgyűjtők és háttérpróbák igény szerint, nyitáskor azonnal frissülnek, a fő grafikonok előzménye folyamatos marad. A hover időzítő csak a státuszelem közelében gyors, az SMC hőmérséklet-összegzés élő, reprezentatív kulcskészletet olvas, a menüsáv képe pedig frissítésenként egyszer készül el.\n"
               "- Az SMC hőmérséklet-összegzés figyelmen kívül hagyja a parkolt sentinel értékeket, így a CPU átlaghőmérséklet pontos.\n"
               "- Tesztek: 48 Blood egységteszt és 41 natív önellenőrzés arm64 és x86_64 futtatáson.\n\n"
        @"## Prism 1.6.0\n"
               "- Gyorsabb mag, 10 másodperces fagyás nélkül: egyetlen KERN_PROC_ALL folyamatlista + PID-enkénti taskinfo (~0,4 ms a ~20 ms helyett), gyorsítótárazott top-5 folyamat sorok, gyorsítótárazott SystemConfiguration interfész/VPN metaadatok (5 percenként vagy új adapter/VPN megjelenésekor frissülnek) és gyorsítótárazott interfész index→név térkép. Az alapjárati CPU az M4 Max tesztgépen ~2,1%-os átlagra csökken.\n"
               "- NVMe SSD állapot a Lemez oldalon: hátralévő élettartam, használat %, TB írás/olvasás, valamint tartalék/kritikus figyelmeztetés a tooltipben belső és külső NVMe meghajtókhoz.\n"
               "- A tároló méretek decimális egységben (Finder/diskutil szerint), a rendszerkötet százaléka APFS konténerként jelölve; az Energia oldalról eltűnt a duplikált All sor, helyette RAM/Chip power; a Légáram Mac mini típusokon Ta0p-ra esik vissza, ha nincs külön légáram-érzékelő.\n"
               "- Alvási idő az üzemidő mellett a hover kártyán, Overview, Dashboard és About nézetben; a hover kártya zárva marad, ha a menüsáv-elem a túlcsordulásba kerül.\n"
               "- Javítások: a frissítésellenőrzés a teljes GitHub válaszra vár és hiba után újrapróbál; a SMART állapot a teljes sorra vár; könnyebb hover időzítő és állapotsáv akadálymentességi frissítés.\n\n"
        @"## Prism 1.5.0\n"
               "- Csoportos, összecsukható hőmérséklet-lista: a Részletes Érzékelők oldalon a sorok CPU, GPU, Tároló, Memória, Wi-Fi, Légáram, Akkumulátor és Egyéb kategóriákba rendeződnek színes SF Symbol ikonokkal. A többérzékelős csoportok (pl. 16 CPU-mag vagy Apple SSD + külső SSD-k) alapból egyetlen összegző sorrá csukódnak össze darabszámmal, átlaghőmérséklettel és ring-mérővel; a fejlécre kattintva nyithatók/csukhatók a behúzott sorok, a választás megjegyződik, a panel pedig élőben átméreteződik.\n"
               "- Külső SMART SSD-k hőmérséklete: a lista külön sort ad minden külső, SMART-képes SSD-hez (USB/Thunderbolt ATA SMART-híd, pl. Samsung T5 és külső NVMe) közvetlen IOKit ATA/NVMe olvasással, `smartctl` és segédfolyamat nélkül.\n"
               "- Dinamikus, ellenállóbb mag-hőmérsékletek: a sorok a Mac által jelentett logikai P/E magok számát követik (legfeljebb 64 sor), a megosztott érzékelőket szétosztva a magok között; az M4 P-magok átmeneti SMC-„parkolt” értékei mellett a sor megtartja az utolsó jó értéket és 1 másodperc múlva újrapróbál.\n"
               "- Akkumulátor-jelentés ablak: az Akkumulátor oldal kártyájára (vagy info ikonjára) kattintva élő jelentés nyílik töltöttségről, teljes és tervezési kapacitásról, ciklusokról, állapotról, egészségről, feszültségről, áramról, teljesítményről, hőmérsékletről, időről, sorozatszámról, gyártási dátumról, vezérlőről és az adapter adatairól.\n"
               "- Hálózati interfészek listája: a Hálózat oldal új INTERFÉSZEK kártyán sorolja fel az aktív adaptereket (Ethernet, Wi-Fi, USB LAN, Thunderbolt Bridge, aktív VPN-ek, pl. Tailscale) barátságos SystemConfiguration névvel, BSD-névvel és elsődleges IPv4/IPv6 címmel, folyamaton belül, 10 másodpercenként.\n"
               "- UPS támogatás az Energia oldalon: az IOPowerSources által jelentett USB/HID UPS eszközök külön UPS-kártyán jelennek meg eszköznévvel, hálózati feszültséggel, töltöttségi sávval, állapottal, hátralévő idővel, árammal és a Mac DC-in/adapter értékeivel.\n"
               "- Rugalmas panelablak: a panel a menüsáv alatt horgonyozva az aktuális oldal tartalmához igazodva növekszik, amíg ki tud férni a képernyőre, és csak azon túl görgethető; a Lemez oldal minden felcsatolt kötete (legfeljebb 32) egy listában látszik, az aktívitás és a részletek alatta kapnak helyet.\n"
               "- Gyors felületi animációk: a fő panel 180 ms alatt úszik be 6 px-t a menüsáv alól (zárás 120 ms), a hover kártya 140 ms alatt jelenik meg (zárás 100 ms), az oldalváltás 140 ms-os áttűnés erős ease-out görbével; a Csökkentett mozgás megtartja az áttűnéseket, de elhagyja az elmozdulást.\n"
               "- Beragadó tooltip javítva: eltávolítottuk a dinamikusan átírt natív állapotsáv-tooltipet, amely a mutatót követve beragadhatott; a részletes kiolvasás továbbra is a hover kártya, az akadálymentes címke pedig az élő összefoglalót adja.\n\n"
               "## Prism 1.4.1\n"
               "- Panel-pozíció javítva: a fő panel és a hover kártya mostantól a kattintás helyéhez és a mutatót tartalmazó képernyő menüsávjához igazodik, így széles kapszula vagy több kijelző esetén sem csúszik a képernyő szélére.\n\n"
               "## Prism 1.4.0\n"
               "- Tároló: a Lemez oldal minden felcsatolt kötetet felsorol (rendszer, külső SSD/HDD/NVMe, hálózati/NAS) használati sávval, szabad hellyel és típussal; alatta az olvasási/írási aktivitás és a S.M.A.R.T. részletek.\n\n"
               "## Prism 1.3.0\n"
               "- Érzékelők: a Részletes Érzékelők oldal névvel ellátott hőmérséklet-sorokat mutat mini ring-mérőkkel — CPU E/P-magok, Grafika, Apple SSD, Légáram, Memória, Wi-Fi és Akkumulátor, ha a hardver kínálja —, valamint kompakt ventilátorvezérlést.\n\n"
               "## Prism 1.2.0\n"
               "- Menüsáv-témák a Beállítások → Megjelenés alatt: Glass, OLED (feketébe olvadó, majdnem fekete kapszula), Grafit és Keret nélküli.\n"
               "- A témák azonnal újrarajzolják a kapszulát, és minden modul-, címke- és grafikonkombinációval működnek.\n\n"
               "## Prism 1.1.2\n"
               "- Ventilátorvezérlés javítva M4 Macen: a helper mindkét módkulcsot (F0Md/F0md) felismeri, perzisztens root daemonként fut nyitott SMC-kapcsolattal és felhasználói socketon, elvégzi az Ftst nyitást/lekérdezést, kilépéskor vagy megszakadáskor pedig automatikus módba állít vissza. A sikeres állapot zöld.\n"
               "- Az energiaadatok alapból működnek: a beépített Apple Silicon energiaszolgáltató (MIT) adja a CPU/GPU/ANE/RAM energiát, a P/E/GPU órajeleket és aktivitást Homebrew nélkül; az SMC fallback a PZD1..PZD9 DRAM síneket és a PD0R DC-in értéket olvassa.\n\n"
               "## Prism 1.1.1\n"
               "- Ventilátorvezérlés: egyszeri rendszergazdai engedélyezéssel települő helper (setuid root) végzi az Apple Silicon SMC-írásokat, így a Max/Balanced/Auto váltás működik; a részletes Érzékelők oldal mutatja a ventilátorvezérlés állapotát.\n"
               "- Stabilabb ventilátor-olvasás (újrapróbálás) és hibaüzenet megszakított engedélyezés esetén.\n\n"
               "## Prism 1.1.0\n"
               "- Testreszabható menüsáv-kapszula akár 8 modullal (CPU, memória, lemez, hálózat, hőmérséklet, GPU, akkumulátor, energia), címke/grafikon kapcsolókkal.\n"
               "- Részletes és Minimalista felület: minden oldal gazdag, hover-kártya stílusú nézetet kap alapértelmezésként; a Beállítások → Részletesség vált.\n"
               "- Liquid Glass hover kártya és frissítésablak.\n"
               "- Akkumulátor: macOS 27 BatteryData health javítás, töltés/health ringek, állapot szerinti színek, teljesítmény, hőmérséklet és kapacitás.\n"
               "- Szabályok: minden értesítési szabály külön ki- és bekapcsolható.\n"
               "- Oldalak elrejtése; rejtett időjárás/hálózat/lemez/akku háttérpróbák leállítása.\n"
               "- Egyéni időjárás-hely városnévből vagy koordinátákból.\n"
               "- Közvetlen SMC-hőmérsékletek, 9 szenzor és SMC energia/feszültség/áram sínek; az energia-kiegészítő opcionális.\n"
               "- Beépített frissítésellenőrzés (automatikus 24 óránként), letöltési lehetőséggel és változásnaplóval.\n"
               "- Ko-fi támogatási link a Beállításokban.\n\n"
               "## Prism 1.0.0\n"
               "- Első nyilvános kiadás: 13 oldal, valós előzménygrafikonok, iStat-stílusú hover kártya, Liquid Glass panel és univerzális arm64 + x86_64 build.\n";
    }
        return @"## Prism 1.7.7\n"
               "- Blood 0.0.30 toolchain: build script, docs and release now pin 0.0.30; no source migration was needed (rewrite touched 0 files), the binary is ~10% smaller, and both slices target macOS 15.0.\n"
               "- Full code audit and bug fixes: reject Open-Meteo error/empty docs, validate custom coordinates and cache geocodes; complete HTTP/TIME parsing and fast EOF handling in probes; SMC PD0R fallback and placeholder-core CPU fallback; IOReport E-core/DVFS, retrying open and macOS 27+ CLPC fixes; 32-volume PATH_MAX free-space cache with 15 s refresh and direct statfs on network shares; prefer global IPv4 over link-local; NUL-terminate CFString conversions; fan helper v4 with safe lock/socket creation, signal cleanup and root-only CLI; UI wake subtype, open-animation resize, stale sensor icon, empty battery cards, display-scale bitmap, formatter/icon caches and retain cycles; Blood startup timestamps, failure-safe rate baselines, fan-status recovery, rule validation, snapshot parity and 16k process cap.\n"
               "- Faster closed/open paths: compact closed-panel collection skips page-only volumes/cores/swap/top processes; parsed rules are cached and rule status rows are full-snapshot only; closed-panel SMC reads are prefetched on the worker before the 10 s refresh; free space uses a 15 s cache; snapshot building drops redundant clones. In a same-session closed-panel A/B on the M4 Max test machine (2×18 s after 5 s warm-up), 1.7.7 averaged 1.74% CPU vs 2.48% for 1.7.6, p95 2.10% vs 5.76%, footprint 69.0 MB vs 74.3 MB; a verified open-Sensors run averaged 2.04% CPU / p95 3.21%, and a 5 s sample showed no main-thread SMC temperature/power reads, CFURL lookups or status-item replicant updates.\n"
               "- Tests: 54 Blood unit tests and 43 native self-checks on arm64 and x86_64.\n\n"
        @"## Prism 1.7.6\n"
               "- Fixed (#13): the fan slider uses a coalesced custom mouse-tracking loop that jumps straight to the newest pointer position after a main-thread stall while preserving the grab offset and the 20–100% safe range; it no longer walks through stale queued events, and settles to the reported SMC target after release.\n"
               "- Fixed (#13): while a surface is open, the 1 Hz SMC temperature summary, detailed sensor rows and SMC power rails are read on a background worker and consumed from cache on the main loop; the closed 10 s SMC cadence and open 1 Hz temperature refresh stay unchanged. The Sensors page updates only changed rows/values, caches SF Symbols, and the menu bar status item skips periodic image updates while the panel, hover card or battery report is open and refreshes immediately on close.\n"
               "- Fixed (#13): free space follows Finder/macOS via `kCFURLVolumeAvailableCapacityForImportantUsageKey`, with a `statfs` fallback when the key returns 0 (SMB, exFAT); per-mount lookups are cached for 5 s and refreshed on a background worker so the UI loop never blocks on CacheDelete/CFURL.\n"
               "- Tests: 52 Blood unit tests and 43 native self-checks on arm64 and x86_64.\n\n"
        @"## Prism 1.7.5\n"
               "- Fixed: while dragging the fan slider, a snapshot apply no longer writes the lagging SMC target back over the knob, and dragging no longer rounds the knob position to integer percent. The handle follows the pointer smoothly, the percentage label updates live, and the state settles to the reported target after release.\n"
               "- Tests: 52 Blood unit tests and 41 native self-checks on arm64 and x86_64.\n\n"
        @"## Prism 1.7.4\n"
               "- The menu bar PWR module now shows the whole-system power total (System) instead of chip power; the Power page ring still shows chip power. The compact status snapshot now carries sys_mw.\n"
               "- Energy mode (Automatic / Low Power) is now shown in the CLOCK & ACTIVITY card header on the Power page, including desktop Macs without a battery; low_power is collected even when no battery is present.\n"
               "- README gained the BloodPkg badge (PR #11).\n"
               "- Tests: 52 Blood unit tests and 41 native self-checks on arm64 and x86_64.\n\n"
        @"## Prism 1.7.3\n"
               "- Precise fan slider: manual fan speed is adjustable from 20–100% in 1% steps for each fan, keeping the existing Auto / Quiet / Balanced / Max buttons. The 20% safety floor (the Quiet preset level) is enforced in the slider, in the Blood core and in the SMC/helper write clamp.\n"
               "- Fixed: the open Temperature page now refreshes at 1 Hz again (SMC temperatures, sensor rows and fans); while the panel is closed the gentle 10 s cadence stays. Open-surface SMC refresh uses cached SMC key metadata.\n"
               "- Tests: 51 Blood unit tests and 41 native self-checks on arm64 and x86_64.\n\n"
        @"## Prism 1.7.2\n"
               "- Fixed: the GPU temperature showed -1.0 °C after the native IOReport migration. The direct SMC GPU average now populates the GPU temperature field, and missing or parked sentinel readings (-1, negative, 0) are rejected by every snapshot and UI path so unavailable sensors show “—”.\n"
               "- Fixed: external USB-SATA SSDs disappeared from the Sensors list when a USB bridge omitted Medium Type. External SMART-capable drives (ATA or NVMe) are now accepted with an empty Medium Type and read through the existing ATA 194/190 fallback and NVMe SMART interfaces.\n"
               "- Tests: 50 Blood unit tests and 41 native self-checks on arm64 and x86_64.\n\n"
        @"## Prism 1.7.1\n"
               "- Bug hunt and further optimization: menu bar label/graph toggles repaint the capsule immediately; opening and closing the hover card, panel and battery report notifies the core at once and refreshes data; the SMC temperature average is weighted across all live sensors; the in-app changelog lists every release; the SMC-only power history no longer flatlines; About and the empty Power page show correct status text.\n"
               "- Performance: 1 s idle hover fallback (60 ms near the status item), cached text widths for the menu bar image and removal of a redundant startup SMC read.\n"
               "- Benchmark (M4 Max, macOS 27.4): 1.44% average CPU with the panel closed (1.6.0: 2.49%), 7.8 wakeups/s (1.6.0: 22.7), ~55 MB footprint, 0 child processes.\n"
               "- Tests: 48 Blood unit tests and 41 native self-checks on arm64 and x86_64.\n\n"
        @"## Prism 1.7.0\n"
               "- Native power sampling: no external helper or child process. CPU/GPU/ANE/DRAM/DCS/package power, P/E/GPU clocks and CPU/GPU activity are read in-process through IOReport (with the macOS 27 AppleCLPC energy counters and the SMC rails as fallback).\n"
               "- Much lower idle CPU: while the panel, hover card and battery report are closed, only a compact menu-bar snapshot is sent every second; detailed page collectors and background probes refresh on demand when a surface opens (with an immediate refresh) and their core graph histories stay continuous. The hover timer is fast only near the status item, the SMC temperature summary reads a live representative key set, and the menu bar image is pre-rendered once per update.\n"
               "- SMC temperature summary readings now ignore parked sentinel values, so CPU average temperatures are accurate.\n"
               "- Tests: 48 Blood unit tests and 41 native self-checks on arm64 and x86_64.\n\n"
        @"## Prism 1.6.0\n"
               "- Faster core, no 10-second stalls: one KERN_PROC_ALL process scan plus per-PID taskinfo (~0.4 ms instead of ~20 ms), cached top-5 process rows, cached SystemConfiguration interface/VPN metadata (refreshed every 5 minutes or when a new adapter/VPN appears) and a cached interface index→name map. Idle CPU drops to ~2.1% average on the M4 Max test machine.\n"
               "- NVMe SSD health on the Disk page: life left, percentage used, TB written/read and spare/critical warning details in the tooltip for internal and external NVMe drives.\n"
               "- Disk storage in decimal units (matching Finder/diskutil), with the boot volume percentage labelled APFS container; the Power page drops the duplicate All row and shows RAM/Chip power; Airflow falls back to Ta0p on Macs without dedicated airflow keys.\n"
               "- Sleep time next to uptime in the hover card, Overview, Dashboard and About; the hover card stays closed when the menu bar item is collapsed into overflow.\n"
               "- Fixes: update checks wait for a complete GitHub response and retry after failures; SMART status waits for a complete line; lighter hover timer and status-item accessibility updates.\n\n"
    @"## Prism 1.5.0\n"
           "- Grouped, collapsible temperature list: Detailed Sensors groups rows into CPU, GPU, Storage, Memory, Wi-Fi, Airflow, Battery and Other categories with coloured SF Symbol icons. Multi-sensor groups (e.g. 16 CPU cores or Apple SSD + external SSDs) collapse by default into one summary row with sensor count, average temperature and ring gauge; clicking a header expands or collapses the indented rows, the choice is persisted, and the panel resizes live.\n"
           "- External SMART SSD temperatures: each external SMART-capable SSD (USB/Thunderbolt ATA SMART bridges such as the Samsung T5 and external NVMe) gets a row, read in-process through the public IOKit ATA/NVMe SMART interfaces with no smartctl or subprocess.\n"
           "- Resilient, dynamic per-core temperatures: rows follow the Mac's reported logical P/E core counts (up to 64 rows), spreading shared sensors across cores; M4 P-core SMC keys that briefly park at sentinel values keep their row with the last good value and retry after 1 s.\n"
           "- Battery report window: clicking the battery card (or its info glyph) opens a live report with charge now, full/design capacity, cycle and design-cycle counts, condition and health rating, voltage, current, power, temperature, time, state, power source, energy mode, serial, manufacture date and age, controller, and adapter details.\n"
           "- Network interfaces list: the Network page adds an Interfaces card with active adapters (Ethernet, Wi-Fi, USB LAN, Thunderbolt Bridge, active VPNs such as Tailscale), friendly SystemConfiguration names, BSD name and primary IPv4/IPv6 address, collected in-process every 10 s.\n"
           "- UPS support on the Power page: USB/HID UPS devices reported by IOPowerSources get a dedicated card with name, line voltage, charge bar, state, runtime, current and DC-in/adapter readings.\n"
           "- Flexible panel window: the panel grows with the current page's content under the menu bar while it fits on screen and scrolls only beyond that; the Disk page lists every mounted volume (up to 32) with activity and details below.\n"
           "- Fast interface motion: panel fade + 6 px settle in 180 ms (120 ms close), hover card in 140 ms (100 ms close), page crossfade in 140 ms with a strong ease-out curve; Reduce Motion keeps fades and drops movement.\n"
           "- Stuck tooltip fixed: removed the dynamically reassigned native status-item tooltip that could stay attached to the pointer; the hover card remains the detailed readout and the accessibility label carries the live summary.\n\n"
           "## Prism 1.4.1\n"
           "- Fixed panel placement: the main panel and the hover card now anchor to the menu bar click/hover position and the screen containing the pointer, so a wide status item or a secondary display can no longer push the panel to the screen edge.\n\n"
           "## Prism 1.4.0\n"
           "- Storage: the Disk page lists every mounted volume (boot, external SSD/HDD/NVMe, network/NAS) with usage bar, free space and type, above the read/write activity and SMART details.\n\n"
           "## Prism 1.3.0\n"
           "- Sensors: the Detailed Sensors page now shows named temperature rows with mini ring gauges — per-core CPU Efficiency/Performance sensors, Graphics, Apple SSD, Airflow, Memory, Wi-Fi and Battery when the hardware exposes them — plus compact fan controls.\n\n"
           "## Prism 1.2.0\n"
           "- Menu bar themes under Settings → Appearance: Glass, OLED (a near-black capsule that blends into a black menu bar), Graphite and Bare.\n"
           "- Each theme redraws the capsule immediately and works with every module, label and graph combination.\n\n"
           "## Prism 1.1.2\n"
           "- Fan control fixed on M4 Macs: the helper now probes both F0Md/F0md mode keys, runs as a persistent root daemon with an open SMC connection over a user-only socket, performs the Ftst unlock/poll sequence, and restores automatic mode on quit or disconnect. Successful status is shown in green.\n"
           "- Power data works out of the box: the bundled Apple Silicon power sampler (MIT) supplies CPU/GPU/ANE/RAM power, P/E/GPU clocks and activity without Homebrew; SMC fallback reads PZD1..PZD9 DRAM rails and PD0R DC-in.\n\n"
           "## Prism 1.1.1\n"
           "- Fan control: one-time admin authorization installs a small setuid-root helper that performs the Apple Silicon SMC writes, so Max/Balanced/Auto switching works; Detailed Sensors shows the fan-control status.\n"
           "- More robust fan reads (retry) and a clear message if authorization is cancelled.\n\n"
           "## Prism 1.1.0\n"
           "- Customizable menu bar capsule with up to 8 modules (CPU, memory, disk, network, temperature, GPU, battery, power), label/graph toggles and Show All Modules.\n"
           "- Detailed and Minimal interfaces: every page gets a rich hover-card-style layout by default; Settings → Detail level switches back.\n"
           "- Liquid Glass hover card and update window.\n"
           "- Battery: macOS 27 BatteryData health fix, charge/health rings, state-coloured history, power, temperature and capacity.\n"
           "- Rules: every alert rule can be switched off individually.\n"
           "- Hide any of the 13 pages; hidden Weather/Network/Disk/Battery skip their background probes.\n"
           "- Custom weather location by city name or coordinates.\n"
           "- Direct SMC temperatures, 9 sensors and SMC power/voltage/current rails; the power add-on is optional.\n"
           "- Built-in update checks (automatic every 24 hours) with download and changelog.\n"
           "- Ko-fi support link in Settings.\n\n"
           "## Prism 1.0.0\n"
           "- First public release: 13 pages, real history graphs, iStat-style hover card, Liquid Glass panel and universal arm64 + x86_64 build.\n";
}

static NSAttributedString *PZUpdateAttributedBody(NSString *text) {
    NSMutableAttributedString *out = [[NSMutableAttributedString alloc] init];
    NSArray<NSString *> *lines = [text componentsSeparatedByString:@"\n"];
    for (NSString *raw in lines) {
        NSString *line = [raw stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceCharacterSet]];
        if (line.length == 0) {
            [out appendAttributedString:[[NSAttributedString alloc] initWithString:@"\n" attributes:@{
                NSFontAttributeName: PZText(5.0, NSFontWeightRegular),
            }]];
            continue;
        }
        if ([line hasPrefix:@"```"]) continue;
        NSString *clean = [[line stringByReplacingOccurrencesOfString:@"**" withString:@""] stringByReplacingOccurrencesOfString:@"`" withString:@""];
        BOOL bullet = [clean hasPrefix:@"- "] || [clean hasPrefix:@"* "];
        if (bullet) clean = [@"•  " stringByAppendingString:[clean substringFromIndex:2]];
        NSFont *font = PZText(11.5, NSFontWeightRegular);
        NSColor *color = NSColor.labelColor;
        CGFloat spacingBefore = 0.0;
        if ([clean hasPrefix:@"### "]) {
            clean = [clean substringFromIndex:4];
            font = PZText(10.0, NSFontWeightSemibold);
            color = PZSecondaryText();
            spacingBefore = 6.0;
        } else if ([clean hasPrefix:@"## "]) {
            clean = [clean substringFromIndex:3];
            font = PZText(13.5, NSFontWeightSemibold);
            color = NSColor.labelColor;
            spacingBefore = 8.0;
        } else if ([clean hasPrefix:@"# "]) {
            clean = [clean substringFromIndex:2];
            font = PZText(16.0, NSFontWeightBold);
            color = NSColor.labelColor;
            spacingBefore = 8.0;
        }
        NSMutableParagraphStyle *para = [[NSMutableParagraphStyle alloc] init];
        para.lineSpacing = 3.0;
        para.paragraphSpacing = 3.0;
        para.paragraphSpacingBefore = spacingBefore;
        if (bullet) {
            para.headIndent = 14.0;
            para.firstLineHeadIndent = 0.0;
            para.tabStops = @[[[NSTextTab alloc] initWithTextAlignment:NSTextAlignmentLeft location:14.0 options:@{}]];
            clean = [clean stringByReplacingOccurrencesOfString:@"•  " withString:@"•\t"];
        }
        [out appendAttributedString:[[NSAttributedString alloc] initWithString:[clean stringByAppendingString:@"\n"] attributes:@{
            NSFontAttributeName: font,
            NSForegroundColorAttributeName: color,
            NSParagraphStyleAttributeName: para,
        }]];
    }
    return out;
}

@interface PZUpdateWindow : NSObject
@property (nonatomic, copy) void (^onDismiss)(void);
- (void)showKicker:(NSString *)kicker title:(NSString *)title subtitle:(NSString *)subtitle
              body:(NSString *)body primaryTitle:(NSString *)primaryTitle primaryURL:(NSString *)primaryURL
     secondaryTitle:(NSString *)secondaryTitle;
- (void)close;
- (NSData *)previewPNGDark:(BOOL)dark;
@end

@implementation PZUpdateWindow {
    PZPanel *_panel;
    PZRootView *_root;
    NSTextField *_kickerLabel;
    NSTextField *_titleLabel;
    NSTextField *_subtitleLabel;
    NSTextView *_bodyView;
    NSButton *_primaryButton;
    NSButton *_secondaryButton;
    NSString *_primaryURL;
    BOOL _primaryOpensURL;
}

- (instancetype)init {
    self = [super init];
    if (!self) return nil;
    const CGFloat W = 460.0, H = 500.0;
    _panel = [[PZPanel alloc] initWithContentRect:NSMakeRect(0, 0, W, H)
                                         styleMask:(NSWindowStyleMaskBorderless | NSWindowStyleMaskNonactivatingPanel)
                                           backing:NSBackingStoreBuffered defer:NO];
    _panel.opaque = NO;
    _panel.backgroundColor = NSColor.clearColor;
    _panel.hasShadow = YES;
    _panel.level = NSFloatingWindowLevel;
    _panel.releasedWhenClosed = NO;
    _panel.hidesOnDeactivate = NO;
    _panel.collectionBehavior = NSWindowCollectionBehaviorCanJoinAllSpaces | NSWindowCollectionBehaviorFullScreenAuxiliary | NSWindowCollectionBehaviorTransient;
    NSView *wall = [[NSView alloc] initWithFrame:NSMakeRect(0, 0, W, H)];
    wall.wantsLayer = YES;
    wall.layer.cornerRadius = 20.0;
    wall.layer.masksToBounds = YES;
    _root = [[PZRootView alloc] initWithFrame:NSMakeRect(0, 0, W, H)];
    _root.autoresizingMask = NSViewWidthSizable | NSViewHeightSizable;
    BOOL usedGlass = NO;
    if (@available(macOS 26.0, *)) {
        if (getenv("PRISM_LEGACY_UI") == NULL && NSClassFromString(@"NSGlassEffectView") != nil) {
            NSGlassEffectView *glass = [[NSGlassEffectView alloc] initWithFrame:wall.bounds];
            glass.style = NSGlassEffectViewStyleRegular;
            glass.cornerRadius = 20.0;
            glass.autoresizingMask = NSViewWidthSizable | NSViewHeightSizable;
            glass.contentView = _root;
            [wall addSubview:glass];
            usedGlass = YES;
        }
    }
    if (!usedGlass) {
        NSVisualEffectView *ve = [[NSVisualEffectView alloc] initWithFrame:wall.bounds];
        ve.material = NSVisualEffectMaterialPopover;
        ve.blendingMode = NSVisualEffectBlendingModeBehindWindow;
        ve.state = NSVisualEffectStateActive;
        ve.autoresizingMask = NSViewWidthSizable | NSViewHeightSizable;
        ve.wantsLayer = YES;
        ve.layer.cornerRadius = 20.0;
        ve.layer.masksToBounds = YES;
        [wall addSubview:ve];
        [wall addSubview:_root];
    }
    _panel.contentView = wall;

    NSImageView *icon = [[NSImageView alloc] initWithFrame:NSMakeRect(24, 20, 52, 52)];
    icon.image = PZSymbol(@"arrow.down.circle.fill", 40.0, NSFontWeightMedium);
    icon.imageScaling = NSImageScaleProportionallyUpOrDown;
    icon.imageAlignment = NSImageAlignCenter;
    icon.contentTintColor = PZAccent(PZAccentMemory);
    [_root addSubview:icon];
    _kickerLabel = PZAddLabel(_root, NSMakeRect(92, 16, 310, 14), @"", PZText(9.0, NSFontWeightSemibold), NSColor.controlAccentColor);
    _titleLabel = PZAddLabel(_root, NSMakeRect(92, 30, 330, 34), @"", PZText(24.0, NSFontWeightSemibold), NSColor.labelColor);
    _subtitleLabel = PZAddLabel(_root, NSMakeRect(92, 66, 330, 18), @"", PZText(11.0, NSFontWeightRegular), PZSecondaryText());

    NSButton *close = [NSButton buttonWithImage:PZSymbol(@"xmark.circle.fill", 17.0, NSFontWeightRegular) target:self action:@selector(closeClicked:)];
    close.frame = NSMakeRect(W - 44.0, 16.0, 28.0, 28.0);
    close.bordered = NO;
    close.imagePosition = NSImageOnly;
    close.contentTintColor = NSColor.tertiaryLabelColor;
    close.toolTip = PZLoc(@"update.close");
    close.accessibilityLabel = PZLoc(@"update.close");
    [_root addSubview:close];

    PZCardView *card = [[PZCardView alloc] initWithFrame:NSMakeRect(24, 98, 412, 326)];
    [_root addSubview:card];
    NSTextField *section = PZCaptionLabel(PZLoc(@"update.release_notes"), nil);
    section.frame = NSMakeRect(16, 12, 300, 14);
    [card addSubview:section];
    NSScrollView *scroll = [[NSScrollView alloc] initWithFrame:NSMakeRect(12, 36, 388, 276)];
    scroll.drawsBackground = NO;
    scroll.hasVerticalScroller = YES;
    scroll.hasHorizontalScroller = NO;
    scroll.autohidesScrollers = YES;
    scroll.borderType = NSNoBorder;
    scroll.scrollerStyle = NSScrollerStyleOverlay;
    _bodyView = [[NSTextView alloc] initWithFrame:NSMakeRect(0, 0, 388, 276)];
    _bodyView.editable = NO;
    _bodyView.selectable = YES;
    _bodyView.drawsBackground = NO;
    _bodyView.richText = YES;
    _bodyView.textContainerInset = NSMakeSize(4, 4);
    _bodyView.textContainer.widthTracksTextView = YES;
    _bodyView.horizontallyResizable = NO;
    _bodyView.verticallyResizable = YES;
    scroll.documentView = _bodyView;
    [card addSubview:scroll];

    _secondaryButton = [NSButton buttonWithTitle:@"" target:self action:@selector(secondaryClicked:)];
    _secondaryButton.bordered = NO;
    _secondaryButton.wantsLayer = YES;
    _secondaryButton.layer.cornerRadius = 9.0;
    _secondaryButton.layer.masksToBounds = YES;
    [_root addSubview:_secondaryButton];
    _primaryButton = [NSButton buttonWithTitle:@"" target:self action:@selector(primaryClicked:)];
    _primaryButton.bordered = NO;
    _primaryButton.wantsLayer = YES;
    _primaryButton.layer.cornerRadius = 9.0;
    _primaryButton.layer.masksToBounds = YES;
    _primaryButton.keyEquivalent = @"\r";
    [_root addSubview:_primaryButton];
    return self;
}

- (void)refreshButtonStyles {
    NSAppearance *ap = _panel.effectiveAppearance ?: NSApp.effectiveAppearance;
    BOOL dark = [[ap bestMatchFromAppearancesWithNames:@[NSAppearanceNameAqua, NSAppearanceNameDarkAqua]] isEqualToString:NSAppearanceNameDarkAqua];
    _primaryButton.layer.backgroundColor = PZAccent(PZAccentMemory).CGColor;
    _primaryButton.attributedTitle = [[NSAttributedString alloc] initWithString:_primaryButton.title ?: @"" attributes:@{
        NSFontAttributeName: PZText(12.5, NSFontWeightSemibold),
        NSForegroundColorAttributeName: NSColor.whiteColor,
    }];
    _secondaryButton.layer.backgroundColor = (dark ? PZRGB(1, 1, 1, 0.11) : PZRGB(0, 0, 0, 0.07)).CGColor;
    _secondaryButton.layer.borderWidth = 1.0;
    _secondaryButton.layer.borderColor = (dark ? PZRGB(1, 1, 1, 0.16) : PZRGB(0, 0, 0, 0.10)).CGColor;
    _secondaryButton.attributedTitle = [[NSAttributedString alloc] initWithString:_secondaryButton.title ?: @"" attributes:@{
        NSFontAttributeName: PZText(12.5, NSFontWeightMedium),
        NSForegroundColorAttributeName: NSColor.labelColor,
    }];
}

- (void)showKicker:(NSString *)kicker title:(NSString *)title subtitle:(NSString *)subtitle
              body:(NSString *)body primaryTitle:(NSString *)primaryTitle primaryURL:(NSString *)primaryURL
     secondaryTitle:(NSString *)secondaryTitle {
    _kickerLabel.stringValue = [kicker uppercaseString];
    _titleLabel.stringValue = title ?: @"";
    _subtitleLabel.stringValue = subtitle ?: @"";
    [[_bodyView textStorage] setAttributedString:PZUpdateAttributedBody(body ?: @"")];
    [_bodyView scrollRangeToVisible:NSMakeRange(0, 0)];
    _primaryURL = [primaryURL copy];
    _primaryOpensURL = primaryTitle.length > 0;
    _primaryButton.hidden = !_primaryOpensURL;
    _primaryButton.title = primaryTitle ?: @"";
    _secondaryButton.title = secondaryTitle ?: PZLoc(@"update.close");
    if (_primaryOpensURL) {
        _secondaryButton.frame = NSMakeRect(164, 448, 120, 34);
        _primaryButton.frame = NSMakeRect(296, 448, 140, 34);
    } else {
        _secondaryButton.frame = NSMakeRect(316, 448, 120, 34);
    }
    NSScreen *screen = NSScreen.mainScreen;
    NSRect vf = screen ? screen.visibleFrame : NSMakeRect(0, 0, 1440, 900);
    CGFloat x = round(NSMidX(vf) - 230.0);
    CGFloat y = round(NSMidY(vf) - 250.0) + 40.0;
    x = MAX(NSMinX(vf) + 8.0, MIN(x, NSMaxX(vf) - 468.0));
    y = MAX(NSMinY(vf) + 8.0, MIN(y, NSMaxY(vf) - 508.0));
    [_panel setFrameOrigin:NSMakePoint(x, y)];
    [NSApp activateIgnoringOtherApps:YES];
    [_panel makeKeyAndOrderFront:nil];
    [self refreshButtonStyles];
}

- (void)closeClicked:(id)sender { (void)sender; [self close]; }
- (void)secondaryClicked:(id)sender { (void)sender; [self close]; }
- (void)primaryClicked:(id)sender {
    (void)sender;
    NSURL *url = _primaryURL.length > 0 ? [NSURL URLWithString:_primaryURL] : nil;
    if (url) [[NSWorkspace sharedWorkspace] openURL:url];
    [self close];
}
- (void)close {
    [_panel orderOut:nil];
    void (^dismiss)(void) = self.onDismiss;
    self.onDismiss = nil;
    if (dismiss) dismiss();
}
- (NSData *)previewPNGDark:(BOOL)dark {
    _panel.appearance = [NSAppearance appearanceNamed:dark ? NSAppearanceNameDarkAqua : NSAppearanceNameAqua];
    _root.appearance = _panel.appearance;
    [self refreshButtonStyles];
    [_root setNeedsDisplay:YES];
    [_root layoutSubtreeIfNeeded];
    [_root displayIfNeeded];
    NSRect bounds = _root.bounds;
    NSBitmapImageRep *rootRep = [_root bitmapImageRepForCachingDisplayInRect:bounds];
    [_root cacheDisplayInRect:bounds toBitmapImageRep:rootRep];
    NSInteger w = (NSInteger)lround(NSWidth(bounds)), h = (NSInteger)lround(NSHeight(bounds));
    NSBitmapImageRep *rep = [[NSBitmapImageRep alloc] initWithBitmapDataPlanes:NULL pixelsWide:w pixelsHigh:h
        bitsPerSample:8 samplesPerPixel:4 hasAlpha:YES isPlanar:NO colorSpaceName:NSCalibratedRGBColorSpace bytesPerRow:0 bitsPerPixel:0];
    rep.size = NSMakeSize(w, h);
    [NSGraphicsContext saveGraphicsState];
    NSGraphicsContext.currentContext = [NSGraphicsContext graphicsContextWithBitmapImageRep:rep];
    NSRect r = NSMakeRect(1, 1, w - 2, h - 2);
    NSBezierPath *p = [NSBezierPath bezierPathWithRoundedRect:r xRadius:20.0 yRadius:20.0];
    NSColor *bg = dark ? PZRGB(0.10, 0.10, 0.12, 1.0) : PZRGB(0.955, 0.955, 0.97, 1.0);
    [bg setFill];
    [p fill];
    [NSGraphicsContext saveGraphicsState];
    [p addClip];
    [rootRep drawInRect:NSMakeRect(0, 0, w, h) fromRect:NSZeroRect operation:NSCompositingOperationSourceOver fraction:1.0 respectFlipped:NO hints:nil];
    [NSGraphicsContext restoreGraphicsState];
    [NSGraphicsContext restoreGraphicsState];
    return [rep representationUsingType:NSBitmapImageFileTypePNG properties:@{}];
}
@end

@interface PZBatteryReportWindow : NSObject
@property (nonatomic, copy) void (^onClose)(void);
- (void)updateWithSnapshot:(NSDictionary *)snap;
- (void)showCenteredOnScreen:(NSScreen *)screen;
- (void)close;
- (BOOL)isVisible;
- (NSData *)previewPNGDark:(BOOL)dark;
@end

@implementation PZBatteryReportWindow {
    PZPanel *_panel;
    PZRootView *_root;
    NSImageView *_icon;
    NSTextField *_kickerLabel, *_titleLabel, *_subtitleLabel;
    PZRingView *_chargeRing, *_healthRing;
    NSArray<NSTextField *> *_summaryVals;
    NSArray<NSTextField *> *_gridLabels, *_gridVals;
    NSArray<PZKeyValueRow *> *_identityRows, *_chargerRows;
    NSDictionary *_lastSnapshot;
}

- (instancetype)init {
    self = [super init];
    if (!self) return nil;
    const CGFloat W = 460.0, H = 660.0;
    _panel = [[PZPanel alloc] initWithContentRect:NSMakeRect(0, 0, W, H)
                                         styleMask:(NSWindowStyleMaskBorderless | NSWindowStyleMaskNonactivatingPanel)
                                           backing:NSBackingStoreBuffered defer:NO];
    _panel.opaque = NO;
    _panel.backgroundColor = NSColor.clearColor;
    _panel.hasShadow = YES;
    _panel.level = NSFloatingWindowLevel;
    _panel.releasedWhenClosed = NO;
    _panel.hidesOnDeactivate = NO;
    _panel.collectionBehavior = NSWindowCollectionBehaviorCanJoinAllSpaces | NSWindowCollectionBehaviorFullScreenAuxiliary | NSWindowCollectionBehaviorTransient;
    NSView *wall = [[NSView alloc] initWithFrame:NSMakeRect(0, 0, W, H)];
    wall.wantsLayer = YES;
    wall.layer.cornerRadius = 20.0;
    wall.layer.masksToBounds = YES;
    _root = [[PZRootView alloc] initWithFrame:NSMakeRect(0, 0, W, H)];
    _root.autoresizingMask = NSViewWidthSizable | NSViewHeightSizable;
    BOOL usedGlass = NO;
    if (@available(macOS 26.0, *)) {
        if (getenv("PRISM_LEGACY_UI") == NULL && NSClassFromString(@"NSGlassEffectView") != nil) {
            NSGlassEffectView *glass = [[NSGlassEffectView alloc] initWithFrame:wall.bounds];
            glass.style = NSGlassEffectViewStyleRegular;
            glass.cornerRadius = 20.0;
            glass.autoresizingMask = NSViewWidthSizable | NSViewHeightSizable;
            glass.contentView = _root;
            [wall addSubview:glass];
            usedGlass = YES;
        }
    }
    if (!usedGlass) {
        NSVisualEffectView *ve = [[NSVisualEffectView alloc] initWithFrame:wall.bounds];
        ve.material = NSVisualEffectMaterialPopover;
        ve.blendingMode = NSVisualEffectBlendingModeBehindWindow;
        ve.state = NSVisualEffectStateActive;
        ve.autoresizingMask = NSViewWidthSizable | NSViewHeightSizable;
        ve.wantsLayer = YES;
        ve.layer.cornerRadius = 20.0;
        ve.layer.masksToBounds = YES;
        [wall addSubview:ve];
        [wall addSubview:_root];
    }
    _panel.contentView = wall;

    _icon = [[NSImageView alloc] initWithFrame:NSMakeRect(24, 16, 48, 48)];
    _icon.imageScaling = NSImageScaleProportionallyUpOrDown;
    _icon.imageAlignment = NSImageAlignCenter;
    [_root addSubview:_icon];
    _kickerLabel = PZAddLabel(_root, NSMakeRect(84, 13, 310, 14), @"", PZText(9.0, NSFontWeightSemibold), PZAccent(PZAccentBattery));
    _titleLabel = PZAddLabel(_root, NSMakeRect(84, 27, 316, 28), @"", PZText(20.0, NSFontWeightSemibold), NSColor.labelColor);
    _titleLabel.lineBreakMode = NSLineBreakByTruncatingMiddle;
    _subtitleLabel = PZAddLabel(_root, NSMakeRect(84, 57, 316, 17), @"", PZText(11.0, NSFontWeightRegular), PZSecondaryText());

    NSButton *close = [NSButton buttonWithImage:PZSymbol(@"xmark.circle.fill", 17.0, NSFontWeightRegular) target:self action:@selector(closeClicked:)];
    close.frame = NSMakeRect(W - 44.0, 14.0, 28.0, 28.0);
    close.bordered = NO;
    close.imagePosition = NSImageOnly;
    close.contentTintColor = NSColor.tertiaryLabelColor;
    close.toolTip = PZLoc(@"update.close");
    close.accessibilityLabel = PZLoc(@"update.close");
    [_root addSubview:close];

    const CGFloat cardX = 24.0, cardW = 412.0;

    // Charge & health summary
    PZCardView *summary = [[PZCardView alloc] initWithFrame:NSMakeRect(cardX, 88, cardW, 146)];
    [_root addSubview:summary];
    NSTextField *summaryCap = PZCaptionLabel(PZLoc(@"battery.report.summary"), nil);
    summaryCap.frame = NSMakeRect(12, 8, 300, 14);
    [summary addSubview:summaryCap];
    _chargeRing = [[PZRingView alloc] initWithFrame:NSMakeRect(14, 32, 82, 82)];
    _chargeRing.ringWidth = 8.0; _chargeRing.titleFontSize = 7.8; _chargeRing.valueFontSize = 19.0; _chargeRing.captionFontSize = 7.8;
    _chargeRing.titleText = [PZLoc(@"battery.charge.ring") uppercaseString]; _chargeRing.captionText = @"—";
    _chargeRing.accent = PZAccentBatteryState(@"discharging");
    [summary addSubview:_chargeRing];
    _healthRing = [[PZRingView alloc] initWithFrame:NSMakeRect(102, 32, 82, 82)];
    _healthRing.ringWidth = 8.0; _healthRing.titleFontSize = 7.8; _healthRing.valueFontSize = 19.0; _healthRing.captionFontSize = 7.8;
    _healthRing.titleText = [PZLoc(@"health") uppercaseString]; _healthRing.captionText = @"";
    _healthRing.accent = PZAccentBatteryHealth(100.0);
    [summary addSubview:_healthRing];
    NSArray<NSString *> *summaryKeys = @[@"battery.charge.current", @"battery.full_charge", @"battery.design_capacity",
                                         @"cycles", @"battery.condition", @"battery.health_rating"];
    NSMutableArray<NSTextField *> *summaryVals = [NSMutableArray arrayWithCapacity:summaryKeys.count];
    for (NSUInteger i = 0; i < summaryKeys.count; i++) {
        CGFloat y = 13.0 + (CGFloat)i * 20.0;
        NSTextField *title = PZAddLabel(summary, NSMakeRect(196, y, 104, 17), PZLoc(summaryKeys[i]), PZText(9.5, NSFontWeightRegular), PZSecondaryText());
        title.lineBreakMode = NSLineBreakByTruncatingTail;
        NSTextField *val = PZAddRightLabel(summary, NSMakeRect(302, y, 96, 17), @"—", PZDigits(11.0, NSFontWeightSemibold), NSColor.labelColor);
        val.lineBreakMode = NSLineBreakByTruncatingTail;
        [summaryVals addObject:val];
    }
    _summaryVals = [summaryVals copy];

    // Electrical metrics
    PZCardView *electrical = [[PZCardView alloc] initWithFrame:NSMakeRect(cardX, 244, cardW, 106)];
    [_root addSubview:electrical];
    NSTextField *electricalCap = PZCaptionLabel(PZLoc(@"battery.report.electrical"), nil);
    electricalCap.frame = NSMakeRect(12, 8, 300, 14);
    [electrical addSubview:electricalCap];
    NSArray<NSString *> *gridKeys = @[@"battery.voltage", @"battery.current", @"battery.power.metric", @"battery.temperature.metric",
                                      @"battery.time", @"battery.state.metric", @"battery.source.metric", @"battery.energy"];
    NSMutableArray<NSTextField *> *gridLabels = [NSMutableArray arrayWithCapacity:8];
    NSMutableArray<NSTextField *> *gridVals = [NSMutableArray arrayWithCapacity:8];
    const CGFloat cellW = 92.0, cellGap = 6.0;
    for (NSInteger i = 0; i < 8; i++) {
        NSInteger col = i % 4, row = i / 4;
        CGFloat x = 12.0 + (CGFloat)col * (cellW + cellGap);
        CGFloat y = 24.0 + (CGFloat)row * 37.0;
        NSTextField *lab = PZMicroLabel(PZLoc(gridKeys[(NSUInteger)i]), nil);
        lab.frame = NSMakeRect(x, y, cellW, 11);
        [electrical addSubview:lab];
        [gridLabels addObject:lab];
        NSTextField *val = PZAddLabel(electrical, NSMakeRect(x, y + 11, cellW, 18), @"—", PZDigits(11.5, NSFontWeightSemibold), NSColor.labelColor);
        val.lineBreakMode = NSLineBreakByTruncatingTail;
        [gridVals addObject:val];
    }
    _gridLabels = [gridLabels copy];
    _gridVals = [gridVals copy];

    // Battery identity
    PZCardView *identity = [[PZCardView alloc] initWithFrame:NSMakeRect(cardX, 360, cardW, 132)];
    [_root addSubview:identity];
    NSTextField *identityCap = PZCaptionLabel(PZLoc(@"battery.report.identity"), nil);
    identityCap.frame = NSMakeRect(12, 8, 300, 14);
    [identity addSubview:identityCap];
    NSArray<NSString *> *identityKeys = @[@"battery.serial", @"battery.manufacture", @"battery.age",
                                          @"battery.controller", @"battery.design_cycles"];
    NSMutableArray<PZKeyValueRow *> *identityRows = [NSMutableArray arrayWithCapacity:identityKeys.count];
    for (NSUInteger i = 0; i < identityKeys.count; i++) {
        PZKeyValueRow *row = [[PZKeyValueRow alloc] initWithTitle:PZLoc(identityKeys[i]) value:@"—" valueWidth:220];
        row.frame = NSMakeRect(12, 24.0 + (CGFloat)i * 20.0, 388, 18);
        [identity addSubview:row];
        [identityRows addObject:row];
    }
    _identityRows = [identityRows copy];

    // Charger
    PZCardView *charger = [[PZCardView alloc] initWithFrame:NSMakeRect(cardX, 502, cardW, 116)];
    [_root addSubview:charger];
    NSTextField *chargerCap = PZCaptionLabel(PZLoc(@"battery.report.charger"), nil);
    chargerCap.frame = NSMakeRect(12, 8, 300, 14);
    [charger addSubview:chargerCap];
    NSArray<NSString *> *chargerKeys = @[@"battery.adapter", @"battery.adapter_power", @"battery.adapter_output",
                                         @"battery.charger.status"];
    NSMutableArray<PZKeyValueRow *> *chargerRows = [NSMutableArray arrayWithCapacity:chargerKeys.count];
    for (NSUInteger i = 0; i < chargerKeys.count; i++) {
        PZKeyValueRow *row = [[PZKeyValueRow alloc] initWithTitle:PZLoc(chargerKeys[i]) value:@"—" valueWidth:220];
        row.frame = NSMakeRect(12, 23.0 + (CGFloat)i * 21.0, 388, 18);
        [charger addSubview:row];
        [chargerRows addObject:row];
    }
    _chargerRows = [chargerRows copy];

    NSTextField *footer = PZAddLabel(_root, NSMakeRect(cardX, 632, cardW, 14), PZLoc(@"battery.report.footer"), PZText(9.0, NSFontWeightRegular), PZTertiaryText());
    footer.alignment = NSTextAlignmentCenter;
    return self;
}

- (void)updateWithSnapshot:(NSDictionary *)snap {
    _lastSnapshot = [snap copy];
    NSDictionary *b = PZDict(snap, @"battery");
    NSDictionary *app = PZDict(snap, @"app");
    if (!PZBool(b, @"present")) return;

    double pct = PZNum(b, @"percent"), health = PZNum(b, @"health");
    double healthPct = health;
    BOOL onAC = PZBool(b, @"on_ac"), charging = PZBool(b, @"charging");
    NSString *state = PZStr(b, @"state");
    NSString *stateKey = [@"battery." stringByAppendingString:(state.length > 0 ? state : @"unknown")];
    NSColor *stateColor = PZAccentBatteryState(state);
    NSColor *healthColor = PZAccentBatteryHealth(health);
    NSInteger minutes = (NSInteger)PZNum(b, @"minutes");
    double powerMw = PZNum(b, @"power_mw"), tempC = PZNum(b, @"temperature_c");
    BOOL lowPower = PZBool(b, @"low_power");
    NSString *condition = PZBatteryConditionLabel(b);
    NSString *healthLabel = PZBatteryHealthLabel(b);
    NSString *host = PZStr(app, @"hostname");
    if ([host hasSuffix:@".local"]) host = [host substringToIndex:host.length - 6];
    if (host.length == 0) host = PZLoc(@"battery");
    NSString *os = PZStr(app, @"os");
    NSString *stateLabel = PZLoc(stateKey);

    _kickerLabel.stringValue = [PZLoc(@"battery.report") uppercaseString];
    _titleLabel.stringValue = host;
    NSMutableArray<NSString *> *subParts = [NSMutableArray array];
    if (os.length > 0) [subParts addObject:os];
    [subParts addObject:stateLabel];
    [subParts addObject:PZFormatPercent(pct)];
    _subtitleLabel.stringValue = [subParts componentsJoinedByString:@" · "];

    NSString *symbol = pct >= 87.5 ? @"battery.100" : (pct >= 62.5 ? @"battery.75" : (pct >= 37.5 ? @"battery.50" : (pct >= 12.5 ? @"battery.25" : @"battery.0")));
    _icon.image = PZSymbol(symbol, 36.0, NSFontWeightMedium);
    _icon.contentTintColor = stateColor;

    _chargeRing.accent = stateColor;
    _chargeRing.progress = pct / 100.0;
    _chargeRing.valueText = PZFormatPercent(pct);
    _chargeRing.captionText = minutes >= 0 ? PZFormatClockMinutes(minutes) : (onAC ? PZLoc(@"battery.ac") : @"—");
    _chargeRing.a11yTitle = PZLoc(@"battery");

    _healthRing.accent = healthColor;
    _healthRing.progress = health > 0.0 ? health / 100.0 : 0.0;
    _healthRing.valueText = health > 0.0 ? PZFormatPercent(health) : @"—";
    _healthRing.captionText = [condition isEqualToString:@"—"] ? @"" : condition;
    _healthRing.a11yTitle = PZLoc(@"health");

    double fullMah = PZNum(b, @"full_mah"), designMah = PZNum(b, @"design_mah");
    double chargeMah = PZNum(b, @"charge_mah");
    double cycles = PZNum(b, @"cycles"), designCycles = PZNum(b, @"design_cycles");
    _summaryVals[0].stringValue = chargeMah > 0.0 ? [NSString stringWithFormat:@"%.0f mAh", chargeMah] : @"—";
    _summaryVals[1].stringValue = fullMah > 0.0 ? [NSString stringWithFormat:@"%.0f mAh", fullMah] : @"—";
    _summaryVals[2].stringValue = designMah > 0.0 ? [NSString stringWithFormat:@"%.0f mAh", designMah] : @"—";
    if (cycles > 0.0 && designCycles > 0.0) _summaryVals[3].stringValue = [NSString stringWithFormat:@"%.0f / %.0f", cycles, designCycles];
    else if (cycles > 0.0) _summaryVals[3].stringValue = [NSString stringWithFormat:@"%.0f", cycles];
    else _summaryVals[3].stringValue = @"—";
    _summaryVals[4].stringValue = condition;
    BOOL serviceCondition = [condition isEqualToString:PZLoc(@"battery.condition.service")];
    _summaryVals[4].textColor = serviceCondition ? PZAccent(PZAccentTemperature) : (health > 0.0 ? healthColor : NSColor.labelColor);
    _summaryVals[5].stringValue = healthLabel;
    _summaryVals[5].textColor = health > 0.0 ? healthColor : NSColor.labelColor;

    double voltageMv = PZNum(b, @"voltage_mv"), amperageMa = PZNum(b, @"amperage_ma");
    for (NSTextField *v in _gridVals) v.textColor = NSColor.labelColor;
    _gridVals[0].stringValue = voltageMv > 0.0 ? PZFormatVoltage(voltageMv / 1000.0) : @"—";
    _gridVals[1].stringValue = amperageMa != 0.0 ? PZFormatBatteryCurrentSigned(amperageMa) : @"—";
    _gridVals[2].stringValue = powerMw != 0.0 ? PZFormatBatteryPower(powerMw) : @"—";
    _gridVals[2].textColor = powerMw != 0.0 ? stateColor : NSColor.labelColor;
    _gridVals[3].stringValue = PZValidHardwareTemp(tempC) ? PZFormatTemp(tempC, YES) : @"—";
    _gridVals[4].stringValue = minutes >= 0 ? PZFormatMinutes(minutes) : @"—";
    _gridVals[5].stringValue = stateLabel;
    _gridVals[5].textColor = stateColor;
    _gridVals[6].stringValue = onAC ? PZLoc(@"battery.acpower") : PZLoc(@"battery.battpower");
    _gridVals[7].stringValue = lowPower ? PZLoc(@"battery.energy.low") : PZLoc(@"battery.energy.auto");
    _gridVals[7].textColor = lowPower ? PZAccent(PZAccentBattery) : NSColor.labelColor;

    NSString *serial = PZStr(b, @"serial"), *manufacture = PZStr(b, @"manufacture_date");
    NSString *controller = PZStr(b, @"controller");
    _identityRows[0].valueLabel.stringValue = serial.length > 0 ? serial : @"—";
    _identityRows[0].valueLabel.toolTip = serial;
    _identityRows[1].valueLabel.stringValue = manufacture.length > 0 ? manufacture : @"—";
    _identityRows[2].valueLabel.stringValue = PZFormatBatteryAge(manufacture);
    _identityRows[3].valueLabel.stringValue = controller.length > 0 ? controller : @"—";
    _identityRows[4].valueLabel.stringValue = designCycles > 0.0 ? [NSString stringWithFormat:@"%.0f", designCycles] : @"—";

    NSString *adapterName = PZStr(b, @"adapter_name");
    double adapterWatts = PZNum(b, @"adapter_watts");
    double adapterV = PZNum(b, @"adapter_voltage_mv"), adapterA = PZNum(b, @"adapter_current_ma");
    BOOL adapterConnected = onAC;
    _chargerRows[0].valueLabel.stringValue = adapterConnected ? (adapterName.length > 0 ? adapterName : @"—") : PZLoc(@"battery.charger.none");
    _chargerRows[0].valueLabel.toolTip = adapterName;
    _chargerRows[1].valueLabel.stringValue = adapterConnected && adapterWatts > 0.0 ? [NSString stringWithFormat:@"%.0f W", adapterWatts] : @"—";
    NSMutableArray<NSString *> *output = [NSMutableArray array];
    if (adapterConnected) {
        if (adapterV > 0.0) [output addObject:PZFormatVoltage(adapterV / 1000.0)];
        if (adapterA > 0.0) [output addObject:PZFormatAmps(adapterA / 1000.0)];
    }
    _chargerRows[2].valueLabel.stringValue = output.count > 0 ? [output componentsJoinedByString:@" · "] : @"—";
    _chargerRows[3].valueLabel.stringValue = adapterConnected ? PZLoc(@"battery.connected") : PZLoc(@"battery.charger.none");
    _chargerRows[3].valueLabel.textColor = adapterConnected ? PZAccent(PZAccentCharge) : PZSecondaryText();
    (void)charging; (void)healthPct;
}

- (void)showCenteredOnScreen:(NSScreen *)screen {
    NSScreen *scr = screen ?: NSScreen.mainScreen;
    NSRect vf = scr ? scr.visibleFrame : NSMakeRect(0, 0, 1440, 900);
    CGFloat w = 460.0, h = 660.0;
    CGFloat x = round(NSMidX(vf) - w / 2.0);
    CGFloat y = round(NSMidY(vf) - h / 2.0);
    x = MAX(NSMinX(vf) + 8.0, MIN(x, NSMaxX(vf) - w - 8.0));
    y = MAX(NSMinY(vf) + 8.0, MIN(y, NSMaxY(vf) - h - 8.0));
    [_panel setFrameOrigin:NSMakePoint(x, y)];
    [NSApp activateIgnoringOtherApps:YES];
    [_panel makeKeyAndOrderFront:nil];
}

- (void)closeClicked:(id)sender { (void)sender; [self close]; }
- (void)close {
    BOOL wasVisible = _panel.isVisible;
    [_panel orderOut:nil];
    _lastSnapshot = nil;
    if (wasVisible) {
        void (^done)(void) = self.onClose;
        self.onClose = nil;
        if (done) done();
    }
}
- (BOOL)isVisible { return _panel.isVisible; }

- (NSData *)previewPNGDark:(BOOL)dark {
    _panel.appearance = [NSAppearance appearanceNamed:dark ? NSAppearanceNameDarkAqua : NSAppearanceNameAqua];
    _root.appearance = _panel.appearance;
    if (_lastSnapshot) [self updateWithSnapshot:_lastSnapshot];
    [_root setNeedsDisplay:YES];
    [_root layoutSubtreeIfNeeded];
    [_root displayIfNeeded];
    NSRect bounds = _root.bounds;
    NSBitmapImageRep *rootRep = [_root bitmapImageRepForCachingDisplayInRect:bounds];
    [_root cacheDisplayInRect:bounds toBitmapImageRep:rootRep];
    NSInteger w = (NSInteger)lround(NSWidth(bounds)), h = (NSInteger)lround(NSHeight(bounds));
    NSBitmapImageRep *rep = [[NSBitmapImageRep alloc] initWithBitmapDataPlanes:NULL pixelsWide:w pixelsHigh:h
        bitsPerSample:8 samplesPerPixel:4 hasAlpha:YES isPlanar:NO colorSpaceName:NSCalibratedRGBColorSpace bytesPerRow:0 bitsPerPixel:0];
    rep.size = NSMakeSize(w, h);
    [NSGraphicsContext saveGraphicsState];
    NSGraphicsContext.currentContext = [NSGraphicsContext graphicsContextWithBitmapImageRep:rep];
    NSRect r = NSMakeRect(1, 1, w - 2, h - 2);
    NSBezierPath *p = [NSBezierPath bezierPathWithRoundedRect:r xRadius:20.0 yRadius:20.0];
    NSColor *bg = dark ? PZRGB(0.10, 0.10, 0.12, 1.0) : PZRGB(0.955, 0.955, 0.97, 1.0);
    [bg setFill];
    [p fill];
    [NSGraphicsContext saveGraphicsState];
    [p addClip];
    [rootRep drawInRect:NSMakeRect(0, 0, w, h) fromRect:NSZeroRect operation:NSCompositingOperationSourceOver fraction:1.0 respectFlipped:NO hints:nil];
    [NSGraphicsContext restoreGraphicsState];
    [NSGraphicsContext restoreGraphicsState];
    return [rep representationUsingType:NSBitmapImageFileTypePNG properties:@{}];
}
@end

@interface PrismUiController : NSObject
- (void)applySnapshot:(NSDictionary *)snapshot;
- (void)applyStatusSnapshot:(NSDictionary *)snapshot;
- (uint32_t)surfaceState;
- (void)markSurfaceDirty;
- (void)setHoverTimerFast:(BOOL)fast;
- (int)pumpWithTimeout:(NSTimeInterval)timeout;
- (void)shutdown;
@end

@interface PrismUiController ()
- (void)runSelfTest;
- (BOOL)alertsEnabled;
- (void)deliverAlertsFromSnapshot:(NSDictionary *)snap;
- (void)weatherLocationMenu:(NSMenuItem *)sender;
- (void)weatherCustomLocation:(id)sender;
- (BOOL)parseCoordinateText:(NSString *)text lat:(double *)lat lon:(double *)lon;
- (NSUInteger)storedHiddenMask;
- (BOOL)pageHidden:(NSInteger)index;
- (NSArray<NSNumber *> *)visiblePageIndexes;
- (void)rebuildTabs;
- (void)togglePageMenu:(NSMenuItem *)sender;
- (NSUInteger)ruleEnabledMask;
- (BOOL)ruleEnabled:(NSInteger)kind;
- (void)setRule:(NSInteger)kind enabled:(BOOL)enabled;
- (void)toggleRuleMenu:(NSMenuItem *)sender;
- (void)toggleRuleButton:(NSButton *)sender;
- (NSUInteger)menuBarModuleMask;
- (BOOL)menuBarModuleEnabled:(NSInteger)index;
- (BOOL)menuBarLabelsEnabled;
- (BOOL)menuBarGraphsEnabled;
- (NSInteger)menuBarTheme;
- (NSDictionary *)menuBarPaletteForDark:(BOOL)dark;
- (void)menuBarThemeMenu:(NSMenuItem *)sender;
- (void)toggleMenuBarModule:(NSMenuItem *)sender;
- (void)toggleMenuBarLabels:(NSMenuItem *)sender;
- (void)toggleMenuBarGraphs:(NSMenuItem *)sender;
- (void)menuBarShowAll:(NSMenuItem *)sender;
- (void)menuBarReset:(NSMenuItem *)sender;
- (BOOL)detailedMode;
- (CGFloat)pageContentHeight;
- (CGFloat)desiredPanelHeight;
- (CGFloat)neededContentHeightForPage:(NSInteger)page snapshot:(NSDictionary *)snap;
- (CGFloat)panelHeightForContentHeight:(CGFloat)contentH screen:(NSScreen *)screen;
- (void)resizePanelForVisiblePage;
- (void)layoutContentForPanelHeight:(CGFloat)panelH preserveScroll:(BOOL)preserve;
- (void)detailMenu:(NSMenuItem *)sender;
- (void)buildPagesInView:(PZPageView *)content detailed:(BOOL)detailed;
- (void)rebuildPagesForDensity;
- (void)layoutContentForPanelHeight:(CGFloat)panelH;
- (BOOL)autoUpdatesEnabled;
- (PZUpdateWindow *)updateWindow;
- (PZBatteryReportWindow *)batteryReportWindow;
- (void)batteryReportClicked:(id)sender;
- (void)checkForUpdates:(id)sender;
- (void)toggleAutoUpdates:(NSMenuItem *)sender;
- (void)showChangelog:(id)sender;
- (void)handleUpdateFromSnapshot:(NSDictionary *)update;
- (NSString *)menuBarSummaryForSnapshot:(NSDictionary *)snap;
- (void)applyHeader:(NSDictionary *)snap;
- (void)applyVisiblePage;
- (void)syncContentHeightForVisiblePage;
- (void)temperatureGroupsChanged;
- (void)showPage:(NSInteger)index;
- (void)showPage:(NSInteger)index animated:(BOOL)animated;
- (BOOL)animationsDisabled;
- (void)appearanceMenu:(NSMenuItem *)sender;
- (void)temperatureMenu:(NSMenuItem *)sender;
- (void)refreshNow:(id)sender;
- (void)pauseToggle:(id)sender;
- (void)quitClicked:(id)sender;
- (void)fanPresetClicked:(NSSegmentedControl *)sender;
- (void)fanSliderChanged:(NSSlider *)sender;
- (void)statusItemClicked:(id)sender;
- (void)buildHoverCard;
- (void)buildHoverPanel;
- (void)showHoverCard;
- (void)hideHoverCard;
- (void)installHoverTimer;
- (void)hoverTimerFired:(NSTimer *)timer;
- (void)hoverEvaluateMouse:(NSPoint)mouse atTime:(NSTimeInterval)now buttonRect:(NSRect)buttonRect cardRect:(NSRect)cardRect;
- (NSRect)statusButtonScreenRect;
- (NSScreen *)menuBarScreenForPoint:(NSPoint)point;
- (NSMenu *)buildStatusMenu;
- (NSMenu *)buildSettingsMenu;
- (void)applyStoredAppearance;
@end

@implementation PrismUiController {
    NSStatusItem *_statusItem;
    PZPanel *_panel;
    PZPanel *_hoverPanel;
    PZHoverBackgroundView *_hoverContainer;
    PZApplyBlock _hoverApplier;
    BOOL _hoverCardShown;
    NSInteger _panelTransitionToken;
    NSInteger _hoverTransitionToken;
    NSInteger _pageTransitionToken;
    NSView *_panelContainer;
    NSView *_panelBacking;
    PZRootView *_rootView;
    PZBackdropView *_backdrop;
    PZPageView *_contentView;
    NSScrollView *_contentScroll;
    CGFloat _contentPageHeight;
    NSSegmentedControl *_tabs;
    NSButton *_pauseButton, *_refreshButton, *_settingsButton;
    NSTextField *_titleLabel, *_subtitleLabel;
    NSArray<NSView *> *_pages;
    NSArray<PZApplyBlock> *_appliers;
    NSDictionary *_snapshot;
    NSDictionary *_statusSnapshot;
    BOOL _surfaceDirty;
    BOOL _hoverPointerInside;
    BOOL _hoverFastTimer;
    NSInteger _tabIndex;
    BOOL _popoverShown;
    BOOL _paused;
    BOOL _stopped;
    int _pendingAction;
    id _localMonitor, _globalMonitor;
    NSWindow *_renderWindow;
    NSWindow *_hoverRenderWindow;
    NSString *_renderDir;
    NSTimeInterval _openTime, _renderDelay;
    BOOL _renderedOnce;
    BOOL _hasSnapshot;
    NSString *_lastSubtitle;
    BOOL _lastPauseShown;
    NSInteger _lastSparkBucket;
    NSString *_lastStatusTitle;
    BOOL _statusPausedShown;
    BOOL _statusDark;
    NSInteger _statusTheme;
    NSInteger _statusLayoutMask;
    CGFloat _statusScale;
    NSInteger _statusTick;
    NSString *_lastA11yLabel;
    NSMutableDictionary<NSString *, NSNumber *> *_statusLabelWidths;
    NSMutableDictionary<NSString *, NSNumber *> *_statusValueWidths;
    NSMutableDictionary<NSString *, NSNumber *> *_statusStackWidths;
    BOOL _autoOpened;
    BOOL _selfTested;
    NSTimer *_hoverTimer;
    NSInteger _hoverTickCount;
    NSTimeInterval _hoverOpenDeadline;
    NSTimeInterval _hoverCloseDeadline;
    BOOL _menuOpen;
    BOOL _hoverSuppress;
    NSUInteger _hiddenMask;
    PZUpdateWindow *_updateWindow;
    PZBatteryReportWindow *_batteryReportWindow;
    BOOL _manualUpdateCheck;
    unsigned long long _lastUpdateCheckedAt;
    NSString *_autoShownUpdateVersion;
}

- (instancetype)init {
    self = [super init];
    if (self) {
        [NSApplication sharedApplication];
        NSApp.activationPolicy = NSApplicationActivationPolicyAccessory;
        [NSApp finishLaunching];
        _openTime = [NSDate timeIntervalSinceReferenceDate];
        _statusLayoutMask = -1;
        _statusLabelWidths = [NSMutableDictionary dictionaryWithCapacity:32];
        _statusValueWidths = [NSMutableDictionary dictionaryWithCapacity:256];
        _statusStackWidths = [NSMutableDictionary dictionaryWithCapacity:64];
        _renderDir = [NSProcessInfo.processInfo.environment[@"PRISM_RENDER_DIR"] copy];
        NSString *delay = NSProcessInfo.processInfo.environment[@"PRISM_RENDER_DELAY"];
        _renderDelay = delay.length > 0 ? delay.doubleValue : 0.6;
        _hiddenMask = 0;
        const char *hiddenEnv = getenv("PRISM_HIDDEN_PAGES");
        if (hiddenEnv != NULL) {
            _hiddenMask = (NSUInteger)strtol(hiddenEnv, NULL, 0) & 0x1FFFu;
        } else if (_renderDir.length == 0 && getenv("PRISM_SELFTEST") == NULL) {
            _hiddenMask = [self storedHiddenMask];
        }
        [self applyStoredAppearance];
        [self buildStatusItem];
        [self buildInterface];
        [self buildHoverCard];
        if (_renderDir.length > 0) {
            [self setupRenderWindow];
        } else {
            [self buildPanel];
        }
        [self installMonitors];
        [self installHoverTimer];
        if (_renderDir.length == 0 && getenv("PRISM_SELFTEST") == NULL) {
            [[UNUserNotificationCenter currentNotificationCenter] requestAuthorizationWithOptions:(UNAuthorizationOptionAlert | UNAuthorizationOptionSound) completionHandler:^(BOOL granted, NSError *error) {
                (void)granted; (void)error;
            }];
        }
    }
    return self;
}

#pragma mark Appearance and settings

- (void)applyStoredAppearance {
    NSInteger idx = [[NSUserDefaults standardUserDefaults] integerForKey:@"PZAppearance"];
    if (idx == 1) NSApp.appearance = [NSAppearance appearanceNamed:NSAppearanceNameAqua];
    else if (idx == 2) NSApp.appearance = [NSAppearance appearanceNamed:NSAppearanceNameDarkAqua];
    else NSApp.appearance = nil;
}

- (BOOL)loginEnabled {
    if (@available(macOS 13.0, *)) {
        return SMAppService.mainAppService.status == SMAppServiceStatusEnabled;
    }
    return NO;
}

- (void)toggleLogin:(NSMenuItem *)sender {
    (void)sender;
    if (@available(macOS 13.0, *)) {
        NSError *error = nil;
        BOOL ok = NO;
        if (self.loginEnabled) ok = [SMAppService.mainAppService unregisterAndReturnError:&error];
        else ok = [SMAppService.mainAppService registerAndReturnError:&error];
        if (!ok) {
            NSAlert *alert = [[NSAlert alloc] init];
            alert.messageText = PZLoc(@"login");
            alert.informativeText = error.localizedDescription ?: @"Could not update the login item.";
            [alert addButtonWithTitle:@"OK"];
            [alert runModal];
        }
    }
}

- (void)appearanceMenu:(NSMenuItem *)sender {
    [[NSUserDefaults standardUserDefaults] setInteger:sender.tag forKey:@"PZAppearance"];
    [self applyStoredAppearance];
    if (_popoverShown && _snapshot) {
        [self applySnapshot:_snapshot];
        [self updateStatusItem];
    } else {
        [self updateStatusItem];
    }
}

- (void)temperatureMenu:(NSMenuItem *)sender {
    [[NSUserDefaults standardUserDefaults] setInteger:sender.tag forKey:@"PZTemperatureUnit"];
    if (_popoverShown && _snapshot) {
        [self applySnapshot:_snapshot];
        [self updateStatusItem];
    } else {
        [self updateStatusItem];
    }
}

- (NSMenu *)buildSettingsMenu {
    NSMenu *menu = [[NSMenu alloc] initWithTitle:PZLoc(@"settings")];
    NSMenuItem *appItem = [[NSMenuItem alloc] initWithTitle:PZLoc(@"appearance") action:nil keyEquivalent:@""];
    NSMenu *appMenu = [[NSMenu alloc] initWithTitle:PZLoc(@"appearance")];
    NSArray<NSString *> *appTitles = @[PZLoc(@"appearance.system"), PZLoc(@"appearance.light"), PZLoc(@"appearance.dark")];
    NSInteger appSel = [[NSUserDefaults standardUserDefaults] integerForKey:@"PZAppearance"];
    for (NSInteger i = 0; i < 3; i++) {
        NSMenuItem *item = [[NSMenuItem alloc] initWithTitle:appTitles[i] action:@selector(appearanceMenu:) keyEquivalent:@""];
        item.target = self; item.tag = i;
        item.state = (i == appSel) ? NSControlStateValueOn : NSControlStateValueOff;
        [appMenu addItem:item];
    }
    [appMenu addItem:NSMenuItem.separatorItem];
    NSMenuItem *themeHeader = [[NSMenuItem alloc] initWithTitle:PZLoc(@"menubar.theme") action:nil keyEquivalent:@""];
    themeHeader.enabled = NO;
    [appMenu addItem:themeHeader];
    NSArray<NSString *> *themeTitles = @[PZLoc(@"menubar.theme.glass"), PZLoc(@"menubar.theme.oled"), PZLoc(@"menubar.theme.graphite"), PZLoc(@"menubar.theme.bare")];
    NSInteger themeSel = [self menuBarTheme];
    for (NSInteger i = 0; i < 4; i++) {
        NSMenuItem *item = [[NSMenuItem alloc] initWithTitle:themeTitles[(NSUInteger)i] action:@selector(menuBarThemeMenu:) keyEquivalent:@""];
        item.target = self; item.tag = i;
        item.state = (i == themeSel) ? NSControlStateValueOn : NSControlStateValueOff;
        [appMenu addItem:item];
    }
    appItem.submenu = appMenu;
    [menu addItem:appItem];

    NSMenuItem *detailItem = [[NSMenuItem alloc] initWithTitle:PZLoc(@"detail.mode") action:nil keyEquivalent:@""];
    NSMenu *detailMenu = [[NSMenu alloc] initWithTitle:PZLoc(@"detail.mode")];
    NSInteger detailSel = [[NSUserDefaults standardUserDefaults] integerForKey:@"PZUIMode"];
    NSArray<NSString *> *detailTitles = @[PZLoc(@"detail.detailed"), PZLoc(@"detail.minimal")];
    for (NSInteger i = 0; i < 2; i++) {
        NSMenuItem *item = [[NSMenuItem alloc] initWithTitle:detailTitles[(NSUInteger)i] action:@selector(detailMenu:) keyEquivalent:@""];
        item.target = self; item.tag = i;
        item.state = (i == detailSel) ? NSControlStateValueOn : NSControlStateValueOff;
        [detailMenu addItem:item];
    }
    detailItem.submenu = detailMenu;
    [menu addItem:detailItem];

    NSMenuItem *updatesItem = [[NSMenuItem alloc] initWithTitle:PZLoc(@"updates.menu") action:nil keyEquivalent:@""];
    NSMenu *updatesMenu = [[NSMenu alloc] initWithTitle:PZLoc(@"updates.menu")];
    NSMenuItem *checkItem = [[NSMenuItem alloc] initWithTitle:PZLoc(@"update.check") action:@selector(checkForUpdates:) keyEquivalent:@""];
    checkItem.target = self; checkItem.image = PZSymbol(@"arrow.triangle.2.circlepath", 13.0, NSFontWeightRegular);
    [updatesMenu addItem:checkItem];
    NSMenuItem *autoItem = [[NSMenuItem alloc] initWithTitle:PZLoc(@"update.auto") action:@selector(toggleAutoUpdates:) keyEquivalent:@""];
    autoItem.target = self; autoItem.state = [self autoUpdatesEnabled] ? NSControlStateValueOn : NSControlStateValueOff;
    [updatesMenu addItem:autoItem];
    [updatesMenu addItem:NSMenuItem.separatorItem];
    NSMenuItem *logItem = [[NSMenuItem alloc] initWithTitle:PZLoc(@"changelog") action:@selector(showChangelog:) keyEquivalent:@""];
    logItem.target = self; logItem.image = PZSymbol(@"doc.text", 13.0, NSFontWeightRegular);
    [updatesMenu addItem:logItem];
    updatesItem.submenu = updatesMenu;
    [menu addItem:updatesItem];

    NSMenuItem *tempItem = [[NSMenuItem alloc] initWithTitle:PZLoc(@"temperature") action:nil keyEquivalent:@""];
    NSMenu *tempMenu = [[NSMenu alloc] initWithTitle:PZLoc(@"temperature")];
    NSArray<NSString *> *tempTitles = @[PZLoc(@"celsius"), PZLoc(@"fahrenheit")];
    NSInteger tempSel = [[NSUserDefaults standardUserDefaults] integerForKey:@"PZTemperatureUnit"];
    for (NSInteger i = 0; i < 2; i++) {
        NSMenuItem *item = [[NSMenuItem alloc] initWithTitle:tempTitles[i] action:@selector(temperatureMenu:) keyEquivalent:@""];
        item.target = self; item.tag = i;
        item.state = (i == tempSel) ? NSControlStateValueOn : NSControlStateValueOff;
        [tempMenu addItem:item];
    }
    tempItem.submenu = tempMenu;
    [menu addItem:tempItem];

    NSMenuItem *weatherItem = [[NSMenuItem alloc] initWithTitle:PZLoc(@"weather.location") action:nil keyEquivalent:@""];
    NSMenu *weatherMenu = [[NSMenu alloc] initWithTitle:PZLoc(@"weather.location")];
    NSArray<NSString *> *siteKeys = @[@"city.budapest", @"city.london", @"city.newyork", @"city.losangeles", @"city.tokyo", @"city.sydney"];
    NSInteger siteSel = [[NSUserDefaults standardUserDefaults] integerForKey:@"PZWeatherLocation"];
    for (NSInteger i = 0; i < 6; i++) {
        NSMenuItem *item = [[NSMenuItem alloc] initWithTitle:PZLoc(siteKeys[i]) action:@selector(weatherLocationMenu:) keyEquivalent:@""];
        item.target = self; item.tag = i;
        item.state = (i == siteSel) ? NSControlStateValueOn : NSControlStateValueOff;
        [weatherMenu addItem:item];
    }
    [weatherMenu addItem:NSMenuItem.separatorItem];
    NSMenuItem *customSite = [[NSMenuItem alloc] initWithTitle:PZLoc(@"weather.custom.menu") action:@selector(weatherCustomLocation:) keyEquivalent:@""];
    customSite.target = self; customSite.tag = 6;
    customSite.state = (siteSel == 6) ? NSControlStateValueOn : NSControlStateValueOff;
    [weatherMenu addItem:customSite];
    weatherItem.submenu = weatherMenu;
    [menu addItem:weatherItem];

    NSMenuItem *rulesItem = [[NSMenuItem alloc] initWithTitle:PZLoc(@"rules.menu") action:nil keyEquivalent:@""];
    NSMenu *rulesMenu = [[NSMenu alloc] initWithTitle:PZLoc(@"rules.menu")];
    NSArray<NSString *> *ruleToggleKeys = @[@"rule.cpu", @"rule.memory", @"rule.disk", @"rule.battery", @"rule.temperature"];
    for (NSInteger i = 0; i < 5; i++) {
        NSMenuItem *item = [[NSMenuItem alloc] initWithTitle:PZLoc(ruleToggleKeys[(NSUInteger)i]) action:@selector(toggleRuleMenu:) keyEquivalent:@""];
        item.target = self;
        item.tag = i + 1;
        item.state = [self ruleEnabled:i + 1] ? NSControlStateValueOn : NSControlStateValueOff;
        [rulesMenu addItem:item];
    }
    [rulesMenu addItem:NSMenuItem.separatorItem];
    [self addChoiceSubmenuToMenu:rulesMenu title:PZLoc(@"rule.thr.cpu") action:@selector(ruleCpuMenu:) key:@"PZRuleCpu" values:@[@70, @80, @90, @95] labels:@[@"70%", @"80%", @"90%", @"95%"] defaultValue:90];
    [self addChoiceSubmenuToMenu:rulesMenu title:PZLoc(@"rule.thr.disk") action:@selector(ruleDiskMenu:) key:@"PZRuleDisk" values:@[@5, @8, @10, @15] labels:@[@"5%", @"8%", @"10%", @"15%"] defaultValue:8];
    [self addChoiceSubmenuToMenu:rulesMenu title:PZLoc(@"rule.thr.battery") action:@selector(ruleBatteryMenu:) key:@"PZRuleBattery" values:@[@10, @15, @20, @25] labels:@[@"10%", @"15%", @"20%", @"25%"] defaultValue:20];
    [self addChoiceSubmenuToMenu:rulesMenu title:PZLoc(@"rule.thr.temp") action:@selector(ruleTempMenu:) key:@"PZRuleTemp" values:@[@85, @90, @95, @100] labels:@[@"85 °C", @"90 °C", @"95 °C", @"100 °C"] defaultValue:95];
    [self addChoiceSubmenuToMenu:rulesMenu title:PZLoc(@"rule.thr.cooldown") action:@selector(ruleCooldownMenu:) key:@"PZRuleCooldown" values:@[@60, @300, @900] labels:@[PZLocFormat(@"rule.minutes", 1), PZLocFormat(@"rule.minutes", 5), PZLocFormat(@"rule.minutes", 15)] defaultValue:300];
    rulesItem.submenu = rulesMenu;
    [menu addItem:rulesItem];

    NSMenuItem *menubarItem = [[NSMenuItem alloc] initWithTitle:PZLoc(@"menubar") action:nil keyEquivalent:@""];
    NSMenu *menubarMenu = [[NSMenu alloc] initWithTitle:PZLoc(@"menubar")];
    NSArray<NSString *> *moduleKeys = @[@"menubar.mod.cpu", @"menubar.mod.memory", @"menubar.mod.disk", @"menubar.mod.network",
                                        @"menubar.mod.sensors", @"menubar.mod.gpu", @"menubar.mod.battery", @"menubar.mod.power"];
    NSUInteger moduleMask = [self menuBarModuleMask];
    for (NSInteger i = 0; i < 8; i++) {
        NSMenuItem *item = [[NSMenuItem alloc] initWithTitle:PZLoc(moduleKeys[(NSUInteger)i]) action:@selector(toggleMenuBarModule:) keyEquivalent:@""];
        item.target = self;
        item.tag = i;
        item.state = (moduleMask & (1u << (NSUInteger)i)) ? NSControlStateValueOn : NSControlStateValueOff;
        [menubarMenu addItem:item];
    }
    [menubarMenu addItem:NSMenuItem.separatorItem];
    NSMenuItem *labelsItem = [[NSMenuItem alloc] initWithTitle:PZLoc(@"menubar.labels") action:@selector(toggleMenuBarLabels:) keyEquivalent:@""];
    labelsItem.target = self;
    labelsItem.state = [self menuBarLabelsEnabled] ? NSControlStateValueOn : NSControlStateValueOff;
    [menubarMenu addItem:labelsItem];
    NSMenuItem *graphsItem = [[NSMenuItem alloc] initWithTitle:PZLoc(@"menubar.graphs") action:@selector(toggleMenuBarGraphs:) keyEquivalent:@""];
    graphsItem.target = self;
    graphsItem.state = [self menuBarGraphsEnabled] ? NSControlStateValueOn : NSControlStateValueOff;
    [menubarMenu addItem:graphsItem];
    [menubarMenu addItem:NSMenuItem.separatorItem];
    NSMenuItem *allModulesItem = [[NSMenuItem alloc] initWithTitle:PZLoc(@"menubar.showall") action:@selector(menuBarShowAll:) keyEquivalent:@""];
    allModulesItem.target = self;
    [menubarMenu addItem:allModulesItem];
    NSMenuItem *resetModulesItem = [[NSMenuItem alloc] initWithTitle:PZLoc(@"menubar.reset") action:@selector(menuBarReset:) keyEquivalent:@""];
    resetModulesItem.target = self;
    [menubarMenu addItem:resetModulesItem];
    menubarItem.submenu = menubarMenu;
    [menu addItem:menubarItem];

    NSMenuItem *pagesItem = [[NSMenuItem alloc] initWithTitle:PZLoc(@"pages") action:nil keyEquivalent:@""];
    NSMenu *pagesMenu = [[NSMenu alloc] initWithTitle:PZLoc(@"pages")];
    NSArray<NSString *> *pageKeys = PZTabKeys();
    for (NSInteger i = 0; i < (NSInteger)pageKeys.count; i++) {
        NSMenuItem *item = [[NSMenuItem alloc] initWithTitle:PZLoc(pageKeys[(NSUInteger)i]) action:@selector(togglePageMenu:) keyEquivalent:@""];
        item.target = self;
        item.tag = i;
        item.state = [self pageHidden:i] ? NSControlStateValueOff : NSControlStateValueOn;
        [pagesMenu addItem:item];
    }
    pagesItem.submenu = pagesMenu;
    [menu addItem:pagesItem];

    NSMenuItem *login = [[NSMenuItem alloc] initWithTitle:PZLoc(@"login") action:@selector(toggleLogin:) keyEquivalent:@""];
    login.target = self;
    login.state = self.loginEnabled ? NSControlStateValueOn : NSControlStateValueOff;
    [menu addItem:login];
    [menu addItem:NSMenuItem.separatorItem];
    NSMenuItem *alerts = [[NSMenuItem alloc] initWithTitle:PZLoc(@"alerts.enable") action:@selector(toggleAlerts:) keyEquivalent:@""];
    alerts.target = self;
    alerts.state = self.alertsEnabled ? NSControlStateValueOn : NSControlStateValueOff;
    [menu addItem:alerts];
    [menu addItem:NSMenuItem.separatorItem];
    NSMenuItem *support = [[NSMenuItem alloc] initWithTitle:PZLoc(@"support.menu") action:@selector(supportClicked:) keyEquivalent:@""];
    support.target = self;
    support.image = PZSymbol(@"heart", 13.0, NSFontWeightRegular);
    [menu addItem:support];
    return menu;
}

- (void)supportClicked:(id)sender {
    (void)sender;
    NSURL *url = [NSURL URLWithString:@"https://ko-fi.com/balazsrosta"];
    if (url) [[NSWorkspace sharedWorkspace] openURL:url];
}

- (void)addChoiceSubmenuToMenu:(NSMenu *)menu title:(NSString *)title action:(SEL)action key:(NSString *)defaultsKey values:(NSArray<NSNumber *> *)values labels:(NSArray<NSString *> *)labels defaultValue:(NSInteger)defaultValue {
    NSMenuItem *parent = [[NSMenuItem alloc] initWithTitle:title action:nil keyEquivalent:@""];
    NSMenu *sub = [[NSMenu alloc] initWithTitle:title];
    id saved = [[NSUserDefaults standardUserDefaults] objectForKey:defaultsKey];
    NSInteger current = saved ? [[NSUserDefaults standardUserDefaults] integerForKey:defaultsKey] : defaultValue;
    for (NSUInteger i = 0; i < values.count; i++) {
        NSMenuItem *item = [[NSMenuItem alloc] initWithTitle:labels[i] action:action keyEquivalent:@""];
        item.target = self;
        item.tag = values[i].integerValue;
        item.state = (item.tag == current) ? NSControlStateValueOn : NSControlStateValueOff;
        [sub addItem:item];
    }
    parent.submenu = sub;
    [menu addItem:parent];
}

- (void)weatherLocationMenu:(NSMenuItem *)sender {
    [[NSUserDefaults standardUserDefaults] setInteger:sender.tag forKey:@"PZWeatherLocation"];
    _pendingAction = (int)((1u << 8) | 9u);
}

- (BOOL)parseCoordinateText:(NSString *)text lat:(double *)lat lon:(double *)lon {
    if (text.length == 0) return NO;
    NSString *s = [text stringByReplacingOccurrencesOfString:@"°" withString:@""];
    s = [s stringByReplacingOccurrencesOfString:@";" withString:@","];
    NSArray<NSString *> *rawParts = [s componentsSeparatedByCharactersInSet:[NSCharacterSet characterSetWithCharactersInString:@", \t"]];
    NSMutableArray<NSString *> *parts = [NSMutableArray array];
    for (NSString *p in rawParts) {
        if (p.length > 0) [parts addObject:p];
    }
    if (parts.count != 2) return NO;
    double values[2] = {0.0, 0.0};
    for (int i = 0; i < 2; i++) {
        NSScanner *scanner = [NSScanner scannerWithString:parts[i]];
        double v = 0.0;
        if (![scanner scanDouble:&v] || !scanner.isAtEnd) return NO;
        values[i] = v;
    }
    if (values[0] < -90.0 || values[0] > 90.0 || values[1] < -180.0 || values[1] > 180.0) return NO;
    if (lat) *lat = values[0];
    if (lon) *lon = values[1];
    return YES;
}

- (void)weatherCustomLocation:(id)sender {
    (void)sender;
    NSUserDefaults *d = [NSUserDefaults standardUserDefaults];
    NSAlert *alert = [[NSAlert alloc] init];
    alert.messageText = PZLoc(@"weather.custom.title");
    alert.informativeText = PZLoc(@"weather.custom.hint");
    [alert addButtonWithTitle:PZLoc(@"common.ok")];
    [alert addButtonWithTitle:PZLoc(@"common.cancel")];
    NSTextField *input = [[NSTextField alloc] initWithFrame:NSMakeRect(0, 0, 300, 24)];
    input.placeholderString = PZLoc(@"weather.custom.placeholder");
    NSString *current = [d stringForKey:@"PZWeatherCustomName"] ?: @"";
    if (current.length == 0) {
        NSInteger idx = [d integerForKey:@"PZWeatherLocation"];
        NSArray<NSString *> *siteKeys = @[@"city.budapest", @"city.london", @"city.newyork", @"city.losangeles", @"city.tokyo", @"city.sydney"];
        if (idx >= 0 && idx < (NSInteger)siteKeys.count) current = PZLoc(siteKeys[(NSUInteger)idx]);
    }
    input.stringValue = current;
    alert.accessoryView = input;
    alert.window.initialFirstResponder = input;
    if ([alert runModal] != NSAlertFirstButtonReturn) return;
    NSCharacterSet *ws = [NSCharacterSet whitespaceAndNewlineCharacterSet];
    NSString *raw = [[input.stringValue stringByTrimmingCharactersInSet:ws] stringByReplacingOccurrencesOfString:@"|" withString:@" "];
    raw = [raw stringByTrimmingCharactersInSet:ws];
    if (raw.length == 0) {
        NSBeep();
        return;
    }
    double lat = 0.0, lon = 0.0;
    if ([self parseCoordinateText:raw lat:&lat lon:&lon]) {
        [d setObject:@"" forKey:@"PZWeatherCustomQuery"];
        [d setObject:[NSString stringWithFormat:@"%.4f", lat] forKey:@"PZWeatherCustomLat"];
        [d setObject:[NSString stringWithFormat:@"%.4f", lon] forKey:@"PZWeatherCustomLon"];
        [d setObject:raw forKey:@"PZWeatherCustomName"];
    } else {
        [d setObject:raw forKey:@"PZWeatherCustomQuery"];
        [d setObject:@"" forKey:@"PZWeatherCustomLat"];
        [d setObject:@"" forKey:@"PZWeatherCustomLon"];
        [d setObject:raw forKey:@"PZWeatherCustomName"];
    }
    [d setInteger:6 forKey:@"PZWeatherLocation"];
    _pendingAction = (int)((1u << 8) | 9u);
}

- (void)ruleCpuMenu:(NSMenuItem *)sender { [[NSUserDefaults standardUserDefaults] setInteger:sender.tag forKey:@"PZRuleCpu"]; }
- (void)ruleDiskMenu:(NSMenuItem *)sender { [[NSUserDefaults standardUserDefaults] setInteger:sender.tag forKey:@"PZRuleDisk"]; }
- (void)ruleBatteryMenu:(NSMenuItem *)sender { [[NSUserDefaults standardUserDefaults] setInteger:sender.tag forKey:@"PZRuleBattery"]; }
- (void)ruleTempMenu:(NSMenuItem *)sender { [[NSUserDefaults standardUserDefaults] setInteger:sender.tag forKey:@"PZRuleTemp"]; }
- (void)ruleCooldownMenu:(NSMenuItem *)sender { [[NSUserDefaults standardUserDefaults] setInteger:sender.tag forKey:@"PZRuleCooldown"]; }

- (NSUInteger)ruleEnabledMask {
    id value = [[NSUserDefaults standardUserDefaults] objectForKey:@"PZRuleEnabledMask"];
    NSUInteger mask = [value isKindOfClass:NSNumber.class] ? (NSUInteger)[value unsignedIntegerValue] : 0x1Fu;
    return mask & 0x1Fu;
}

- (BOOL)ruleEnabled:(NSInteger)kind {
    if (kind < 1 || kind > 5) return NO;
    return ([self ruleEnabledMask] & (1u << (NSUInteger)(kind - 1))) != 0u;
}

- (void)setRule:(NSInteger)kind enabled:(BOOL)enabled {
    if (kind < 1 || kind > 5) return;
    NSUInteger bit = 1u << (NSUInteger)(kind - 1);
    NSUInteger mask = [self ruleEnabledMask];
    mask = enabled ? (mask | bit) : (mask & ~bit);
    [[NSUserDefaults standardUserDefaults] setInteger:(NSInteger)mask forKey:@"PZRuleEnabledMask"];
}

- (void)toggleRuleMenu:(NSMenuItem *)sender {
    if (sender.tag < 1 || sender.tag > 5) return;
    BOOL next = ![self ruleEnabled:sender.tag];
    [self setRule:sender.tag enabled:next];
    sender.state = next ? NSControlStateValueOn : NSControlStateValueOff;
}

- (void)toggleRuleButton:(NSButton *)sender {
    if (sender.tag < 1 || sender.tag > 5) return;
    BOOL next = ![self ruleEnabled:sender.tag];
    [self setRule:sender.tag enabled:next];
    sender.state = next ? NSControlStateValueOn : NSControlStateValueOff;
}

- (void)menuBarModeMenu:(NSMenuItem *)sender {
    [[NSUserDefaults standardUserDefaults] setInteger:sender.tag forKey:@"PZMenuBarMode"];
    [self updateStatusItem];
}

- (NSUInteger)menuBarModuleMask {
    const char *envMask = getenv("PRISM_MENUBAR_MODULES");
    if (envMask != NULL) {
        NSUInteger mask = (NSUInteger)strtol(envMask, NULL, 0) & 0xFFu;
        if (mask != 0u) return mask;
    }
    NSUserDefaults *d = [NSUserDefaults standardUserDefaults];
    id value = [d objectForKey:@"PZMenuBarModules"];
    NSUInteger mask = 0u;
    if ([value isKindOfClass:NSNumber.class]) {
        mask = [value unsignedIntegerValue];
    } else {
        NSInteger mode = [d objectForKey:@"PZMenuBarMode"] ? [d integerForKey:@"PZMenuBarMode"] : 0;
        if (mode == 1) mask = 1u;
        else if (mode == 2) mask = 2u;
        else if (mode == 3) mask = 1u | 2u | 8u;
        else mask = 1u | 2u;
    }
    mask &= 0xFFu;
    if (mask == 0u) mask = 1u | 2u;
    return mask;
}

- (BOOL)menuBarModuleEnabled:(NSInteger)index {
    if (index < 0 || index > 7) return NO;
    return ([self menuBarModuleMask] & (1u << (NSUInteger)index)) != 0u;
}

- (BOOL)menuBarLabelsEnabled {
    const char *env = getenv("PRISM_MENUBAR_LABELS");
    if (env != NULL) return atoi(env) != 0;
    NSUserDefaults *d = [NSUserDefaults standardUserDefaults];
    id value = [d objectForKey:@"PZMenuBarLabels"];
    return [value isKindOfClass:NSNumber.class] ? [value boolValue] : YES;
}

- (BOOL)menuBarGraphsEnabled {
    const char *env = getenv("PRISM_MENUBAR_GRAPHS");
    if (env != NULL) return atoi(env) != 0;
    NSUserDefaults *d = [NSUserDefaults standardUserDefaults];
    id value = [d objectForKey:@"PZMenuBarGraphs"];
    return [value isKindOfClass:NSNumber.class] ? [value boolValue] : YES;
}

- (void)toggleMenuBarModule:(NSMenuItem *)sender {
    NSInteger index = sender.tag;
    if (index < 0 || index > 7) return;
    NSUInteger bit = 1u << (NSUInteger)index;
    NSUInteger mask = [self menuBarModuleMask];
    NSUInteger next = mask ^ bit;
    if (next == 0u) {
        NSBeep();
        sender.state = NSControlStateValueOn;
        return;
    }
    [[NSUserDefaults standardUserDefaults] setInteger:(NSInteger)next forKey:@"PZMenuBarModules"];
    sender.state = (next & bit) ? NSControlStateValueOn : NSControlStateValueOff;
    [self updateStatusItem];
}

- (void)toggleMenuBarLabels:(NSMenuItem *)sender {
    BOOL next = ![self menuBarLabelsEnabled];
    [[NSUserDefaults standardUserDefaults] setBool:next forKey:@"PZMenuBarLabels"];
    sender.state = next ? NSControlStateValueOn : NSControlStateValueOff;
    [self updateStatusItem];
}

- (void)toggleMenuBarGraphs:(NSMenuItem *)sender {
    BOOL next = ![self menuBarGraphsEnabled];
    [[NSUserDefaults standardUserDefaults] setBool:next forKey:@"PZMenuBarGraphs"];
    sender.state = next ? NSControlStateValueOn : NSControlStateValueOff;
    [self updateStatusItem];
}

- (void)menuBarShowAll:(NSMenuItem *)sender {
    (void)sender;
    [[NSUserDefaults standardUserDefaults] setInteger:0xFF forKey:@"PZMenuBarModules"];
    [self updateStatusItem];
}

- (void)menuBarReset:(NSMenuItem *)sender {
    (void)sender;
    NSUserDefaults *d = [NSUserDefaults standardUserDefaults];
    [d setInteger:0x03 forKey:@"PZMenuBarModules"];
    [d setBool:YES forKey:@"PZMenuBarLabels"];
    [d setBool:YES forKey:@"PZMenuBarGraphs"];
    [self updateStatusItem];
}

- (NSInteger)menuBarTheme {
    const char *env = getenv("PRISM_MENUBAR_THEME");
    if (env != NULL) {
        if (strcasecmp(env, "oled") == 0) return 1;
        if (strcasecmp(env, "graphite") == 0) return 2;
        if (strcasecmp(env, "bare") == 0) return 3;
        if (strcasecmp(env, "glass") == 0) return 0;
    }
    NSInteger theme = [[NSUserDefaults standardUserDefaults] integerForKey:@"PZMenuBarTheme"];
    if (theme < 0 || theme > 3) theme = 0;
    return theme;
}

// Colours and geometry for the menu bar capsule themes. Glass adapts to the
// menu bar's appearance; OLED and Graphite are fixed dark capsules; Bare draws
// no capsule at all and follows the menu bar's own text colour.
- (NSDictionary *)menuBarPaletteForDark:(BOOL)dark {
    NSInteger theme = [self menuBarTheme];
    BOOL effectiveDark = dark;
    BOOL capsule = YES;
    CGFloat padX = 9.0;
    NSColor *top = nil, *bottom = nil, *rim = nil, *primary = nil, *secondary = nil, *separator = nil, *bar = nil;
    if (theme == 1) {
        // OLED: a near-black capsule with a hairline rim, made to melt into a
        // black OLED menu bar instead of sitting on it as a grey glass box.
        effectiveDark = YES;
        top = PZRGB(0.055, 0.055, 0.062, 0.96);
        bottom = PZRGB(0.018, 0.018, 0.022, 0.96);
        rim = PZRGB(1, 1, 1, 0.11);
        primary = PZRGB(0.97, 0.97, 0.97, 0.96);
        secondary = PZRGB(0.97, 0.97, 0.97, 0.54);
        separator = PZRGB(1, 1, 1, 0.14);
        bar = PZRGB(0.95, 0.95, 0.95, 0.88);
    } else if (theme == 2) {
        // Graphite: an opaque dark capsule that keeps contrast on any wallpaper.
        effectiveDark = YES;
        top = PZRGB(0.20, 0.20, 0.22, 0.97);
        bottom = PZRGB(0.115, 0.115, 0.13, 0.97);
        rim = PZRGB(1, 1, 1, 0.17);
        primary = PZRGB(0.97, 0.98, 0.98, 0.97);
        secondary = PZRGB(0.97, 0.98, 0.98, 0.64);
        separator = PZRGB(1, 1, 1, 0.16);
        bar = PZRGB(0.96, 0.97, 0.97, 0.86);
    } else if (theme == 3) {
        // Bare: no background; the image uses the menu bar's adaptive colour.
        effectiveDark = dark;
        capsule = NO;
        padX = 6.5;
        if (dark) {
            primary = PZRGB(0.96, 0.99, 0.98, 0.97);
            secondary = PZRGB(0.96, 0.99, 0.98, 0.66);
            separator = PZRGB(1, 1, 1, 0.22);
            bar = PZRGB(0.96, 0.99, 0.98, 0.88);
        } else {
            primary = PZRGB(0.05, 0.11, 0.10, 0.94);
            secondary = PZRGB(0.05, 0.11, 0.10, 0.62);
            separator = PZRGB(0, 0, 0, 0.16);
            bar = PZRGB(0.05, 0.11, 0.10, 0.82);
        }
    } else {
        // Glass (default): the adaptive frosted capsule.
        top = dark ? PZRGB(1, 1, 1, 0.16) : PZRGB(0, 0, 0, 0.075);
        bottom = dark ? PZRGB(1, 1, 1, 0.085) : PZRGB(0, 0, 0, 0.035);
        rim = dark ? PZRGB(1, 1, 1, 0.18) : PZRGB(0, 0, 0, 0.12);
        primary = dark ? PZRGB(0.96, 0.99, 0.98, 0.97) : PZRGB(0.05, 0.11, 0.10, 0.94);
        secondary = dark ? PZRGB(0.96, 0.99, 0.98, 0.68) : PZRGB(0.05, 0.11, 0.10, 0.58);
        separator = dark ? PZRGB(1, 1, 1, 0.18) : PZRGB(0, 0, 0, 0.14);
        bar = dark ? PZRGB(1, 1, 1, 0.88) : PZRGB(0.05, 0.11, 0.10, 0.80);
    }
    return @{
        @"theme": @(theme), @"dark": @(effectiveDark), @"capsule": @(capsule), @"padX": @(padX),
        @"top": top ?: NSNull.null, @"bottom": bottom ?: NSNull.null, @"rim": rim ?: NSNull.null,
        @"primary": primary, @"secondary": secondary, @"separator": separator, @"bar": bar,
    };
}

- (void)menuBarThemeMenu:(NSMenuItem *)sender {
    NSInteger theme = sender.tag;
    if (theme < 0 || theme > 3) return;
    [[NSUserDefaults standardUserDefaults] setInteger:theme forKey:@"PZMenuBarTheme"];
    [self updateStatusItem];
}

- (BOOL)detailedMode {
    if (getenv("PRISM_MINIMAL_UI") != NULL) return NO;
    return [[NSUserDefaults standardUserDefaults] integerForKey:@"PZUIMode"] != 1;
}

- (CGFloat)pageContentHeight {
    return [self detailedMode] ? 632.0 : 476.0;
}

- (CGFloat)neededContentHeightForPage:(NSInteger)page snapshot:(NSDictionary *)snap {
    CGFloat base = [self pageContentHeight];
    if (!snap) return base;
    CGFloat need = base;
    if ([self detailedMode]) {
        if (page == 4) {
            NSDictionary *disk = PZDict(snap, @"disk");
            NSInteger n = (NSInteger)PZArr(disk, @"volumes").count;
            NSInteger nv = (NSInteger)PZArr(disk, @"nvme").count;
            need = MAX(need, PZDiskPageHeightForVolumes(n, nv, YES));
        } else if (page == 5) {
            NSInteger n = (NSInteger)PZArr(PZDict(snap, @"network"), @"ifaces").count;
            need = MAX(need, PZNetworkPageHeightForInterfaces(n, YES));
        } else if (page == 8) {
            need = PZSensorsPageHeightForSnapshot(snap);
        }
    } else {
        if (page == 4) {
            NSDictionary *disk = PZDict(snap, @"disk");
            NSInteger n = (NSInteger)PZArr(disk, @"volumes").count;
            NSInteger nv = (NSInteger)PZArr(disk, @"nvme").count;
            need = MAX(need, PZDiskPageHeightForVolumes(n, nv, NO));
        } else if (page == 5) {
            NSInteger n = (NSInteger)PZArr(PZDict(snap, @"network"), @"ifaces").count;
            need = MAX(need, PZNetworkPageHeightForInterfaces(n, NO));
        } else if (page == 9 && PZBool(PZDict(snap, @"ups"), @"present")) {
            need = MAX(need, 654.0);
        }
    }
    return need;
}

- (CGFloat)panelHeightForContentHeight:(CGFloat)contentH screen:(NSScreen *)screen {
    NSScreen *scr = screen ?: NSScreen.mainScreen;
    NSRect vf = scr ? scr.visibleFrame : NSMakeRect(0, 0, 1440, 900);
    CGFloat maxH = (NSMaxY(vf) - 4.0) - (NSMinY(vf) + 8.0);
    CGFloat cap = MAX(420.0, maxH);
    return MIN(MAX(contentH + 124.0, 420.0), cap);
}

- (void)resizePanelForVisiblePage {
    if (!_panel || !_panel.isVisible) return;
    NSScreen *screen = _panel.screen ?: NSScreen.mainScreen;
    CGFloat need = [self neededContentHeightForPage:_tabIndex snapshot:_snapshot];
    CGFloat targetH = [self panelHeightForContentHeight:need screen:screen];
    NSRect f = _panel.frame;
    if (fabs(NSHeight(f) - targetH) < 0.5) return;
    NSRect vf = screen ? screen.visibleFrame : NSMakeRect(0, 0, 1440, 900);
    CGFloat top = MIN(NSMaxY(f), NSMaxY(vf) - 4.0);
    f.size.height = targetH;
    f.origin.x = MAX(NSMinX(vf) + 8.0, MIN(NSMinX(f), NSMaxX(vf) - 400.0 - 8.0));
    f.origin.y = top - targetH;
    if (f.origin.y < NSMinY(vf) + 8.0) f.origin.y = NSMinY(vf) + 8.0;
    if (NSMaxY(f) > NSMaxY(vf) - 4.0) f.origin.y = NSMaxY(vf) - 4.0 - targetH;
    [_panel setFrame:f display:YES];
    [self layoutContentForPanelHeight:targetH preserveScroll:YES];
}

- (void)syncContentHeightForVisiblePage {
    if (!_contentView || _tabIndex < 0 || _tabIndex >= (NSInteger)_pages.count) return;
    CGFloat h = [self neededContentHeightForPage:_tabIndex snapshot:_snapshot];
    CGFloat oldH = NSHeight(_contentView.frame);
    NSRect cf = _contentView.frame;
    if (fabs(oldH - h) > 0.1) { cf.size.height = h; _contentView.frame = cf; }
    NSView *page = _pages[(NSUInteger)_tabIndex];
    NSRect pf = page.frame;
    if (fabs(NSHeight(pf) - h) > 0.1) { pf.size.height = h; page.frame = pf; }
    if (h < oldH - 0.1 && _contentScroll) {
        NSClipView *clip = _contentScroll.contentView;
        NSPoint origin = clip.bounds.origin;
        CGFloat maxY = MAX(0.0, h - NSHeight(clip.bounds));
        if (origin.y > maxY) {
            origin.y = maxY;
            [clip scrollToPoint:origin];
            [_contentScroll reflectScrolledClipView:clip];
        }
    }
    [self resizePanelForVisiblePage];
}

- (CGFloat)desiredPanelHeight {
    return [self pageContentHeight] + 124.0;
}

- (void)layoutContentForPanelHeight:(CGFloat)panelH preserveScroll:(BOOL)preserveScroll {
    if (!_rootView) return;
    _rootView.frame = NSMakeRect(0, 0, 400, panelH);
    if (_panelBacking) _panelBacking.frame = _rootView.bounds;
    CGFloat scrollH = MAX(120.0, panelH - 124.0);
    _contentScroll.frame = NSMakeRect(16, 106, 368, scrollH);
    if (!preserveScroll) {
        [_contentScroll.contentView scrollToPoint:NSMakePoint(0, 0)];
        [_contentScroll reflectScrolledClipView:_contentScroll.contentView];
    } else if (_contentView) {
        NSClipView *clip = _contentScroll.contentView;
        NSPoint origin = clip.bounds.origin;
        CGFloat maxY = MAX(0.0, NSHeight(_contentView.frame) - NSHeight(clip.bounds));
        if (origin.y > maxY) origin.y = maxY;
        if (origin.y < 0.0) origin.y = 0.0;
        [clip scrollToPoint:origin];
        [_contentScroll reflectScrolledClipView:clip];
    }
}

- (void)layoutContentForPanelHeight:(CGFloat)panelH {
    [self layoutContentForPanelHeight:panelH preserveScroll:NO];
}

- (void)buildPagesInView:(PZPageView *)content detailed:(BOOL)detailed {
    NSMutableArray<NSView *> *pages = [NSMutableArray array];
    NSMutableArray<PZApplyBlock> *appliers = [NSMutableArray array];
    PZApplyBlock apply = nil;
    PZPageView *p = nil;
#define PZ_ADD_PAGE(builder) \
    p = builder; p.hidden = YES; [content addSubview:p]; \
    [pages addObject:p]; [appliers addObject:[apply copy]];
    if (detailed) {
        PZ_ADD_PAGE(PZBuildHoverCard(&apply))
        PZ_ADD_PAGE(PZBuildDetailedDashboard(&apply))
        PZ_ADD_PAGE(PZBuildDetailedCPU(&apply))
        PZ_ADD_PAGE(PZBuildDetailedMemory(&apply))
        PZ_ADD_PAGE(PZBuildDetailedDisk(&apply))
        PZ_ADD_PAGE(PZBuildDetailedNetwork(&apply))
        PZ_ADD_PAGE(PZBuildDetailedGPU(&apply))
        PZ_ADD_PAGE(PZBuildDetailedBattery(self, &apply))
        PZ_ADD_PAGE(PZBuildDetailedSensors(self, &apply))
        PZ_ADD_PAGE(PZBuildDetailedPower(&apply))
        PZ_ADD_PAGE(PZBuildDetailedWeather(&apply))
        PZ_ADD_PAGE(PZBuildDetailedClock(&apply))
        PZ_ADD_PAGE(PZBuildDetailedRules(&apply, self))
    } else {
        PZ_ADD_PAGE(PZBuildOverview(&apply))
        PZ_ADD_PAGE(PZBuildDashboard(&apply))
        PZ_ADD_PAGE(PZBuildCPU(&apply))
        PZ_ADD_PAGE(PZBuildMemory(&apply))
        PZ_ADD_PAGE(PZBuildDisk(&apply))
        PZ_ADD_PAGE(PZBuildNetwork(&apply))
        PZ_ADD_PAGE(PZBuildGPU(&apply))
        PZ_ADD_PAGE(PZBuildBattery(self, &apply))
        PZ_ADD_PAGE(PZBuildSensors(self, &apply))
        PZ_ADD_PAGE(PZBuildPower(&apply))
        PZ_ADD_PAGE(PZBuildWeather(&apply))
        PZ_ADD_PAGE(PZBuildClock(&apply))
        PZ_ADD_PAGE(PZBuildRules(&apply, self))
    }
#undef PZ_ADD_PAGE
    _pages = [pages copy];
    _appliers = [appliers copy];
}

- (void)rebuildPagesForDensity {
    _pageTransitionToken += 1;
    CGFloat pageH = [self pageContentHeight];
    PZPageView *content = [[PZPageView alloc] initWithFrame:NSMakeRect(0, 0, 368, pageH)];
    [self buildPagesInView:content detailed:[self detailedMode]];
    if (_contentView) [_contentView removeFromSuperview];
    _contentView = content;
    _contentPageHeight = pageH;
    _contentScroll.documentView = _contentView;
    [self showPage:_tabIndex];
}

- (void)detailMenu:(NSMenuItem *)sender {
    [[NSUserDefaults standardUserDefaults] setInteger:sender.tag forKey:@"PZUIMode"];
    BOOL wasShown = _panel != nil && _panel.isVisible;
    [self rebuildPagesForDensity];
    if (_snapshot) [self applyHeader:_snapshot];
    if (_panel) {
        NSScreen *screen = _panel.screen ?: NSScreen.mainScreen;
        CGFloat need = [self neededContentHeightForPage:_tabIndex snapshot:_snapshot];
        CGFloat newH = [self panelHeightForContentHeight:need screen:screen];
        if (wasShown) {
            NSRect f = _panel.frame;
            NSRect vf = screen ? screen.visibleFrame : NSMakeRect(0, 0, 1440, 900);
            CGFloat top = NSMaxY(f);
            f.size.height = newH;
            f.origin.y = top - newH;
            if (f.origin.y < NSMinY(vf) + 8.0) f.origin.y = NSMinY(vf) + 8.0;
            if (NSMaxY(f) > NSMaxY(vf) - 4.0) f.origin.y = NSMaxY(vf) - 4.0 - newH;
            [_panel setFrame:f display:YES];
        }
        [self layoutContentForPanelHeight:newH preserveScroll:NO];
    }
    if (_snapshot) [self applyVisiblePage];
    [self updateStatusItem];
}

- (BOOL)alertsEnabled {
    id value = [[NSUserDefaults standardUserDefaults] objectForKey:@"PZAlertsEnabled"];
    return value == nil ? YES : [value boolValue];
}

- (void)toggleAlerts:(NSMenuItem *)sender {
    (void)sender;
    BOOL next = !self.alertsEnabled;
    [[NSUserDefaults standardUserDefaults] setBool:next forKey:@"PZAlertsEnabled"];
    if (next) {
        [[UNUserNotificationCenter currentNotificationCenter] requestAuthorizationWithOptions:(UNAuthorizationOptionAlert | UNAuthorizationOptionSound) completionHandler:^(BOOL granted, NSError *error) {
            (void)granted; (void)error;
        }];
    }
}

- (void)deliverAlertKind:(NSInteger)kind value:(double)value {
    NSString *title = @"";
    NSString *body = @"";
    switch (kind) {
        case 1:
            title = PZLoc(@"notify.cpu.title");
            body = PZLocFormat(@"notify.cpu.body", PZFormatPercent(value));
            break;
        case 2: {
            int p = (int)value;
            NSString *level = PZLoc(p >= 4 ? @"pressure.critical" : @"pressure.warning");
            title = PZLoc(@"notify.memory.title");
            body = PZLocFormat(@"notify.memory.body", level);
            break;
        }
        case 3:
            title = PZLoc(@"notify.disk.title");
            body = PZLocFormat(@"notify.disk.body", PZLocFormat(@"rule.value.free", PZFormatPercent(value)));
            break;
        case 4:
            title = PZLoc(@"notify.battery.title");
            body = PZLocFormat(@"notify.battery.body", PZFormatPercent(value));
            break;
        case 5:
            title = PZLoc(@"notify.temp.title");
            body = PZLocFormat(@"notify.temp.body", PZFormatTemp(value, YES));
            break;
        default:
            return;
    }
    UNMutableNotificationContent *content = [[UNMutableNotificationContent alloc] init];
    content.title = title;
    content.body = body;
    NSString *ident = [NSString stringWithFormat:@"prism-%ld-%.0f", (long)kind, [NSDate date].timeIntervalSince1970];
    UNNotificationRequest *request = [UNNotificationRequest requestWithIdentifier:ident content:content trigger:nil];
    [[UNUserNotificationCenter currentNotificationCenter] addNotificationRequest:request withCompletionHandler:^(NSError *error) { (void)error; }];
}

- (void)deliverAlertsFromSnapshot:(NSDictionary *)snap {
    if (_renderDir.length > 0 || getenv("PRISM_SELFTEST") != NULL) return;
    if (!self.alertsEnabled) return;
    NSArray *fired = PZArr(snap, @"fired");
    for (NSDictionary *f in fired) {
        if (![f isKindOfClass:NSDictionary.class]) continue;
        [self deliverAlertKind:(NSInteger)PZNum(f, @"kind") value:PZNum(f, @"value")];
    }
}

- (NSMenu *)buildStatusMenu {
    NSMenu *menu = [[NSMenu alloc] initWithTitle:@"Prism"];
    NSMenuItem *refresh = [[NSMenuItem alloc] initWithTitle:PZLoc(@"refresh.menu") action:@selector(refreshNow:) keyEquivalent:@""];
    refresh.target = self; refresh.image = PZSymbol(@"arrow.clockwise", 13.0, NSFontWeightRegular);
    [menu addItem:refresh];
    NSMenuItem *pause = [[NSMenuItem alloc] initWithTitle:(_paused ? PZLoc(@"resume.menu") : PZLoc(@"pause.menu")) action:@selector(pauseToggle:) keyEquivalent:@""];
    pause.target = self; pause.image = PZSymbol(_paused ? @"play.fill" : @"pause.fill", 13.0, NSFontWeightRegular);
    [menu addItem:pause];
    [menu addItem:NSMenuItem.separatorItem];
    NSMenuItem *settings = [[NSMenuItem alloc] initWithTitle:PZLoc(@"settings") action:nil keyEquivalent:@""];
    settings.image = PZSymbol(@"gearshape", 13.0, NSFontWeightRegular);
    settings.submenu = [self buildSettingsMenu];
    [menu addItem:settings];
    [menu addItem:NSMenuItem.separatorItem];
    NSMenuItem *check = [[NSMenuItem alloc] initWithTitle:PZLoc(@"update.check") action:@selector(checkForUpdates:) keyEquivalent:@""];
    check.target = self; check.image = PZSymbol(@"arrow.triangle.2.circlepath", 13.0, NSFontWeightRegular);
    [menu addItem:check];
    NSMenuItem *log = [[NSMenuItem alloc] initWithTitle:PZLoc(@"changelog") action:@selector(showChangelog:) keyEquivalent:@""];
    log.target = self; log.image = PZSymbol(@"doc.text", 13.0, NSFontWeightRegular);
    [menu addItem:log];
    NSMenuItem *about = [[NSMenuItem alloc] initWithTitle:PZLoc(@"about") action:@selector(aboutClicked:) keyEquivalent:@""];
    about.target = self; about.image = PZSymbol(@"info.circle", 13.0, NSFontWeightRegular);
    [menu addItem:about];
    NSMenuItem *quit = [[NSMenuItem alloc] initWithTitle:PZLoc(@"quit") action:@selector(quitClicked:) keyEquivalent:@"q"];
    quit.target = self; quit.image = PZSymbol(@"power", 13.0, NSFontWeightRegular);
    [menu addItem:quit];
    return menu;
}

#pragma mark UI construction

- (void)buildStatusItem {
    _statusItem = [NSStatusBar.systemStatusBar statusItemWithLength:NSVariableStatusItemLength];
    NSStatusBarButton *button = _statusItem.button;
    button.target = self;
    button.action = @selector(statusItemClicked:);
    [button sendActionOn:(NSEventMaskLeftMouseUp | NSEventMaskRightMouseUp)];
    button.imagePosition = NSImageOnly;
    button.imageScaling = NSImageScaleNone;
    button.title = @"";
    button.toolTip = nil;
    button.accessibilityLabel = @"Prism";
    _statusDark = [self statusIsDark];
    _statusTheme = [self menuBarTheme];
    button.image = [self statusItemImageWithText:@"Prism" history:@[] dark:_statusDark reserveTextWidth:0];
    NSTrackingArea *tracking = [[NSTrackingArea alloc] initWithRect:button.bounds
                                                            options:(NSTrackingMouseEnteredAndExited | NSTrackingActiveAlways | NSTrackingInVisibleRect)
                                                              owner:self userInfo:nil];
    [button addTrackingArea:tracking];
}

- (NSButton *)headerButton:(NSString *)symbol tooltip:(NSString *)tip action:(SEL)action frame:(NSRect)frame {
    NSButton *b = [NSButton buttonWithImage:PZSymbol(symbol, 12.5, NSFontWeightMedium) target:self action:action];
    b.frame = frame;
    b.imagePosition = NSImageOnly;
    b.bordered = YES;
    b.toolTip = tip;
    b.accessibilityLabel = tip;
    if (@available(macOS 26.0, *)) {
        b.bezelStyle = getenv("PRISM_LEGACY_UI") ? NSBezelStyleToolbar : NSBezelStyleGlass;
    } else {
        b.bezelStyle = NSBezelStyleToolbar;
    }
    return b;
}

- (void)buildInterface {
    CGFloat pageH = [self pageContentHeight];
    CGFloat panelH = [self desiredPanelHeight];
    _rootView = [[PZRootView alloc] initWithFrame:NSMakeRect(0, 0, 400, panelH)];
    _backdrop = [[PZBackdropView alloc] initWithFrame:_rootView.bounds];
    _backdrop.autoresizingMask = NSViewWidthSizable | NSViewHeightSizable;
    _backdrop.hidden = YES;
    [_rootView addSubview:_backdrop];

    _titleLabel = PZAddLabel(_rootView, NSMakeRect(16, 10, 120, 22), @"Prism", PZText(16.0, NSFontWeightSemibold), NSColor.labelColor);
    _subtitleLabel = PZAddLabel(_rootView, NSMakeRect(16, 32, 268, 15), PZLoc(@"loading"), PZText(10.5, NSFontWeightRegular), PZSecondaryText());

    _pauseButton = [self headerButton:@"pause.fill" tooltip:PZLoc(@"pause") action:@selector(pauseClicked:) frame:NSMakeRect(292, 14, 28, 28)];
    _refreshButton = [self headerButton:@"arrow.clockwise" tooltip:PZLoc(@"refresh") action:@selector(refreshClicked:) frame:NSMakeRect(324, 14, 28, 28)];
    _settingsButton = [self headerButton:@"gearshape.fill" tooltip:PZLoc(@"settings") action:@selector(settingsClicked:) frame:NSMakeRect(356, 14, 28, 28)];
    [_rootView addSubview:_pauseButton];
    [_rootView addSubview:_refreshButton];
    [_rootView addSubview:_settingsButton];

    NSArray<NSString *> *tabSymbols = PZTabSymbols();
    NSArray<NSString *> *tabKeys = PZTabKeys();
    NSMutableArray<NSString *> *emptyLabels = [NSMutableArray array];
    for (NSUInteger i = 0; i < tabSymbols.count; i++) [emptyLabels addObject:@""];
    _tabs = [NSSegmentedControl segmentedControlWithLabels:emptyLabels trackingMode:NSSegmentSwitchTrackingSelectOne target:self action:@selector(tabChanged:)];
    _tabs.frame = NSMakeRect(16, 58, 368, 28);
    _tabs.segmentDistribution = NSSegmentDistributionFillEqually;
    for (NSUInteger i = 0; i < tabSymbols.count; i++) {
        [_tabs setImage:PZSymbol(tabSymbols[i], 13.0, NSFontWeightMedium) forSegment:(NSInteger)i];
        [_tabs setToolTip:PZLoc(tabKeys[i]) forSegment:(NSInteger)i];
    }
    _tabs.selectedSegment = 0;
    _tabs.accessibilityLabel = @"Prism";
    [_rootView addSubview:_tabs];

    PZHairlineView *line = [[PZHairlineView alloc] initWithFrame:NSMakeRect(16, 96, 368, 1)];
    [_rootView addSubview:line];

    _contentPageHeight = pageH;
    _contentView = [[PZPageView alloc] initWithFrame:NSMakeRect(0, 0, 368, pageH)];
    _contentScroll = [[NSScrollView alloc] initWithFrame:NSMakeRect(16, 106, 368, pageH)];
    _contentScroll.drawsBackground = NO;
    _contentScroll.hasHorizontalScroller = NO;
    _contentScroll.hasVerticalScroller = YES;
    _contentScroll.autohidesScrollers = YES;
    _contentScroll.borderType = NSNoBorder;
    _contentScroll.scrollerStyle = NSScrollerStyleOverlay;
    _contentScroll.documentView = _contentView;
    [_rootView addSubview:_contentScroll];
    [self buildPagesInView:_contentView detailed:[self detailedMode]];

    _tabIndex = 0;
    [self rebuildTabs];
    [self showPage:0];
}

- (NSUInteger)storedHiddenMask {
    NSUserDefaults *d = [NSUserDefaults standardUserDefaults];
    id value = [d objectForKey:@"PZHiddenPagesMask"];
    NSUInteger mask = [value isKindOfClass:NSNumber.class] ? (NSUInteger)[value unsignedIntegerValue] : 0u;
    mask &= 0x1FFFu;
    if (mask == 0x1FFFu) mask = 0u; // keep at least one page visible
    return mask;
}

- (BOOL)pageHidden:(NSInteger)index {
    if (index < 0 || index >= 13) return NO;
    return (_hiddenMask & (1u << (NSUInteger)index)) != 0u;
}

- (NSArray<NSNumber *> *)visiblePageIndexes {
    NSMutableArray<NSNumber *> *out = [NSMutableArray array];
    for (NSInteger i = 0; i < 13; i++) {
        if (![self pageHidden:i]) [out addObject:@(i)];
    }
    return out;
}

- (void)rebuildTabs {
    if (!_tabs) return;
    NSArray<NSNumber *> *visible = [self visiblePageIndexes];
    NSArray<NSString *> *symbols = PZTabSymbols();
    NSArray<NSString *> *keys = PZTabKeys();
    _tabs.segmentCount = (NSInteger)visible.count;
    for (NSUInteger i = 0; i < visible.count; i++) {
        NSInteger page = visible[i].integerValue;
        [_tabs setImage:PZSymbol(symbols[(NSUInteger)page], 13.0, NSFontWeightMedium) forSegment:(NSInteger)i];
        [_tabs setToolTip:PZLoc(keys[(NSUInteger)page]) forSegment:(NSInteger)i];
    }
    NSInteger pos = NSNotFound;
    for (NSUInteger i = 0; i < visible.count; i++) {
        if (visible[i].integerValue == _tabIndex) { pos = (NSInteger)i; break; }
    }
    _tabs.selectedSegment = pos == NSNotFound ? 0 : pos;
}

- (void)togglePageMenu:(NSMenuItem *)sender {
    NSInteger page = sender.tag;
    if (page < 0 || page >= 13) return;
    NSUInteger bit = 1u << (NSUInteger)page;
    NSUInteger next = _hiddenMask ^ bit;
    if (((~next) & 0x1FFFu) == 0u) {
        NSBeep();
        return;
    }
    BOOL wasHidden = (_hiddenMask & bit) != 0u;
    _hiddenMask = next & 0x1FFFu;
    [[NSUserDefaults standardUserDefaults] setInteger:(NSInteger)_hiddenMask forKey:@"PZHiddenPagesMask"];
    [self rebuildTabs];
    if ([self pageHidden:_tabIndex]) {
        NSArray<NSNumber *> *visible = [self visiblePageIndexes];
        if (visible.count > 0) [self showPage:visible[0].integerValue];
    } else {
        [self showPage:_tabIndex];
    }
    if (page == 10 && wasHidden) {
        // Weather came back: refresh its data now.
        _pendingAction = (int)((1u << 8) | 9u);
    }
}

- (void)buildPanel {
    CGFloat panelH = [self desiredPanelHeight];
    _panel = [[PZPanel alloc] initWithContentRect:NSMakeRect(0, 0, 400, panelH)
                                         styleMask:(NSWindowStyleMaskBorderless | NSWindowStyleMaskNonactivatingPanel)
                                           backing:NSBackingStoreBuffered
                                             defer:NO];
    _panel.opaque = NO;
    _panel.backgroundColor = NSColor.clearColor;
    _panel.hasShadow = YES;
    _panel.level = NSPopUpMenuWindowLevel;
    _panel.releasedWhenClosed = NO;
    _panel.hidesOnDeactivate = NO;
    _panel.collectionBehavior = NSWindowCollectionBehaviorCanJoinAllSpaces | NSWindowCollectionBehaviorFullScreenAuxiliary | NSWindowCollectionBehaviorTransient;
    _panelContainer = [[NSView alloc] initWithFrame:NSMakeRect(0, 0, 400, panelH)];
    _panelContainer.wantsLayer = YES;
    _panelContainer.layer.cornerRadius = 18.0;
    _panelContainer.layer.masksToBounds = YES;
    _panel.contentView = _panelContainer;
    _rootView.frame = NSMakeRect(0, 0, 400, panelH);
    _rootView.autoresizingMask = NSViewWidthSizable | NSViewHeightSizable;
    BOOL usedGlass = NO;
    if (@available(macOS 26.0, *)) {
        if (getenv("PRISM_LEGACY_UI") == NULL && NSClassFromString(@"NSGlassEffectView") != nil) {
            NSGlassEffectView *glass = [[NSGlassEffectView alloc] initWithFrame:_panelContainer.bounds];
            glass.style = NSGlassEffectViewStyleRegular;
            glass.cornerRadius = 18.0;
            glass.autoresizingMask = NSViewWidthSizable | NSViewHeightSizable;
            glass.contentView = _rootView;
            [_panelContainer addSubview:glass];
            _panelBacking = glass;
            usedGlass = YES;
        }
    }
    if (!usedGlass) {
        NSVisualEffectView *ve = [[NSVisualEffectView alloc] initWithFrame:_panelContainer.bounds];
        ve.material = NSVisualEffectMaterialPopover;
        ve.blendingMode = NSVisualEffectBlendingModeBehindWindow;
        ve.state = NSVisualEffectStateActive;
        ve.autoresizingMask = NSViewWidthSizable | NSViewHeightSizable;
        ve.wantsLayer = YES;
        ve.layer.cornerRadius = 18.0;
        ve.layer.masksToBounds = YES;
        [_panelContainer addSubview:ve];
        [_panelContainer addSubview:_rootView];
        _panelBacking = ve;
    }
    [self buildHoverPanel];
}

- (void)buildHoverCard {
    _hoverContainer = [[PZHoverBackgroundView alloc] initWithFrame:NSMakeRect(0, 0, 400, 660)];
    _hoverContainer.autoresizingMask = NSViewWidthSizable | NSViewHeightSizable;
    PZApplyBlock apply = nil;
    PZPageView *content = PZBuildHoverCard(&apply);
    content.frame = NSMakeRect(16, 14, 368, 632);
    [_hoverContainer addSubview:content];
    _hoverApplier = [apply copy];
}

- (void)buildHoverPanel {
    _hoverPanel = [[PZPanel alloc] initWithContentRect:NSMakeRect(0, 0, 400, 660)
                                             styleMask:(NSWindowStyleMaskBorderless | NSWindowStyleMaskNonactivatingPanel)
                                               backing:NSBackingStoreBuffered
                                                 defer:NO];
    _hoverPanel.opaque = NO;
    _hoverPanel.backgroundColor = NSColor.clearColor;
    _hoverPanel.hasShadow = YES;
    _hoverPanel.level = NSPopUpMenuWindowLevel;
    _hoverPanel.releasedWhenClosed = NO;
    _hoverPanel.hidesOnDeactivate = NO;
    _hoverPanel.collectionBehavior = NSWindowCollectionBehaviorCanJoinAllSpaces | NSWindowCollectionBehaviorFullScreenAuxiliary | NSWindowCollectionBehaviorTransient;
    _hoverContainer.frame = NSMakeRect(0, 0, 400, 660);
    _hoverContainer.transparent = YES;
    NSView *wall = [[NSView alloc] initWithFrame:NSMakeRect(0, 0, 400, 660)];
    wall.wantsLayer = YES;
    wall.layer.cornerRadius = 16.0;
    wall.layer.masksToBounds = YES;
    wall.autoresizingMask = NSViewWidthSizable | NSViewHeightSizable;
    BOOL usedGlass = NO;
    if (@available(macOS 26.0, *)) {
        if (getenv("PRISM_LEGACY_UI") == NULL && NSClassFromString(@"NSGlassEffectView") != nil) {
            NSGlassEffectView *glass = [[NSGlassEffectView alloc] initWithFrame:wall.bounds];
            glass.style = NSGlassEffectViewStyleRegular;
            glass.cornerRadius = 16.0;
            glass.autoresizingMask = NSViewWidthSizable | NSViewHeightSizable;
            glass.contentView = _hoverContainer;
            [wall addSubview:glass];
            usedGlass = YES;
        }
    }
    if (!usedGlass) {
        NSVisualEffectView *ve = [[NSVisualEffectView alloc] initWithFrame:wall.bounds];
        ve.material = NSVisualEffectMaterialPopover;
        ve.blendingMode = NSVisualEffectBlendingModeBehindWindow;
        ve.state = NSVisualEffectStateActive;
        ve.autoresizingMask = NSViewWidthSizable | NSViewHeightSizable;
        ve.wantsLayer = YES;
        ve.layer.cornerRadius = 16.0;
        ve.layer.masksToBounds = YES;
        [wall addSubview:ve];
        [wall addSubview:_hoverContainer];
    }
    _hoverPanel.contentView = wall;
}

- (void)setupRenderWindow {
    CGFloat renderH = [self desiredPanelHeight];
    _renderWindow = [[NSWindow alloc] initWithContentRect:NSMakeRect(0, 0, 400, renderH)
                                                styleMask:NSWindowStyleMaskBorderless
                                                  backing:NSBackingStoreBuffered
                                                    defer:NO];
    _renderWindow.releasedWhenClosed = NO;
    _renderWindow.backgroundColor = NSColor.clearColor;
    _renderWindow.opaque = NO;
    _renderWindow.contentView = _rootView;
    [_renderWindow setFrameOrigin:NSMakePoint(-8000, -8000)];
    _backdrop.hidden = NO;
    [_renderWindow orderFrontRegardless];
    if (getenv("PRISM_RENDER_HOVER") != NULL) {
        _hoverRenderWindow = [[NSWindow alloc] initWithContentRect:NSMakeRect(0, 0, 400, 660)
                                                          styleMask:NSWindowStyleMaskBorderless
                                                            backing:NSBackingStoreBuffered
                                                              defer:NO];
        _hoverRenderWindow.releasedWhenClosed = NO;
        _hoverRenderWindow.backgroundColor = NSColor.clearColor;
        _hoverRenderWindow.opaque = NO;
        _hoverContainer.frame = NSMakeRect(0, 0, 400, 660);
        _hoverRenderWindow.contentView = _hoverContainer;
        [_hoverRenderWindow setFrameOrigin:NSMakePoint(-8600, -8000)];
        [_hoverRenderWindow orderFrontRegardless];
    }
}

- (void)installMonitors {
    __weak PrismUiController *weakSelf = self;
    _localMonitor = [NSEvent addLocalMonitorForEventsMatchingMask:NSEventMaskKeyDown handler:^NSEvent *(NSEvent *e) {
        PrismUiController *s = weakSelf;
        if (!s) return e;
        return [s handleLocalKey:e];
    }];
    [[NSNotificationCenter defaultCenter] addObserver:self selector:@selector(appDidResignActive:) name:NSApplicationDidResignActiveNotification object:nil];
    _globalMonitor = [NSEvent addGlobalMonitorForEventsMatchingMask:(NSEventMaskLeftMouseDown | NSEventMaskRightMouseDown) handler:^(NSEvent *e) {
        (void)e;
        PrismUiController *s = weakSelf;
        if (!s) return;
        dispatch_async(dispatch_get_main_queue(), ^{
            [s closePopover];
            [s hideHoverCard];
        });
    }];
}

- (NSEvent *)handleLocalKey:(NSEvent *)event {
    if (event.keyCode == 53 && _popoverShown) {
        [self closePopover];
        return nil;
    }
    return event;
}

#pragma mark Popover

// True when a status item's window is actually drawn in a menu bar. When the
// menu bar is full, macOS collapses items into the overflow: their NSStatusItem
// button window is moved off-screen / marked occluded (occlusionState loses
// NSWindowOcclusionStateVisible). Checking this prevents the hover card from
// opening over another app's menus while the Prism item is hidden.
static BOOL PZStatusWindowVisible(NSWindow *window) {
    if (window == nil || !window.isVisible) return NO;
    if ((window.occlusionState & NSWindowOcclusionStateVisible) == 0) return NO;
    NSRect frame = window.frame;
    if (NSIsEmptyRect(frame) || NSWidth(frame) < 2.0 || NSHeight(frame) < 2.0) return NO;
    NSPoint probe = NSMakePoint(NSMidX(frame), NSMaxY(frame) - 2.0);
    for (NSScreen *screen in NSScreen.screens) {
        if (NSPointInRect(probe, screen.frame) && probe.y >= NSMaxY(screen.frame) - 80.0) return YES;
    }
    return NO;
}

- (NSRect)statusButtonScreenRect {
    if (!_statusItem.button || !_statusItem.button.window) return NSZeroRect;
    NSWindow *buttonWindow = _statusItem.button.window;
    if (!PZStatusWindowVisible(buttonWindow)) return NSZeroRect;
    NSRect winRect = [_statusItem.button convertRect:_statusItem.button.bounds toView:nil];
    NSRect rect = [buttonWindow convertRectToScreen:winRect];
    if (NSIsEmptyRect(rect) || NSWidth(rect) < 2.0 || NSHeight(rect) < 2.0) return NSZeroRect;
    return rect;
}

// Returns the screen whose menu bar strip contains `point`, if any. A click or
// hover on a status item always happens in that strip, which makes the pointer
// a reliable anchor even when a wide status item's window frame is stale or on
// a different display (macOS 27).
- (NSScreen *)menuBarScreenForPoint:(NSPoint)point {
    for (NSScreen *screen in NSScreen.screens) {
        if (NSPointInRect(point, screen.frame) && point.y >= NSMaxY(screen.frame) - 80.0) return screen;
    }
    return nil;
}

- (void)setHoverTimerFast:(BOOL)fast {
    if (!_hoverTimer || _hoverFastTimer == fast) return;
    _hoverFastTimer = fast;
    [_hoverTimer invalidate];
    NSTimeInterval interval = fast ? 0.06 : 1.0;
    _hoverTimer = [NSTimer timerWithTimeInterval:interval target:self selector:@selector(hoverTimerFired:) userInfo:nil repeats:YES];
    [[NSRunLoop mainRunLoop] addTimer:_hoverTimer forMode:NSRunLoopCommonModes];
}

- (void)installHoverTimer {
    if (_hoverTimer) return;
    _hoverFastTimer = NO;
    _hoverTimer = [NSTimer timerWithTimeInterval:1.0 target:self selector:@selector(hoverTimerFired:) userInfo:nil repeats:YES];
    [[NSRunLoop mainRunLoop] addTimer:_hoverTimer forMode:NSRunLoopCommonModes];
}

- (void)mouseEntered:(NSEvent *)event {
    (void)event;
    _hoverPointerInside = YES;
    [self setHoverTimerFast:YES];
}

- (void)mouseExited:(NSEvent *)event {
    (void)event;
    _hoverPointerInside = NO;
    if (!_hoverCardShown && _hoverOpenDeadline <= 0.0 && _hoverCloseDeadline <= 0.0) [self setHoverTimerFast:NO];
}

- (void)hoverTimerFired:(NSTimer *)timer {
    (void)timer;
    _hoverTickCount += 1;
    if (_renderDir.length > 0 || getenv("PRISM_SELFTEST") != NULL) return;
    if (NSApp.modalWindow != nil) {
        [self hideHoverCard];
        _hoverOpenDeadline = 0;
        _hoverCloseDeadline = 0;
        return;
    }
    if (_popoverShown || _menuOpen) {
        _hoverOpenDeadline = 0.0;
        _hoverCloseDeadline = 0.0;
        if (_hoverFastTimer) [self setHoverTimerFast:NO];
        return;
    }
    NSPoint mouse = [NSEvent mouseLocation];
    // Cheap early-out for the common case where the pointer is nowhere near a
    // menu bar and no hover card is open. This keeps the 60 ms timer's steady
    // cost to one mouseLocation lookup instead of window/frame queries.
    if (!_hoverCardShown && _hoverOpenDeadline <= 0.0 && [self menuBarScreenForPoint:mouse] == nil) {
        if (_hoverSuppress) _hoverSuppress = NO;
        if (!_hoverPointerInside && _hoverFastTimer) [self setHoverTimerFast:NO];
        return;
    }
    NSRect buttonRect = [self statusButtonScreenRect];
    if (NSIsEmptyRect(buttonRect)) {
        _hoverOpenDeadline = 0;
        _hoverCloseDeadline = 0;
        if (_hoverCardShown) [self hideHoverCard];
        return;
    }
    NSRect cardRect = (_hoverCardShown && _hoverPanel) ? _hoverPanel.frame : NSZeroRect;
    [self hoverEvaluateMouse:mouse atTime:[NSDate timeIntervalSinceReferenceDate] buttonRect:buttonRect cardRect:cardRect];
}

- (void)hoverEvaluateMouse:(NSPoint)mouse atTime:(NSTimeInterval)now buttonRect:(NSRect)buttonRect cardRect:(NSRect)cardRect {
    if (_menuOpen) {
        _hoverOpenDeadline = 0;
        _hoverCloseDeadline = 0;
        return;
    }
    BOOL overButton = NSPointInRect(mouse, buttonRect);
    // After a click or a status menu, ignore the item until the pointer leaves
    // so closing the panel does not immediately hover the card back in.
    if (_hoverSuppress) {
        _hoverOpenDeadline = 0;
        if (!overButton) _hoverSuppress = NO;
        return;
    }
    if (_popoverShown) {
        _hoverOpenDeadline = 0;
        _hoverCloseDeadline = 0;
        if (_hoverCardShown) [self hideHoverCard];
        return;
    }
    BOOL overCard = _hoverCardShown && NSPointInRect(mouse, cardRect);
    if (!_hoverCardShown) {
        _hoverCloseDeadline = 0;
        if (overButton) {
            if (_hoverOpenDeadline <= 0.0) {
                _hoverOpenDeadline = now + 0.15;
                [self setHoverTimerFast:YES];
                [self markSurfaceDirty];
            } else if (now >= _hoverOpenDeadline) {
                _hoverOpenDeadline = 0.0;
                [self showHoverCard];
            }
        } else {
            if (_hoverOpenDeadline > 0.0) {
                _hoverOpenDeadline = 0.0;
                [self markSurfaceDirty];
                if (!_hoverPointerInside) [self setHoverTimerFast:NO];
            }
        }
        return;
    }
    _hoverOpenDeadline = 0.0;
    if (overButton || overCard) {
        _hoverCloseDeadline = 0.0;
        return;
    }
    if (_hoverCloseDeadline <= 0.0) {
        _hoverCloseDeadline = now + 0.35;
    } else if (now >= _hoverCloseDeadline) {
        _hoverCloseDeadline = 0.0;
        [self hideHoverCard];
    }
}

- (BOOL)animationsDisabled {
    return _renderDir.length > 0 || getenv("PRISM_SELFTEST") != NULL;
}

- (void)showHoverCard {
    if (_hoverCardShown || _popoverShown || !_hoverPanel || !_statusItem.button || !_statusItem.button.window) return;
    [self setHoverTimerFast:YES];
    NSDictionary *hoverSnap = _snapshot ?: _statusSnapshot;
    if (hoverSnap && _hoverApplier) _hoverApplier(hoverSnap);
    NSRect buttonRect = [self statusButtonScreenRect];
    NSPoint mouse = [NSEvent mouseLocation];
    NSScreen *pointerScreen = [self menuBarScreenForPoint:mouse];
    NSScreen *screen = pointerScreen ?: (_statusItem.button.window.screen ?: NSScreen.mainScreen);
    NSRect vf = screen ? screen.visibleFrame : NSMakeRect(0, 0, 1440, 900);
    CGFloat anchorX = NSMidX(vf);
    if (pointerScreen != nil) {
        anchorX = mouse.x;
    } else if (!NSIsEmptyRect(buttonRect)) {
        NSPoint c = NSMakePoint(NSMidX(buttonRect), NSMidY(buttonRect));
        if (screen && NSPointInRect(c, screen.frame)) anchorX = c.x;
    }
    CGFloat w = 400.0, h = 660.0;
    CGFloat x = round(anchorX - w / 2.0);
    x = MAX(NSMinX(vf) + 8.0, MIN(x, NSMaxX(vf) - w - 8.0));
    CGFloat topLimit = NSMaxY(vf) - 4.0;
    CGFloat y = topLimit - h;
    if (y < NSMinY(vf) + 8.0) y = NSMinY(vf) + 8.0;
    NSRect finalFrame = NSMakeRect(x, y, w, h);
    _hoverCloseDeadline = 0.0;
    if ([self animationsDisabled]) {
        _hoverTransitionToken += 1;
        _hoverPanel.alphaValue = 1.0;
        [_hoverPanel setFrame:finalFrame display:YES];
        [_hoverPanel orderFrontRegardless];
        _hoverCardShown = _hoverPanel.isVisible;
        return;
    }
    NSInteger token = ++_hoverTransitionToken;
    BOOL reduce = PZReduceMotionEnabled();
    NSRect startFrame = finalFrame;
    if (!reduce) startFrame.origin.y += 4.0;
    [_hoverPanel setAlphaValue:0.0];
    [_hoverPanel setFrame:startFrame display:YES];
    [_hoverPanel orderFrontRegardless];
    _hoverCardShown = _hoverPanel.isVisible;
    [NSAnimationContext runAnimationGroup:^(NSAnimationContext *context) {
        context.duration = 0.14;
        context.timingFunction = PZEaseOutTiming();
        _hoverPanel.animator.alphaValue = 1.0;
        if (!reduce) [_hoverPanel.animator setFrame:finalFrame display:YES];
    } completionHandler:^{
        if (_hoverTransitionToken != token) return;
        [_hoverPanel setAlphaValue:1.0];
        [_hoverPanel setFrame:finalFrame display:NO];
    }];
}

- (void)hideHoverCard {
    _hoverCloseDeadline = 0.0;
    if (!_hoverCardShown && !_hoverPanel.isVisible) return;
    _hoverCardShown = NO;
    [self markSurfaceDirty];
    if ([self animationsDisabled] || !_hoverPanel.isVisible) {
        _hoverTransitionToken += 1;
        [_hoverPanel orderOut:nil];
        _hoverPanel.alphaValue = 1.0;
        if (!_hoverPointerInside) [self setHoverTimerFast:NO];
        return;
    }
    NSInteger token = ++_hoverTransitionToken;
    BOOL reduce = PZReduceMotionEnabled();
    NSRect frame = _hoverPanel.frame;
    NSRect endFrame = frame;
    if (!reduce) endFrame.origin.y += 3.0;
    [NSAnimationContext runAnimationGroup:^(NSAnimationContext *context) {
        context.duration = 0.10;
        context.timingFunction = PZEaseOutTiming();
        _hoverPanel.animator.alphaValue = 0.0;
        if (!reduce) [_hoverPanel.animator setFrame:endFrame display:YES];
    } completionHandler:^{
        if (_hoverTransitionToken != token) return;
        if (!_hoverCardShown) {
            [_hoverPanel orderOut:nil];
            [_hoverPanel setAlphaValue:1.0];
            [_hoverPanel setFrame:frame display:NO];
            if (!_hoverPointerInside) [self setHoverTimerFast:NO];
        }
    }];
}

- (void)showPopover {
    if (!_panel || !_statusItem.button || !_statusItem.button.window) return;
    [self hideHoverCard];
    NSRect buttonRect = [self statusButtonScreenRect];
    NSPoint mouse = [NSEvent mouseLocation];
    NSScreen *pointerScreen = [self menuBarScreenForPoint:mouse];
    NSScreen *screen = pointerScreen ?: (_statusItem.button.window.screen ?: NSScreen.mainScreen);
    NSRect vf = screen ? screen.visibleFrame : NSMakeRect(0, 0, 1440, 900);
    CGFloat w = 400.0;
    CGFloat anchorX = NSMidX(vf);
    if (pointerScreen != nil) {
        // Clicked in a menu bar strip: anchor to the click so an oversized or
        // stale NSStatusItem window frame cannot push the panel to a screen edge.
        anchorX = mouse.x;
    } else if (!NSIsEmptyRect(buttonRect)) {
        NSPoint c = NSMakePoint(NSMidX(buttonRect), NSMidY(buttonRect));
        if (screen && NSPointInRect(c, screen.frame)) anchorX = c.x;
    }
    CGFloat x = round(anchorX - w / 2.0);
    x = MAX(NSMinX(vf) + 8.0, MIN(x, NSMaxX(vf) - w - 8.0));
    CGFloat topLimit = NSMaxY(vf) - 4.0;
    CGFloat bottomLimit = NSMinY(vf) + 8.0;
    CGFloat maxH = topLimit - bottomLimit;
    CGFloat need = [self neededContentHeightForPage:_tabIndex snapshot:_snapshot];
    CGFloat h = MIN([self panelHeightForContentHeight:need screen:screen], MAX(420.0, maxH));
    CGFloat y = topLimit - h;
    if (y < bottomLimit) y = bottomLimit;
    if (y + h > topLimit) y = topLimit - h;
    NSRect finalFrame = NSMakeRect(x, y, w, h);
    if ([self animationsDisabled]) {
        _panelTransitionToken += 1;
        _panel.alphaValue = 1.0;
        [_panel setFrame:finalFrame display:YES];
        [self layoutContentForPanelHeight:h];
        [NSApp activateIgnoringOtherApps:YES];
        [_panel makeKeyAndOrderFront:nil];
        _popoverShown = _panel.isVisible;
    } else {
        NSInteger token = ++_panelTransitionToken;
        BOOL reduce = PZReduceMotionEnabled();
        NSRect startFrame = finalFrame;
        if (!reduce) startFrame.origin.y += 6.0;
        _panel.alphaValue = 0.0;
        [_panel setFrame:startFrame display:YES];
        [self layoutContentForPanelHeight:h];
        [NSApp activateIgnoringOtherApps:YES];
        [_panel makeKeyAndOrderFront:nil];
        _popoverShown = _panel.isVisible;
        [NSAnimationContext runAnimationGroup:^(NSAnimationContext *context) {
            context.duration = 0.18;
            context.timingFunction = PZEaseOutTiming();
            _panel.animator.alphaValue = 1.0;
            if (!reduce) [_panel.animator setFrame:finalFrame display:YES];
        } completionHandler:^{
            if (_panelTransitionToken != token) return;
            [_panel setAlphaValue:1.0];
            // A full snapshot can arrive during the 180 ms open animation and
            // resize the page (Sensors/Disk/Network). Keep the animator from
            // restoring the stale pre-snapshot height.
            CGFloat needNow = [self neededContentHeightForPage:_tabIndex snapshot:_snapshot];
            CGFloat targetH = [self panelHeightForContentHeight:needNow screen:_panel.screen ?: screen];
            NSRect targetFrame = finalFrame;
            if (fabs(NSHeight(targetFrame) - targetH) > 0.5) {
                targetFrame.size.height = targetH;
                targetFrame.origin.y = NSMaxY(finalFrame) - targetH;
                if (targetFrame.origin.y < NSMinY(vf) + 8.0) targetFrame.origin.y = NSMinY(vf) + 8.0;
                if (NSMaxY(targetFrame) > NSMaxY(vf) - 4.0) targetFrame.origin.y = NSMaxY(vf) - 4.0 - targetH;
            }
            [_panel setFrame:targetFrame display:NO];
            if (fabs(NSHeight(targetFrame) - NSHeight(finalFrame)) > 0.5) {
                [self layoutContentForPanelHeight:NSHeight(targetFrame) preserveScroll:YES];
            }
        }];
    }
    [self markSurfaceDirty];
    if (_hoverFastTimer) [self setHoverTimerFast:NO];
    if (_snapshot) {
        [self applyHeader:_snapshot];
        [self applyVisiblePage];
    }
}

- (void)closePopover {
    _hoverOpenDeadline = 0.0;
    _hoverCloseDeadline = 0.0;
    [self hideHoverCard];
    if (!_popoverShown) return;
    _popoverShown = NO;
    [self markSurfaceDirty];
    if ([self animationsDisabled] || !_panel.isVisible) {
        _panelTransitionToken += 1;
        [_panel orderOut:nil];
        _panel.alphaValue = 1.0;
        return;
    }
    NSInteger token = ++_panelTransitionToken;
    BOOL reduce = PZReduceMotionEnabled();
    NSRect finalFrame = _panel.frame;
    NSRect endFrame = finalFrame;
    if (!reduce) endFrame.origin.y += 4.0;
    [NSAnimationContext runAnimationGroup:^(NSAnimationContext *context) {
        context.duration = 0.12;
        context.timingFunction = PZEaseOutTiming();
        _panel.animator.alphaValue = 0.0;
        if (!reduce) [_panel.animator setFrame:endFrame display:YES];
    } completionHandler:^{
        if (_panelTransitionToken != token) return;
        if (!_popoverShown) {
            [_panel orderOut:nil];
            [_panel setAlphaValue:1.0];
            [_panel setFrame:finalFrame display:NO];
        }
    }];
}

- (void)appDidResignActive:(NSNotification *)notification {
    (void)notification;
    [self closePopover];
}

- (void)statusItemClicked:(id)sender {
    (void)sender;
    NSEvent *event = NSApp.currentEvent;
    _hoverSuppress = YES;
    _hoverOpenDeadline = 0.0;
    [self hideHoverCard];
    if (event != nil && (event.type == NSEventTypeRightMouseUp || ((event.modifierFlags & NSEventModifierFlagControl) && event.type == NSEventTypeLeftMouseUp))) {
        [self showStatusMenu];
        return;
    }
    if (_popoverShown) [self closePopover];
    else [self showPopover];
}

- (void)showStatusMenu {
    if (!_statusItem.button) return;
    [self hideHoverCard];
    _hoverOpenDeadline = 0.0;
    _hoverCloseDeadline = 0.0;
    _menuOpen = YES;
    NSMenu *menu = [self buildStatusMenu];
    [menu popUpMenuPositioningItem:nil atLocation:NSMakePoint(0, NSHeight(_statusItem.button.bounds)) inView:_statusItem.button];
    _menuOpen = NO;
    _hoverSuppress = YES;
    _hoverOpenDeadline = 0.0;
    _hoverCloseDeadline = 0.0;
}

- (void)settingsClicked:(id)sender {
    (void)sender;
    NSMenu *menu = [self buildSettingsMenu];
    [menu popUpMenuPositioningItem:nil atLocation:NSMakePoint(0, 0) inView:_settingsButton];
}

- (void)tabChanged:(id)sender {
    (void)sender;
    NSArray<NSNumber *> *visible = [self visiblePageIndexes];
    NSInteger seg = _tabs.selectedSegment;
    if (seg >= 0 && seg < (NSInteger)visible.count) {
        [self showPage:visible[(NSUInteger)seg].integerValue animated:YES];
    }
}

- (void)showPage:(NSInteger)index {
    [self showPage:index animated:NO];
}

- (void)showPage:(NSInteger)index animated:(BOOL)animated {
    if (index < 0 || index >= (NSInteger)_pages.count) return;
    NSInteger target = index;
    if ([self pageHidden:target]) {
        NSArray<NSNumber *> *visible = [self visiblePageIndexes];
        if (visible.count == 0) return;
        target = visible[0].integerValue;
    }
    NSInteger previous = _tabIndex;
    BOOL hadVisible = previous >= 0 && previous < (NSInteger)_pages.count && !_pages[(NSUInteger)previous].hidden;
    _tabIndex = target;
    NSArray<NSNumber *> *visible = [self visiblePageIndexes];
    for (NSUInteger i = 0; i < visible.count; i++) {
        if (visible[i].integerValue == target) {
            if (_tabs.selectedSegment != (NSInteger)i) _tabs.selectedSegment = (NSInteger)i;
            break;
        }
    }
    if (_snapshot) _appliers[(NSUInteger)target](_snapshot);
    if (_contentScroll) {
        [_contentScroll.contentView scrollToPoint:NSMakePoint(0, 0)];
        [_contentScroll reflectScrolledClipView:_contentScroll.contentView];
    }
    BOOL canAnimate = animated && hadVisible && previous != target && _contentView != nil &&
        _popoverShown && _pages.count > 1u && ![self animationsDisabled];
    if (!canAnimate) {
        _pageTransitionToken += 1;
        for (NSUInteger i = 0; i < _pages.count; i++) {
            _pages[i].alphaValue = 1.0;
            _pages[i].hidden = (i != (NSUInteger)target);
        }
        [self syncContentHeightForVisiblePage];
        return;
    }
    NSView *oldPage = _pages[(NSUInteger)previous];
    NSView *newPage = _pages[(NSUInteger)target];
    for (NSUInteger i = 0; i < _pages.count; i++) {
        if ((NSInteger)i != previous && (NSInteger)i != target) _pages[i].hidden = YES;
        _pages[i].alphaValue = 1.0;
    }
    oldPage.wantsLayer = YES;
    newPage.wantsLayer = YES;
    oldPage.alphaValue = 1.0;
    newPage.alphaValue = 0.0;
    newPage.hidden = NO;
    NSInteger token = ++_pageTransitionToken;
    // Crossfade only (opacity); reduced-motion users get the same gentle fade.
    [NSAnimationContext runAnimationGroup:^(NSAnimationContext *context) {
        context.duration = 0.14;
        context.timingFunction = PZEaseOutTiming();
        oldPage.animator.alphaValue = 0.0;
        newPage.animator.alphaValue = 1.0;
    } completionHandler:^{
        if (_pageTransitionToken != token) return;
        for (NSUInteger i = 0; i < _pages.count; i++) {
            _pages[i].alphaValue = 1.0;
            _pages[i].hidden = ((NSInteger)i != target);
        }
    }];
    [self syncContentHeightForVisiblePage];
}

#pragma mark Actions

- (void)pauseClicked:(id)sender { (void)sender; _pendingAction = (int)((1u << 8) | 8u); }
- (void)refreshClicked:(id)sender { (void)sender; _pendingAction = (int)((1u << 8) | 7u); }
- (void)refreshNow:(id)sender { (void)sender; _pendingAction = (int)((1u << 8) | 7u); }
- (void)pauseToggle:(id)sender { (void)sender; _pendingAction = (int)((1u << 8) | 8u); }
- (void)quitClicked:(id)sender { (void)sender; _pendingAction = (int)((1u << 8) | 2u); }

- (void)fanPresetClicked:(NSSegmentedControl *)sender {
    NSInteger seg = sender.selectedSegment;
    if (seg < 0 || seg > 3) return;
    const NSUInteger actions[4] = { 3u, 4u, 5u, 6u };
    NSUInteger widget = (NSUInteger)MAX(0, sender.tag);
    _pendingAction = (int)(((widget + 1u) << 8u) | actions[seg]);
}

- (void)fanSliderChanged:(NSSlider *)sender {
    NSInteger widget = MAX(0, sender.tag);
    double raw = sender.doubleValue;
    if (!isfinite(raw)) raw = 20.0;
    if (raw < 20.0) raw = 20.0;
    if (raw > 100.0) raw = 100.0;
    // Only write back when the value is outside the safe range; inside the
    // range leave the knob exactly where the pointer is so dragging is smooth.
    if (sender.doubleValue != raw) sender.doubleValue = raw;
    double pct = round(raw);
    pct = MAX(20.0, MIN(100.0, pct));
    NSTextField *label = nil;
    for (NSView *v in sender.superview.subviews) {
        if ([v isKindOfClass:NSTextField.class] && v.tag == 1200 + widget) { label = (NSTextField *)v; break; }
    }
    if (label != nil) {
        label.stringValue = [NSString stringWithFormat:@"%.0f%%", pct];
        label.accessibilityLabel = label.stringValue;
    }
    NSUInteger pctBits = ((NSUInteger)llround(pct)) & 0xffu;
    NSUInteger widgetBits = (NSUInteger)widget & 0xffu;
    _pendingAction = (int)((pctBits << 16u) | ((widgetBits + 1u) << 8u) | 12u);
}

static BOOL PZVersionIsNewer(NSString *latest, NSString *current) {
    NSString *a = [latest hasPrefix:@"v"] || [latest hasPrefix:@"V"] ? [latest substringFromIndex:1] : latest;
    NSString *b = [current hasPrefix:@"v"] || [current hasPrefix:@"V"] ? [current substringFromIndex:1] : current;
    a = [a stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
    b = [b stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
    if (a.length == 0 || b.length == 0) return NO;
    return [a compare:b options:NSNumericSearch] == NSOrderedDescending;
}

- (BOOL)autoUpdatesEnabled {
    id value = [[NSUserDefaults standardUserDefaults] objectForKey:@"PZAutoUpdateCheck"];
    return value == nil ? YES : [value boolValue];
}

- (PZUpdateWindow *)updateWindow {
    if (!_updateWindow) _updateWindow = [[PZUpdateWindow alloc] init];
    return _updateWindow;
}

- (PZBatteryReportWindow *)batteryReportWindow {
    if (!_batteryReportWindow) _batteryReportWindow = [[PZBatteryReportWindow alloc] init];
    return _batteryReportWindow;
}

- (void)batteryReportClicked:(id)sender {
    (void)sender;
    if (!_snapshot || !PZBool(PZDict(_snapshot, @"battery"), @"present")) return;
    NSScreen *screen = _panel.screen ?: NSScreen.mainScreen;
    [self closePopover];
    PZBatteryReportWindow *w = [self batteryReportWindow];
    __weak PrismUiController *weakSelf = self;
    w.onClose = ^{ PrismUiController *strongSelf = weakSelf; if (strongSelf) [strongSelf markSurfaceDirty]; };
    [w updateWithSnapshot:_snapshot];
    [w showCenteredOnScreen:screen];
    [self markSurfaceDirty];
}

- (void)checkForUpdates:(id)sender {
    (void)sender;
    _manualUpdateCheck = YES;
    __weak PrismUiController *weakSelf = self;
    PZUpdateWindow *w = [self updateWindow];
    w.onDismiss = ^{
        PrismUiController *s = weakSelf;
        if (s) s->_manualUpdateCheck = NO;
    };
    [w showKicker:PZLoc(@"update.kicker.checking") title:PZLoc(@"update.checking")
         subtitle:PZLoc(@"update.checking.sub") body:PZLoc(@"update.checking.body")
     primaryTitle:nil primaryURL:nil secondaryTitle:PZLoc(@"common.cancel")];
    _pendingAction = (int)((1u << 8) | 10u);
}

- (void)toggleAutoUpdates:(NSMenuItem *)sender {
    (void)sender;
    BOOL next = ![self autoUpdatesEnabled];
    [[NSUserDefaults standardUserDefaults] setBool:next forKey:@"PZAutoUpdateCheck"];
}

- (void)showChangelog:(id)sender {
    (void)sender;
    NSString *ver = [NSBundle.mainBundle objectForInfoDictionaryKey:@"CFBundleShortVersionString"] ?: @"1.7.7";
    PZUpdateWindow *w = [self updateWindow];
    w.onDismiss = nil;
    [w showKicker:PZLoc(@"update.kicker.changelog") title:PZLoc(@"changelog.title")
         subtitle:PZLocFormat(@"changelog.sub", ver) body:PZEmbeddedChangelog()
     primaryTitle:PZLoc(@"changelog.open") primaryURL:@"https://github.com/rbalage/prism/releases"
   secondaryTitle:PZLoc(@"update.close")];
}

- (void)handleUpdateFromSnapshot:(NSDictionary *)update {
    if (![update isKindOfClass:NSDictionary.class]) return;
    NSString *status = PZStr(update, @"status_key");
    BOOL ok = [status isEqualToString:@"update.ok"];
    BOOL error = [status isEqualToString:@"update.error"];
    if (!ok && !error) return;
    unsigned long long checked = PZU64(update, @"checked_at");
    if (checked == 0ULL || checked == _lastUpdateCheckedAt) return;
    _lastUpdateCheckedAt = checked;
    NSString *current = [NSBundle.mainBundle objectForInfoDictionaryKey:@"CFBundleShortVersionString"] ?: @"1.7.7";
    NSString *latest = PZStr(update, @"latest_version");
    NSString *changelog = PZStr(update, @"changelog");
    NSString *release = PZStr(update, @"release_url");
    NSString *download = PZStr(update, @"download_url");
    NSString *primaryURL = download.length > 0 ? download : release;
    PZUpdateWindow *w = [self updateWindow];
    if (_manualUpdateCheck) {
        _manualUpdateCheck = NO;
        w.onDismiss = nil;
        if (error) {
            [w showKicker:PZLoc(@"update.kicker.error") title:PZLoc(@"update.error.title")
                 subtitle:PZLoc(@"update.error.sub") body:PZLoc(@"update.error.body")
             primaryTitle:nil primaryURL:nil secondaryTitle:PZLoc(@"update.close")];
        } else if (PZVersionIsNewer(latest, current)) {
            w.onDismiss = ^{ [[NSUserDefaults standardUserDefaults] setObject:latest forKey:@"PZUpdateSkippedVersion"]; };
            [w showKicker:PZLoc(@"update.kicker") title:[NSString stringWithFormat:@"Prism %@", latest]
                 subtitle:PZLocFormat(@"update.available.sub.fmt", current) body:changelog
             primaryTitle:PZLoc(@"update.download") primaryURL:primaryURL secondaryTitle:PZLoc(@"update.later")];
        } else {
            [w showKicker:PZLoc(@"update.kicker.latest") title:[NSString stringWithFormat:@"Prism %@", current]
                 subtitle:PZLoc(@"update.up_to_date.body") body:changelog
             primaryTitle:nil primaryURL:nil secondaryTitle:PZLoc(@"update.close")];
        }
        return;
    }
    if (ok && PZVersionIsNewer(latest, current)) {
        NSString *skipped = [[NSUserDefaults standardUserDefaults] stringForKey:@"PZUpdateSkippedVersion"] ?: @"";
        if (![latest isEqualToString:skipped] &&
            !(_autoShownUpdateVersion != nil && [latest isEqualToString:_autoShownUpdateVersion])) {
            _autoShownUpdateVersion = [latest copy];
            w.onDismiss = ^{ [[NSUserDefaults standardUserDefaults] setObject:latest forKey:@"PZUpdateSkippedVersion"]; };
            [w showKicker:PZLoc(@"update.kicker") title:[NSString stringWithFormat:@"Prism %@", latest]
                 subtitle:PZLocFormat(@"update.available.sub.fmt", current) body:changelog
             primaryTitle:PZLoc(@"update.download") primaryURL:primaryURL secondaryTitle:PZLoc(@"update.later")];
        }
    }
}

- (void)openCreatorX:(id)sender {
    (void)sender;
    [[NSWorkspace sharedWorkspace] openURL:[NSURL URLWithString:@"https://x.com/rbalazs_"]];
}

- (void)aboutClicked:(id)sender {
    (void)sender;
    NSAlert *alert = [[NSAlert alloc] init];
    alert.messageText = @"Prism";
    NSString *version = [NSBundle.mainBundle objectForInfoDictionaryKey:@"CFBundleShortVersionString"] ?: @"1.7.7";
    NSString *aboutText = PZLocFormat(@"about.body", version);
    NSDictionary *latestSnap = _statusSnapshot ?: _snapshot;
    if (latestSnap) {
        NSDictionary *appInfo = PZDict(latestSnap, @"app");
        uint64_t up = PZU64(appInfo, @"uptime");
        if (up > 0ULL) {
            aboutText = [aboutText stringByAppendingFormat:@"\n\n%@", PZFormatUptimeSleepFull(up, PZAppSleepSeconds(latestSnap))];
        }
    }
    alert.informativeText = aboutText;
    // Creator credit with a real clickable X profile link and build/licence line.
    NSView *accessory = [[NSView alloc] initWithFrame:NSMakeRect(0, 0, 400, 48)];
    NSString *creditText = [NSString stringWithFormat:@"%@ Balázs Rosta ·", PZLoc(@"about.created")];
    NSMutableAttributedString *credit = [[NSMutableAttributedString alloc] initWithString:creditText attributes:@{
        NSFontAttributeName: PZText(12.0, NSFontWeightRegular),
        NSForegroundColorAttributeName: PZSecondaryText(),
    }];
    [credit addAttribute:NSFontAttributeName value:PZText(12.0, NSFontWeightSemibold)
                  range:[creditText rangeOfString:@"Balázs Rosta"]];
    [credit addAttribute:NSForegroundColorAttributeName value:NSColor.labelColor
                  range:[creditText rangeOfString:@"Balázs Rosta"]];
    NSTextField *creatorField = [NSTextField labelWithString:@""];
    creatorField.attributedStringValue = credit;
    creatorField.selectable = NO;
    creatorField.bordered = NO;
    creatorField.drawsBackground = NO;
    creatorField.frame = NSMakeRect(0, 27, 160, 18);
    [accessory addSubview:creatorField];
    NSButton *xLink = [NSButton buttonWithTitle:@"X · @rbalazs_" target:self action:@selector(openCreatorX:)];
    xLink.bordered = NO;
    xLink.frame = NSMakeRect(160, 22, 200, 26);
    xLink.alignment = NSTextAlignmentLeft;
    NSMutableParagraphStyle *linkStyle = [[NSMutableParagraphStyle alloc] init];
    linkStyle.alignment = NSTextAlignmentLeft;
    xLink.attributedTitle = [[NSAttributedString alloc] initWithString:@"X · @rbalazs_" attributes:@{
        NSFontAttributeName: PZText(12.0, NSFontWeightSemibold),
        NSForegroundColorAttributeName: PZAccent(PZAccentNetwork),
        NSUnderlineStyleAttributeName: @(NSUnderlineStyleSingle),
        NSParagraphStyleAttributeName: linkStyle,
    }];
    xLink.toolTip = @"https://x.com/rbalazs_";
    xLink.accessibilityLabel = @"@rbalazs_ on X";
    if (@available(macOS 12.0, *)) xLink.bezelColor = PZAccent(PZAccentNetwork);
    [accessory addSubview:xLink];
    NSTextField *builtField = PZAddLabel(accessory, NSMakeRect(0, 4, 400, 16), PZLoc(@"about.built"), PZText(11.0, NSFontWeightRegular), PZTertiaryText());
    builtField.selectable = NO;
    alert.accessoryView = accessory;
    [alert addButtonWithTitle:@"OK"];
    [alert runModal];
}

#pragma mark Snapshot application

- (BOOL)statusIsDark {
    const char *forced = getenv("PRISM_STATUSBAR_APPEARANCE");
    if (forced != NULL) {
        if (strcmp(forced, "dark") == 0) return YES;
        if (strcmp(forced, "light") == 0) return NO;
    }
    NSAppearance *appearance = _statusItem.button.effectiveAppearance ?: NSApp.effectiveAppearance;
    NSString *match = [appearance bestMatchFromAppearancesWithNames:@[NSAppearanceNameAqua, NSAppearanceNameDarkAqua]];
    return [match isEqualToString:NSAppearanceNameDarkAqua];
}

// Placeholder capsule shown before the first snapshot arrives; it uses the
// same theme palette as the live module capsule.
- (NSImage *)statusItemImageWithText:(NSString *)text history:(NSArray *)history dark:(BOOL)dark reserveTextWidth:(CGFloat)reserveTextWidth {
    NSDictionary *palette = [self menuBarPaletteForDark:dark];
    BOOL drawCapsule = [palette[@"capsule"] boolValue];
    NSFont *font = PZDigits(12.0, NSFontWeightMedium);
    NSDictionary *attrs = @{ NSFontAttributeName: font, NSForegroundColorAttributeName: palette[@"primary"] };
    CGFloat textW = MAX(ceil([text sizeWithAttributes:attrs].width), reserveTextWidth);
    const CGFloat imgH = 22.0, capH = 20.0, sparkW = 41.0, sparkGap = 7.5;
    CGFloat padX = [palette[@"padX"] doubleValue];
    const NSUInteger maxBars = 15;
    CGFloat W = ceil(1.0 + 2.0 * padX + sparkW + sparkGap + textW);

    NSArray *hist = [history isKindOfClass:NSArray.class] ? history : @[];
    NSUInteger n = MIN(hist.count, maxBars);
    NSMutableArray<NSNumber *> *values = [NSMutableArray arrayWithCapacity:maxBars];
    double vmin = 101.0, vmax = -1.0;
    for (NSUInteger i = 0; i < n; i++) {
        double v = [hist[hist.count - n + i] doubleValue];
        if (!isfinite(v)) v = 0.0;
        v = MIN(100.0, MAX(0.0, v));
        [values addObject:@(v)];
        if (v < vmin) vmin = v;
        if (v > vmax) vmax = v;
    }
    if (n == 0) { vmin = 0.0; vmax = 0.0; }
    if (vmax - vmin < 8.0) {
        double mid = (vmin + vmax) / 2.0;
        vmin = MAX(0.0, mid - 4.0);
        vmax = vmin + 8.0;
    }

    NSImage *img = [NSImage imageWithSize:NSMakeSize(W, imgH) flipped:NO drawingHandler:^BOOL(NSRect rect) {
        (void)rect;
        if (drawCapsule) {
            NSRect cap = NSMakeRect(0.5, 1.0, W - 1.0, capH);
            NSBezierPath *capsule = [NSBezierPath bezierPathWithRoundedRect:cap xRadius:7.0 yRadius:7.0];
            NSColor *top = palette[@"top"], *bottom = palette[@"bottom"], *rim = palette[@"rim"];
            [[[NSGradient alloc] initWithStartingColor:top endingColor:bottom] drawInBezierPath:capsule angle:-90.0];
            [rim setStroke];
            capsule.lineWidth = 1.0;
            [capsule stroke];
        }

        CGFloat sparkX = 1.0 + padX;
        CGFloat step = sparkW / (CGFloat)maxBars;
        const CGFloat barW = 1.55, barHMax = 13.0, barMin = 2.0;
        CGFloat baseY = (imgH - barHMax) / 2.0;
        NSColor *barColor = palette[@"bar"];
        [barColor setFill];
        NSUInteger bars = MAX(n, (NSUInteger)1);
        for (NSUInteger i = 0; i < bars; i++) {
            CGFloat h = barMin;
            if (n > 0) {
                double t = (values[i].doubleValue - vmin) / (vmax - vmin);
                h = barMin + (CGFloat)t * (barHMax - barMin);
            }
            CGFloat x = sparkX + (CGFloat)i * step + (step - barW) / 2.0;
            NSBezierPath *bar = [NSBezierPath bezierPathWithRoundedRect:NSMakeRect(x, baseY, barW, h) xRadius:barW / 2.0 yRadius:barW / 2.0];
            [bar fill];
        }

        CGFloat textX = sparkX + sparkW + sparkGap;
        NSSize ts = [text sizeWithAttributes:attrs];
        [text drawAtPoint:NSMakePoint(textX, round((imgH - ts.height) / 2.0)) withAttributes:attrs];
        return YES;
    }];
    img.template = NO;
    return img;
}

// Builds the menu bar capsule from the enabled modules: compact label + value
// pairs (and optional graphite sparklines for CPU, memory and GPU).
static CGFloat PZStatusTextWidth(NSString *text, NSDictionary<NSAttributedStringKey, id> *attrs, NSMutableDictionary<NSString *, NSNumber *> *cache) {
    if (text.length == 0) return 0.0;
    NSNumber *cached = cache[text];
    if (cached != nil) return cached.doubleValue;
    CGFloat w = ceil([text sizeWithAttributes:attrs].width);
    if (cache.count < 512u) cache[text] = @(w);
    return w;
}

- (NSImage *)statusItemImageForSnapshot:(NSDictionary *)snap dark:(BOOL)dark summary:(NSString **)outSummary {
    NSDictionary *cpu = PZDict(snap, @"cpu");
    NSDictionary *mem = PZDict(snap, @"memory");
    NSDictionary *disk = PZDict(snap, @"disk");
    NSDictionary *net = PZDict(snap, @"network");
    NSDictionary *batt = PZDict(snap, @"battery");
    NSDictionary *gpu = PZDict(snap, @"gpu");
    NSDictionary *sensors = PZDict(snap, @"sensors");
    NSDictionary *power = PZDict(snap, @"power");
    BOOL showLabels = [self menuBarLabelsEnabled];
    BOOL showGraphs = [self menuBarGraphsEnabled];
    NSUInteger mask = [self menuBarModuleMask];
    NSArray<NSString *> *abbr = @[@"CPU", @"MEM", @"SSD", @"NET", @"SEN", @"GPU", @"BAT", @"PWR"];
    NSMutableArray<NSDictionary *> *raw = [NSMutableArray array];
    NSMutableArray<NSString *> *summaryParts = [NSMutableArray array];
    void (^add)(NSDictionary *) = ^(NSDictionary *item) {
        [raw addObject:item];
        [summaryParts addObject:item[@"summary"]];
    };
    if ((mask & (1u << 0)) != 0u) {
        NSString *v = PZFormatPercent(PZNum(cpu, @"usage"));
        add(@{ @"label": abbr[0], @"value": v, @"reserve": @"100%", @"history": PZArr(cpu, @"history"), @"stacked": @NO,
               @"summary": [NSString stringWithFormat:@"%@ %@", abbr[0], v] });
    }
    if ((mask & (1u << 1)) != 0u) {
        NSString *v = PZFormatPercent(PZNum(mem, @"percent"));
        add(@{ @"label": abbr[1], @"value": v, @"reserve": @"100%", @"history": PZArr(mem, @"history"), @"stacked": @NO,
               @"summary": [NSString stringWithFormat:@"%@ %@", abbr[1], v] });
    }
    if ((mask & (1u << 2)) != 0u) {
        double total = PZNum(disk, @"total"), available = PZNum(disk, @"available");
        NSString *v = total > 0.0 ? PZFormatPercent((total - available) * 100.0 / total) : @"—";
        add(@{ @"label": abbr[2], @"value": v, @"reserve": @"100%", @"history": @[], @"stacked": @NO,
               @"summary": [NSString stringWithFormat:@"%@ %@", abbr[2], v] });
    }
    if ((mask & (1u << 3)) != 0u) {
        NSString *rx = [@"↓ " stringByAppendingString:PZFormatBytes(PZNum(net, @"rx_bps"), YES)];
        NSString *tx = [@"↑ " stringByAppendingString:PZFormatBytes(PZNum(net, @"tx_bps"), YES)];
        add(@{ @"label": abbr[3], @"value": rx, @"value2": tx, @"reserve": @"↓ 888.8 MB/s", @"reserve2": @"↑ 888.8 MB/s",
               @"stacked": @YES, @"history": @[], @"summary": [NSString stringWithFormat:@"%@ %@ %@", abbr[3], rx, tx] });
    }
    if ((mask & (1u << 4)) != 0u) {
        double cpuT = -999.0, anyT = -999.0;
        for (NSDictionary *t in PZArr(sensors, @"temps")) {
            if (![t isKindOfClass:NSDictionary.class]) continue;
            double c = PZNum(t, @"celsius");
            if (!PZValidHardwareTemp(c)) continue;
            if ([PZStr(t, @"label") isEqualToString:@"cpu"]) cpuT = c;
            if (c > anyT) anyT = c;
        }
        double temp = PZValidHardwareTemp(cpuT) ? cpuT : anyT;
        NSString *v = @"—";
        if (PZValidHardwareTemp(temp)) {
            double shown = PZFahrenheit() ? temp * 9.0 / 5.0 + 32.0 : temp;
            v = [NSString stringWithFormat:@"%.0f°", shown];
        }
        add(@{ @"label": abbr[4], @"value": v, @"reserve": @"888°", @"history": @[], @"stacked": @NO,
               @"summary": [NSString stringWithFormat:@"%@ %@", abbr[4], v] });
    }
    if ((mask & (1u << 5)) != 0u) {
        BOOL ok = PZBool(gpu, @"available");
        NSString *v = ok ? PZFormatPercent(PZNum(gpu, @"device_util")) : @"—";
        add(@{ @"label": abbr[5], @"value": v, @"reserve": @"100%", @"history": ok ? PZArr(gpu, @"history") : @[], @"stacked": @NO,
               @"summary": [NSString stringWithFormat:@"%@ %@", abbr[5], v] });
    }
    if ((mask & (1u << 6)) != 0u) {
        NSString *v = PZBool(batt, @"present") ? PZFormatPercent(PZNum(batt, @"percent")) : @"—";
        add(@{ @"label": abbr[6], @"value": v, @"reserve": @"100%", @"history": @[], @"stacked": @NO,
               @"summary": [NSString stringWithFormat:@"%@ %@", abbr[6], v] });
    }
    if ((mask & (1u << 7)) != 0u) {
        BOOL ok = PZBool(power, @"available");
        double mw = PZNum(power, @"sys_mw");
        if (mw <= 0.0) mw = PZNum(power, @"chip_mw");
        NSString *v = ok ? PZFormatWatts(mw) : @"—";
        add(@{ @"label": abbr[7], @"value": v, @"reserve": @"888.8 W", @"history": @[], @"stacked": @NO,
               @"summary": [NSString stringWithFormat:@"%@ %@", abbr[7], v] });
    }
    if (raw.count == 0u) {
        add(@{ @"label": @"Prism", @"value": @"", @"reserve": @"", @"history": @[], @"stacked": @NO, @"summary": @"Prism" });
    }

    NSFont *labelFont = PZText(8.5, NSFontWeightSemibold);
    NSFont *valueFont = PZDigits(11.5, NSFontWeightSemibold);
    NSFont *stackFont = PZDigits(8.6, NSFontWeightMedium);
    NSDictionary *palette = [self menuBarPaletteForDark:dark];
    BOOL drawCapsule = [palette[@"capsule"] boolValue];
    NSColor *primary = palette[@"primary"];
    NSColor *secondary = palette[@"secondary"];
    NSColor *separator = palette[@"separator"];
    NSColor *barColor = palette[@"bar"];
    NSDictionary *labelAttrs = @{ NSFontAttributeName: labelFont, NSForegroundColorAttributeName: secondary, NSKernAttributeName: @0.4 };
    NSDictionary *valueAttrs = @{ NSFontAttributeName: valueFont, NSForegroundColorAttributeName: primary };
    NSDictionary *stackAttrs = @{ NSFontAttributeName: stackFont, NSForegroundColorAttributeName: primary };

    NSMutableArray<NSDictionary *> *laid = [NSMutableArray array];
    CGFloat contentW = 0.0;
    for (NSDictionary *e in raw) {
        NSString *label = showLabels ? e[@"label"] : @"";
        CGFloat labelW = PZStatusTextWidth(label, labelAttrs, _statusLabelWidths);
        BOOL stacked = [e[@"stacked"] boolValue];
        NSString *reserve = e[@"reserve"], *reserve2 = e[@"reserve2"];
        NSString *value = e[@"value"], *value2 = e[@"value2"];
        CGFloat valueW = 0.0;
        if (stacked) {
            NSMutableDictionary<NSString *, NSNumber *> *cache = _statusStackWidths;
            valueW = MAX(PZStatusTextWidth(value, stackAttrs, cache), PZStatusTextWidth(value2, stackAttrs, cache));
            if (reserve.length > 0u) valueW = MAX(valueW, PZStatusTextWidth(reserve, stackAttrs, cache));
            if (reserve2.length > 0u) valueW = MAX(valueW, PZStatusTextWidth(reserve2, stackAttrs, cache));
        } else {
            valueW = PZStatusTextWidth(value, valueAttrs, _statusValueWidths);
            if (reserve.length > 0u) valueW = MAX(valueW, PZStatusTextWidth(reserve, valueAttrs, _statusValueWidths));
        }
        NSArray *history = e[@"history"];
        CGFloat graphW = (showGraphs && [history isKindOfClass:NSArray.class] && history.count > 0u) ? 30.0 : 0.0;
        CGFloat innerW = labelW + ((labelW > 0.0 && valueW > 0.0) ? 4.0 : 0.0) + valueW;
        CGFloat moduleW = graphW + ((graphW > 0.0 && innerW > 0.0) ? 5.0 : 0.0) + innerW;
        [laid addObject:@{ @"entry": e, @"label": label, @"labelW": @(labelW), @"valueW": @(valueW), @"graphW": @(graphW), @"innerW": @(innerW) }];
        contentW += moduleW;
    }
    const CGFloat imgH = 22.0, capH = 20.0, sepGap = 13.0;
    CGFloat padX = [palette[@"padX"] doubleValue];
    if (laid.count > 1u) contentW += (CGFloat)(laid.count - 1u) * sepGap;
    CGFloat W = ceil(1.0 + 2.0 * padX + contentW);

    NSScreen *statusScreen = _statusItem.button.window.screen ?: NSScreen.mainScreen;
    CGFloat scale = statusScreen ? MAX(1.0, MIN(3.0, statusScreen.backingScaleFactor)) : 2.0;
    NSInteger pxW = (NSInteger)ceil(W * scale), pxH = (NSInteger)ceil(imgH * scale);
    CGColorSpaceRef cs = CGColorSpaceCreateDeviceRGB();
    CGContextRef cg = CGBitmapContextCreate(NULL, (size_t)pxW, (size_t)pxH, 8, 0, cs, (CGBitmapInfo)kCGImageAlphaPremultipliedLast);
    CGColorSpaceRelease(cs);
    if (cg == NULL) return nil;
    CGContextScaleCTM(cg, scale, scale);
    NSGraphicsContext *bctx = [NSGraphicsContext graphicsContextWithCGContext:cg flipped:NO];
    [NSGraphicsContext saveGraphicsState];
    NSGraphicsContext.currentContext = bctx;
    {
        if (drawCapsule) {
            NSRect cap = NSMakeRect(0.5, 1.0, W - 1.0, capH);
            NSBezierPath *capsule = [NSBezierPath bezierPathWithRoundedRect:cap xRadius:7.0 yRadius:7.0];
            NSColor *top = palette[@"top"], *bottom = palette[@"bottom"], *rim = palette[@"rim"];
            [[[NSGradient alloc] initWithStartingColor:top endingColor:bottom] drawInBezierPath:capsule angle:-90.0];
            [rim setStroke];
            capsule.lineWidth = 1.0;
            [capsule stroke];
        }

        CGFloat x = 1.0 + padX;
        CGFloat midY = imgH / 2.0;
        for (NSUInteger i = 0; i < laid.count; i++) {
            NSDictionary *l = laid[i];
            NSDictionary *e = l[@"entry"];
            CGFloat graphW = [l[@"graphW"] doubleValue];
            CGFloat labelW = [l[@"labelW"] doubleValue];
            CGFloat valueW = [l[@"valueW"] doubleValue];
            CGFloat innerW = [l[@"innerW"] doubleValue];
            if (graphW > 0.0) {
                NSArray *hist = e[@"history"];
                NSUInteger n = MIN(hist.count, (NSUInteger)10);
                const CGFloat maxBars = 10.0, barW = 1.8, barHMax = 12.0, barMin = 2.0;
                CGFloat baseY = (imgH - barHMax) / 2.0;
                CGFloat step = graphW / maxBars;
                [barColor setFill];
                for (NSUInteger bi = 0; bi < n; bi++) {
                    double v = [hist[hist.count - n + bi] doubleValue];
                    if (!isfinite(v)) v = 0.0;
                    v = MIN(100.0, MAX(0.0, v));
                    CGFloat h = barMin + (CGFloat)(v / 100.0) * (barHMax - barMin);
                    CGFloat bx = x + (CGFloat)bi * step + (step - barW) / 2.0;
                    NSBezierPath *bar = [NSBezierPath bezierPathWithRoundedRect:NSMakeRect(bx, baseY, barW, h) xRadius:barW / 2.0 yRadius:barW / 2.0];
                    [bar fill];
                }
                x += graphW;
                if (innerW > 0.0) x += 5.0;
            }
            NSString *label = l[@"label"];
            if (label.length > 0) {
                NSSize ls = [label sizeWithAttributes:labelAttrs];
                [label drawAtPoint:NSMakePoint(round(x), round((imgH - ls.height) / 2.0)) withAttributes:labelAttrs];
                x += labelW;
                if (valueW > 0.0) x += 4.0;
            }
            if ([e[@"stacked"] boolValue]) {
                NSString *topLine = e[@"value"], *bottomLine = e[@"value2"];
                NSSize ts = [topLine sizeWithAttributes:stackAttrs];
                NSSize bs = [bottomLine sizeWithAttributes:stackAttrs];
                CGFloat lineH = ceil(MAX(ts.height, bs.height));
                CGFloat totalH = lineH * 2.0 + 0.5;
                CGFloat bottomY = round((imgH - totalH) / 2.0);
                CGFloat topY = round(bottomY + lineH + 0.5);
                [topLine drawAtPoint:NSMakePoint(round(x), topY) withAttributes:stackAttrs];
                [bottomLine drawAtPoint:NSMakePoint(round(x), bottomY) withAttributes:stackAttrs];
            } else {
                NSString *value = e[@"value"];
                NSSize vs = [value sizeWithAttributes:valueAttrs];
                [value drawAtPoint:NSMakePoint(round(x), round((imgH - vs.height) / 2.0)) withAttributes:valueAttrs];
            }
            x += valueW;
            if (i + 1 < laid.count) {
                CGFloat sepX = round(x + sepGap / 2.0);
                [separator setFill];
                NSRectFill(NSMakeRect(sepX, midY - 6.0, 1.0, 12.0));
                x += sepGap;
            }
        }
    }
    [NSGraphicsContext restoreGraphicsState];
    CGImageRef cgImg = CGBitmapContextCreateImage(cg);
    CGContextRelease(cg);
    if (cgImg == NULL) return nil;
    NSImage *img = [[NSImage alloc] initWithCGImage:cgImg size:NSMakeSize(W, imgH)];
    CGImageRelease(cgImg);
    img.template = NO;
    if (outSummary != NULL) *outSummary = [summaryParts componentsJoinedByString:@"  "];
    return img;
}

- (NSString *)menuBarSummaryForSnapshot:(NSDictionary *)snap {
    NSDictionary *cpu = PZDict(snap, @"cpu"), *mem = PZDict(snap, @"memory"), *disk = PZDict(snap, @"disk");
    NSDictionary *net = PZDict(snap, @"network"), *batt = PZDict(snap, @"battery"), *gpu = PZDict(snap, @"gpu");
    NSDictionary *sensors = PZDict(snap, @"sensors"), *power = PZDict(snap, @"power");
    NSUInteger mask = [self menuBarModuleMask];
    NSMutableArray<NSString *> *parts = [NSMutableArray array];
    if ((mask & (1u << 0)) != 0u) [parts addObject:[NSString stringWithFormat:@"CPU %@", PZFormatPercent(PZNum(cpu, @"usage"))]];
    if ((mask & (1u << 1)) != 0u) [parts addObject:[NSString stringWithFormat:@"MEM %@", PZFormatPercent(PZNum(mem, @"percent"))]];
    if ((mask & (1u << 2)) != 0u) {
        double total = PZNum(disk, @"total"), avail = PZNum(disk, @"available");
        [parts addObject:[NSString stringWithFormat:@"SSD %@", total > 0.0 ? PZFormatPercent((total - avail) * 100.0 / total) : @"—"]];
    }
    if ((mask & (1u << 3)) != 0u) {
        [parts addObject:[NSString stringWithFormat:@"NET ↓ %@ ↑ %@", PZFormatBytes(PZNum(net, @"rx_bps"), YES), PZFormatBytes(PZNum(net, @"tx_bps"), YES)]];
    }
    if ((mask & (1u << 4)) != 0u) {
        double cpuT = -999.0, anyT = -999.0;
        for (NSDictionary *t in PZArr(sensors, @"temps")) {
            if (![t isKindOfClass:NSDictionary.class]) continue;
            double c = PZNum(t, @"celsius");
            if (!PZValidHardwareTemp(c)) continue;
            if ([PZStr(t, @"label") isEqualToString:@"cpu"]) cpuT = c;
            if (c > anyT) anyT = c;
        }
        double temp = PZValidHardwareTemp(cpuT) ? cpuT : anyT;
        NSString *vt = @"—";
        if (PZValidHardwareTemp(temp)) vt = [NSString stringWithFormat:@"%.0f°", PZFahrenheit() ? temp * 9.0 / 5.0 + 32.0 : temp];
        [parts addObject:[NSString stringWithFormat:@"SEN %@", vt]];
    }
    if ((mask & (1u << 5)) != 0u) {
        [parts addObject:[NSString stringWithFormat:@"GPU %@", PZBool(gpu, @"available") ? PZFormatPercent(PZNum(gpu, @"device_util")) : @"—"]];
    }
    if ((mask & (1u << 6)) != 0u) {
        [parts addObject:[NSString stringWithFormat:@"BAT %@", PZBool(batt, @"present") ? PZFormatPercent(PZNum(batt, @"percent")) : @"—"]];
    }
    if ((mask & (1u << 7)) != 0u) {
        double mw = PZNum(power, @"sys_mw");
        if (mw <= 0.0) mw = PZNum(power, @"chip_mw");
        [parts addObject:[NSString stringWithFormat:@"PWR %@", PZBool(power, @"available") ? PZFormatWatts(mw) : @"—"]];
    }
    return parts.count > 0 ? [parts componentsJoinedByString:@"  "] : @"Prism";
}

- (void)updateStatusItem {
    NSDictionary *snap = _statusSnapshot ?: _snapshot;
    if (!_statusItem || !snap) return;
    NSStatusBarButton *button = _statusItem.button;
    BOOL dark = [self statusIsDark];
    NSInteger theme = [self menuBarTheme];
    NSString *newTitle = [self menuBarSummaryForSnapshot:snap];
    _statusTick += 1;
    BOOL titleChanged = ![newTitle isEqualToString:_lastStatusTitle];
    BOOL pausedChanged = _statusPausedShown != _paused;
    BOOL graphs = [self menuBarGraphsEnabled];
    NSInteger layoutMask = ([self menuBarLabelsEnabled] ? 1 : 0) | (graphs ? 2 : 0);
    BOOL layoutChanged = _statusLayoutMask != layoutMask;
    NSScreen *statusScreen = button.window.screen ?: NSScreen.mainScreen;
    CGFloat statusScale = statusScreen ? MAX(1.0, MIN(3.0, statusScreen.backingScaleFactor)) : 2.0;
    BOOL scaleChanged = fabs(statusScale - _statusScale) > 0.01;
    if (button.image == nil || titleChanged || pausedChanged || dark != _statusDark || theme != _statusTheme || layoutChanged || scaleChanged || (graphs && (_statusTick % 4) == 0)) {
        NSString *imageSummary = nil;
        button.image = [self statusItemImageForSnapshot:snap dark:dark summary:&imageSummary];
        button.title = @"";
        _statusDark = dark;
        _statusTheme = theme;
        _statusScale = statusScale;
        _statusLayoutMask = layoutMask;
    }
    _lastStatusTitle = [newTitle copy];
    _statusPausedShown = _paused;
    // No native tooltip: reassigning it every tick made macOS keep a tooltip
    // window glued to the pointer. The hover card is the detailed readout and
    // accessibilityLabel still carries the live summary; only touch it when it
    // actually changes so AppKit does not refresh status-item replicants every second.
    NSString *newA11y = _paused
        ? [NSString stringWithFormat:@"Prism, %@, %@", newTitle, PZLoc(@"paused")]
        : [NSString stringWithFormat:@"Prism, %@", newTitle];
    if (![newA11y isEqualToString:_lastA11yLabel]) {
        button.accessibilityLabel = newA11y;
        _lastA11yLabel = [newA11y copy];
    }
}

- (void)applyHeader:(NSDictionary *)snap {
    NSDictionary *app = PZDict(snap, @"app");
    NSString *host = PZStr(app, @"hostname");
    NSString *os = PZStr(app, @"os");
    NSString *uptime = PZFormatUptime(PZU64(app, @"uptime"));
    NSString *sub = [NSString stringWithFormat:@"%@ · %@", os, PZLocFormat(@"uptime", uptime)];
    if (_paused) sub = [sub stringByAppendingFormat:@" · %@", PZLoc(@"paused")];
    if (![sub isEqualToString:_lastSubtitle]) {
        _lastSubtitle = [sub copy];
        _subtitleLabel.stringValue = sub;
        _subtitleLabel.toolTip = [NSString stringWithFormat:@"%@ — %@", host, sub];
    }
    if (_lastPauseShown != _paused || _pauseButton.image == nil) {
        _lastPauseShown = _paused;
        _pauseButton.image = PZSymbol(_paused ? @"play.fill" : @"pause.fill", 12.5, NSFontWeightMedium);
        NSString *pauseTip = _paused ? PZLoc(@"resume") : PZLoc(@"pause");
        _pauseButton.toolTip = pauseTip;
        _pauseButton.accessibilityLabel = pauseTip;
    }
}

- (void)applyVisiblePage {
    if (_snapshot && _tabIndex >= 0 && _tabIndex < (NSInteger)_appliers.count) {
        _appliers[(NSUInteger)_tabIndex](_snapshot);
    }
    [self syncContentHeightForVisiblePage];
}

- (void)temperatureGroupsChanged {
    [self applyVisiblePage];
}

- (void)applySnapshot:(NSDictionary *)snap {
    if (![snap isKindOfClass:NSDictionary.class]) return;
    const char *mockBattery = getenv("PRISM_MOCK_BATTERY");
    if (mockBattery != NULL) {
        BOOL charging = strcmp(mockBattery, "charging") == 0;
        NSMutableArray<NSNumber *> *vals = [NSMutableArray arrayWithCapacity:60];
        NSMutableArray<NSNumber *> *states = [NSMutableArray arrayWithCapacity:60];
        for (int i = 0; i < 60; i++) {
            if (charging) {
                [vals addObject:@(i < 24 ? 42.0 + i * 0.35 : 50.0 + (i - 24) * 0.45)];
                [states addObject:@(i < 24 ? 2.0 : 1.0)];
            } else {
                [vals addObject:@(i < 18 ? 36.0 + i * 0.7 : 48.5 - (i - 18) * 0.01)];
                [states addObject:@(i < 18 ? 1.0 : 2.0)];
            }
        }
        NSDictionary *batt = @{
            @"present": @YES, @"percent": charging ? @64 : @48, @"charging": charging ? @YES : @NO,
            @"on_ac": charging ? @YES : @NO, @"state": charging ? @"charging" : @"discharging",
            @"minutes": charging ? @72 : @167, @"health": @94, @"cycles": @150,
            @"power_mw": charging ? @45300 : @(-7420), @"temperature_c": charging ? @32.5 : @30.8,
            @"full_mah": @7048, @"design_mah": @8694, @"low_power": @NO,
            @"charge_mah": charging ? @5189 : @3120,
            @"voltage_mv": charging ? @12460 : @11680,
            @"amperage_ma": charging ? @3640 : @(-635),
            @"design_cycles": @1000,
            @"serial": @"C0123456789ABCDEF",
            @"manufacture_date": @"2024-10-20",
            @"condition": @"Normal", @"health_text": @"Good", @"controller": @"bq40z651",
            @"adapter_watts": charging ? @140 : @0,
            @"adapter_voltage_mv": charging ? @20000 : @0,
            @"adapter_current_ma": charging ? @4600 : @0,
            @"adapter_name": charging ? @"140W USB-C Power Adapter" : @"",
            @"history": vals, @"history_state": states, @"bt": @[]
        };
        NSMutableDictionary *m = [snap mutableCopy];
        m[@"battery"] = batt;
        snap = [m copy];
    }
    const char *mockUps = getenv("PRISM_MOCK_UPS");
    if (mockUps != NULL) {
        BOOL batteryMode = strcmp(mockUps, "battery") == 0;
        BOOL charging = strcmp(mockUps, "charging") == 0;
        NSDictionary *ups = @{
            @"present": @YES, @"name": @"Eaton 5E",
            @"percent": batteryMode ? @64 : (charging ? @85 : @100),
            @"charging": @(charging), @"on_ac": @(!batteryMode),
            @"minutes": batteryMode ? @22 : (charging ? @35 : @37),
            @"minutes_full": charging ? @25 : @(-1),
            @"voltage_v": batteryMode ? @228.0 : @235.0,
            @"current_a": @1.2, @"transport": @"USB"
        };
        NSMutableDictionary *m = [snap mutableCopy];
        m[@"ups"] = ups;
        snap = [m copy];
    }
    const char *mockVols = getenv("PRISM_MOCK_VOLUMES");
    if (mockVols != NULL) {
        int count = atoi(mockVols);
        if (count < 1) count = 8;
        if (count > 32) count = 32;
        NSMutableArray *vols = [NSMutableArray arrayWithCapacity:(NSUInteger)count];
        for (int i = 0; i < count; i++) {
            double total = (double)(1000ULL + (unsigned long long)i * 500ULL) * 1000000000.0;
            double used = total * (0.35 + (double)(i % 5) * 0.12);
            NSString *name = i == 0 ? @"Macintosh HD" : [NSString stringWithFormat:@"Volume %02d", i];
            NSString *mount = i == 0 ? @"/" : [NSString stringWithFormat:@"/Volumes/Volume %02d", i];
            NSInteger kind = i == 0 ? 0 : (i % 4 == 0 ? 2 : 1);
            NSString *fs = i == 0 ? @"apfs" : (kind == 2 ? @"smbfs" : (i % 3 == 0 ? @"exfat" : @"apfs"));
            [vols addObject:@{@"name": name, @"mount": mount, @"fs": fs, @"kind": @(kind),
                              @"total": @(total), @"available": @(MAX(0.0, total - used))}];
        }
        NSMutableDictionary *m = [snap mutableCopy];
        NSMutableDictionary *disk = [PZDict(snap, @"disk") mutableCopy];
        disk[@"volumes"] = vols;
        m[@"disk"] = disk;
        snap = [m copy];
    }
    if (getenv("PRISM_RENDER_MASK_IP") != NULL) {
        NSMutableDictionary *m = [snap mutableCopy];
        NSMutableDictionary *network = [PZDict(snap, @"network") mutableCopy];
        network[@"public_ip"] = @"███.███.███.███";
        m[@"network"] = network;
        snap = [m copy];
    }
    _snapshot = snap;
    _statusSnapshot = nil;
    _hasSnapshot = YES;
    NSDictionary *app = PZDict(snap, @"app");
    _paused = PZBool(app, @"paused");
    if (_renderDir.length == 0) [self handleUpdateFromSnapshot:PZDict(snap, @"update")];
    [self deliverAlertsFromSnapshot:snap];
    // While a surface is open the menu bar icon is hidden behind it and a
    // 1 Hz image/accessibility update makes AppKit refresh status-item
    // replicants and layout work on the same main thread as the panel. The
    // close path immediately requests a status snapshot and refreshes it.
    if (([self surfaceState] & 7u) == 0u) [self updateStatusItem];
    if (_popoverShown || _renderDir.length > 0) {
        [self applyHeader:snap];
        if (_renderDir.length == 0) [self applyVisiblePage];
    }
    if (_hoverCardShown && _hoverApplier) _hoverApplier(snap);
    if (_batteryReportWindow.isVisible) [_batteryReportWindow updateWithSnapshot:snap];
}

- (void)applyStatusSnapshot:(NSDictionary *)snap {
    if (![snap isKindOfClass:NSDictionary.class]) return;
    _statusSnapshot = [snap copy];
    _paused = PZBool(PZDict(snap, @"app"), @"paused");
    if (_renderDir.length == 0) [self handleUpdateFromSnapshot:PZDict(snap, @"update")];
    [self deliverAlertsFromSnapshot:snap];
    [self updateStatusItem];
}

- (uint32_t)surfaceState {
    uint32_t state = 0u;
    if (_popoverShown && _panel.isVisible) state |= 1u;
    if ((_hoverCardShown && _hoverPanel.isVisible) || _hoverOpenDeadline > 0.0) state |= 2u;
    if (_batteryReportWindow != nil && _batteryReportWindow.isVisible) state |= 4u;
    NSUInteger mask = [self menuBarModuleMask];
    state |= ((uint32_t)mask & 0xFFu) << 8;
    if ([self menuBarLabelsEnabled]) state |= 1u << 16;
    if ([self menuBarGraphsEnabled]) state |= 1u << 17;
    if (_renderDir.length > 0 || getenv("PRISM_SELFTEST") != NULL || getenv("PRISM_AUTO_OPEN") != NULL) state |= 1u << 18;
    return state;
}

- (void)markSurfaceDirty {
    if (_surfaceDirty) return;
    _surfaceDirty = YES;
    // A timer callback (hover delay/close) can set this while pump is blocked in
    // nextEventMatchingMask: post a private wake event so pump returns at once
    // and Blood can refresh the newly opened surface.
    NSEvent *wake = [NSEvent otherEventWithType:NSEventTypeApplicationDefined
                                      location:NSZeroPoint modifierFlags:0 timestamp:0
                                  windowNumber:0 context:nil subtype:PZ_WAKE_EVENT_SUBTYPE
                                        data1:0 data2:0];
    if (wake != nil) [NSApp postEvent:wake atStart:YES];
}

#pragma mark Rendering test

- (void)renderTestImages {
    if (!_snapshot || _renderDir.length == 0) return;
    [NSFileManager.defaultManager createDirectoryAtPath:_renderDir withIntermediateDirectories:YES attributes:nil error:nil];
    NSArray<NSString *> *names = @[@"overview", @"dashboard", @"cpu", @"memory", @"disk", @"network", @"gpu", @"battery", @"sensors", @"power", @"weather", @"clock", @"rules"];
    NSArray<NSString *> *appearances = @[NSAppearanceNameDarkAqua, NSAppearanceNameAqua];
    NSInteger previousTab = _tabIndex;
    for (NSString *appName in appearances) {
        _renderWindow.appearance = [NSAppearance appearanceNamed:appName];
        _backdrop.dark = [appName isEqualToString:NSAppearanceNameDarkAqua];
        _backdrop.needsDisplay = YES;
        _lastSubtitle = nil;
        _lastPauseShown = !_paused;
        [self applyHeader:_snapshot];
        for (NSUInteger i = 0; i < names.count; i++) {
            [self showPage:(NSInteger)i];
            if (getenv("PRISM_RENDER_FIXED_HEIGHT") == NULL) {
                // Match the live adaptive panel: render each page at the height it
                // actually needs so tall pages don't get a clipped scroller and
                // compact pages don't carry empty space.
                CGFloat contentH = [self neededContentHeightForPage:(NSInteger)i snapshot:_snapshot];
                CGFloat panelH = contentH + 124.0;
                NSRect wf = _renderWindow.frame;
                if (fabs(NSHeight(wf) - panelH) > 0.5 || fabs(NSWidth(wf) - 400.0) > 0.5) {
                    wf.size = NSMakeSize(400.0, panelH);
                    [_renderWindow setFrame:wf display:NO];
                }
                [self layoutContentForPanelHeight:panelH preserveScroll:NO];
                [self applyVisiblePage];
            }
            [_rootView setNeedsDisplay:YES];
            [_rootView layoutSubtreeIfNeeded];
            [_rootView displayIfNeeded];
            CGFloat scale = 1.0;
            const char *scaleEnv = getenv("PRISM_RENDER_SCALE");
            if (scaleEnv != NULL) scale = MAX(1.0, MIN(4.0, atof(scaleEnv)));
            NSBitmapImageRep *rep = nil;
            if (scale > 1.0) {
                rep = [[NSBitmapImageRep alloc] initWithBitmapDataPlanes:NULL
                                                               pixelsWide:(NSInteger)lround(NSWidth(_rootView.bounds) * scale)
                                                               pixelsHigh:(NSInteger)lround(NSHeight(_rootView.bounds) * scale)
                                                                bitsPerSample:8 samplesPerPixel:4 hasAlpha:YES isPlanar:NO
                                                             colorSpaceName:NSCalibratedRGBColorSpace bytesPerRow:0 bitsPerPixel:0];
                rep.size = _rootView.bounds.size;
            } else {
                rep = [_rootView bitmapImageRepForCachingDisplayInRect:_rootView.bounds];
            }
            [_rootView cacheDisplayInRect:_rootView.bounds toBitmapImageRep:rep];
            NSData *png = [rep representationUsingType:NSBitmapImageFileTypePNG properties:@{}];
            NSString *file = [_renderDir stringByAppendingPathComponent:[NSString stringWithFormat:@"%@-%@.png", names[i], _backdrop.dark ? @"dark" : @"light"]];
            [png writeToFile:file atomically:YES];
        }
    }
    if (_hoverRenderWindow && _hoverContainer && _hoverApplier) {
        for (NSString *appName in appearances) {
            _hoverRenderWindow.appearance = [NSAppearance appearanceNamed:appName];
            _hoverApplier(_snapshot);
            [_hoverContainer setNeedsDisplay:YES];
            [_hoverContainer layoutSubtreeIfNeeded];
            [_hoverContainer displayIfNeeded];
            CGFloat scale = 1.0;
            const char *scaleEnv = getenv("PRISM_RENDER_SCALE");
            if (scaleEnv != NULL) scale = MAX(1.0, MIN(4.0, atof(scaleEnv)));
            NSBitmapImageRep *rep = nil;
            if (scale > 1.0) {
                rep = [[NSBitmapImageRep alloc] initWithBitmapDataPlanes:NULL
                                                               pixelsWide:(NSInteger)lround(NSWidth(_hoverContainer.bounds) * scale)
                                                               pixelsHigh:(NSInteger)lround(NSHeight(_hoverContainer.bounds) * scale)
                                                                bitsPerSample:8 samplesPerPixel:4 hasAlpha:YES isPlanar:NO
                                                             colorSpaceName:NSCalibratedRGBColorSpace bytesPerRow:0 bitsPerPixel:0];
                rep.size = _hoverContainer.bounds.size;
            } else {
                rep = [_hoverContainer bitmapImageRepForCachingDisplayInRect:_hoverContainer.bounds];
            }
            [_hoverContainer cacheDisplayInRect:_hoverContainer.bounds toBitmapImageRep:rep];
            NSData *png = [rep representationUsingType:NSBitmapImageFileTypePNG properties:@{}];
            NSString *file = [_renderDir stringByAppendingPathComponent:[NSString stringWithFormat:@"hovercard-%@.png", [appName isEqualToString:NSAppearanceNameDarkAqua] ? @"dark" : @"light"]];
            [png writeToFile:file atomically:YES];
        }
    }
    if (getenv("PRISM_RENDER_STATUSBAR") != NULL && _snapshot) {
        for (int i = 0; i < 2; i++) {
            BOOL d = (i == 0);
            NSString *summary = nil;
            NSImage *cap = [self statusItemImageForSnapshot:_snapshot dark:d summary:&summary];
            NSSize cs = cap.size;
            CGFloat cw = MAX(24.0, ceil(cs.width)), ch = 26.0;
            NSBitmapImageRep *rep = [[NSBitmapImageRep alloc]
                initWithBitmapDataPlanes:NULL pixelsWide:(NSInteger)cw pixelsHigh:(NSInteger)ch
                bitsPerSample:8 samplesPerPixel:4 hasAlpha:YES isPlanar:NO
                colorSpaceName:NSCalibratedRGBColorSpace bytesPerRow:0 bitsPerPixel:0];
            rep.size = NSMakeSize(cw, ch);
            [NSGraphicsContext saveGraphicsState];
            NSGraphicsContext.currentContext = [NSGraphicsContext graphicsContextWithBitmapImageRep:rep];
            NSColor *bg = d ? PZRGB(0.13, 0.13, 0.15, 1.0) : PZRGB(0.93, 0.93, 0.95, 1.0);
            [bg setFill];
            NSRectFill(NSMakeRect(0, 0, cw, ch));
            [cap drawInRect:NSMakeRect(0, (ch - cs.height) / 2.0, cs.width, cs.height) fromRect:NSZeroRect
                  operation:NSCompositingOperationSourceOver fraction:1.0];
            [NSGraphicsContext restoreGraphicsState];
            NSData *png = [rep representationUsingType:NSBitmapImageFileTypePNG properties:@{}];
            NSString *file = [_renderDir stringByAppendingPathComponent:[NSString stringWithFormat:@"statusbar-%@.png", d ? @"dark" : @"light"]];
            [png writeToFile:file atomically:YES];
        }
    }
    if (getenv("PRISM_RENDER_BATTERY_REPORT") != NULL) {
        PZBatteryReportWindow *preview = [[PZBatteryReportWindow alloc] init];
        [preview updateWithSnapshot:_snapshot];
        NSData *darkPng = [preview previewPNGDark:YES];
        [darkPng writeToFile:[_renderDir stringByAppendingPathComponent:@"battery-report-dark.png"] atomically:YES];
        NSData *lightPng = [preview previewPNGDark:NO];
        [lightPng writeToFile:[_renderDir stringByAppendingPathComponent:@"battery-report-light.png"] atomically:YES];
        [preview close];
    }
    if (getenv("PRISM_RENDER_UPDATE") != NULL) {
        PZUpdateWindow *preview = [[PZUpdateWindow alloc] init];
        [preview showKicker:PZLoc(@"update.kicker") title:@"Prism 1.1.0" subtitle:PZLocFormat(@"update.available.sub.fmt", @"1.0.0")
                       body:PZEmbeddedChangelog() primaryTitle:PZLoc(@"update.download")
                 primaryURL:@"https://github.com/rbalage/prism/releases" secondaryTitle:PZLoc(@"update.later")];
        NSData *darkPng = [preview previewPNGDark:YES];
        [darkPng writeToFile:[_renderDir stringByAppendingPathComponent:@"update-dark.png"] atomically:YES];
        NSData *lightPng = [preview previewPNGDark:NO];
        [lightPng writeToFile:[_renderDir stringByAppendingPathComponent:@"update-light.png"] atomically:YES];
        [preview close];
    }
    [self showPage:previousTab];
}

#pragma mark Self test

- (void)runSelfTest {
    __block int pass = 0, fail = 0;
    void (^check)(NSString *, BOOL) = ^(NSString *name, BOOL ok) {
        if (ok) { pass++; printf("SELFTEST PASS %s\n", name.UTF8String); }
        else { fail++; printf("SELFTEST FAIL %s\n", name.UTF8String); }
    };
    printf("SELFTEST START pages=%ld\n", (long)_pages.count);
    check(@"thirteen pages and appliers", _pages.count == 13 && _appliers.count == 13);
    NSUserDefaults *selftestDefaults = [NSUserDefaults standardUserDefaults];
    id selftestOldUiMode = [selftestDefaults objectForKey:@"PZUIMode"];
    [selftestDefaults removeObjectForKey:@"PZUIMode"];
    [self rebuildPagesForDensity];
    [self showPage:0];

    BOOL wasShown = _popoverShown;
    [self statusItemClicked:nil];
    BOOL openedFlag = _popoverShown;
    BOOL openedShown = _panel.isVisible;
    [[NSRunLoop currentRunLoop] runUntilDate:[NSDate dateWithTimeIntervalSinceNow:0.15]];
    BOOL openedShownLater = _panel.isVisible;
    NSRect rf = _rootView.frame;
    printf("SELFTEST INFO buttonWindow=%d panelLevel=%ld rootFrame=%.0fx%.0f rootWindow=%d super=%s\n", _statusItem.button.window != nil, (long)_panel.level, rf.size.width, rf.size.height, _rootView.window != nil, _rootView.superview ? [NSStringFromClass([_rootView.superview class]) UTF8String] : "nil");
    CGFloat expectedPanelH = NSHeight(_panel.contentView.bounds);
    check(@"panel content follows adaptive height and is in a window", fabs(rf.size.width - 400.0) < 0.5 && fabs(rf.size.height - expectedPanelH) < 0.5 && rf.size.height >= 420.0 && _rootView.window != nil);
    [self statusItemClicked:nil];
    BOOL closedFlag = !_popoverShown;
    BOOL closedShown = !_panel.isVisible;
    printf("SELFTEST INFO popover wasShown=%d openedFlag=%d openedIsShown=%d later=%d closedFlag=%d closedIsShown=%d\n",
           wasShown, openedFlag, openedShown, openedShownLater, closedFlag, closedShown);
    NSRect pf = _panel.frame;
    NSScreen *ps = _panel.screen ?: NSScreen.mainScreen;
    NSRect pvf = ps ? ps.visibleFrame : NSMakeRect(0, 0, 1440, 900);
    BOOL panelInside = NSMinX(pf) >= NSMinX(pvf) - 0.5 && NSMaxX(pf) <= NSMaxX(pvf) + 0.5 &&
        NSMinY(pf) >= NSMinY(pvf) - 0.5 && NSMaxY(pf) <= NSMaxY(pvf) + 1.0;
    NSScreen *mainScr = NSScreen.mainScreen;
    BOOL anchorHelper = mainScr != nil &&
        [self menuBarScreenForPoint:NSMakePoint(NSMidX(mainScr.frame), NSMaxY(mainScr.frame) - 5.0)] != nil &&
        [self menuBarScreenForPoint:NSMakePoint(NSMidX(mainScr.frame), NSMidY(mainScr.frame))] == nil;
    check(@"panel toggles open then closed", !wasShown && openedFlag && openedShown && closedFlag && closedShown && panelInside && anchorHelper);

    {
        uint32_t stateIdle = [self surfaceState];
        [self showPopover];
        uint32_t stateOpen = [self surfaceState];
        [self closePopover];
        uint32_t stateClosed = [self surfaceState];
        check(@"surface state reports panel visibility and menu bar mask",
              (stateIdle & (1u << 18)) != 0u && (stateOpen & 1u) != 0u && (stateClosed & 1u) == 0u &&
              (((stateIdle >> 8) & 0xFFu) == (uint32_t)[self menuBarModuleMask]));
    }

    // Hover statistics card: 150 ms open delay, 350 ms grace to travel from the
    // menu bar item into the card, and no hover while the main panel is open.
    [self closePopover];
    [self hideHoverCard];
    _hoverSuppress = NO;
    _hoverTickCount = 0;
    // The idle fallback timer is 1 s; entering the status item switches it to
    // the 60 ms tracking timer, which is what the selftest exercises here.
    [self setHoverTimerFast:YES];
    [[NSRunLoop currentRunLoop] runUntilDate:[NSDate dateWithTimeIntervalSinceNow:0.12]];
    BOOL timerTicks = _hoverTickCount > 0;
    [self setHoverTimerFast:NO];
    NSRect hoverButton = NSMakeRect(500, 900, 40, 22);
    NSRect hoverCard = NSMakeRect(480, 140, 400, 660);
    [self hoverEvaluateMouse:NSMakePoint(510, 910) atTime:100.0 buttonRect:hoverButton cardRect:hoverCard];
    BOOL cardNotYet = !_hoverCardShown;
    [self hoverEvaluateMouse:NSMakePoint(510, 910) atTime:100.16 buttonRect:hoverButton cardRect:hoverCard];
    BOOL cardOpened = _hoverCardShown && _hoverPanel.isVisible && !_popoverShown && !_panel.isVisible;
    [self hoverEvaluateMouse:NSMakePoint(10, 10) atTime:100.20 buttonRect:hoverButton cardRect:hoverCard];
    BOOL cardStillOpen = _hoverCardShown;
    [self hoverEvaluateMouse:NSMakePoint(600, 500) atTime:100.30 buttonRect:hoverButton cardRect:hoverCard];
    [self hoverEvaluateMouse:NSMakePoint(600, 500) atTime:100.80 buttonRect:hoverButton cardRect:hoverCard];
    BOOL cardStayed = _hoverCardShown;
    [self hoverEvaluateMouse:NSMakePoint(10, 10) atTime:100.85 buttonRect:hoverButton cardRect:hoverCard];
    BOOL cardNotPremature = _hoverCardShown;
    [self hoverEvaluateMouse:NSMakePoint(10, 10) atTime:101.30 buttonRect:hoverButton cardRect:hoverCard];
    BOOL cardClosed = !_hoverCardShown && !_hoverPanel.isVisible;
    printf("SELFTEST INFO hoverCard timerTicks=%d notYet=%d opened=%d still=%d stayed=%d notPremature=%d closed=%d\n", timerTicks, cardNotYet, cardOpened, cardStillOpen, cardStayed, cardNotPremature, cardClosed);
    check(@"hover timer, card open delay and grace close work", timerTicks && cardNotYet && cardOpened && cardStillOpen && cardStayed && cardNotPremature && cardClosed);

    [self hoverEvaluateMouse:NSMakePoint(510, 910) atTime:200.0 buttonRect:hoverButton cardRect:hoverCard];
    [self hoverEvaluateMouse:NSMakePoint(510, 910) atTime:200.16 buttonRect:hoverButton cardRect:hoverCard];
    BOOL cardBeforeClick = _hoverCardShown && !_popoverShown;
    [self statusItemClicked:nil];
    BOOL panelOpened = _popoverShown && _panel.isVisible && !_hoverCardShown;
    [self statusItemClicked:nil];
    BOOL panelClosed = !_popoverShown;
    // The click suppresses hover while the pointer stays on the item; moving
    // away and hovering again brings the card back.
    [self hoverEvaluateMouse:NSMakePoint(510, 910) atTime:200.6 buttonRect:hoverButton cardRect:hoverCard];
    BOOL stillSuppressed = !_hoverCardShown;
    [self hoverEvaluateMouse:NSMakePoint(10, 10) atTime:200.7 buttonRect:hoverButton cardRect:hoverCard];
    [self hoverEvaluateMouse:NSMakePoint(510, 910) atTime:200.8 buttonRect:hoverButton cardRect:hoverCard];
    [self hoverEvaluateMouse:NSMakePoint(510, 910) atTime:200.98 buttonRect:hoverButton cardRect:hoverCard];
    BOOL cardReopened = _hoverCardShown && _hoverPanel.isVisible && !_popoverShown;
    printf("SELFTEST INFO hoverClick card=%d panelOpened=%d panelClosed=%d suppressed=%d reopened=%d\n", cardBeforeClick, panelOpened, panelClosed, stillSuppressed, cardReopened);
    check(@"click opens the panel from the hover card and suppresses hover reopen", cardBeforeClick && panelOpened && panelClosed && stillSuppressed && cardReopened);
    [self closePopover];
    _hoverSuppress = YES;

    NSMenu *statusMenu = [self buildStatusMenu];
    check(@"status menu builds", statusMenu.numberOfItems >= 7);
    NSMenu *settings = [self buildSettingsMenu];
    NSMenu *rulesSub = settings.itemArray[5].submenu;
    NSMenu *detailSub = settings.itemArray[1].submenu;
    NSMenu *updatesSub = settings.itemArray[2].submenu;
    check(@"settings menu has appearance, detail, updates, temperature, weather, rules, menu bar, pages, login, alerts, support", settings.numberOfItems == 13 && settings.itemArray[0].submenu != nil && [settings.itemArray[1].title isEqualToString:PZLoc(@"detail.mode")] && detailSub.numberOfItems == 2 && [settings.itemArray[2].title isEqualToString:PZLoc(@"updates.menu")] && updatesSub.numberOfItems == 4 && updatesSub.itemArray[0].action == @selector(checkForUpdates:) && updatesSub.itemArray[1].action == @selector(toggleAutoUpdates:) && updatesSub.itemArray[3].action == @selector(showChangelog:) && settings.itemArray[3].submenu != nil && settings.itemArray[4].submenu != nil && rulesSub != nil && rulesSub.numberOfItems == 11 && [rulesSub.itemArray[0].title isEqualToString:PZLoc(@"rule.cpu")] && settings.itemArray[6].submenu != nil && settings.itemArray[7].submenu != nil && [settings.itemArray[7].title isEqualToString:PZLoc(@"pages")] && [settings.itemArray[10].title isEqualToString:PZLoc(@"alerts.enable")] && [settings.itemArray[12].title isEqualToString:PZLoc(@"support.menu")] && settings.itemArray[12].target == self && settings.itemArray[12].action == @selector(supportClicked:));

    [self refreshNow:nil];
    check(@"refresh action code", _pendingAction == (int)((1u << 8) | 7u));
    _pendingAction = 0;
    [self pauseToggle:nil];
    check(@"pause action code", _pendingAction == (int)((1u << 8) | 8u));
    _pendingAction = 0;
    [self quitClicked:nil];
    check(@"quit action code", _pendingAction == (int)((1u << 8) | 2u));
    _pendingAction = 0;

    NSInteger savedAppearance = [[NSUserDefaults standardUserDefaults] integerForKey:@"PZAppearance"];
    NSMenuItem *item = [[NSMenuItem alloc] init];
    item.tag = 2;
    [self appearanceMenu:item];
    check(@"dark appearance applies", [NSApp.appearance.name isEqualToString:NSAppearanceNameDarkAqua]);
    item.tag = 0;
    [self appearanceMenu:item];
    check(@"system appearance restores", NSApp.appearance == nil);
    [[NSUserDefaults standardUserDefaults] setInteger:savedAppearance forKey:@"PZAppearance"];
    [self applyStoredAppearance];

    NSInteger savedTemp = [[NSUserDefaults standardUserDefaults] integerForKey:@"PZTemperatureUnit"];
    item.tag = 1;
    [self temperatureMenu:item];
    check(@"fahrenheit toggle", PZFahrenheit());
    item.tag = 0;
    [self temperatureMenu:item];
    check(@"celsius toggle", !PZFahrenheit());
    [[NSUserDefaults standardUserDefaults] setInteger:savedTemp forKey:@"PZTemperatureUnit"];

    NSSegmentedControl *seg = [NSSegmentedControl segmentedControlWithLabels:@[@"A", @"B", @"C", @"D"] trackingMode:NSSegmentSwitchTrackingSelectOne target:nil action:nil];
    seg.tag = 1;
    seg.selectedSegment = 2;
    [self fanPresetClicked:seg];
    BOOL presetEncodingOK = _pendingAction == (int)(((1u + 1u) << 8u) | 5u);
    _pendingAction = 0;
    NSSlider *fanSlider = [[NSSlider alloc] initWithFrame:NSMakeRect(0, 0, 120, 20)];
    fanSlider.minValue = 20.0; fanSlider.maxValue = 100.0; fanSlider.tag = 1; fanSlider.doubleValue = 190.0;
    [self fanSliderChanged:fanSlider];
    BOOL sliderEncodingOK = _pendingAction == (int)((100u << 16u) | ((1u + 1u) << 8u) | 12u) && fanSlider.doubleValue == 100.0;
    fanSlider.doubleValue = 2.0;
    [self fanSliderChanged:fanSlider];
    sliderEncodingOK = sliderEncodingOK && _pendingAction == (int)((20u << 16u) | ((1u + 1u) << 8u) | 12u) && fanSlider.doubleValue == 20.0;
    fanSlider.doubleValue = 55.4;
    [self fanSliderChanged:fanSlider];
    sliderEncodingOK = sliderEncodingOK && _pendingAction == (int)((55u << 16u) | ((1u + 1u) << 8u) | 12u) &&
        fabs(fanSlider.doubleValue - 55.4) < 0.001;
    _pendingAction = 0;
    check(@"fan preset and safe percentage slider action encoding", presetEncodingOK && sliderEncodingOK);

    // Fan slider tracking keeps the knob under the pointer with its grab
    // offset across the full travel and clamps to the 20-100% safe range.
    {
        PZFanSlider *geomSlider = [[PZFanSlider alloc] initWithFrame:NSMakeRect(0, 0, 286, 18)];
        geomSlider.minValue = 20.0; geomSlider.maxValue = 100.0; geomSlider.doubleValue = 20.0;
        geomSlider.controlSize = NSControlSizeSmall;
        NSSliderCell *geomCell = (NSSliderCell *)geomSlider.cell;
        NSRect geomTrack = geomCell.trackRect;
        CGFloat knobW = geomCell.knobThickness > 0.0 ? geomCell.knobThickness : 18.0;
        CGFloat travel = MAX(1.0, NSWidth(geomTrack) - knobW);
        BOOL geomOK = travel > 100.0;
        for (int step = 0; step <= 4; step++) {
            double fraction = (double)step / 4.0;
            CGFloat pointerX = NSMinX(geomTrack) + knobW / 2.0 + (CGFloat)fraction * travel;
            double got = [geomSlider pzValueForPointerX:pointerX grabOffset:knobW / 2.0];
            double expected = 20.0 + fraction * 80.0;
            geomOK = geomOK && fabs(got - expected) < 0.01;
        }
        geomSlider.doubleValue = 50.0;
        NSRect knob50 = [geomCell knobRectFlipped:geomSlider.isFlipped];
        CGFloat grab = 4.0;
        CGFloat pointer = NSMinX(knob50) + grab;
        double atGrab = [geomSlider pzValueForPointerX:pointer grabOffset:grab];
        double quarter = [geomSlider pzValueForPointerX:pointer + travel / 4.0 grabOffset:grab];
        geomOK = geomOK && fabs(atGrab - 50.0) < 0.6 && fabs((quarter - atGrab) - 20.0) < 0.02;
        double atMin = [geomSlider pzValueForPointerX:NSMinX(geomTrack) - 40.0 grabOffset:grab];
        double atMax = [geomSlider pzValueForPointerX:NSMaxX(geomTrack) + 40.0 grabOffset:grab];
        geomOK = geomOK && fabs(atMin - 20.0) < 0.001 && fabs(atMax - 100.0) < 0.001;
        geomSlider.doubleValue = quarter;
        NSRect movedKnob = [geomCell knobRectFlipped:geomSlider.isFlipped];
        geomOK = geomOK && fabs(NSMinX(movedKnob) - (pointer + travel / 4.0 - grab)) < 1.0;
        check(@"fan slider tracking preserves grab offset and safe range", geomOK);
    }

    // Queued pointer backlog: a burst of stale drag events after a stall must
    // collapse to the newest pointer position instead of replaying each one.
    {
        NSWindow *dragWindow = [[NSWindow alloc] initWithContentRect:NSMakeRect(-2000, -2000, 320, 80)
                                                           styleMask:NSWindowStyleMaskBorderless
                                                             backing:NSBackingStoreBuffered
                                                               defer:NO];
        PZFanSlider *dragSlider = [[PZFanSlider alloc] initWithFrame:NSMakeRect(10, 20, 286, 18)];
        dragSlider.minValue = 20.0; dragSlider.maxValue = 100.0; dragSlider.doubleValue = 20.0;
        dragSlider.controlSize = NSControlSizeSmall;
        dragSlider.continuous = YES;
        PZSliderProbeTarget *probe = [[PZSliderProbeTarget alloc] init];
        dragSlider.target = probe;
        dragSlider.action = @selector(sliderChanged:);
        [dragWindow.contentView addSubview:dragSlider];
        NSSliderCell *dragCell = (NSSliderCell *)dragSlider.cell;
        NSRect dragKnob = [dragCell knobRectFlipped:dragSlider.isFlipped];
        NSRect dragTrack = dragCell.trackRect;
        CGFloat knobW = dragCell.knobThickness > 0.0 ? dragCell.knobThickness : 18.0;
        CGFloat travel = MAX(1.0, NSWidth(dragTrack) - knobW);
        NSPoint downLocal = NSMakePoint(NSMinX(dragKnob) + knobW / 2.0, NSMidY(dragKnob));
        NSPoint downWin = [dragSlider convertPoint:downLocal toView:nil];
        NSEvent *down = [NSEvent mouseEventWithType:NSEventTypeLeftMouseDown location:downWin
                                      modifierFlags:0 timestamp:0 windowNumber:dragWindow.windowNumber
                                            context:nil eventNumber:1 clickCount:1 pressure:1.0];
        for (int i = 1; i <= 50; i++) {
            CGFloat x = NSMinX(dragTrack) + knobW / 2.0 + travel * (CGFloat)i / 50.0;
            NSPoint winPt = [dragSlider convertPoint:NSMakePoint(x, NSMidY(dragKnob)) toView:nil];
            NSEvent *ev = [NSEvent mouseEventWithType:NSEventTypeLeftMouseDragged location:winPt
                                        modifierFlags:0 timestamp:(NSTimeInterval)i windowNumber:dragWindow.windowNumber
                                              context:nil eventNumber:i + 1 clickCount:1 pressure:1.0];
            [NSApp postEvent:ev atStart:NO];
        }
        NSPoint upLocal = NSMakePoint(NSMinX(dragTrack) + knobW / 2.0 + travel, NSMidY(dragKnob));
        NSEvent *up = [NSEvent mouseEventWithType:NSEventTypeLeftMouseUp location:[dragSlider convertPoint:upLocal toView:nil]
                                    modifierFlags:0 timestamp:52 windowNumber:dragWindow.windowNumber
                                          context:nil eventNumber:100 clickCount:1 pressure:1.0];
        [NSApp postEvent:up atStart:NO];
        [dragSlider mouseDown:down];
        BOOL dragOK = probe.actionCount <= 2 && fabs(probe.lastValue - 100.0) < 0.5 &&
            fabs(dragSlider.doubleValue - 100.0) < 0.5;
        dragSlider.target = nil;
        [dragWindow close];
        check(@"fan slider coalesces queued drag backlog to newest pointer", dragOK);
    }

    NSInteger savedSite = [[NSUserDefaults standardUserDefaults] integerForKey:@"PZWeatherLocation"];
    NSMenuItem *mi = [[NSMenuItem alloc] init];
    mi.tag = 2;
    [self weatherLocationMenu:mi];
    check(@"weather location updates preference and requests refresh", [[NSUserDefaults standardUserDefaults] integerForKey:@"PZWeatherLocation"] == 2 && _pendingAction == (int)((1u << 8) | 9u));
    _pendingAction = 0;
    [[NSUserDefaults standardUserDefaults] setInteger:savedSite forKey:@"PZWeatherLocation"];

    // Custom weather location: coordinate parsing and the Name|lat|lon spec passed to Blood.
    {
        NSUserDefaults *ud = [NSUserDefaults standardUserDefaults];
        id oldName = [ud objectForKey:@"PZWeatherCustomName"];
        id oldLat = [ud objectForKey:@"PZWeatherCustomLat"];
        id oldLon = [ud objectForKey:@"PZWeatherCustomLon"];
        id oldQuery = [ud objectForKey:@"PZWeatherCustomQuery"];
        NSInteger oldSite = [ud integerForKey:@"PZWeatherLocation"];
        double lat = 0.0, lon = 0.0;
        BOOL coordsOK = [self parseCoordinateText:@"47.4979, 19.0402" lat:&lat lon:&lon] && fabs(lat - 47.4979) < 0.001 && fabs(lon - 19.0402) < 0.001;
        BOOL rejects = ![self parseCoordinateText:@"Szeged" lat:&lat lon:&lon] && ![self parseCoordinateText:@"91, 10" lat:&lat lon:&lon] && ![self parseCoordinateText:@"47.5" lat:&lat lon:&lon];
        [ud setObject:@"Test Place" forKey:@"PZWeatherCustomName"];
        [ud setObject:@"47.4979" forKey:@"PZWeatherCustomLat"];
        [ud setObject:@"19.0402" forKey:@"PZWeatherCustomLon"];
        [ud setObject:@"" forKey:@"PZWeatherCustomQuery"];
        [ud setInteger:6 forKey:@"PZWeatherLocation"];
        char spec[160];
        int rc = prism_weather_site(spec, sizeof(spec));
        BOOL specOK = rc == 0 && strcmp(spec, "Test Place|47.4979|19.0402") == 0;
        [ud setObject:@"Szeged" forKey:@"PZWeatherCustomName"];
        [ud setObject:@"Szeged" forKey:@"PZWeatherCustomQuery"];
        [ud setObject:@"" forKey:@"PZWeatherCustomLat"];
        [ud setObject:@"" forKey:@"PZWeatherCustomLon"];
        rc = prism_weather_site(spec, sizeof(spec));
        BOOL queryOK = rc == 0 && strcmp(spec, "Szeged||") == 0;
        if (oldName) [ud setObject:oldName forKey:@"PZWeatherCustomName"]; else [ud removeObjectForKey:@"PZWeatherCustomName"];
        if (oldLat) [ud setObject:oldLat forKey:@"PZWeatherCustomLat"]; else [ud removeObjectForKey:@"PZWeatherCustomLat"];
        if (oldLon) [ud setObject:oldLon forKey:@"PZWeatherCustomLon"]; else [ud removeObjectForKey:@"PZWeatherCustomLon"];
        if (oldQuery) [ud setObject:oldQuery forKey:@"PZWeatherCustomQuery"]; else [ud removeObjectForKey:@"PZWeatherCustomQuery"];
        [ud setInteger:oldSite forKey:@"PZWeatherLocation"];
        check(@"custom weather location coordinates and spec parse", coordsOK && rejects && specOK && queryOK);
    }

    // Hidden pages: hide Weather, keep at least one page, persist the mask and restore.
    {
        NSUserDefaults *ud = [NSUserDefaults standardUserDefaults];
        id oldMask = [ud objectForKey:@"PZHiddenPagesMask"];
        [ud removeObjectForKey:@"PZHiddenPagesMask"];
        _hiddenMask = 0;
        [self rebuildTabs];
        [self showPage:10];
        NSMenuItem *pageItem = [[NSMenuItem alloc] init];
        pageItem.tag = 10;
        [self togglePageMenu:pageItem];
        BOOL weatherHidden = [self pageHidden:10] && [self visiblePageIndexes].count == 12 && _tabIndex != 10 && _tabs.segmentCount == 12 && prism_hidden_pages_mask() == (int)(1u << 10u);
        _hiddenMask = 0x1FFEu; // only Overview visible
        [self showPage:0];
        NSMenuItem *lastItem = [[NSMenuItem alloc] init];
        lastItem.tag = 0;
        [self togglePageMenu:lastItem]; // must refuse to hide the last visible page
        BOOL keptOne = ![self pageHidden:0] && [self visiblePageIndexes].count == 1;
        if (oldMask) [ud setObject:oldMask forKey:@"PZHiddenPagesMask"]; else [ud removeObjectForKey:@"PZHiddenPagesMask"];
        _hiddenMask = oldMask ? (NSUInteger)[oldMask integerValue] & 0x1FFFu : 0;
        [self rebuildTabs];
        [self showPage:0];
        check(@"page visibility hides tabs, keeps one page and persists", weatherHidden && keptOne);
    }

    // Detail level: detailed is the default, minimal restores the compact pages.
    {
        NSUserDefaults *ud = [NSUserDefaults standardUserDefaults];
        id oldUiMode = [ud objectForKey:@"PZUIMode"];
        [ud removeObjectForKey:@"PZUIMode"];
        [self rebuildPagesForDensity];
        BOOL detailedOK = [self detailedMode] && fabs([self pageContentHeight] - 632.0) < 0.1 &&
            fabs([self desiredPanelHeight] - 756.0) < 0.1 && _pages.count == 13 &&
            fabs(NSHeight(_contentView.frame) - 632.0) < 0.1 && fabs(NSHeight(((NSView *)_pages[0]).frame) - 632.0) < 0.1 &&
            ((NSView *)_pages[2]).subviews.count == 5;
        NSMenuItem *minimalItem = [[NSMenuItem alloc] init];
        minimalItem.tag = 1;
        [self detailMenu:minimalItem];
        NSInteger minimalSubviews = (NSInteger)_pages.count > 0 ? (NSInteger)((NSView *)_pages[0]).subviews.count : 0;
        BOOL minimalOK = ![self detailedMode] && fabs([self pageContentHeight] - 476.0) < 0.1 &&
            fabs([self desiredPanelHeight] - 600.0) < 0.1 &&
            fabs(NSHeight(_contentView.frame) - 476.0) < 0.1 && fabs(NSHeight(((NSView *)_pages[0]).frame) - 476.0) < 0.1 &&
            _contentScroll.documentView == _contentView && _contentScroll.contentView.subviews.count == 1 && minimalSubviews == 6 &&
            ((NSView *)_pages[2]).subviews.count == 4;
        NSMenuItem *detailedItem = [[NSMenuItem alloc] init];
        detailedItem.tag = 0;
        [self detailMenu:detailedItem];
        NSInteger detailedSubviews = (NSInteger)_pages.count > 0 ? (NSInteger)((NSView *)_pages[0]).subviews.count : 0;
        BOOL backOK = [self detailedMode] && fabs(NSHeight(_contentView.frame) - 632.0) < 0.1 &&
            fabs(NSHeight(((NSView *)_pages[0]).frame) - 632.0) < 0.1 &&
            _contentScroll.documentView == _contentView && _contentScroll.contentView.subviews.count == 1 && detailedSubviews == 6 &&
            ((NSView *)_pages[2]).subviews.count == 5;
        NSMenu *settingsMenu = [self buildSettingsMenu];
        NSMenu *detailSub = settingsMenu.itemArray[1].submenu;
        NSMenuItem *wireMin = detailSub.itemArray[1];
        NSMenuItem *wireDet = detailSub.itemArray[0];
        BOOL wired = wireMin.target == self && wireMin.action == @selector(detailMenu:) && wireDet.target == self;
        if (wired) [NSApp sendAction:wireMin.action to:wireMin.target from:wireMin];
        BOOL wireMinOK = ![self detailedMode];
        if (wired) [NSApp sendAction:wireDet.action to:wireDet.target from:wireDet];
        BOOL wireDetOK = [self detailedMode];
        if (oldUiMode) [ud setObject:oldUiMode forKey:@"PZUIMode"]; else [ud removeObjectForKey:@"PZUIMode"];
        [self rebuildPagesForDensity];
        [self showPage:0];
        check(@"detail level switches between detailed and minimal pages", detailedOK && minimalOK && backOK && wired && wireMinOK && wireDetOK);
    }

    // UPS card: appears on the Power page when a UPS is attached; the minimal
    // Power page grows so the card can be scrolled into view.
    {
        NSDictionary *savedSnap = _snapshot;
        NSMutableDictionary *m = [savedSnap mutableCopy];
        m[@"ups"] = @{@"present": @YES, @"name": @"Eaton 5E", @"percent": @100, @"charging": @NO,
                      @"on_ac": @YES, @"minutes": @37, @"minutes_full": @(-1), @"voltage_v": @235.0,
                      @"current_a": @1.2, @"transport": @"USB"};
        _snapshot = [m copy];
        [self showPage:9];
        BOOL detailedUPS = PZUpsCardVisibleInPage((NSView *)_pages[9]);
        NSUserDefaults *ud = [NSUserDefaults standardUserDefaults];
        id oldUiMode = [ud objectForKey:@"PZUIMode"];
        [ud setInteger:1 forKey:@"PZUIMode"];
        [self rebuildPagesForDensity];
        [self showPage:9];
        BOOL minimalUPS = PZUpsCardVisibleInPage((NSView *)_pages[9]) &&
            fabs(NSHeight(_contentView.frame) - 654.0) < 0.1 &&
            fabs(NSHeight(((NSView *)_pages[9]).frame) - 654.0) < 0.1;
        if (oldUiMode) [ud setObject:oldUiMode forKey:@"PZUIMode"]; else [ud removeObjectForKey:@"PZUIMode"];
        _snapshot = savedSnap;
        [self rebuildPagesForDensity];
        [self showPage:0];
        check(@"UPS card appears on the Power page and expands the minimal layout", detailedUPS && minimalUPS);
    }

    // Dynamic temperature rows: core rows follow the reported P/E core counts
    // and a tall sensor list grows the scrollable page.
    {
        NSDictionary *savedSnap = _snapshot ?: @{};
        NSDictionary *app = PZDict(savedSnap, @"app");
        NSArray *rows = PZArr(PZDict(savedSnap, @"sensors"), @"temp_rows");
        NSInteger pRows = 0, eRows = 0;
        for (id item in rows) {
            if (![item isKindOfClass:NSDictionary.class]) continue;
            NSString *k = PZStr(item, @"kind");
            if ([k isEqualToString:@"cpu.p"]) pRows++;
            else if ([k isEqualToString:@"cpu.e"]) eRows++;
        }
        NSInteger pCores = (NSInteger)PZNum(app, @"p_cores"), eCores = (NSInteger)PZNum(app, @"e_cores");
        BOOL topologyOK = (pRows == 0 && eRows == 0) || (pRows == pCores && eRows == eCores);
        NSMutableDictionary *m = [savedSnap mutableCopy];
        NSMutableDictionary *sensors = [PZDict(savedSnap, @"sensors") mutableCopy];
        NSMutableArray *many = [NSMutableArray arrayWithCapacity:28];
        for (int i = 0; i < 28; i++) {
            NSDictionary *row = rows.count > 0 && [rows[(NSUInteger)(i % rows.count)] isKindOfClass:NSDictionary.class]
                ? rows[(NSUInteger)(i % rows.count)]
                : @{@"kind": @"cpu.p", @"index": @(i + 1), @"celsius": @(40.0 + i)};
            [many addObject:row];
        }
        sensors[@"temp_rows"] = many;
        m[@"sensors"] = sensors;
        _snapshot = [m copy];
        NSUserDefaults *ud = [NSUserDefaults standardUserDefaults];
        id oldExpanded = [ud objectForKey:@"PZTemperatureExpandedGroups"];
        [ud setInteger:((1LL << PZTempCategoryCount) - 1) forKey:@"PZTemperatureExpandedGroups"];
        [self showPage:8];
        CGFloat expectedH = PZSensorsPageHeightForSnapshot(_snapshot);
        BOOL growOK = expectedH > 632.0 && fabs(NSHeight(_contentView.frame) - expectedH) < 0.5 &&
            fabs(NSHeight(((NSView *)_pages[8]).frame) - expectedH) < 0.5;
        printf("SELFTEST INFO sensors pRows=%ld eRows=%ld pCores=%ld eCores=%ld detailed=%d expectedH=%.0f contentH=%.0f pageH=%.0f\n",
               (long)pRows, (long)eRows, (long)pCores, (long)eCores, [self detailedMode],
               expectedH, NSHeight(_contentView.frame), NSHeight(((NSView *)_pages[8]).frame));

        // Collapsed categories: one averaged summary row per multi-sensor group;
        // pressing a visible header expands it and grows the page live.
        [ud setInteger:0 forKey:@"PZTemperatureExpandedGroups"];
        [self showPage:8];
        CGFloat collapsedH = PZSensorsPageHeightForSnapshot(_snapshot);
        BOOL collapsedOK = collapsedH < expectedH && fabs(NSHeight(_contentView.frame) - collapsedH) < 0.5;
        NSView *pageView = (NSView *)_pages[8];
        PZTemperatureCategoryHeaderView *header = nil;
        for (NSView *v in pageView.subviews) {
            for (NSView *sub in v.subviews) {
                if ([sub isKindOfClass:PZTemperatureCategoryHeaderView.class] && !sub.hidden) { header = (PZTemperatureCategoryHeaderView *)sub; break; }
            }
            if (header) break;
        }
        // Verify the real mouse hit-test path reaches the header, not just the
        // accessibility action, then click it like a user would.
        NSView *hitHeader = nil;
        if (header) {
            NSPoint center = [header convertPoint:NSMakePoint(NSMidX(header.bounds), NSMidY(header.bounds)) toView:pageView];
            hitHeader = [pageView hitTest:center];
        }
        if ([hitHeader isKindOfClass:PZTemperatureCategoryHeaderView.class]) {
            NSEvent *dummy = [NSEvent mouseEventWithType:NSEventTypeLeftMouseDown location:NSZeroPoint
                                          modifierFlags:0 timestamp:0 windowNumber:0 context:nil
                                            eventNumber:0 clickCount:1 pressure:1.0];
            [(PZTemperatureCategoryHeaderView *)hitHeader mouseDown:dummy];
        }
        CGFloat reopenedH = PZSensorsPageHeightForSnapshot(_snapshot);
        BOOL expandOK = header != nil && hitHeader == header && reopenedH > collapsedH &&
            fabs(NSHeight(_contentView.frame) - reopenedH) < 0.5 &&
            (PZTemperatureExpandedMask() != 0);
        if (oldExpanded) [ud setObject:oldExpanded forKey:@"PZTemperatureExpandedGroups"];
        else [ud removeObjectForKey:@"PZTemperatureExpandedGroups"];
        _snapshot = savedSnap;
        [self showPage:0];
        check(@"temperature rows follow CPU core counts and grow the sensor page", topologyOK && growOK);
        check(@"temperature categories collapse to averages and expand on click", collapsedOK && expandOK);
        BOOL extNameOK = [PZSensorRowName(@{@"kind": @"ssd.external", @"label": @"Samsung Portable SSD T5"}) isEqualToString:@"Samsung Portable SSD T5"];
        BOOL extRowsOK = YES;
        NSInteger extCount = 0;
        for (id item in rows) {
            if (![item isKindOfClass:NSDictionary.class]) continue;
            if (![PZStr(item, @"kind") isEqualToString:@"ssd.external"]) continue;
            extCount++;
            double c = PZNum(item, @"celsius");
            if (c <= 0.0 || c >= 120.0 || PZStr(item, @"label").length == 0) extRowsOK = NO;
        }
        check(@"external SMART SSD temperature rows are valid when present", extNameOK && extRowsOK && extCount >= 0);
    }

    // Flexible panel: many mounted volumes grow the window (up to the screen),
    // and only then does the content scroll.
    {
        NSDictionary *savedSnap = _snapshot ?: @{};
        NSUserDefaults *ud = [NSUserDefaults standardUserDefaults];
        id oldUiMode = [ud objectForKey:@"PZUIMode"];
        NSScreen *scr = _panel.screen ?: NSScreen.mainScreen;
        NSRect vf = scr ? scr.visibleFrame : NSMakeRect(0, 0, 1440, 900);
        CGFloat maxH = MAX(420.0, (NSMaxY(vf) - 4.0) - (NSMinY(vf) + 8.0));
        BOOL detailGrow = NO, minGrow = NO, clampOK = NO, anchorOK = NO;
        for (int pass = 0; pass < 3; pass++) {
            BOOL wantDetailed = pass != 1;
            NSInteger count = pass == 2 ? 32 : 10;
            NSMutableDictionary *m = [savedSnap mutableCopy];
            NSMutableDictionary *disk = [PZDict(savedSnap, @"disk") mutableCopy];
            NSMutableArray *vols = [NSMutableArray arrayWithCapacity:(NSUInteger)count];
            for (NSInteger i = 0; i < count; i++) {
                [vols addObject:@{@"name": [NSString stringWithFormat:@"Vol %ld", (long)i],
                                  @"mount": [NSString stringWithFormat:@"/Volumes/V%ld", (long)i],
                                  @"fs": @"apfs", @"kind": @1,
                                  @"total": @(1000000000000ULL), @"available": @(250000000000ULL)}];
            }
            disk[@"volumes"] = vols;
            m[@"disk"] = disk;
            _snapshot = [m copy];
            [ud setInteger:wantDetailed ? 0 : 1 forKey:@"PZUIMode"];
            [self rebuildPagesForDensity];
            [self showPage:4];
            [self showPopover];
            BOOL detailed = [self detailedMode];
            NSInteger nvCount = (NSInteger)PZArr(PZDict(m, @"disk"), @"nvme").count;
            CGFloat need = PZDiskPageHeightForVolumes(count, nvCount, detailed);
            CGFloat expectedPanel = MIN(need + 124.0, maxH);
            NSRect pf = _panel.frame;
            BOOL frameOK = fabs(NSHeight(pf) - expectedPanel) < 0.6 &&
                NSMinY(pf) >= NSMinY(vf) + 8.0 - 0.5 && NSMaxY(pf) <= NSMaxY(vf) - 4.0 + 0.5 &&
                fabs(NSHeight(_contentView.frame) - need) < 0.5;
            if (pass == 0) {
                CGFloat topBefore = NSMaxY(pf);
                [self showPage:0];
                NSRect pf0 = _panel.frame;
                CGFloat baseH = [self panelHeightForContentHeight:[self pageContentHeight] screen:scr];
                anchorOK = fabs(NSHeight(pf0) - baseH) < 0.6 && fabs(NSMaxY(pf0) - topBefore) < 0.6;
                detailGrow = frameOK && anchorOK;
            }
            if (pass == 1) minGrow = frameOK;
            if (pass == 2) {
                clampOK = frameOK && (need + 124.0 <= maxH + 1.0 ||
                    (fabs(NSHeight(pf) - maxH) < 0.6 && NSHeight(_contentView.frame) > NSHeight(_contentScroll.bounds)));
            }
            printf("SELFTEST INFO disk pass=%d detailed=%d count=%ld need=%.0f expectedPanel=%.0f panelH=%.0f contentH=%.0f scrollH=%.0f maxH=%.0f frameOK=%d vis=%d\n",
                   pass, detailed, (long)count, need, expectedPanel, NSHeight(pf), NSHeight(_contentView.frame),
                   NSHeight(_contentScroll.bounds), maxH, frameOK, _panel.isVisible);
            [self closePopover];
        }
        if (oldUiMode) [ud setObject:oldUiMode forKey:@"PZUIMode"]; else [ud removeObjectForKey:@"PZUIMode"];
        _snapshot = savedSnap;
        [self rebuildPagesForDensity];
        [self showPage:0];
        check(@"disk volumes grow the panel to fit and clamp to the screen", detailGrow && minGrow && clampOK);
    }

    // #4 / #6: decimal storage sizes, labelled APFS container and NVMe health
    // rows with wear, written/read totals and warning colours.
    {
        NSDictionary *savedSnap = _snapshot ?: @{};
        NSMutableDictionary *m = [savedSnap mutableCopy];
        NSMutableDictionary *disk = [PZDict(savedSnap, @"disk") mutableCopy];
        disk[@"volumes"] = @[@{
            @"name": @"Macintosh HD", @"mount": @"/", @"fs": @"apfs", @"kind": @0,
            @"total": @(914599612416ULL), @"available": @(404200000000ULL)
        }];
        disk[@"nvme"] = @[
            @{@"name": @"APPLE SSD AP1024Z", @"internal": @YES, @"used_pct": @0, @"spare": @100,
              @"spare_threshold": @99, @"critical": @0, @"written": @(10675991040000ULL), @"read": @(49650000000000ULL)},
            @{@"name": @"KINGSTON SNV3S2000G", @"internal": @NO, @"used_pct": @97, @"spare": @8,
              @"spare_threshold": @10, @"critical": @4, @"written": @(12400000000000ULL), @"read": @(4800000000000ULL)},
            @{@"name": @"Test NVMe", @"internal": @NO, @"used_pct": @100, @"spare": @100,
              @"spare_threshold": @10, @"critical": @0, @"written": @0, @"read": @0}
        ];
        m[@"disk"] = disk;
        _snapshot = [m copy];
        [self rebuildPagesForDensity];
        [self showPage:4];
        CGFloat needBase = PZDiskPageHeightForVolumes(1, 0, [self detailedMode]);
        CGFloat need = PZDiskPageHeightForVolumes(1, 3, [self detailedMode]);
        BOOL heightOK = need > needBase && fabs((need - needBase) - (10.0 + 34.0 + 3.0 * PZDriveHealthRowHeight)) < 0.2 &&
                        fabs(NSHeight(_contentView.frame) - need) < 0.5;
        NSInteger visibleRows = 0;
        BOOL sawCard = NO, saw97 = NO, sawContainer = NO;
        NSMutableArray<NSView *> *stack = [NSMutableArray arrayWithObject:(NSView *)_pages[4]];
        while (stack.count > 0) {
            NSView *v = stack.lastObject;
            [stack removeLastObject];
            if ([v isKindOfClass:PZDriveHealthCard.class] && !v.hidden) sawCard = YES;
            if ([v isKindOfClass:NSTextField.class] && [((NSTextField *)v).stringValue containsString:PZLoc(@"disk.kind.container")]) sawContainer = YES;
            if ([v isKindOfClass:PZDriveHealthRowView.class] && !v.hidden) {
                visibleRows++;
                for (NSView *sub in v.subviews) {
                    if (![sub isKindOfClass:NSTextField.class]) continue;
                    NSString *t = ((NSTextField *)sub).stringValue;
                    if ([t hasPrefix:@"97%"]) saw97 = YES;
                }
            }
            for (NSView *sub in v.subviews) [stack addObject:sub];
        }
        BOOL fmtOK = [PZFormatStorageBytes(402912075776.0, NO) isEqualToString:@"402.9 GB"] &&
                     [PZFormatStorageBytes(914599612416.0, NO) isEqualToString:@"914.6 GB"] &&
                     [PZFormatStorageBytes(10675991040000.0, NO) isEqualToString:@"10.7 TB"] &&
                     [PZFormatStorageBytes(999999.0, NO) isEqualToString:@"1.0 MB"] &&
                     [PZFormatStorageBytes(0.0, NO) isEqualToString:@"0 B"];
        _snapshot = savedSnap;
        [self rebuildPagesForDensity];
        [self showPage:0];
        check(@"decimal storage sizes and NVMe health rows show wear", heightOK && sawCard && visibleRows == 3 && saw97 && sawContainer && fmtOK);
    }

    // #3: the duplicate all_power row is gone from the Power page in both
    // detail levels; CPU/GPU/ANE/System/RAM remain.
    {
        BOOL hasAll = NO, hasRam = NO, hasAllMin = NO, hasRamMin = NO;
        [self showPage:9];
        NSUserDefaults *ud = [NSUserDefaults standardUserDefaults];
        id oldUiMode = [ud objectForKey:@"PZUIMode"];
        NSArray<NSView *> *powerRoots = @[(NSView *)_pages[9]];
        for (int pass = 0; pass < 2; pass++) {
            BOOL minimal = pass == 1;
            if (minimal) {
                [ud setInteger:1 forKey:@"PZUIMode"];
                [self rebuildPagesForDensity];
                [self showPage:9];
                powerRoots = @[(NSView *)_pages[9]];
            }
            NSMutableArray<NSView *> *pstack = [NSMutableArray arrayWithArray:powerRoots];
            while (pstack.count > 0) {
                NSView *v = pstack.lastObject;
                [pstack removeLastObject];
                if ([v isKindOfClass:NSTextField.class]) {
                    NSString *t = ((NSTextField *)v).stringValue;
                    if ([t isEqualToString:PZLoc(@"all")]) { if (minimal) hasAllMin = YES; else hasAll = YES; }
                    if ([t isEqualToString:PZLoc(@"ram")]) { if (minimal) hasRamMin = YES; else hasRam = YES; }
                }
                for (NSView *sub in v.subviews) [pstack addObject:sub];
            }
        }
        if (oldUiMode) [ud setObject:oldUiMode forKey:@"PZUIMode"]; else [ud removeObjectForKey:@"PZUIMode"];
        [self rebuildPagesForDensity];
        [self showPage:0];
        check(@"power page drops duplicate All row and keeps RAM row", !hasAll && hasRam && !hasAllMin && hasRamMin);
    }

    // Fast process table: the compact KERN_PROC_ALL + taskinfo decoder still
    // feeds top CPU / memory process rows.
    {
        NSDictionary *savedSnap = _snapshot ?: @{};
        NSArray *ctop = PZArr(PZDict(savedSnap, @"cpu"), @"top");
        NSArray *mtop = PZArr(PZDict(savedSnap, @"memory"), @"top");
        BOOL procOK = ctop.count > 0 && mtop.count > 0;
        for (id item in ctop) {
            if (![item isKindOfClass:NSDictionary.class] || PZStr(item, @"name").length == 0) procOK = NO;
        }
        for (id item in mtop) {
            if (![item isKindOfClass:NSDictionary.class] || PZStr(item, @"name").length == 0) procOK = NO;
        }
        check(@"compact process table returns top CPU and memory rows", procOK);
    }

    // #2 / #7: hidden status-item windows are rejected and sleep time formats
    // next to uptime.
    {
        NSWindow *offscreen = [[NSWindow alloc] initWithContentRect:NSMakeRect(0, -4000, 120, 40)
                                                          styleMask:NSWindowStyleMaskBorderless
                                                            backing:NSBackingStoreBuffered defer:NO];
        BOOL windowGuardOK = !PZStatusWindowVisible(nil) && !PZStatusWindowVisible(offscreen) &&
                             !PZStatusWindowVisible(_hoverPanel);
        NSString *compact = PZFormatUptimeSleepCompact(10000, 1800);
        NSString *full = PZFormatUptimeSleepFull(10000, 1800);
        NSString *noSleep = PZFormatUptimeSleepCompact(10000, 0);
        BOOL sleepOK = [compact containsString:@"2h 46m"] && [compact containsString:@"30m"] &&
                       [full containsString:@"2h 46m"] && [full containsString:@"2h 16m"] && [full containsString:@"30m"] &&
                       [noSleep containsString:@"2h 46m"] && ![noSleep containsString:@"30m"];
        check(@"hidden status windows are rejected and sleep time formats next to uptime", windowGuardOK && sleepOK);
    }

    // Network interfaces: active adapters are listed with their addresses and
    // the Network page grows for the list in both detailed and minimal modes.
    {
        NSDictionary *savedSnap = _snapshot ?: @{};
        NSArray *realIfaces = PZArr(PZDict(savedSnap, @"network"), @"ifaces");
        BOOL realOK = realIfaces.count > 0;
        for (id it in realIfaces) {
            if (![it isKindOfClass:NSDictionary.class]) { realOK = NO; continue; }
            if (PZStr(it, @"bsd").length == 0) realOK = NO;
        }
        NSMutableArray *mock = [NSMutableArray array];
        NSArray<NSString *> *names = @[@"Ethernet", @"USB 10/100/1000 LAN", @"Wi-Fi", @"Tailscale", @"Thunderbolt Bridge", @"VPN"];
        for (int i = 0; i < 6; i++) {
            NSInteger kind = (i == 3 || i == 5) ? 2 : (i == 2 ? 1 : (i == 4 ? 3 : 0));
            [mock addObject:@{@"name": names[(NSUInteger)i], @"bsd": [NSString stringWithFormat:@"en%d", i],
                              @"kind": @(kind), @"ipv4": [NSString stringWithFormat:@"192.168.1.%d", 20 + i],
                              @"ipv6": i == 3 ? @"fd7a:115c:a1e0::1" : @""}];
        }
        NSMutableDictionary *m = [savedSnap mutableCopy];
        NSMutableDictionary *net = [PZDict(savedSnap, @"network") mutableCopy];
        net[@"ifaces"] = mock;
        m[@"network"] = net;
        _snapshot = [m copy];
        [self showPage:5];
        CGFloat detailNeed = PZNetworkPageHeightForInterfaces(6, YES);
        BOOL detailOK = fabs(NSHeight(_contentView.frame) - detailNeed) < 0.5 &&
            fabs(NSHeight(((NSView *)_pages[5]).frame) - detailNeed) < 0.5 &&
            detailNeed > 632.0;
        NSUserDefaults *ud = [NSUserDefaults standardUserDefaults];
        id oldUiMode = [ud objectForKey:@"PZUIMode"];
        [ud setInteger:1 forKey:@"PZUIMode"];
        [self rebuildPagesForDensity];
        [self showPage:5];
        CGFloat minNeed = PZNetworkPageHeightForInterfaces(6, NO);
        BOOL minOK = fabs(NSHeight(_contentView.frame) - minNeed) < 0.5 &&
            fabs(NSHeight(((NSView *)_pages[5]).frame) - minNeed) < 0.5 &&
            minNeed > 476.0;
        if (oldUiMode) [ud setObject:oldUiMode forKey:@"PZUIMode"]; else [ud removeObjectForKey:@"PZUIMode"];
        _snapshot = savedSnap;
        [self rebuildPagesForDensity];
        [self showPage:0];
        check(@"network interfaces are listed and grow the Network page", realOK && detailOK && minOK);
    }

    // Battery report: clicking the battery card opens the detail window with
    // the extended controller values; it renders a PNG preview without crashing.
    {
        NSDictionary *savedSnap = _snapshot ?: @{};
        NSMutableDictionary *m = [savedSnap mutableCopy];
        m[@"battery"] = @{
            @"present": @YES, @"percent": @81, @"charging": @NO, @"on_ac": @NO,
            @"state": @"discharging", @"minutes": @167, @"health": @91, @"cycles": @869,
            @"power_mw": @(-7420), @"temperature_c": @30.8,
            @"full_mah": @7048, @"design_mah": @8694, @"charge_mah": @5189,
            @"voltage_mv": @11509, @"amperage_ma": @(-1415), @"design_cycles": @1000,
            @"serial": @"C0123456789ABCDEF", @"manufacture_date": @"2024-10-20",
            @"condition": @"Normal", @"health_text": @"Good", @"controller": @"bq40z651",
            @"adapter_watts": @0, @"adapter_voltage_mv": @0, @"adapter_current_ma": @0,
            @"adapter_name": @"", @"low_power": @NO,
            @"history": @[], @"history_state": @[], @"bt": @[]
        };
        _snapshot = [m copy];
        [self showPage:7];
        PZCardClickOverlay *click = nil;
        for (NSView *v in ((NSView *)_pages[7]).subviews) {
            if (![v isKindOfClass:PZCardView.class] || NSMinY(v.frame) > 0.5 || NSHeight(v.frame) < 100.0) continue;
            for (NSView *sub in v.subviews) {
                if ([sub isKindOfClass:PZCardClickOverlay.class]) { click = (PZCardClickOverlay *)sub; break; }
            }
            if (click) break;
        }
        if (click) [click accessibilityPerformPress];
        BOOL visible = click != nil && _batteryReportWindow.isVisible;
        NSData *preview = visible ? [_batteryReportWindow previewPNGDark:YES] : [NSData data];
        [_batteryReportWindow close];
        _snapshot = savedSnap;
        [self showPage:0];
        check(@"battery report window opens with extended battery details", visible && preview.length > 1000);
    }

    // Customizable menu bar: module mask, labels and graph toggles.
    {
        NSUserDefaults *ud = [NSUserDefaults standardUserDefaults];
        id oldModules = [ud objectForKey:@"PZMenuBarModules"];
        id oldLabels = [ud objectForKey:@"PZMenuBarLabels"];
        id oldGraphs = [ud objectForKey:@"PZMenuBarGraphs"];
        id oldMode = [ud objectForKey:@"PZMenuBarMode"];
        [ud removeObjectForKey:@"PZMenuBarModules"];
        [ud removeObjectForKey:@"PZMenuBarLabels"];
        [ud removeObjectForKey:@"PZMenuBarGraphs"];
        [ud removeObjectForKey:@"PZMenuBarMode"];
        [self updateStatusItem];
        NSMenu *settingsNow = [self buildSettingsMenu];
        NSMenu *menubarSub = settingsNow.itemArray[6].submenu;
        BOOL defaultOK = [self menuBarModuleMask] == 3u && [_lastStatusTitle containsString:@"CPU"] &&
            [_lastStatusTitle containsString:@"MEM"] && menubarSub != nil && menubarSub.numberOfItems == 14;
        [self menuBarShowAll:nil];
        BOOL allOK = [self menuBarModuleMask] == 0xFFu && [_lastStatusTitle containsString:@"SSD"] &&
            [_lastStatusTitle containsString:@"NET"] && [_lastStatusTitle containsString:@"SEN"] &&
            [_lastStatusTitle containsString:@"GPU"] && [_lastStatusTitle containsString:@"BAT"] &&
            [_lastStatusTitle containsString:@"PWR"];
        defaultOK = defaultOK && _statusItem.button.toolTip == nil;
        check(@"menu bar defaults and show-all preset update the capsule", defaultOK && allOK);

        NSMenuItem *cpuItem = [[NSMenuItem alloc] init];
        cpuItem.tag = 0;
        [self toggleMenuBarModule:cpuItem];
        BOOL offOK = ![self menuBarModuleEnabled:0] && [self menuBarModuleMask] == 0xFEu &&
            ![_lastStatusTitle containsString:@"CPU"] && cpuItem.state == NSControlStateValueOff;
        [ud setInteger:1 forKey:@"PZMenuBarModules"]; // only CPU
        [self updateStatusItem];
        NSMenuItem *lastModule = [[NSMenuItem alloc] init];
        lastModule.tag = 0;
        [self toggleMenuBarModule:lastModule];
        BOOL keptOne = [self menuBarModuleMask] == 1u && lastModule.state == NSControlStateValueOn;
        check(@"menu bar module toggles persist and keep one module", offOK && keptOne);

        NSMenuItem *labelsItem = [[NSMenuItem alloc] init];
        NSImage *fullImg = _statusItem.button.image;
        [self toggleMenuBarLabels:labelsItem];
        NSImage *noLabelsImg = _statusItem.button.image;
        NSMenuItem *graphsItem = [[NSMenuItem alloc] init];
        [self toggleMenuBarGraphs:graphsItem];
        NSImage *bareImg = _statusItem.button.image;
        BOOL toggledOff = labelsItem.state == NSControlStateValueOff && graphsItem.state == NSControlStateValueOff &&
            ![self menuBarLabelsEnabled] && ![self menuBarGraphsEnabled] &&
            noLabelsImg != fullImg && bareImg != noLabelsImg &&
            fullImg.size.width > noLabelsImg.size.width && noLabelsImg.size.width >= bareImg.size.width;
        [self toggleMenuBarLabels:labelsItem];
        NSMenuItem *graphsItem2 = [[NSMenuItem alloc] init];
        [self toggleMenuBarGraphs:graphsItem2];
        NSImage *restoredImg = _statusItem.button.image;
        BOOL toggledOn = [self menuBarLabelsEnabled] && [self menuBarGraphsEnabled] &&
            restoredImg != bareImg && restoredImg != nil;
        [self menuBarReset:nil];
        BOOL resetOK = [self menuBarModuleMask] == 3u && [self menuBarLabelsEnabled] && [self menuBarGraphsEnabled];
        check(@"menu bar label and graph toggles persist", toggledOff && toggledOn && resetOK);

        // Themes live in Appearance and redraw the capsule immediately.
        id oldTheme = [ud objectForKey:@"PZMenuBarTheme"];
        [ud removeObjectForKey:@"PZMenuBarTheme"];
        [self updateStatusItem];
        NSMenu *themeSettings = [self buildSettingsMenu];
        NSMenu *themeSub = themeSettings.itemArray[0].submenu;
        BOOL themeMenuOK = themeSub.numberOfItems == 9 && themeSub.itemArray[3].isSeparatorItem &&
            [themeSub.itemArray[4].title isEqualToString:PZLoc(@"menubar.theme")] && !themeSub.itemArray[4].isEnabled &&
            [themeSub.itemArray[5].title isEqualToString:PZLoc(@"menubar.theme.glass")] &&
            themeSub.itemArray[5].state == NSControlStateValueOn && themeSub.itemArray[8].target == self &&
            themeSub.itemArray[8].action == @selector(menuBarThemeMenu:);
        NSImage *themeStart = _statusItem.button.image;
        BOOL themeSwitchOK = themeMenuOK && themeStart != nil;
        for (NSInteger t = 1; t < 4 && themeSwitchOK; t++) {
            NSMenuItem *themeItem = themeSub.itemArray[(NSUInteger)(5 + t)];
            [self menuBarThemeMenu:themeItem];
            NSImage *img = _statusItem.button.image;
            themeSwitchOK = [self menuBarTheme] == t && [ud integerForKey:@"PZMenuBarTheme"] == t &&
                img != nil && img != themeStart && img.size.width > 40.0 && img.size.height == 22.0;
        }
        [self menuBarThemeMenu:themeSub.itemArray[5]];
        NSImage *themeBack = _statusItem.button.image;
        themeSwitchOK = themeSwitchOK && [self menuBarTheme] == 0 && themeBack != nil && themeBack != themeStart;
        if (oldTheme) [ud setObject:oldTheme forKey:@"PZMenuBarTheme"]; else [ud removeObjectForKey:@"PZMenuBarTheme"];
        [self updateStatusItem];
        check(@"menu bar themes in Appearance switch, redraw and persist", themeSwitchOK);

        if (oldModules) [ud setObject:oldModules forKey:@"PZMenuBarModules"]; else [ud removeObjectForKey:@"PZMenuBarModules"];
        if (oldLabels) [ud setObject:oldLabels forKey:@"PZMenuBarLabels"]; else [ud removeObjectForKey:@"PZMenuBarLabels"];
        if (oldGraphs) [ud setObject:oldGraphs forKey:@"PZMenuBarGraphs"]; else [ud removeObjectForKey:@"PZMenuBarGraphs"];
        if (oldMode) [ud setObject:oldMode forKey:@"PZMenuBarMode"]; else [ud removeObjectForKey:@"PZMenuBarMode"];
        [self updateStatusItem];
    }

    NSInteger savedCpuRule = [[NSUserDefaults standardUserDefaults] objectForKey:@"PZRuleCpu"] ? [[NSUserDefaults standardUserDefaults] integerForKey:@"PZRuleCpu"] : 90;
    mi.tag = 95;
    [self ruleCpuMenu:mi];
    check(@"rule threshold preference updates", [[NSUserDefaults standardUserDefaults] integerForKey:@"PZRuleCpu"] == 95);
    [[NSUserDefaults standardUserDefaults] setInteger:savedCpuRule forKey:@"PZRuleCpu"];

    // Individual rules can be switched off from the Rules page or Settings → Rules.
    {
        NSUserDefaults *ud = [NSUserDefaults standardUserDefaults];
        id oldRuleMask = [ud objectForKey:@"PZRuleEnabledMask"];
        [ud removeObjectForKey:@"PZRuleEnabledMask"];
        NSMenuItem *ruleItem = [[NSMenuItem alloc] init];
        ruleItem.tag = 4; // battery rule
        [self toggleRuleMenu:ruleItem];
        NSButton *ruleButton = [NSButton checkboxWithTitle:@"" target:nil action:nil];
        ruleButton.tag = 1; // CPU rule
        [self toggleRuleButton:ruleButton];
        char ruleOut[160];
        int rc = prism_rule_settings(ruleOut, sizeof(ruleOut));
        const char *lastComma = strrchr(ruleOut, ',');
        BOOL offOK = ![self ruleEnabled:4] && ![self ruleEnabled:1] && [self ruleEnabled:2] &&
            ruleItem.state == NSControlStateValueOff && ruleButton.state == NSControlStateValueOff &&
            rc == 0 && lastComma != NULL && strcmp(lastComma, ",22") == 0;
        [self toggleRuleMenu:ruleItem];
        BOOL onOK = [self ruleEnabled:4] && ruleItem.state == NSControlStateValueOn && [self ruleEnabledMask] == 30u;
        if (oldRuleMask) [ud setObject:oldRuleMask forKey:@"PZRuleEnabledMask"]; else [ud removeObjectForKey:@"PZRuleEnabledMask"];
        check(@"rule enables can be toggled off individually and persist", offOK && onOK);
    }

    BOOL pageFailure = NO;
    for (NSInteger i = 0; i < (NSInteger)_appliers.count; i++) {
        @try {
            [self showPage:i];
        } @catch (NSException *exception) {
            pageFailure = YES;
            printf("SELFTEST INFO page %ld exception: %s\n", (long)i, exception.reason.UTF8String);
        }
    }
    check(@"all thirteen pages render from snapshot", !pageFailure);
    [self showPage:0];

    check(@"version compare detects newer releases", PZVersionIsNewer(@"1.2.0", @"1.1.0") && !PZVersionIsNewer(@"1.1.0", @"1.1.0") && !PZVersionIsNewer(@"1.0.9", @"1.1.0") && PZVersionIsNewer(@"v1.10.0", @"1.9.0"));
    {
        PZUpdateWindow *uw = [[PZUpdateWindow alloc] init];
        [uw showKicker:@"UPDATE AVAILABLE" title:@"Prism 1.2.0" subtitle:@"Installed 1.1.0" body:PZEmbeddedChangelog() primaryTitle:@"Download" primaryURL:@"https://github.com/rbalage/prism/releases" secondaryTitle:@"Later"];
        BOOL winOK = uw != nil;
        [uw close];
        [self checkForUpdates:nil];
        BOOL codeOK = _pendingAction == (int)((1u << 8) | 10u);
        _pendingAction = 0;
        if (_updateWindow) { _updateWindow.onDismiss = nil; [_updateWindow close]; }
        _manualUpdateCheck = NO;
        check(@"update window and manual check action work", winOK && codeOK);
    }

    {
        NSDictionary *compact = @{
            @"app": @{ @"paused": @NO, @"uptime": @123u, @"sleep_seconds": @5u },
            @"cpu": @{ @"usage": @15.0, @"history": @[@10.0, @15.0] },
            @"memory": @{ @"percent": @42.0, @"history": @[@40.0, @42.0] },
            @"network": @{ @"rx_bps": @1024.0, @"tx_bps": @2048.0 },
            @"disk": @{ @"total": @1000u, @"available": @250u },
            @"gpu": @{ @"available": @YES, @"device_util": @12.0, @"history": @[@12.0] },
            @"battery": @{ @"present": @NO, @"percent": @0u },
            @"sensors": @{ @"temps": @[] },
            @"power": @{ @"available": @NO, @"status_key": @"power.unavailable", @"chip_mw": @0.0, @"sys_mw": @0.0, @"source": @"" },
            @"fired": @[],
            @"update": @{},
        };
        NSDictionary *savedStatus = _statusSnapshot;
        BOOL savedPaused = _paused;
        [self applyStatusSnapshot:compact];
        BOOL statusOK = _statusSnapshot != nil && [_lastStatusTitle containsString:@"CPU"] &&
            [_lastStatusTitle containsString:PZFormatPercent(15.0)] &&
            [_lastStatusTitle containsString:PZFormatPercent(42.0)];
        _statusSnapshot = savedStatus;
        _paused = savedPaused;
        [self updateStatusItem];
        check(@"compact status snapshot drives the menu bar", statusOK);
    }

    if (selftestOldUiMode) [selftestDefaults setObject:selftestOldUiMode forKey:@"PZUIMode"];
    else [selftestDefaults removeObjectForKey:@"PZUIMode"];
    [selftestDefaults synchronize];
    printf("SELFTEST RESULT pass=%d fail=%d\n", pass, fail);
    fflush(stdout);
    _exit(fail == 0 ? 0 : 1);
}

#pragma mark Pump and shutdown

- (int)pumpWithTimeout:(NSTimeInterval)timeout {
    if (!_selfTested && _hasSnapshot && _renderDir.length == 0 && getenv("PRISM_SELFTEST") != NULL) {
        _selfTested = YES;
        [self runSelfTest];
    }
    if (!_autoOpened && _hasSnapshot && _renderDir.length == 0 && getenv("PRISM_AUTO_OPEN") != NULL) {
        _autoOpened = YES;
        NSString *tab = [NSString stringWithUTF8String:getenv("PRISM_AUTO_TAB") ?: "0"];
        [self showPage:tab.integerValue];
        [self showPopover];
    }
    if (_renderDir.length > 0 && !_renderedOnce && _hasSnapshot &&
        [NSDate timeIntervalSinceReferenceDate] >= _openTime + _renderDelay) {
        _renderedOnce = YES;
        [self renderTestImages];
        _exit(0);
    }
    NSTimeInterval deadline = [NSDate timeIntervalSinceReferenceDate] + timeout;
    while (!_stopped && _pendingAction == 0 && !_surfaceDirty) {
        if (pz_terminate_requested) {
            pz_terminate_requested = 0;
            return (int)((1u << 8) | 2u);
        }
        NSTimeInterval remaining = deadline - [NSDate timeIntervalSinceReferenceDate];
        if (remaining <= 0) break;
        NSDate *until = [NSDate dateWithTimeIntervalSinceNow:remaining];
        NSEvent *event = [NSApp nextEventMatchingMask:NSEventMaskAny untilDate:until inMode:NSDefaultRunLoopMode dequeue:YES];
        if (event == nil) break;
        if (event.type == NSEventTypeApplicationDefined && event.subtype == PZ_WAKE_EVENT_SUBTYPE) {
            if (_surfaceDirty) break;
            continue;
        }
        [NSApp sendEvent:event];
    }
    if (pz_terminate_requested) {
        pz_terminate_requested = 0;
        return (int)((1u << 8) | 2u);
    }
    if (_pendingAction != 0) {
        int action = _pendingAction;
        _pendingAction = 0;
        return action;
    }
    if (_surfaceDirty) {
        _surfaceDirty = NO;
        return (int)((1u << 8) | 11u);
    }
    return 0;
}

- (void)shutdown {
    if (_stopped) return;
    _stopped = YES;
    if (_hoverTimer) { [_hoverTimer invalidate]; _hoverTimer = nil; }
    if (_localMonitor) { [NSEvent removeMonitor:_localMonitor]; _localMonitor = nil; }
    if (_globalMonitor) { [NSEvent removeMonitor:_globalMonitor]; _globalMonitor = nil; }
    [[NSNotificationCenter defaultCenter] removeObserver:self];
    [self closePopover];
    [self hideHoverCard];
    if (_hoverPanel) _hoverPanel = nil;
    if (_statusItem) {
        [NSStatusBar.systemStatusBar removeStatusItem:_statusItem];
        _statusItem = nil;
    }
}

@end

#pragma mark - C entry points

static void PZInstallSignalHandlers(void) {
    static dispatch_once_t once;
    dispatch_once(&once, ^{
        signal(SIGTERM, PZSignalHandler);
        signal(SIGINT, PZSignalHandler);
        signal(SIGHUP, PZSignalHandler);
        signal(SIGQUIT, PZSignalHandler);
    });
}

uint64_t prism_ui_open(const char *title, size_t title_length) {
    (void)title; (void)title_length;
    PZInstallSignalHandlers();
    @autoreleasepool {
        PrismUiController *controller = [[PrismUiController alloc] init];
        return (uint64_t)(__bridge_retained void *)controller;
    }
}

int prism_ui_set_snapshot(uint64_t handle, const char *json, size_t length) {
    if (handle == 0 || json == NULL || length == 0) return -1;
    @autoreleasepool {
        PrismUiController *controller = (__bridge PrismUiController *)(void *)(uintptr_t)handle;
        NSData *data = [NSData dataWithBytes:json length:length];
        NSError *error = nil;
        id parsed = [NSJSONSerialization JSONObjectWithData:data options:0 error:&error];
        if (![parsed isKindOfClass:NSDictionary.class]) return -1;
        [controller applySnapshot:(NSDictionary *)parsed];
        return 0;
    }
}

int prism_ui_set_status(uint64_t handle, const char *json, size_t length) {
    if (handle == 0 || json == NULL || length == 0) return -1;
    @autoreleasepool {
        PrismUiController *controller = (__bridge PrismUiController *)(void *)(uintptr_t)handle;
        NSData *data = [NSData dataWithBytes:json length:length];
        NSError *error = nil;
        id parsed = [NSJSONSerialization JSONObjectWithData:data options:0 error:&error];
        if (![parsed isKindOfClass:NSDictionary.class]) return -1;
        [controller applyStatusSnapshot:(NSDictionary *)parsed];
        return 0;
    }
}

uint32_t prism_ui_state(uint64_t handle) {
    if (handle == 0) return 0u;
    @autoreleasepool {
        PrismUiController *controller = (__bridge PrismUiController *)(void *)(uintptr_t)handle;
        return [controller surfaceState];
    }
}

int prism_ui_pump(uint64_t handle, int timeout_ms) {
    if (handle == 0) return -1;
    @autoreleasepool {
        PrismUiController *controller = (__bridge PrismUiController *)(void *)(uintptr_t)handle;
        return [controller pumpWithTimeout:(NSTimeInterval)timeout_ms / 1000.0];
    }
}

int prism_ui_stop(uint64_t handle) {
    if (handle == 0) return -1;
    @autoreleasepool {
        PrismUiController *controller = (__bridge PrismUiController *)(void *)(uintptr_t)handle;
        [controller shutdown];
    }
    return 0;
}

int prism_ui_close(uint64_t handle) {
    if (handle == 0) return -1;
    @autoreleasepool {
        PrismUiController *controller = (__bridge_transfer PrismUiController *)(void *)(uintptr_t)handle;
        [controller shutdown];
    }
    return 0;
}


#pragma mark - Preference lookups for Blood

static const char *PZSites[6][3] = {
    { "Budapest", "47.4979", "19.0402" },
    { "London", "51.5074", "-0.1278" },
    { "New York", "40.7128", "-74.0060" },
    { "Los Angeles", "34.0522", "-118.2437" },
    { "Tokyo", "35.6762", "139.6503" },
    { "Sydney", "-33.8688", "151.2093" },
};

int prism_weather_site(char *out, size_t cap) {
    if (out == NULL || cap == 0) return -1;
    NSUserDefaults *d = [NSUserDefaults standardUserDefaults];
    NSInteger idx = [d integerForKey:@"PZWeatherLocation"];
    if (idx == 6) {
        NSString *name = [d stringForKey:@"PZWeatherCustomName"] ?: @"";
        NSString *lat = [d stringForKey:@"PZWeatherCustomLat"] ?: @"";
        NSString *lon = [d stringForKey:@"PZWeatherCustomLon"] ?: @"";
        NSString *query = [d stringForKey:@"PZWeatherCustomQuery"] ?: @"";
        name = [name stringByReplacingOccurrencesOfString:@"|" withString:@" "];
        query = [query stringByReplacingOccurrencesOfString:@"|" withString:@" "];
        lat = [lat stringByReplacingOccurrencesOfString:@"|" withString:@""];
        lon = [lon stringByReplacingOccurrencesOfString:@"|" withString:@""];
        if (lat.length == 0 || lon.length == 0) {
            if (name.length == 0) name = query;
            if (name.length == 0) name = @"Custom";
            snprintf(out, cap, "%s||", name.UTF8String ?: "");
        } else {
            if (name.length == 0) name = [NSString stringWithFormat:@"%@, %@", lat, lon];
            snprintf(out, cap, "%s|%s|%s", name.UTF8String ?: "", lat.UTF8String ?: "", lon.UTF8String ?: "");
        }
        return 0;
    }
    if (idx < 0 || idx > 5) idx = 0;
    snprintf(out, cap, "%s|%s|%s", PZSites[idx][0], PZSites[idx][1], PZSites[idx][2]);
    return 0;
}

int prism_hidden_pages_mask(void) {
    NSUserDefaults *d = [NSUserDefaults standardUserDefaults];
    id value = [d objectForKey:@"PZHiddenPagesMask"];
    NSInteger mask = [value isKindOfClass:NSNumber.class] ? [value integerValue] : 0;
    return (int)(mask & 0x1FFF);
}

int prism_low_power_mode(void) {
    return NSProcessInfo.processInfo.isLowPowerModeEnabled ? 1 : 0;
}

int prism_updates_auto_enabled(void) {
    id value = [[NSUserDefaults standardUserDefaults] objectForKey:@"PZAutoUpdateCheck"];
    return value == nil ? 1 : ([value boolValue] ? 1 : 0);
}

long prism_updates_last_check(void) {
    return (long)[[NSUserDefaults standardUserDefaults] doubleForKey:@"PZUpdateLastCheck"];
}

void prism_updates_mark_checked(long ts) {
    [[NSUserDefaults standardUserDefaults] setDouble:(double)ts forKey:@"PZUpdateLastCheck"];
}

static int pz_fan_socket = -1;

static NSString *PZFanHelperPath(void) {
    return @"/Library/PrivilegedHelperTools/com.rbalage.prism.fanhelper";
}

static NSString *PZFanHelperVersionPath(void) {
    return @"/Library/PrivilegedHelperTools/com.rbalage.prism.fanhelper.version";
}

static NSString *PZFanHelperVersion(void) {
    return @"4";
}

static NSString *PZFanSocketPath(void) {
    return [NSString stringWithFormat:@"/tmp/com.rbalage.prism.fanhelper.%u.sock", (unsigned)getuid()];
}

static BOOL PZFanHelperReady(void) {
    NSFileManager *fm = NSFileManager.defaultManager;
    if (![fm isExecutableFileAtPath:PZFanHelperPath()]) return NO;
    NSString *version = [NSString stringWithContentsOfFile:PZFanHelperVersionPath()
                                                  encoding:NSUTF8StringEncoding error:nil];
    version = [version stringByTrimmingCharactersInSet:NSCharacterSet.whitespaceAndNewlineCharacterSet];
    return [version isEqualToString:PZFanHelperVersion()];
}

static int PZEnsureFanHelper(void) {
    if (PZFanHelperReady()) return 0;
    NSString *src = [[NSBundle mainBundle] pathForResource:@"prism-fanhelper" ofType:nil];
    if (src.length == 0) return -1;
    NSString *quotedSrc = [src stringByReplacingOccurrencesOfString:@"'" withString:@"'\\''"];
    NSString *shell = [NSString stringWithFormat:
        @"/bin/mkdir -p /Library/PrivilegedHelperTools && "
         "/usr/bin/install -o root -g wheel -m 4755 '%@' '%@' && "
         "{ /usr/bin/xattr -d com.apple.quarantine '%@' 2>/dev/null || true; } && "
         "/bin/echo -n '%@' > '%@'",
        quotedSrc, PZFanHelperPath(), PZFanHelperPath(), PZFanHelperVersion(), PZFanHelperVersionPath()];
    NSString *escaped = [shell stringByReplacingOccurrencesOfString:@"\\" withString:@"\\\\"];
    escaped = [escaped stringByReplacingOccurrencesOfString:@"\"" withString:@"\\\""];
    NSString *script = [NSString stringWithFormat:@"do shell script \"%@\" with administrator privileges", escaped];
    NSTask *task = [[NSTask alloc] init];
    task.launchPath = @"/usr/bin/osascript";
    task.arguments = @[@"-e", script];
    task.standardOutput = [NSPipe pipe];
    task.standardError = [NSPipe pipe];
    @try { [task launch]; } @catch (NSException *e) { (void)e; return -1; }
    [task waitUntilExit];
    return (task.terminationStatus == 0 && PZFanHelperReady()) ? 0 : -1;
}

static int PZConnectFanSocketOnce(void) {
    int fd = socket(AF_UNIX, SOCK_STREAM, 0);
    if (fd < 0) return -1;
    struct sockaddr_un addr;
    memset(&addr, 0, sizeof(addr));
    addr.sun_family = AF_UNIX;
    snprintf(addr.sun_path, sizeof(addr.sun_path), "%s", PZFanSocketPath().UTF8String ?: "");
    if (connect(fd, (struct sockaddr *)&addr, sizeof(addr)) != 0) {
        close(fd);
        return -1;
    }
    struct timeval timeout;
    timeout.tv_sec = 25;
    timeout.tv_usec = 0;
    (void)setsockopt(fd, SOL_SOCKET, SO_RCVTIMEO, &timeout, sizeof(timeout));
    (void)setsockopt(fd, SOL_SOCKET, SO_SNDTIMEO, &timeout, sizeof(timeout));
    pz_fan_socket = fd;
    return 0;
}

static int PZLaunchFanDaemon(void) {
    NSString *path = PZFanHelperPath();
    if (![NSFileManager.defaultManager isExecutableFileAtPath:path]) return -1;
    NSTask *task = [[NSTask alloc] init];
    task.launchPath = path;
    task.arguments = @[@"daemon"];
    task.standardInput = [NSFileHandle fileHandleWithNullDevice];
    task.standardOutput = [NSFileHandle fileHandleWithNullDevice];
    task.standardError = [NSFileHandle fileHandleWithNullDevice];
    @try { [task launch]; } @catch (NSException *e) { (void)e; return -1; }
    [task waitUntilExit]; // the helper forks a daemon child and exits immediately
    return task.terminationStatus == 0 ? 0 : -1;
}

static int PZEnsureFanConnection(void) {
    if (pz_fan_socket >= 0) return 0;
    if (PZConnectFanSocketOnce() == 0) return 0;
    if (PZEnsureFanHelper() != 0) return -1;
    if (PZLaunchFanDaemon() != 0) return -1;
    for (int attempt = 0; attempt < 40; ++attempt) {
        if (PZConnectFanSocketOnce() == 0) return 0;
        usleep(100000);
    }
    return -1;
}

static int PZFanSocketWriteAll(int fd, const char *buf, size_t len) {
    size_t off = 0;
    while (off < len) {
        ssize_t n = send(fd, buf + off, len - off, 0);
        if (n < 0) {
            if (errno == EINTR) continue;
            return -1;
        }
        off += (size_t)n;
    }
    return 0;
}

static int PZFanSocketReadReply(int fd, char *line, size_t cap) {
    size_t len = 0;
    while (len + 1 < cap) {
        char c = 0;
        ssize_t n = recv(fd, &c, 1, 0);
        if (n <= 0) {
            if (n < 0 && errno == EINTR) continue;
            return -1;
        }
        if (c == '\n') {
            line[len] = '\0';
            return 0;
        }
        line[len++] = c;
    }
    return -1;
}

static void PZCloseFanSocket(void) {
    if (pz_fan_socket >= 0) {
        close(pz_fan_socket);
        pz_fan_socket = -1;
    }
}

static int PZSendFanCommand(NSString *command) {
    NSData *payload = [[command stringByAppendingString:@"\n"] dataUsingEncoding:NSUTF8StringEncoding];
    if (payload.length == 0) return -1;
    for (int attempt = 0; attempt < 2; ++attempt) {
        if (PZEnsureFanConnection() != 0) return -1;
        if (PZFanSocketWriteAll(pz_fan_socket, payload.bytes, payload.length) == 0) {
            char line[128];
            if (PZFanSocketReadReply(pz_fan_socket, line, sizeof(line)) == 0) {
                return [@(line) hasPrefix:@"OK"] ? 0 : -1;
            }
        }
        PZCloseFanSocket();
    }
    return -1;
}

int prism_fan_write_privileged(int fan_index, float rpm) {
    if (fan_index < 0 || fan_index >= 8 || !isfinite(rpm)) return -1;
    return PZSendFanCommand([NSString stringWithFormat:@"WRITE %d %.2f", fan_index, rpm]);
}

int prism_fan_restore_privileged(void) {
    int rc;
    if (pz_fan_socket < 0) {
        // A restore is only needed after a successful write, so the helper is
        // already installed. Connect once in case the socket was recreated.
        if (PZEnsureFanHelper() != 0 || PZConnectFanSocketOnce() != 0) return 0;
    }
    rc = PZSendFanCommand(@"RESTORE");
    PZCloseFanSocket();
    return rc;
}

int prism_rule_settings(char *out, size_t cap) {
    if (out == NULL || cap == 0) return -1;
    NSUserDefaults *d = [NSUserDefaults standardUserDefaults];
    NSInteger cpu = [d objectForKey:@"PZRuleCpu"] ? [d integerForKey:@"PZRuleCpu"] : 90;
    NSInteger disk = [d objectForKey:@"PZRuleDisk"] ? [d integerForKey:@"PZRuleDisk"] : 8;
    NSInteger bat = [d objectForKey:@"PZRuleBattery"] ? [d integerForKey:@"PZRuleBattery"] : 20;
    NSInteger temp = [d objectForKey:@"PZRuleTemp"] ? [d integerForKey:@"PZRuleTemp"] : 95;
    NSInteger cool = [d objectForKey:@"PZRuleCooldown"] ? [d integerForKey:@"PZRuleCooldown"] : 300;
    NSInteger mask = [d objectForKey:@"PZRuleEnabledMask"] ? ([d integerForKey:@"PZRuleEnabledMask"] & 0x1F) : 0x1F;
    snprintf(out, cap, "%ld,10,%ld,30,%ld,30,%ld,10,%ld,%ld", (long)cpu, (long)disk, (long)bat, (long)temp, (long)cool, (long)mask);
    return 0;
}
