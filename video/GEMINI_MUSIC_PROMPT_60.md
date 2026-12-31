# Gemini zenei prompt — Prism 1.7.4 product film (60,0 mp)

A 60 másodperces film **120 BPM-en, 4/4-ben, 30 ütemből** áll, pont **60,0 másodperc**.
Minden jelenet- és zeneszerkezeti vágás ütemhatáron van (1 ütem = 0,5 mp, 1 ütem = 2,0 mp).
A filmhez a **Glass_and_Gravity** című, újonnan generált számot használtuk (`audio/Glass_and_Gravity.mp3`,
dekódolva: `audio/Glass_and_Gravity.wav`, 48 kHz stereo). Ez a dokumentum leírja a beérkezett szám
szerkezetét, a belőle készült 60,0 mp-es editet, a hozzáadott SFX-réteget, és tartalmazza azt a
promptot is, amivel a következő szám generálható (a film végleges szerkezetére szabva).

> **A beérkezett zene:** `Glass_and_Gravity.mp3` — 85,76 mp, **120,0 BPM**, a downbeat-rács
> `0,0735 mp + 2,0 mp · k` (2 mp-es ütemek). A szám szerkezete sávonként (forrás-ütemek):
> 2–5. ütem lágy intró, 6–9. ütem build, 10–16. ütem drop A (7 ütem), 17–25. ütem breakdown,
> 26–32. ütem drop B1, 33. ütem együtemes dip, 34–40. ütem drop B2, 41–42. ütem természetes
> lecsengés.
>
> **A 60,0 mp-es edit** (`audio/build_music_60.py` → `audio/prism-showcase-60s-score.wav`):
>
> | Output | Forrás (forrás-ütemek) | Szerep a filmben |
> |---|---|---|
> | 0,0–10,0 mp | 2–6. ütem (`2,0735–12,0735`) | intró + az első build ütem (cím, Overview, kapszula/hover card) |
> | 10,0–14,0 mp | 8–9. ütem (`14,0735–18,0735`) | build a drophoz („Since 1.0” release-sín) |
> | 14,0–28,0 mp | 10–16. ütem (`18,0735–32,0735`) | drop A — pont a 14,0-es droppal (témák, detail, szenzorok) |
> | 28,0–50,0 mp | 26–36. ütem (`50,0735–72,0735`) | drop B — a 33. ütem dipje 42,0–44,0-re esik (Liquid Glass), majd újra csúcs |
> | 50,0–54,0 mp | 23–24. ütem (`44,0735–48,0735`) | meleg breakdown-feloldás („Free.”) |
> | 54,0–60,0 mp | 40–42. ütem (`78,0735–84,0735`) | utolsó drop-ütem + természetes lecsengés (finálé) |
>
> Minden vágás ütemhatáron van, 2–4 ms-os élekkel; a film eleje 300 ms-os lágy fade-in.
> A script ezután teszi rá a filmhez időzített SFX-réteget (üveges ping 0,10-nél; panel-pop 2,00-nál
> és 6 csempetikk 2,25–3,50; 8 modul-tikk 6,00–6,84; hover-chime 7,50; release-sín tikkek
> 10,30–12,68; 4 témakattintás 14–17; detail-váltás 18,45 / 19,95; fan-kattintások 22,75–24,25
> és ventilátor-suhanás; akkureport-slide 26,0; kártyapopok; lemez/háló popok 30,0/30,08;
> rules-klikk 34,0 + értesítő chime 35,50; panel-fal whoosh/harang 38,0 + felszálló szikrasor;
> üvegharang 42,0; „Written in Blood” impact 46,0 + bar-tikkek + stat-popok; „Free” arpeggio 50,12;
> záró ping-akkord 54,0; URL-tikk 56,0), majd −2,2 dB gain + lágy limiter.
>
> **Master:** 60,000 mp, 48 kHz stereo 16-bit, **−14,0 LUFS**, igazi csúcs **−1,8 dBTP**,
> `bloodshot qa --audio` → **PASS** (`clicks=0`, `sof_chop=false`, `eof_chop=false`, `hf_steps=0`).
> A kész film hangja a renderelt MP4-ben: −14,0 LUFS, −1,6 dBTP.

