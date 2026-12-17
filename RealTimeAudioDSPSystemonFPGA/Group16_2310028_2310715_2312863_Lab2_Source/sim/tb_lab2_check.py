# -*- coding: utf-8 -*-
"""Kiem tra file out/top_frames.txt do tb_lab2_top ghi voi mo hinh chinh xac tung bit."""
import os
import sys
import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(HERE, "..", "scripts"))
import importlib.util
spec = importlib.util.spec_from_file_location("df", os.path.join(HERE, "..", "scripts", "design_filters_model.py"))
df = importlib.util.module_from_spec(spec); spec.loader.exec_module(df)

rows = np.loadtxt(os.path.join(HERE, "out", "top_frames.txt"), dtype=np.int64)
scene, L = rows[:, 0], rows[:, 1]                                # L = tin hieu vao bo loc x (16 bit)
# tu ngo ra cua khung k la ket qua cua mau vao thuoc khung k-1
prev = lambda a: np.concatenate([[0], a[:-1]])
CL, R = rows[:, 2] >> 8, rows[:, 3] >> 8                         # tu kenh trai / phai cua codec -> 16 bit
print(f"codec left == right in every frame: {np.array_equal(CL, R)}")
ok_lr = np.array_equal(CL, R)
ok = bool(ok_lr)


def tone_db(x, f, ref):
    n = len(x); t = np.arange(n) / 48000
    a = 2 * abs(np.sum(x * np.exp(-2j * np.pi * f * t))) / n
    return 20 * np.log10(a / ref + 1e-12), a


fir_all = prev(df.fir_model(L))
iir_all = prev(df.iir_model(L))
Lp = prev(L)
for s, name, model in ((1, "FIR folded", fir_all), (2, "IIR folded", iir_all), (3, "FIR baseline", fir_all)):
    idx = np.where(scene == s)[0]
    err = np.max(np.abs(R[idx] - model[idx]))
    print(f"scene {s} {name:13s}: {len(idx)} frames, max |R - model(L)| = {err}")
    ok &= (err == 0)
    li, ri = Lp[idx], R[idx]
    for f in (1000, 5000):
        dl, al = tone_db(li, f, 32767); dr, ar = tone_db(ri, f, 32767)
        print(f"      {f:5d} Hz: input {dl:7.1f} dBFS   output {dr:7.1f} dBFS   change {dr - dl:7.1f} dB")

idx = np.where(scene == 4)[0]
err4 = np.max(np.abs(R[idx] - iir_all[idx]))
print(f"scene 4 Line-in IIR : {len(idx)} frames, max |R - model(L)| = {err4}")
ok &= (err4 == 0)
d6 = tone_db(R[idx], 6000, 32767)[0]; i6 = tone_db(Lp[idx], 6000, 32767)[0]
print(f"      6 kHz: input {i6:.1f} dBFS -> output {d6:.1f} dBFS (attenuation {i6 - d6:.1f} dB)")
ok &= (i6 - d6 > 40)

idx = np.where(scene == 5)[0]
print(f"scene 5 bypass: {len(idx)} frames, output == input: {np.array_equal(Lp[idx], R[idx])}")
ok &= np.array_equal(Lp[idx], R[idx])
print("RESULT top-level check", "PASS" if ok else "FAIL")
