#!/usr/bin/env python3
"""Assemble the 60.0 s Prism 1.7.1 film score from the new Gemini track Glass_and_Gravity.

Source: Glass_and_Gravity.wav (48 kHz stereo, decoded from Glass_and_Gravity.mp3; 120.0 BPM).
The track's downbeat grid sits at t = 0.0735 s + 2.0 s * k (bar = 96000 samples, 43 bars).
All cuts below land exactly on that grid, so every join is a bar line at 120 BPM.

Source structure (bar starts = 0.0735 + 2.0*(n-1)):
  bars  2-5   soft intro                      bars 6-9   build
  bars 10-16  drop A (7 bars, full)           bars 17-24 breakdown
  bars 25-32  drop B1 (7 bars) + dip bar 33   bars 34-40 drop B2 (7 bars)
  bars 41-42  natural outro decay

60 s edit (30 bars):
  out  0.0 - 10.0 s <- src  2.0735 - 12.0735  bars 2-6   intro + first build bar
  out 10.0 - 14.0 s <- src 14.0735 - 18.0735  bars 8-9   build into the drop
  out 14.0 - 28.0 s <- src 18.0735 - 32.0735  bars 10-16 drop A (landing exactly on the drop)
  out 28.0 - 50.0 s <- src 50.0735 - 72.0735  bars 26-36 drop B (bar 33 dip lands at 42.0-44.0)
  out 50.0 - 54.0 s <- src 44.0735 - 48.0735  bars 23-24 warm breakdown resolve ("Free.")
  out 54.0 - 60.0 s <- src 78.0735 - 84.0735  bars 40-42 final drop bar + natural decay (finale)

A quiet, timed UI sound-design layer is mixed on top (glass pings, tile ticks, capsule module
ticks, hover chime, release-rail ticks, theme switches, detail toggle, fan preset clicks,
battery report slide, rule alert + notification chime, panel-wall sparkle, chip ticks,
benchmark pops, "Free" arpeggio, final chord). Standard library only.
"""
import array, math, random, sys, wave

SR = 48000
PHASE = 0.0735  # 0.0735 s at 48 kHz
OUT = "prism-showcase-60s-score.wav"
SRC = "Glass_and_Gravity.wav"

def read_wav(path):
    w = wave.open(path, "rb")
    assert w.getframerate() == SR and w.getnchannels() == 2 and w.getsampwidth() == 2, "need 48k stereo 16-bit"
    a = array.array("h"); a.frombytes(w.readframes(w.getnframes())); w.close()
    return a  # interleaved L,R

def cut(a, t0, t1):
    i0 = int(round(t0 * SR)) * 2; i1 = int(round(t1 * SR)) * 2
    return a[i0:i1]

def fade_edges(seg, fin_ms, fout_ms):
    n = len(seg) // 2
    ni = int(SR * fin_ms / 1000.0); no = int(SR * fout_ms / 1000.0)
    for i in range(min(ni, n)):
        u = i / max(1, ni)
        g = u * u * (3.0 - 2.0 * u) if fin_ms > 50.0 else u
        seg[2 * i] = int(seg[2 * i] * g); seg[2 * i + 1] = int(seg[2 * i + 1] * g)
    for i in range(min(no, n)):
        g = i / max(1, no)
        j = n - 1 - i
        seg[2 * j] = int(seg[2 * j] * g); seg[2 * j + 1] = int(seg[2 * j + 1] * g)
    return seg

def db(x): return 10.0 ** (x / 20.0)

def bar(k):
    """Start time of source bar k (1-based) on the 120 BPM grid."""
    return PHASE + 2.0 * (k - 1)

# ---------------------------------------------------------------- source edit
src = read_wav(SRC)
parts = [
    (bar(2), bar(7), 300.0, 3.0),  # out 0-10:  bars 2-6  intro (soft 0.3 s fade-in)
    (bar(8), bar(10), 3.0, 2.0),   # out 10-14: bars 8-9  build into the drop
    (bar(10), bar(17), 2.0, 3.0),  # out 14-28: bars 10-16 drop A
    (bar(26), bar(37), 3.0, 3.0),  # out 28-50: bars 26-36 drop B
    (bar(23), bar(25), 4.0, 4.0),  # out 50-54: bars 23-24 warm breakdown resolve
    (bar(40), bar(43), 2.0, 0.0),  # out 54-60: bars 40-42 final drop bar + decay
]
out = array.array("h")
for (t0, t1, fi, fo) in parts:
    seg = cut(src, t0, t1)
    if fi > 0 or fo > 0:
        seg = fade_edges(seg, fi, fo)
    out.extend(seg)