---

## 1. Fő prompt (a *következő* generáláshoz — pontosan a film 60,0 mp-es szerkezetére)

```text
Compose an instrumental 60.0-second soundtrack for "Prism" v1.7.4, a free, native Liquid Glass
system monitor for macOS. Style: modern Apple-keynote product film — calm, bright, clean,
optimistic, tactile, like light refracting through glass; precise and human, never aggressive.
Instrumentation: glassy FM electric-piano plucks, luminous arpeggios, soft warm analog sub bass,
lush airy pads, tight soft-punch kick, crisp snaps and claps, delicate shaker and 16th-note hats,
small real-glass chimes, gentle reverse-reverb swells. Key: C major / A minor with a bright
Lydian shimmer (lifted, futuristic, never sad). Tempo: exactly 120 BPM, 4/4, 30 bars, exactly
60.0 seconds total. Instrumental only: no vocals, no speech, no choir, no lyrics.

Structure locked to picture (timestamps are exact, every cut lands on the beat):
- 0.0–10.0 s (bars 1–5): sparkling glass intro from the very first sample (no silence); a bright
  glass ping at 0.1 s, a soft low swell peaking at 2.0 s, airy pad and gentle pluck arpeggio;
  light pulse and rising anticipation 6.0–10.0 s, lifting into the transition at 10.0 s.
- 10.0–14.0 s (bars 6–7): confident pickup / build — clean four-on-the-floor hint, snare lift,
  filter opening into the drop at 14.0 s; tiny ticking accents on every release chip 10.3–12.7 s.
- 14.0–38.0 s (bars 8–19): the main groove lands exactly at 14.0 s — soft punchy kick, snaps on
  beats 2 and 4, crisp 16th hats, round sub bass, playful glassy 16th-note pluck arpeggio;
  four soft theme-switch clicks at 14.0, 15.0, 16.0 and 17.0 s; add a shaker and second pluck
  layer at 22.0 s; add a counter-melody and slight lift at 30.0 s; small fills into 22.0, 30.0
  and 38.0 s.
- 38.0–50.0 s (bars 20–25): chorus / big lift — lush open glassy chords, shimmering arpeggio
  lead, full drums and wide stereo sparkle; a bright glass bell at 38.0 s; keep the drive through
  42.0 s, take one soft filtering breath around 42.0–44.0 s, then a confident peak from 44.0 to
  50.0 s with pulsing bass and sparkling accents.
- 50.0–54.0 s (bars 26–27): warm resolve — drums soften to kick and snaps, warm bass, piano and
  plucks, hopeful sparkling arpeggio at 50.1 s.
- 54.0–60.0 s (bars 28–30): warm final chord hit with a glassy ping and soft sub boom at 54.0 s,
  held pad and gentle sparkles decaying naturally and completely silent by 60.0 s
  (clean ending, no abrupt cut).

Mix and master: polished, wide stereo image with mono-compatible bass, gentle bus gluing, soft
clean transients (nothing harsh or piercing), no heavy distortion, no dark or aggressive
textures. Integrated loudness about -14 LUFS, true peak no higher than -1.0 dBTP. The mood is:
light refracting through glass — effortless, calm, fast, elegant, trustworthy, quietly confident.
```

---

## 2. Negatív prompt

```text
vocals, singing, speech, narration, choir, lyrics, rap, lo-fi hiss, vinyl crackle, heavy
distortion, aggressive dubstep, EDM festival drop, dark horror, ominous drones, orchestral epic
drums, guitar solos, jazz, swing, uneven tempo, tempo changes, abrupt ending, hard cut at the end,
long silent intro, clipping, muddy low end, harsh 3–5 kHz spikes, sudden loud spikes, glitches,
sirens, alarm sounds, cheesy stock music, generic corporate ukulele, whistling, clapping crowd,
foley, noise bed
```

---

## 3. Rövid változat (ha a Gemini csak egy-két mondatot fogad el)

