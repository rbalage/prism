# QA — Prism 1.7.1, 60 mp-es film (hybrid + 100% vektoros)

Minden szám a 2026-12-30-i végső renderből származik (`~/CODE/BLOODSHOT/target/ps60/render/`).

## Render

| Vágás | Parancs | Eredmény |
|---|---|---|
| hybrid | `./target/prism_showcase_60 --render target/ps60/render/prism_60_hybrid.mp4 --no-verify --shutter-samples 1` | `rendered … (1920x1080 @ 60fps, 3600 frames [0..3600) in 9619 ms, ~374.2 fps; dedup 3/3600 (0%))` |
| vector | `./target/prism_showcase_60_vector --render target/ps60/render/prism_60_vector.mp4 --no-verify --shutter-samples 1` | `rendered … (1920x1080 @ 60fps, 3600 frames [0..3600) in 10328 ms, ~348.5 fps; dedup 3/3600 (0%))` |

## ffprobe

```
codec_name=h264 profile=High width=1920 height=1080 r_frame_rate=60/1 pix_fmt=yuv420p
codec_name=aac  profile=LC   sample_rate=48000 channels=2
duration=60.000000
```

- hybrid 1080p: 54 603 599 bájt (~7,3 Mbps) · vector 1080p: 49 724 002 bájt
- 720p: hybrid 6 811 273 bájt · vector 6 171 069 bájt (libx264 CRF 20 + AAC 192k, +faststart)
- Web (site): hybrid 4 659 435 bájt · vector 4 282 260 bájt (720p, CRF 24, AAC 160k, faststart)

## Hang

- `bloodshot qa --audio audio/prism-showcase-60s-score.wav`:
  `audio_qa PASS: LUFS=-13.95 dBTP=-1.82 LRA=7.53 crest=13.75 corr=0.776 sub_side=-42.5dB dc=(0.0042,0.0039) clicks=0 seam=0.0005 sof_chop=false eof_chop=false hf_steps=0`
- Renderelt MP4-k hangja (`ffmpeg ebur128`): **−14.0 LUFS**, true peak **−1.6 dBFS** (mindkét vágás).
- A film 60,000 mp; a zene 30 üteme (120 BPM) ütemhatáron vágva; SFX-réteg a `build_music_60.py`-ban.

## Lint (teljes film, 3600 frame)

| Vágás | frames | dropped | gpu_cap | overflow | peak_tris | peak_quads | peak_shader_rects |
|---|---|---|---|---|---|---|---|
| hybrid | 3600 | 0 | 0 | 0 | 652 | 287 | 2 |
| vector | 3600 | 0 | 0 | 0 | 1584 | 339 | 2 |

A `--lint` a stilizált UI miatt természetesen ad kontraszt/clip findingokat (mint a 30 mp-es filmnél);
a `word_collisions=4` a háromrészes, külön színű címsorok egymás melletti futásai (a mérés becsült
szélességéből), nem valódi átfedés. A képi ellenőrzés a `contact-sheet.png` / `contact-sheet-vector.png`
lapon és a jelenetenkénti still-eken történt.

## Fájlok sha256-ja

```
31fe47d084fae46dc35750dfe04f5f720a69f7826df27c7af1b26cbcede90130  prism-showcase-60s-1080p60.mp4
35e9a4e4d17f116eabfd4f001b7189df7c7f3b39d8ddc2e5ee7537d2daa64dcb  prism-showcase-60s-vector-1080p60.mp4
d39ce4bd797c5ba7043d259d6652af0ad9357db0dcf611b3400db05e49eb9c7e  prism-showcase-60s-720p.mp4
87006fa79db6a689a144e28d877130a8e75cdc3c3ad8e76430cd830d400e3515  prism-showcase-60s-vector-720p.mp4
ccc5e64d31ed72991be42248e0df4b52e608eb79246829d0811fa73c3541da63  audio/prism-showcase-60s-score.wav
4b1dfe4003fed692ea33650c07137811757de41715b2cddd8786959e92d5e159  audio/Glass_and_Gravity.mp3
f52070664932acb4af9082224a52c3e6554ff1e369714f0a73b02dc6b3627604  poster.jpg
f52070664932acb4af9082224a52c3e6554ff1e369714f0a73b02dc6b3627604  poster-vector.jpg
```

## Tartalmi ellenőrzés

