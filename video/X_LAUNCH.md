# Prism — X launch kit

Kickoff poszt(ok) a PRISM-hez: a termék + a 30 mp-es film, a **Blood** nyelv és fő létrehozóinak
megemlítése, és a product page linkelése. Minden angol poszt **≤ 280 karakter** (X szabály: minden
URL 23 karakternek számít; az alábbi darabszámok ezzel számolva).

## Linkek és handlék

| Mi | URL / handle |
|---|---|
| **Product page** | https://rbalage.github.io/prism/ |
| Letöltés (Releases) | https://github.com/rbalage/prism/releases/latest |
| GitHub | https://github.com/rbalage/prism |
| Blood hivatalos oldal | https://blood-lang.org/ |
| Blood GitHub | https://github.com/anomalyco/blood |
| Bloodshot GitHub | https://github.com/anomalyco/bloodshot |
| Blood X | **@blood_lang** |
| Kit Langton (a Blood létrehozója, vezetője) | **@kitlangton** |
| Anomaly (a cég az OpenCode és a Blood mögött) | **@anomalyco** |
| Dax Raad (Anomaly) | **@thdxr** |

## A szál (thread) — ezt másold be angolul

**1/ (fő poszt, videóval)** — 278 karakter

```text
Meet Prism — a free, native system monitor for your Mac's menu bar.

Twelve pages of Mac vitals in one Liquid Glass panel. The whole engine is written in @blood_lang. No Electron, no WebView, no helper daemons.

1.28% CPU idle. Free & open source (MIT).

https://rbalage.github.io/prism/
```