N = len(out) // 2
assert N == 60 * SR, f"expected 60.0 s, got {N / SR:.4f} s"
# final safety fade on the very last 350 ms (the source tail is already ~-67 dB)
tail = int(0.35 * SR)
for i in range(tail):
    g = 1.0 - i / float(tail)
    j = N - 1 - i
    out[2 * j] = int(out[2 * j] * g); out[2 * j + 1] = int(out[2 * j + 1] * g)

mix = [out[2 * i] / 32768.0 for i in range(N)]
mixr = [out[2 * i + 1] / 32768.0 for i in range(N)]

# ---------------------------------------------------------------- SFX synthesis (float, added to mix)
rng = random.Random(11)

def add_tone(t0, dur, freq, amp, decay, pan=0.0, partials=((1.0, 1.0),), attack=0.004, glide=0.0):
    i0 = int(t0 * SR); n = int(dur * SR)
    for i in range(n):
        k = i0 + i
        if k < 0 or k >= N: continue
        tt = i / SR
        f = freq * (1.0 + glide * tt / max(dur, 1e-6))
        env = (1.0 - math.exp(-tt / max(attack, 1e-4))) * math.exp(-tt / decay)
        s = 0.0
        for (mult, pa) in partials:
            s += pa * math.sin(2.0 * math.pi * f * mult * tt)
        v = amp * env * s
        gl = math.sqrt(0.5 * (1.0 + pan)); gr = math.sqrt(0.5 * (1.0 - pan))
        mix[k] += v * gl; mixr[k] += v * gr

def add_noise(t0, dur, amp, decay, lo=1500.0, hi=9000.0, pan=0.0, attack=0.002, sweep=1.0):
    i0 = int(t0 * SR); n = int(dur * SR)
    lp = 0.0; bp = 0.0
    for i in range(n):
        k = i0 + i
        if k < 0 or k >= N: continue
        tt = i / SR
        fc = lo + (hi - lo) * min(1.0, tt / max(dur, 1e-6)) ** sweep
        f = 2.0 * math.sin(math.pi * min(fc, 0.45 * SR) / SR)
        q = 0.7
        x = rng.uniform(-1.0, 1.0)
        lp += f * bp
        hp = x - lp - q * bp
        bp += f * hp
        env = (1.0 - math.exp(-tt / max(attack, 1e-4))) * math.exp(-tt / decay)
        v = amp * env * bp
        gl = math.sqrt(0.5 * (1.0 + pan)); gr = math.sqrt(0.5 * (1.0 - pan))
        mix[k] += v * gl; mixr[k] += v * gr

def tick(t, f=1568.0, amp=-26.0, pan=0.0):
    add_tone(t, 0.16, f, db(amp), 0.045, pan, ((1.0, 1.0), (2.0, 0.2)), attack=0.002)
    add_noise(t, 0.05, db(amp - 13.0), 0.012, 2500.0, 7000.0, pan)

# ── 0.10 s — "Hello, Prism." title: soft glass ping (E6 + B6)
add_tone(0.10, 1.3, 1318.5, db(-24), 0.40, -0.15, ((1.0, 1.0), (2.76, 0.30), (5.4, 0.10)))
add_tone(0.12, 1.3, 1975.5, db(-29), 0.30, 0.22, ((1.0, 1.0), (2.0, 0.15)))

# ── 2.00–6.00 s — Overview hero: pop, six tile ticks (2.25..3.50), three callout chips
add_noise(1.98, 0.16, db(-34), 0.05, 700.0, 4200.0, 0.0, sweep=1.3)
add_tone(2.00, 0.20, 523.25, db(-26), 0.05, 0.0, ((1.0, 1.0), (2.0, 0.2)), attack=0.002)
for i in range(6):
    tick(2.25 + 0.25 * i, 1568.0 if i % 2 == 0 else 1174.7, -27.0, -0.35 + 0.14 * i)
for i, t in enumerate((3.85, 4.10, 4.35)):
    add_tone(t, 0.16, 1174.7 + 150.0 * i, db(-29), 0.05, -0.25 + 0.25 * i, ((1.0, 1.0), (2.0, 0.2)), attack=0.002)

