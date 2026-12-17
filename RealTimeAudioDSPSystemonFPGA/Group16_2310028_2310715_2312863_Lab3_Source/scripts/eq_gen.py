# -*- coding: utf-8 -*-
"""Sinh moi thu ma RTL va cac testbench can, dua tren design_eq.py:
    rtl/eq_coefs.vh                      ROM he so (45 he so biquad) va ROM gain (9 muc)
    sim/vectors/<ten>_x.hex              mau vao 16 bit
    sim/vectors/<ten>_s.hex              cach chinh cua tung mau {hr12, idx_bass, idx_mid, idx_treble} (4 chu so hex)
    sim/vectors/<ten>_y.hex              ngo ra 16 bit mong muon, tinh bang mo hinh khop tung bit
    sim/vectors/<ten>_c.hex              co clip mong muon cua tung mau
    sim/vectors/list.txt                 ten va do dai cua tung vector
    demo_audio/eq_test_track_*.wav       nhac thu co du bass / mid / treble ro rang
Muc gain: 0..8 = -12, -9, -6, -3, 0, +3, +6, +9, +12 dB (4 = 0 dB).
    python scripts/eq_gen.py
"""
import os
import sys
import wave
import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import design_eq as D

ROOT = os.path.dirname(HERE)
RTL, VEC, AUD = (os.path.join(ROOT, d) for d in ("rtl", os.path.join("sim", "vectors"), "demo_audio"))
for d in (RTL, VEC, AUD):
    os.makedirs(d, exist_ok=True)
FS = D.FS
rng = np.random.default_rng(7)

# ---------------------------------------------------------------- ROM he so / ROM gain cho RTL
with open(os.path.join(RTL, "eq_coefs.vh"), "w") as f:
    f.write("// TU DONG SINH boi scripts/eq_gen.py - khong sua tay.\n")
    f.write(f"// Equalizer 3 dai, Linkwitz-Riley bac 4 tai {D.F1:.0f} Hz va {D.F2:.0f} Hz, fs {FS} Hz.\n")
    f.write(f"// eq_coef(5*s + k): khau s = 0..8, k: 0 b0, 1 b1, 2 b2, 3 -a1, 4 -a2; Q2.{D.CF} ({D.CW} bit)\n")
    f.write(f"function signed [{D.CW - 1}:0] eq_coef(input integer i);\n    case (i)\n")
    for s, ((name, _, _, _), q) in enumerate(zip(D.NET, D.QSECS)):
        for k, c in enumerate(q):
            f.write(f"        {5 * s + k}: eq_coef = {'-' if c < 0 else ''}{D.CW}'sd{abs(c)};   // {name} {['b0', 'b1', 'b2', '-a1', '-a2'][k]}\n")
    f.write(f"        default: eq_coef = {D.CW}'sd0;\n    endcase\nendfunction\n\n")
    f.write(f"// eq_gain(idx): idx 0..8 = -12 .. +12 dB, moi nac 3 dB; khong dau Q{D.GW - D.GF}.{D.GF} ({D.GW} bit)\n")
    f.write(f"function [{D.GW - 1}:0] eq_gain(input integer i);\n    case (i)\n")
    for i, (db, g) in enumerate(zip(D.GAINS_DB, D.GAIN_Q)):
        f.write(f"        {i}: eq_gain = {D.GW}'d{g};   // {db:+d} dB\n")
    f.write(f"        default: eq_gain = {D.GW}'d{D.GAIN_Q[4]};\n    endcase\nendfunction\n")


# ---------------------------------------------------------------- tin hieu thu
def to16(v):
    return np.clip(np.round(np.asarray(v) * 32767), -32768, 32767).astype(np.int64)


def music(seconds):
    """trong kick + tieng bass (dai bass), hop am (dai mid), hi-hat (dai treble)"""
    n = int(seconds * FS); t = np.arange(n) / FS
    out = np.zeros(n)
    beat = 0.5
    for t0 in np.arange(0, seconds, beat):                            # trong kick: giam dan ve 55 Hz, 0.15 s
        i0 = int(t0 * FS); m = min(n - i0, int(0.25 * FS)); tt = np.arange(m) / FS
        out[i0:i0 + m] += 0.55 * np.sin(2 * np.pi * (55 + 60 * np.exp(-tt / 0.02)) * tt) * np.exp(-tt / 0.12)
    notes = [55.0, 55.0, 73.4, 65.4]                                   # tieng bass (A1, A1, D2, C2)
    for j, t0 in enumerate(np.arange(0, seconds, 1.0)):
        i0 = int(t0 * FS); m = min(n - i0, FS); tt = np.arange(m) / FS; f0 = notes[j % 4]
        out[i0:i0 + m] += 0.18 * sum(np.sin(2 * np.pi * h * f0 * tt) / h for h in (1, 2, 3)) * np.exp(-tt / 0.6)
    chords = [(440, 554.4, 659.3), (587.3, 740, 880), (523.3, 659.3, 784), (493.9, 622.3, 740)]
    for j, t0 in enumerate(np.arange(0, seconds, 1.0)):               # hop am dai mid, kem vai hai
        i0 = int(t0 * FS); m = min(n - i0, FS); tt = np.arange(m) / FS
        for f0 in chords[j % 4]:
            out[i0:i0 + m] += 0.06 * sum(np.sin(2 * np.pi * h * f0 * tt) / h for h in (1, 2, 3)) * np.exp(-tt / 0.8)
    noise = rng.standard_normal(n)
    hiss = np.diff(np.diff(noise, prepend=0), prepend=0)                # sai phan bac 2: chu yeu tren 5 kHz
    for t0 in np.arange(0.125, seconds, 0.25):                         # hi-hat moi 1/8 not
        i0 = int(t0 * FS); m = min(n - i0, int(0.06 * FS)); tt = np.arange(m) / FS
        out[i0:i0 + m] += 0.07 * hiss[i0:i0 + m] * np.exp(-tt / 0.02)
    return out / np.max(np.abs(out)) * 0.7