**2/** — 267 karakter

```text
12 pages, one panel:
• CPU, memory, disk, network, GPU, battery
• Sensors: real fan RPM + Auto / Quiet / Balanced / Max
• 5 alert rules with native notifications
• Weather, world clocks, calendar
• English + Magyar, light & dark
• Universal: arm64 + x86_64, macOS 15+
```

**3/** — 271 karakter

```text
Why is it this light? The engine is written in Blood — not wrapped in a browser.

Collection, history, scheduling, fan decisions, the rule engine and snapshots are all Blood. AppKit only draws.

1.28% CPU and 74.2 MB RAM with the panel closed. 1.72% with it open. M4 Max.
```

**4/** — 276 karakter

```text
Blood is a new programming language from @anomalyco (the team behind OpenCode), created and led by @kitlangton.

Memory-safe, no GC, typed effects, built-in verification, native UI — and the compiler is written in Blood itself.

https://blood-lang.org
https://github.com/anomalyco/blood
```

**5/** — 220 karakter

```text
Blood is built in the open by @kitlangton and @anomalyco — with @thdxr, Adam Hearn, Luke Parker and a growing crew of contributors. Early pre-alpha, MIT licensed, moving fast.

Follow @blood_lang for the language itself.
```

**6/** — 251 karakter

```text
The 30-second launch film is code too — rendered with Bloodshot, a code-first film studio written in Blood. White-stage cards, the dark Liquid Glass panel, SF Symbols. Score: Morning Aperture (Gemini), cut to 30.0s at 120 BPM.

https://github.com/anomalyco/bloodshot
```

**7/ (CTA)** — 227 karakter

```text
Prism is free (MIT). Download the universal build, try it, and tell me what to add next.

Product page: https://rbalage.github.io/prism/
Download: https://github.com/rbalage/prism/releases/latest
Source: https://github.com/rbalage/prism

Built with @blood_lang + AppKit.
```

## Ha egyetlen posztot szeretnél (nem szálat) — 217 karakter

```text
Meet Prism — a free, native macOS menu-bar system monitor written in @blood_lang.

Twelve pages of Mac vitals in one Liquid Glass panel. No Electron. 1.28% CPU idle. MIT.

30s film + download → https://rbalage.github.io/prism/
```

## Magyar változat (opcionális, ha a magyar közönségre is lősz)

**Egyposztos:**

```text
Bemutatkozik a Prism — ingyenes, natív rendszerfigyelő a macOS menüsávjára. 12 oldal, Liquid Glass panel, 1,28% CPU idle. A teljes motor Blood nyelven íródott.

A 30 mp-es film + letöltés: https://rbalage.github.io/prism/

@blood_lang @kitlangton @anomalyco
```

**Rövid szál (3 poszt):**

```text
1/ Bemutatkozik a Prism — ingyenes, natív rendszerfigyelő a macOS menüsávjára. 12 oldal (CPU, memória, lemez, hálózat, GPU, akku, érzékelők, ventilátorok, időjárás, óra, szabályok), Liquid Glass panel, angol + magyar felület, univerzális bináris. MIT.

https://rbalage.github.io/prism/
```

```text
2/ Miért ilyen könnyű? A motor Blood nyelven készült — nincs Electron, nincs WebView, nincs segéldaemon. Gyűjtés, előzmények, ütemezés, ventilátor-döntések, szabályok és snapshotok: mind Blood; az AppKit csak rajzol. 1,28% CPU / 74,2 MB zárt panelnél, 1,72% nyitva (M4 Max).
```

```text
3/ A Blood egy új programozási nyelv az @anomalyco-tól (az OpenCode csapatától), amit @kitlangton készít és vezet. Memóriabiztos, nincs GC, típusos effectek, beépített verifikáció, natív UI — és a fordító maga is Bloodban íródott. Kövesd: @blood_lang

https://blood-lang.org
```

## Opcionális kiegészítés: terminálfelvétel a 6. poszt helyett / mellé

A `prism-demo.mp4` (26 mp, 1500×840, 362 KB) a `shot` nevű, Bloodban írt terminálrögzítővel készült, és
a product page „Terminal” szekciójában is fut. Ha szeretnéd megmutatni, hogyan épül fel a termék:

```text
The build is part of the pitch: one script runs the Blood check, 33 tests, a universal arm64 + x86_64 build and the install. The 19-check native self-test passes and the harness renders 24 retina screenshots — recorded with shot, a VHS-style terminal recorder written in Blood.

https://rbalage.github.io/prism/#demo
```

## ALT szöveg a videóhoz (X „Add description”)

```text
30-second Prism launch spot on an off-white backdrop. Bold black titles with one coloured keyword pop in sequence: "Hello, Prism." (green), then a dark Liquid Glass dashboard with six live tiles; "Every metric. One glance." (blue); CPU and Memory dashboard pages; "Twelve pages deep." (violet) with two lines of page names and twelve coloured dots; two tilted dark panels showing Weather (Budapest, 8.1 °C, partly cloudy) and Clock (12:22:25, world clocks, December calendar); "Cool under pressure." (teal) over the Sensors page with fan presets clicking from Auto to Balanced, Max, Quiet; "Rules that think ahead." (orange) over the Rules page as CPU usage jumps to 94% and a macOS notification slides in; "Liquid Glass." (blue) with three chips; "Written in Blood." (pink) above three big rounded pills: 1.28% CPU closed, 1.72% CPU open, 74.2 MB memory, with proof chips "No Electron", "No WebView", "No helper daemons", "33 tests passing"; "Every part of your Mac, covered." (violet) above eleven colourful app-style icon tiles; "Pick a page. Any page." (violet) above a triptych of CPU, Sensors (Max, 3538 RPM) and Rules (94% alert) panels; a giant "Free." in black with a green period; a rapid four-shot montage; and a final lockup with the Prism app icon, "Prism", "System monitoring, refined.", a thin spectrum line, "FREE · LIQUID GLASS · WRITTEN IN BLOOD" and a pill "macOS 15+ · Universal arm64 + x86_64 · English / Magyar".
```

## Posztolási checklist

1. **Média:** csatold a `prism-showcase-1080p60.mp4`-t (30,000 s, 1920×1080@60, H.264 + AAC, 25,4 MB – bőven az X limit alatt). Ha gond lenne a feltöltéssel, a `prism-showcase-720p.mp4` (22,4 MB) a tartalék; a `poster.jpg` külön képként is mehet a fő posztba, ha nem videót teszel rá.
2. **Alt text:** tedd be a fenti leírást a videóhoz (X → „Add description”) – akadálymentesség és jobb elérés.
3. **Szál:** a fő poszt videóval, utána válaszként (reply) a 2–7. poszt egymásra fűzve; a végén pin-eld a fő posztot a profilra.
4. **Első válasz opcionálisan:** „Download: https://github.com/rbalage/prism/releases/latest” – így a fő posztban csak a product page van.
5. **Handlék:** @blood_lang, @kitlangton, @anomalyco, @thdxr – a fő posztban és a 4–5. posztban szerepelnek; érdemes az @anomalyco / @blood_lang válaszát repostolni.
6. **Időzítés:** kora délután (US-morning / EU-afternoon, pl. 15:00–17:00 CET) hétköznap; a Blood-közösség aktív, érdemes a hét elején indítani.
7. **Konzisztencia:** a film és a product page ugyanazokat a számokat mutatja (1.28% / 1.72% / 74.2 MB, 33 teszt, MIT, arm64 + x86_64, macOS 15+).

## Tények a posztokhoz (forrás: README / product page)

- **Prism**: ingyenes (MIT), natív macOS menüsávos rendszerfigyelő; 12 oldal; Liquid Glass (`NSGlassEffectView` macOS 26+, fallback `NSVisualEffectView`); univerzális bináris arm64 + x86_64, minimum macOS 15.0; angol + magyar; 33 teszt.
- **Teljesítmény (Mac Studio, M4 Max, macOS 27.4):** 1,28% CPU / 74,2 MB zárt panelnél; 1,72% CPU / 81,9 MB nyitva (Weather oldal); nincs Electron, WebView, nincs helper daemon a meleg úton.
- **Blood:** „a stupidly fast language for building anything” — memóriabiztos, nincs GC, típusos effectek (`needs`/`provide`), beépített verifikáció (model checking, property tesztek), natív UI library, LLVM + WebAssembly, MIT, early pre-alpha; a fordító maga is Bloodban íródott; az Anomaly (OpenCode csapata) projektje, élén **Kit Langton** (@kitlangton); hozzájárulók: Adam Hearn, Dax Raad (@thdxr), Luke Parker és mások.
- **A film:** 30,0 mp, 120 BPM, 15 ütem; 100% 2D vektor + SF Symbols, Bloodshot-tal renderelve (szintén Bloodban írt filmstúdió); zene: Gemini „Morning Aperture” 30,0 mp-es, ütemre vágott editje.

---

## Prism 1.7.1 — 60 mp-es film (2026-12-30)

**Fő poszt (videóval: `prism-showcase-60s-720p.mp4` vagy a vektoros változat)**

```text
Prism 1.7.1 — 60 seconds, every side of your Mac. 🎬

Since 1.0: custom capsule, 4 themes, grouped sensors, battery report, UPS, NVMe health, native power — and 1.44% idle CPU with zero helper processes.

Free & open source, written in @blood_lang.

https://rbalage.github.io/prism/#film
```

**Válasz 2 (a két vágásról)**

```text
One film, two cuts, same 120 BPM score.

• Real UI cut: the actual 1.7.1 surfaces with live vector motion
• 100% vector cut: every panel, chart and report redrawn in vectors

Both are in the new Film section on the product page, with the 60 s score and the Bloodshot source.
```

**Válasz 3 (a számokról)**

```text
Measured on an M4 Max, macOS 27.4, panel closed:
• 1.44% idle CPU (was 2.49% in 1.6.0)
• 7.8 wakeups/s (was 22.7)
• ~55 MB physical footprint
• 0 helper processes on the hot path

48 Blood tests + 41 native self-checks pass on arm64 and x86_64.
```
