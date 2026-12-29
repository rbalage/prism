# Gemini zenei prompt — Prism product film (30,0 mp)

A film **120 BPM-en, 4/4-ben, 15 ütemből** áll, pont **30,0 másodperc**. Minden vágás ütemre esik,
ezért a zenének is ehhez a rácshez kell igazodnia. A prompt angolul van (a zenegeneráló modellek
többnyire angol leírással dolgoznak a legpontosabban), magyarázat lent.

---

## 1. Fő prompt (ezt másold be a Gemininek)

```text
Compose an instrumental 30.0-second soundtrack for a premium macOS product film called "Prism" — a sleek, native Liquid Glass system monitor. Style: modern Apple-keynote tech product music, crystalline and optimistic, clean and precise, warm and human. Think glassy FM electric-piano plucks, luminous arpeggios, soft warm analog sub bass, lush airy pads, tight soft-punch kick, crisp finger snaps and claps, delicate shaker and hi-hats, occasional real glass chimes and gentle reverse-reverb swells. Key: C major / A minor with a bright Lydian shimmer (lifted, futuristic, never sad). Tempo: exactly 120 BPM, 4/4, 15 bars, exactly 30.0 seconds total. No vocals, no speech, no choir, no lyrics.

Structure locked to picture (timestamps are exact, cuts land on the beat):
- 0.0–0.5 s: airy, quiet glass-shimmer intro from the very first sample (no silence, no slow fade-in).
- 0.5 s: a single bright glass "ping" and soft sub bloom as the title appears.
- 0.5–4.0 s (bars 1–2): warm pad and rising filtered shimmer build; a soft four-on-the-floor pulse enters at 2.0 s; light riser into 4.0 s.
- 4.0–8.0 s (bars 3–4): full, confident groove — soft punchy kick, snaps/claps on beats 2 and 4, crisp 16th hats, round sub bass, playful glassy 16th-note pluck arpeggio; small sparkle accents every 0.25 s from 4.25 s to 5.75 s (six UI tiles landing).
- 8.0–12.0 s (bars 5–6): groove continues with added shaker and a second melodic pluck layer; tiny clean "tick" accents at 8.0, 8.75, 9.5, 10.25 and 11.0 s (page flips); from 11.0 to 11.6 s a short rising filtered whoosh (spinning fans) resolves on 12.0 s.
- 12.0–14.0 s (bars 7–8): brief lift — kick drops out for two beats, airy hats and a warm pad swell with a rising synth sweep from 13.0 to 14.0 s.
- 14.0 s: a clean two-note notification chime (bright bell, like a friendly system alert) — then the full groove returns immediately.
- 16.0–20.0 s (bars 9–10): emotional and visual peak — euphoric lift with lush open glassy chords, shimmering arpeggio lead, full drums, wide stereo sparkle (the Liquid Glass hero shot).
- 20.0–24.0 s (bars 11–12): stripped-back, tight, confident stride — driving sub bass, muted kick, ticking hats, minimal glass plucks, forward momentum (numbers and engineering proof section).
- 24.0–28.0 s (bars 13–14): bright, generous, uplifting anthem moment — open chord progression, warm pad, melodic glass hook, full groove (the "Free" reveal).
- 28.0 s: final chord hit with a glassy ping and soft sub boom; the music resolves in C major, decays naturally and is completely silent by 30.0 s (clean ending, no abrupt cut).

Mix and master: polished, wide stereo image with mono-compatible bass, gentle bus gluing, no harsh transients, no heavy distortion, no dark or aggressive textures. Integrated loudness about -14 LUFS, true peak no higher than -1.0 dBTP. Leave a little headroom for voice-over. The mood is: light refracting through glass — effortless, fast, elegant, trustworthy, quietly confident.
```

---

## 2. Negatív prompt (ha a Gemini külön mezőt kínál)

