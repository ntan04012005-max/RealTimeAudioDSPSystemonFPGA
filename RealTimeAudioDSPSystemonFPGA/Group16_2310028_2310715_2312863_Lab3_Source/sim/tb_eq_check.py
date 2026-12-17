# -*- coding: utf-8 -*-
"""So file out/top_frames.txt do tb_eq_top ghi ra voi mo hinh khop tung bit (scripts/design_eq.py).
Cac cot: canh  x  cach_chinh  codec_trai  codec_phai  LEDR
cach_chinh = {bypass, 2'b00, hr12, gb[3:0], gm[3:0], gt[3:0]}, lay tai luc equalizer bat dau tinh."""
import os
import sys
import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(HERE, "..", "scripts"))
import design_eq as de

rows = np.loadtxt(os.path.join(HERE, "out", "top_frames.txt"), dtype=np.int64)
scene, x, st, led = rows[:, 0], rows[:, 1], rows[:, 2], rows[:, 5]
CL, CR = rows[:, 3] >> 8, rows[:, 4] >> 8                     # tu cua codec (24 bit) -> 16 bit
byp = (st >> 15) & 1
hr = (st >> 12) & 1
gb, gm, gt = (st >> 8) & 15, (st >> 4) & 15, st & 15

# tu ra cua khung k la ket qua cua ngo vao khung k-1
prev = lambda a: np.concatenate([[0], a[:-1]])

ok = True
lr = np.array_equal(CL, CR)
print(f"codec left == right in every frame: {lr}")
ok &= lr

# equalizer chay o moi khung (ke ca khi bypass), nen mo hinh cung chay tren toan bo file ghi
settings = list(zip(hr.tolist(), gb.tolist(), gm.tolist(), gt.tolist()))
clip = []
y_eq = prev(de.eq_model(x, None, settings=settings, clip_out=clip))
y_byp = prev(np.where(hr == 1, x >> 2, x >> 1))
expect = np.where(prev(byp) == 1, y_byp, y_eq)
xin = prev(x)


def tone_db(sig, f):
    n = len(sig); t = np.arange(n) / 48000
    return 20 * np.log10(2 * abs(np.sum(sig * np.exp(-2j * np.pi * f * t))) / n / 32767 + 1e-12)


NAMES = {1: "Line-in, flat", 2: "bass +12 dB", 3: "mid -12 dB", 4: "treble +12 dB",
         5: "bypass", 6: "tones, all -6 dB, hr12"}
ref = {}
for s in range(1, 7):
    idx = np.where(scene == s)[0]
    err = int(np.max(np.abs(CR[idx] - expect[idx])))
    g = [f"{de.GAINS_DB[v]:+d}" for v in (gb[idx[0]], gm[idx[0]], gt[idx[0]])]
    print(f"scene {s} {NAMES[s]:24s}: {len(idx)} frames, gains {'/'.join(g)} dB, hr12={hr[idx[0]]}, "
          f"bypass={byp[idx[0]]}, max |out - model| = {err}")
    ok &= (err == 0)
    line = []
    for f in (100, 1000, 10000):
        di, do = tone_db(xin[idx], f), tone_db(CR[idx], f)
        line.append(f"{f:5d} Hz {di:6.1f} -> {do:6.1f} dBFS ({do - di:+5.1f} dB)")
    print("      " + " | ".join(line))

# muc thay doi mong muon cua tung tone so voi canh 1 (phang): +12 / -12 / +12 dB, chi o dung dai cua no
d = lambda s, f: tone_db(CR[scene == s], f) - tone_db(CR[scene == 1], f)
checks = [(2, 100, 12), (2, 1000, 0), (2, 10000, 0), (3, 100, 0), (3, 1000, -12), (3, 10000, 0),
          (4, 100, 0), (4, 1000, 0), (4, 10000, 12)]
print("change of each tone versus scene 1:")
for s, f, want in checks:
    got = d(s, f)
    good = abs(got - want) < 1.0
    ok &= good
    print(f"   scene {s} {f:5d} Hz: {got:+6.2f} dB (expected {want:+d})  {'ok' if good else 'WRONG'}")

nclip = int(np.sum(np.array(clip)[(scene >= 1) & (byp == 0)]))
print(f"model clip samples in the logged scenes: {nclip}; LEDR[6] lit in {int(np.sum((led >> 6) & 1))} frames")
print("RESULT tb_eq_check", "PASS" if ok else "FAIL")