```text
Instrumental 60.0-second Apple-keynote style product soundtrack for Prism, a free Liquid Glass
macOS system monitor: exactly 120 BPM, 30 bars of 4/4, C major with a bright Lydian shimmer.
Glassy FM plucks and luminous arpeggios, warm analog sub bass, lush airy pads, soft punchy kick,
crisp snaps and 16th hats, small glass chimes. Sparkling glass intro 0:00–0:10, build 0:10–0:14,
full playful groove lands at 0:14 and runs to 0:38, big open shimmering lift 0:38–0:50 (with a
soft breath around 0:42–0:44), warm soft resolve 0:50–0:54, final chord hit at 0:54 decaying
naturally to silence by 1:00. No vocals, clean polished mix, about -14 LUFS, true peak -1 dBTP,
no abrupt ending.
```

---

## 4. Miért pont ilyen? (a film 60 mp-es szerkezete)

| Idő | Ütem | Filmjelenet | Zenei feladat |
|---|---|---|---|
| 0,0–2,0 | 1 | **See every side of your Mac.** címkártya | üveges intró, ping 0,10-nél |
| 2,0–6,0 | 2–3 | Overview (valódi 1.7.4 felület) | lágy pad + pluck, csempetikkek 2,25–3,50 |
| 6,0–10,0 | 4–5 | One capsule. Every vital. (menüsáv + hover card) | építkezés, 8 modul-tikk 6,00–6,84, hover-chime 7,50 |
| 10,0–14,0 | 6–7 | What's new since 1.0. (release-sín 1.1 → 1.7.4) | build a drophoz, sín-tikkek 10,30–12,68 |
| 14,0–18,0 | 8–9 | Four themes. (Glass / OLED / Graphite / Bare) | drop landol 14,0-nál, 4 témaklikk 14–17 |
| 18,0–22,0 | 10–11 | Two detail levels. One window. | groove folytatás, detail-váltás 18,45 / 19,95 |
| 22,0–26,0 | 12–13 | Every sensor, sorted. + élő ventilátor-kártya | shaker + második pluck 22,0-tól, fan-kattintások 22,75–24,25 |
| 26,0–30,0 | 14–15 | Battery report. Native power. | akkureport-slide 26,0, UPS/stat popok |
| 30,0–34,0 | 16–17 | Every volume. Every interface. | counter-melody/lift 30,0-tól, lemez/háló popok 30,0/30,08 |
| 34,0–38,0 | 18–19 | Rules that think ahead. + értesítés | rules-klikk 34,0, értesítő chime 35,50, fill 38,0 előtt |
| 38,0–42,0 | 20–21 | Every part of your Mac, covered. (5 valódi panel / 13 vektor csempe) | chorus/lift 38,0-nál, üvegharang + szikrasor |
| 42,0–46,0 | 22–23 | Liquid Glass. Native AppKit. | fényes lift, 42,0-nál üvegharang, 42–44 közt lágy lélegzet |
| 46,0–50,0 | 24–25 | Written in Blood. (1,44% · 7,8 · ~55 MB · 0) | csúcs 46,0-tól, impact + bar-tikkek + stat-popok |
| 50,0–54,0 | 26–27 | Free. Open source. Local-first. | meleg feloldás, „Free” arpeggio 50,12-nél |
| 54,0–60,0 | 28–30 | Finale lockup + URL-ek | záró akkord 54,0-nál, természetes elcsendesedés 60,0-ig |

**Tippek a Gemini használatához**

- Ha a Gemini nem pont 60,0 mp-et ad: a `build_music_60.py` a 120 BPM-es rácsot (`0,0735 + 2,0·k`)
  keresi, és ütemhatáron vágja a hat szakaszt (a Glass_and_Gravity esetében ez történt).
- Ha túl „EDM” lesz: *„more Apple keynote, less festival EDM; softer drums, rounder bass, more
  glass and air”*.
- Ha a lift nem elég nagy: *„make 0:38–0:50 the emotional peak: wide open chords, shimmering
  arpeggio lead, full but soft drums”*.