- Nincs „iStat” és nincs „English & Magyar” / „EN · HU” a film szövegeiben (grep a forrásokon: 0 találat).
- A számok egyeznek a 1.7.1-es CHANGELOG/README/product site értékeivel: 13 panels, 60 samples,
  8 modules, 4 themes, 1.44% idle CPU, 7.8 wakeups/s, ~55 MB footprint (~114 MB RSS), 0 helper
  processes, 48 Blood tests, 41 native self-checks, 1.9 MB, macOS 15+, universal arm64 + x86_64,
  Blood 0.0.25, MIT, v1.7.1.
- A termékoldal (1.7.1-es `docs/index.html`) beágyazza a filmet: `assets/prism-film-hybrid.mp4`
  (5,6 MB) és `assets/prism-film-vector.mp4` (4,3 MB), plakátokkal, váltóval.

## Terminálfelvétel (1.7.1)

- `prism-demo-1.7.4.mp4`: 1500×840, 25 fps, 29 s, 606 227 bájt; `prism-demo-1.7.4.gif`: 490 455 bájt; a felvétel a 1.7.4-es fán készült (52 Blood teszt, 41 native self-check, 26 screenshot).
- A felvétel a `~/CODE/istat-perf` (1.7.4) fán készült `~/prism` symlinkkel, `shot`-tal:
  `scripts/build.sh --install` → `blood check ok`, `blood test: passed=52 failed=0`,
  `PRISM_SELFTEST=1`: 41 native self-check, `PRISM_RENDER_DIR=/tmp/prism-render`: 26 PNG
  (13 oldal × dark/light), `open ~/Applications/Prism.app`.
- A product page (1.7.1) `#terminal` szekciója játssza le (autoplay/loop/muted + poster, tape letöltés).


## 2026-12-31 javítások (visszajelzés után)

- **11. jelenet („Every part of your Mac, covered.”, hybrid):** a zsúfolt, két sorban úszó 13-panel fal
  helyett **5 nagy panel legyezős galériája** (Overview, CPU, Sensors, Battery report, Power) saját
  felirattal, tág térközökkel, lágy belépőkkel; alul „Thirteen instrument panels · one calm glass window”.
  A vector vágás 13 csempés fala változatlan (tiszta).
- **12. jelenet (Liquid Glass):** a hátteret adó éjszakai stúdió mostantól **sima, teljes képernyős
  gradiens** (nincs 40 sávos under-quad csíkozás, ami az áttetsző kártyán átütött); a kártyáról
  lekerültek a véletlenszerűnek tűnő fehér highlight-csíkok; csak a letisztult lit-rim, a halo és a
  frosted felület maradt.
- **Prism ikon:** mindkét vágásban (cím, értesítés, Liquid Glass kártya, finálé) **vektoros squircle**
  ikon (`brand_icon`) van a raszteres PNG helyett — nincs pixel-halo a logó körül.
- A film újrarenderelve: hybrid 9,6 mp (~374 fps), 54,8 MB; vector 10,3 mp (~349 fps), 49,7 MB;
  mindkettő 60,000 s, −14,0 LUFS / −1,6 dBFS, lint: dropped 0 / gpu_cap 0 / overflow 0.


## 2026-12-31 — frissítés Prism 1.7.4-re

- A film a **Prism 1.7.4**-et mutatja (cím-pirula, finálé, Liquid Glass kártya, release-sín vége
  `v1.7.4`), a friss **1.7.4-es screenshotokkal** (Power oldal Energy mode sorral, Sensors oldal
  fan sliderrel, friss Overview/CPU/Battery/Disk/Network/Rules/Weather/Clock képek).
- Számok: **52 Blood teszt** + 41 native self-check (1.7.4), 1,44% idle CPU / 7,8 wakeups/s /
  ~55 MB / 0 helper (a benchmark 1.7.1-es mérés, 1.7.2–1.7.4 óta változatlan).
- Új 1.7.2–1.7.4 tartalom a filmben: „Also new” sor (fan slider · 1 Hz temps · energy mode · PWR
  total), Sensors calloutok a friss értékekkel (CPU avg 40°, Graphics 34°, Airflow 29°, Apple SSD
  26°, Samsung T5 26°), Power stat 4,1 W (a friss Power screenshotnak megfelelően), vektoros
  Power/Sensors panelek ugyanezekkel az értékekkel.
- Render: hybrid 27,1 mp (~133 fps), vector 30,9 mp (~117 fps) a nagyobb/új screenshotok miatt;
  lint: dropped 0 / gpu_cap 0 / overflow 0; hang: −14,0 LUFS, −1,6 dBFS.