S = lambda hr, b, m, t: (hr, b, m, t)
FLAT = S(0, 4, 4, 4)
vectors = {}                                                           # ten: (x, cach chinh)

imp = np.zeros(2048, dtype=np.int64); imp[0] = 16384
for name, st in (("impulse_flat", FLAT), ("impulse_bass_p12", S(0, 8, 4, 4)),
                 ("impulse_mid_m12", S(0, 4, 0, 4)), ("impulse_treble_p12", S(0, 4, 4, 8))):
    vectors[name] = (imp, [st] * len(imp))

seg = 4800
t = np.arange(7 * seg) / FS
tones = to16(0.25 * (np.sin(2 * np.pi * 100 * t) + np.sin(2 * np.pi * 1000 * t) + np.sin(2 * np.pi * 10000 * t)))
sched = [FLAT, S(0, 8, 4, 4), S(0, 0, 4, 4), S(0, 4, 8, 4), S(0, 4, 0, 4), S(0, 4, 4, 8), S(0, 4, 4, 0)]
vectors["tones3"] = (tones, [st for st in sched for _ in range(seg)])

tc = np.arange(FS) / FS
k = np.log(20000 / 20)
chirp = to16(0.5 * np.sin(2 * np.pi * 20 * (np.exp(k * tc) - 1) / k))
vectors["chirp_log"] = (chirp, [S(0, 6, 2, 6)] * len(chirp))

ts = np.arange(4800) / FS
sq = np.where(np.sin(2 * np.pi * 100 * ts) >= 0, 32767, -32768).astype(np.int64)
vectors["fullscale_boost"] = (sq, [S(0, 8, 8, 8)] * 2400 + [S(1, 8, 8, 8)] * 2400)

mus = to16(music(2.0))
q = len(mus) // 4
vectors["music"] = (mus, [FLAT] * q + [S(0, 8, 4, 4)] * q + [S(0, 4, 0, 4)] * q + [S(0, 4, 4, 8)] * (len(mus) - 3 * q))

rnd_x = to16(0.5 * rng.uniform(-1, 1, 9600))
rnd_s = []
for _ in range(9600 // 64):
    st = (int(rng.integers(0, 2)), int(rng.integers(0, 9)), int(rng.integers(0, 9)), int(rng.integers(0, 9)))
    rnd_s += [st] * 64
vectors["random_settings"] = (rnd_x, rnd_s)


def hexw(path, vals):
    with open(path, "w") as f:
        for v in vals:
            f.write(f"{int(v) & 0xFFFF:04X}\n")


with open(os.path.join(VEC, "list.txt"), "w") as lst:
    for name, (x, st) in vectors.items():
        clip = []
        y = D.eq_model(x, None, settings=st, clip_out=clip)
        hexw(os.path.join(VEC, name + "_x.hex"), x)
        hexw(os.path.join(VEC, name + "_s.hex"), [(a << 12) | (b << 8) | (c << 4) | d for a, b, c, d in st])
        hexw(os.path.join(VEC, name + "_y.hex"), y)
        hexw(os.path.join(VEC, name + "_c.hex"), clip)
        lst.write(f"{name} {len(x)}\n")
        print(f"{name:20s} {len(x):6d} samples, clipped {sum(clip)}")


# ---------------------------------------------------------------- file am thanh de nghe / demo tren kit
def wav(path, v):
    with wave.open(path, "wb") as w:
        w.setnchannels(1); w.setsampwidth(2); w.setframerate(FS)
        w.writeframes(np.asarray(v, dtype=np.int16).tobytes())


track = to16(music(30.0))
wav(os.path.join(AUD, "eq_test_track_30s.wav"), track)
wav(os.path.join(AUD, "eq_test_track_2s.wav"), mus)
print("wrote rtl/eq_coefs.vh, sim/vectors/*, demo_audio/eq_test_track_*.wav")