```text
vocals, singing, speech, narration, choir, lyrics, rap, lo-fi hiss, vinyl crackle, heavy distortion, aggressive dubstep, EDM festival drop, dark horror, ominous drones, orchestral epic drums, guitar solos, jazz, swing, uneven tempo, tempo changes, abrupt ending, hard cut at the end, long silent intro, slow fade-in, clipping, muddy low end, harsh 3–5 kHz spikes, sudden loud spikes, glitches, sirens, alarm sounds, cheesy stock music, generic corporate ukulele, whistling, clapping crowd, foley, noise bed
```

---

## 3. Rövid változat (ha a Gemini csak egy-két mondatot fogad el)

```text
Instrumental 30.0-second Apple-keynote style product soundtrack for a sleek Liquid Glass macOS app: exactly 120 BPM, 15 bars of 4/4, C major with a bright Lydian shimmer. Glassy FM plucks and luminous arpeggios, warm analog sub bass, lush airy pads, soft punchy kick, crisp snaps and 16th hats. Airy glass shimmer intro, full groove from 0:04, brief lift at 0:12–0:14 with a two-note notification chime at 0:14, euphoric lift at 0:16–0:20, stripped confident groove 0:20–0:24, bright open lift 0:24–0:28, final C-major chord hit at 0:28 that decays to silence by 0:30. No vocals, clean polished mix, about -14 LUFS, true peak -1 dBTP, no abrupt ending.
```

---

## 4. Miért pont ilyen? (a filmhez igazítva)

| Idő | Ütem | Filmjelenet | Zenei feladat |
|---|---|---|---|
| 0,0–0,5 s | 1/1 | 3D üvegprizma hideg nyitány, fényfény | üveges shimmer, semmi csend |
| 0,5 s | beat 2 | `PRISM` főcím | üveges „ping” + mély sub |
| 0,5–4,0 s | 1–2 | cím + „System monitoring, refined.” | pad + építkezés, 2,0 s-nál pulzus |
| 4,0–8,0 s | 3–4 | Áttekintés panel, 6 csempe egymás után | teljes groove, 6 szikra a csempékre |
| 8,0–12,0 s | 5–6 | 12 oldal: CPU, memória, időjárás, óra | shaker + pluck, oldalváltó tikkek |
| 11,0–12,0 s | 6/2 | ventilátorok felpörögnek | rövid felfelé suhanó whoosh |
| 12,0–14,0 s | 7 | „Cool under pressure.” ventilátor-vezérlés | levegős lift, kick szünet, sweep |
| 14,0 s | 8/1 | riasztás + értesítés | két hangból álló üveges chime |
| 14,0–16,0 s | 8 | „Rules that think ahead.” | groove visszatér, felfutás |
| 16,0–20,0 s | 9–10 | 3D Liquid Glass makró | érzelmi csúcs, teljes akkordok |
| 20,0–24,0 s | 11–12 | „Written in Blood.” + 1,4% CPU számok | csupasz, feszes, előremutató |
| 24,0–28,0 s | 13–14 | „Free.” + minden funkció | fényes, nyitott, nagyvonalú |
| 28,0 s | 15/1 | finálé lockup | záró akkord + ping |
| 28,0–30,0 s | 15 | lecsengés, fade | természetes elhalás, 30,0-nál csend |

**Tippek a Gemini használatához**

- Ha a Gemini 30 mp-nél rövidebb/rövidebbet ad, kérj „extend to exactly 30.0 seconds” utasítást, vagy generálj 2× 15 mp-et ugyanazzal a prompttal és told össze a 15,0 s-nál (ott nincs vágás, beat 30 = 15,0 s).
- Ha túl „EDM” lesz: tedd hozzá — *„more Apple keynote, less festival EDM; softer drums, rounder bass, more glass and air”*.
- Ha túl üres a 16–20 s: *„bigger, more euphoric lift at 0:16–0:20 with lush open voicings and a memorable 4-note glassy lead motif”*.
- A Bloodshot film saját zenéje (`prism-showcase-score.wav`) ugyanezt a 120 BPM / 15 ütem szerkezetet követi — a Gemini-sáv ezt válthatja le a vágásnál (a Bloodshot audio track cserével vagy utólagos mixben).