# ── 6.00–10.00 s — One capsule, every vital: 8 module ticks, hover slide + chime
for i in range(8):
    t = 6.00 + 0.12 * i
    add_tone(t, 0.10, 1046.5 + 85.0 * i, db(-29), 0.03, -0.4 + 0.11 * i, ((1.0, 1.0), (2.0, 0.18)), attack=0.0015)
    add_noise(t, 0.03, db(-43), 0.008, 2400.0, 6500.0, -0.4 + 0.11 * i)
add_noise(7.32, 0.14, db(-36), 0.045, 900.0, 5200.0, 0.2, sweep=1.4)
add_tone(7.50, 0.55, 1568.0, db(-27), 0.20, 0.15, ((1.0, 1.0), (2.0, 0.22), (3.0, 0.07)), attack=0.003)
add_tone(7.62, 0.65, 2093.0, db(-29), 0.24, -0.15, ((1.0, 1.0), (2.0, 0.16)), attack=0.003)
for i, t in enumerate((8.05, 8.25, 8.45)):
    tick(t, 1318.5 + 130.0 * i, -31.0, 0.2)

# ── 10.00–14.00 s — "Since 1.0" release rail: pop + eight version ticks
add_tone(10.00, 0.22, 440.0, db(-27), 0.06, -0.1, ((1.0, 1.0), (2.0, 0.25)), attack=0.003)
for i in range(8):
    tick(10.30 + 0.34 * i, 1174.7 + 110.0 * (i % 5), -31.0, -0.45 + 0.13 * i)

# ── 14.00–18.00 s — Four themes: switch click + airy swish on each bar, land at 18.0
for i in range(4):
    t = 14.0 + i
    add_tone(t, 0.12, 880.0 + 110.0 * i, db(-27), 0.025, -0.2 + 0.13 * i, ((1.0, 1.0), (2.4, 0.3), (3.9, 0.12)), attack=0.001)
    add_noise(t + 0.04, 0.32, db(-37), 0.18, 700.0, 3400.0, 0.1, attack=0.08, sweep=1.2)
# 18.00 detail-level switch: soft pop
add_tone(18.00, 0.20, 523.25, db(-27), 0.05, 0.0, ((1.0, 1.0), (2.0, 0.22)), attack=0.002)

# ── 18.00–22.00 s — Detailed <-> Minimal: two toggles + swishes, three stat ticks
add_tone(18.45, 0.11, 988.0, db(-27), 0.02, -0.15, ((1.0, 1.0), (2.4, 0.3)), attack=0.001)
add_noise(18.48, 0.26, db(-38), 0.12, 800.0, 3600.0, -0.1, attack=0.06, sweep=1.1)
add_tone(19.95, 0.12, 1174.7, db(-27), 0.022, 0.15, ((1.0, 1.0), (2.4, 0.3)), attack=0.001)
add_noise(19.98, 0.26, db(-38), 0.12, 900.0, 4200.0, 0.1, attack=0.06, sweep=1.3)
for i, t in enumerate((20.55, 20.78, 21.01)):
    tick(t, 1318.5 + 120.0 * i, -31.0, -0.3 + 0.3 * i)

# ── 22.00–26.00 s — Sensors + fans: pop, expand click, four fan preset clicks, air, ready chime
add_noise(21.98, 0.14, db(-35), 0.045, 700.0, 4200.0, 0.0, sweep=1.3)
add_tone(22.00, 0.18, 523.25, db(-28), 0.05, 0.0, ((1.0, 1.0), (2.0, 0.2)), attack=0.002)
add_tone(22.40, 0.10, 740.0, db(-29), 0.02, -0.2, ((1.0, 1.0), (2.2, 0.3)), attack=0.001)
for i in range(4):
    t = 22.75 + 0.5 * i
    add_tone(t, 0.09, 880.0, db(-26), 0.018, -0.1 + 0.1 * (i % 3), ((1.0, 1.0), (2.4, 0.35), (3.9, 0.15)), attack=0.001)
    add_noise(t, 0.03, db(-37), 0.006, 1800.0, 6500.0, -0.1)
add_noise(24.35, 0.50, db(-34), 0.32, 500.0, 2500.0, 0.15, attack=0.16, sweep=1.6)
add_tone(25.20, 0.40, 1568.0, db(-29), 0.14, 0.1, ((1.0, 1.0), (2.0, 0.2)), attack=0.003)

# ── 26.00–30.00 s — Battery report + Power: slide, pop, meter ticks, UPS chip, stat pops
add_noise(25.94, 0.20, db(-35), 0.06, 600.0, 4200.0, -0.2, sweep=1.3)
add_tone(26.06, 0.22, 659.25, db(-27), 0.06, -0.05, ((1.0, 1.0), (2.0, 0.22)), attack=0.003)
for i, t in enumerate((26.95, 27.15, 27.35)):
    tick(t, 1174.7 + 140.0 * i, -32.0, -0.25 + 0.25 * i)
add_tone(28.40, 0.14, 1318.5, db(-29), 0.04, 0.25, ((1.0, 1.0), (2.0, 0.2)), attack=0.002)
for i, t in enumerate((28.90, 29.10, 29.30)):
    add_tone(t, 0.16, 392.0 + 98.0 * i, db(-26), 0.05, -0.3 + 0.3 * i, ((1.0, 1.0), (2.0, 0.25)), attack=0.002)
    add_noise(t, 0.03, db(-40), 0.008, 1800.0, 5500.0, -0.3 + 0.3 * i)

# ── 30.00–34.00 s — Disk + Network: two panel pops, NVMe ticks, three interface ticks
add_tone(30.00, 0.16, 523.25, db(-28), 0.045, -0.3, ((1.0, 1.0), (2.0, 0.2)), attack=0.002)
add_tone(30.08, 0.16, 659.25, db(-28), 0.045, 0.3, ((1.0, 1.0), (2.0, 0.2)), attack=0.002)
add_noise(30.02, 0.10, db(-38), 0.03, 1200.0, 5200.0, 0.0, sweep=1.2)
for i, t in enumerate((31.00, 31.18)):
    tick(t, 1760.0, -31.0, -0.3)
for i, t in enumerate((32.00, 32.18, 32.36)):
    tick(t, 1318.5 + 110.0 * i, -32.0, 0.3)

# ── 34.00–38.00 s — Rules: click, alert rise, notification slide + two-note chime, toggle
tick(34.00, 880.0, -30.0, 0.15)
add_noise(34.45, 0.50, db(-37), 0.30, 500.0, 3000.0, -0.1, attack=0.18, sweep=1.5)
add_noise(35.44, 0.12, db(-36), 0.035, 1200.0, 6000.0, 0.5, sweep=0.6)
add_tone(35.50, 0.55, 1760.0, db(-22), 0.22, 0.35, ((1.0, 1.0), (2.0, 0.22), (3.0, 0.08)), attack=0.003)
add_tone(35.62, 0.75, 2637.0, db(-21), 0.30, 0.35, ((1.0, 1.0), (2.0, 0.18), (3.0, 0.06)), attack=0.003)
add_tone(37.00, 0.10, 740.0, db(-29), 0.02, -0.2, ((1.0, 1.0), (2.2, 0.3)), attack=0.001)
tick(37.25, 1318.5, -32.0, 0.0)

# ── 38.00–42.00 s — 13-panel wall: whoosh, glass bell, ascending sparkle run
add_noise(37.94, 0.30, db(-33), 0.10, 700.0, 5200.0, 0.0, attack=0.06, sweep=1.5)
add_tone(38.00, 1.0, 1568.0, db(-24), 0.34, -0.1, ((1.0, 1.0), (2.0, 0.25), (3.0, 0.08)), attack=0.003)
add_tone(38.00, 1.0, 2093.0, db(-28), 0.28, 0.2, ((1.0, 1.0), (2.0, 0.15)), attack=0.003)
for i in range(8):
    f = (1046.5, 1174.7, 1318.5, 1568.0, 1760.0, 2093.0, 2637.0, 3136.0)[i]
    add_tone(38.14 + 0.055 * i, 0.45, f, db(-32), 0.12, -0.45 + 0.13 * i, ((1.0, 1.0), (2.0, 0.12)), attack=0.002)
for i in range(4):
    tick(40.00 + 0.25 * i, 1568.0 + 120.0 * (i % 2), -34.0, -0.2 + 0.13 * i)

# ── 42.00–46.00 s — Liquid Glass / native: deep glass bell, four chip ticks, shimmer
add_tone(42.00, 1.1, 1174.7, db(-25), 0.40, -0.1, ((1.0, 1.0), (2.0, 0.22), (3.0, 0.07)), attack=0.004)
add_tone(42.00, 1.1, 1760.0, db(-29), 0.34, 0.2, ((1.0, 1.0), (2.0, 0.15)), attack=0.004)
for i, t in enumerate((42.50, 42.70, 42.90, 43.10)):
    tick(t, 1318.5 + 110.0 * i, -31.0, -0.3 + 0.2 * i)
add_noise(43.50, 0.70, db(-40), 0.40, 2400.0, 7000.0, 0.0, attack=0.20, sweep=0.7)

# ── 46.00–50.00 s — Written in Blood: impact, benchmark ticks, four stat pops, test chips
add_noise(45.98, 0.20, db(-33), 0.06, 500.0, 3600.0, 0.0, sweep=1.2)
add_tone(46.00, 0.30, 392.0, db(-24), 0.08, 0.0, ((1.0, 1.0), (2.0, 0.25)), attack=0.003)
for i, t in enumerate((46.40, 46.60, 46.80, 47.00)):
    tick(t, 1174.7 + 110.0 * i, -31.0, -0.3 + 0.2 * i)
for i, t in enumerate((47.20, 47.35, 47.50, 47.65)):
    add_tone(t, 0.16, 440.0 + 82.0 * i, db(-26), 0.05, -0.3 + 0.2 * i, ((1.0, 1.0), (2.0, 0.25)), attack=0.002)
for i, t in enumerate((48.00, 48.12, 48.24, 48.36)):
    tick(t, 1318.5 + 130.0 * (i % 3), -33.0, -0.2 + 0.13 * i)
add_tone(49.20, 0.60, 2093.0, db(-31), 0.22, 0.15, ((1.0, 1.0), (2.0, 0.12)), attack=0.003)

# ── 50.00–54.00 s — Free: warm pop, sparkle arpeggio (C7 E7 G7 C8), chip ticks
add_tone(50.00, 0.24, 523.25, db(-27), 0.07, 0.0, ((1.0, 1.0), (2.0, 0.25)), attack=0.003)
for i, f in enumerate((2093.0, 2637.0, 3136.0, 4186.0)):
    add_tone(50.12 + 0.07 * i, 0.8, f, db(-27), 0.22, -0.4 + 0.27 * i, ((1.0, 1.0), (2.0, 0.12)), attack=0.003)
for i, t in enumerate((51.00, 51.25, 51.50, 51.75, 52.00, 52.25)):
    tick(t, 1318.5 + 100.0 * (i % 4), -33.0, -0.35 + 0.14 * i)

# ── 54.00–60.00 s — finale: final ping chord at 54.0, URL tick 56.0, last sparkle
add_tone(54.00, 1.8, 1046.5, db(-22), 0.55, 0.0, ((1.0, 1.0), (2.0, 0.2), (3.0, 0.07)), attack=0.003)
add_tone(54.00, 1.8, 1568.0, db(-25), 0.48, -0.2, ((1.0, 1.0), (2.0, 0.15)), attack=0.003)
add_tone(54.02, 1.5, 2093.0, db(-28), 0.40, 0.25, ((1.0, 1.0),), attack=0.003)
add_tone(56.00, 0.16, 1568.0, db(-32), 0.045, 0.1, ((1.0, 1.0), (2.0, 0.2)), attack=0.002)
add_tone(58.50, 0.8, 2637.0, db(-33), 0.26, -0.15, ((1.0, 1.0),), attack=0.004)

# ---------------------------------------------------------------- gain, soft limit, write
gain = db(float(sys.argv[1]) if len(sys.argv) > 1 else 0.0)
ceil = 0.891  # -1.0 dBTP sample ceiling safety
def limit(x):
    y = x * gain
    a = abs(y)
    if a <= 0.80: return y
    t = 0.80 + 0.09 * math.tanh((a - 0.80) / 0.09) if a < 0.89 else 0.89
    return t if y > 0 else -t
res = array.array("h")
for i in range(N):
    l = max(-0.89, min(0.89, limit(mix[i])))
    r = max(-0.89, min(0.89, limit(mixr[i])))
    res.append(int(max(-32768, min(32767, round(l * 32767.0)))))
    res.append(int(max(-32768, min(32767, round(r * 32767.0)))))
w = wave.open(OUT, "wb"); w.setnchannels(2); w.setsampwidth(2); w.setframerate(SR); w.writeframes(res.tobytes()); w.close()
raw_peak = max(max(abs(x) for x in mix), max(abs(x) for x in mixr))
print(f"wrote {OUT}: {N / SR:.3f} s, raw peak before gain {20 * math.log10(raw_peak):.2f} dBFS, gain {20 * math.log10(gain):.2f} dB")
