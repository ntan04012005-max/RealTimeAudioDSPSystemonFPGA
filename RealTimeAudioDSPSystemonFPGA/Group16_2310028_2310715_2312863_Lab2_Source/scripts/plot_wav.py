# -*- coding: utf-8 -*-
"""File WAV qua cac bo loc: mong muon (mo hinh Python, expected_after_*.wav) so voi
ModelSim (sim/out/wav_rtl.txt do tb_wav.v ghi), moi truong hop mot hinh.
Ghi ra results/wav_case_*.png va results/wav_spectrum.png.
    python scripts/plot_wav.py"""
import os
import wave
import numpy as np
import matplotlib
matplotlib.use("Agg")
import matplotlib.pyplot as plt

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
AUD, RES = os.path.join(ROOT, "demo_audio"), os.path.join(ROOT, "results")
FS = 48000
C_CLEAN, C_IN, C_EXP, C_RTL = "#1baf7a", "#9a9890", "#eb6834", "#2a78d6"
INK, GRID = "#33322e", "#e4e2dc"
plt.rcParams.update({"font.size": 9.5, "axes.grid": True, "grid.color": GRID, "axes.spines.top": False,
                     "axes.spines.right": False, "axes.edgecolor": "#b9b7ae", "legend.frameon": False,
                     "figure.dpi": 150, "lines.linewidth": 1.4})


def rw(name):
    with wave.open(os.path.join(AUD, name)) as w:
        return np.frombuffer(w.readframes(w.getnframes()), dtype=np.int16).astype(np.int64)


clean, noisy = rw("demo_clean_48k.wav"), rw("demo_noisy_48k.wav")
exp = {"FIR": rw("expected_after_fir.wav"), "IIR": rw("expected_after_iir.wav")}
d = np.loadtxt(os.path.join(ROOT, "sim", "out", "wav_rtl.txt"), dtype=np.int64)
assert np.array_equal(d[:, 1], noisy), "tb_wav input differs from the WAV file"
rtl = {("FIR", "gốc"): d[:, 2], ("FIR", "gập"): d[:, 3], ("IIR", "gốc"): d[:, 4], ("IIR", "gập"): d[:, 5]}

t_ms = np.arange(len(noisy)) / FS * 1000
z = slice(1600 * 48, 1610 * 48)                      # phong to 10 ms, cung doan voi anh ModelSim
files = {("FIR", "gốc"): "fir_goc", ("FIR", "gập"): "fir_gap", ("IIR", "gốc"): "iir_goc", ("IIR", "gập"): "iir_gap"}

for (filt, arch), y in rtl.items():
    e = exp[filt]
    diff = y - e
    fig, ax = plt.subplots(4, 1, figsize=(8.5, 8.2), sharex=True)
    ax[0].plot(t_ms[z], noisy[z], color=C_IN, label="WAV có nhiễu (vào bộ lọc)")
    ax[0].plot(t_ms[z], clean[z], color=C_CLEAN, label="âm thanh gốc sạch (tham chiếu)")
    ax[0].set_title("(a) Trước khi lọc", loc="left", color=INK)
    ax[1].plot(t_ms[z], e[z], color=C_EXP, label=f"{filt} mong muốn (mô hình Python)")
    ax[1].set_title("(b) Sau khi lọc: dạng sóng mong muốn", loc="left", color=INK)
    ax[2].plot(t_ms[z], y[z], color=C_RTL, label=f"{filt} {arch}: đầu ra RTL (ModelSim)")
    ax[2].plot(t_ms[z], e[z], color=C_EXP, linestyle=(0, (3, 3)), linewidth=1.2, label="mong muốn (đè lên để so)")
    ax[2].set_title("(c) Sau khi lọc: dạng sóng ModelSim", loc="left", color=INK)
    ax[3].plot(t_ms[z], diff[z], color=INK)
    ax[3].set_ylim(-2, 2)
    ax[3].set_title(f"(d) Hiệu RTL − mong muốn: bằng 0 tại cả {len(y)} mẫu "
                    f"(số mẫu khác = {np.count_nonzero(diff)})", loc="left", color=INK)
    for a in ax[:3]:
        a.set_ylim(-26000, 26000); a.legend(loc="upper right", fontsize=8, ncol=2)
        a.set_ylabel("mẫu 16 bit")
    ax[3].set_xlabel("Thời gian (ms) – đoạn 1600–1610 ms của file WAV 2 s")
    fig.suptitle(f"{filt} bản {arch}: file WAV trước và sau khi lọc", x=0.01, ha="left", color=INK, fontsize=11.5)
    fig.tight_layout()
    fig.savefig(os.path.join(RES, f"wav_case_{files[(filt, arch)]}.png")); plt.close(fig)
    print("wrote results/wav_case_" + files[(filt, arch)] + ".png")


def spec(x, nfft=4096):
    w = np.hanning(nfft)
    segs = [x[k:k + nfft] for k in range(0, len(x) - nfft + 1, nfft // 2)]
    m = np.mean([np.abs(np.fft.rfft(s * w)) for s in segs], axis=0)
    return np.fft.rfftfreq(nfft, 1 / FS) / 1000, 20 * np.log10(2 * m / np.sum(w) / 32768 + 1e-9)


fig, ax = plt.subplots(1, 2, figsize=(10, 3.8), sharey=True)
for a, filt in zip(ax, ("FIR", "IIR")):
    f, s = spec(noisy.astype(float)); a.plot(f, s, color=C_IN, label="vào (có nhiễu)")
    f, s = spec(exp[filt].astype(float)); a.plot(f, s, color=C_EXP, linewidth=2.6, label="mong muốn")
    f, s = spec(rtl[(filt, "gập")].astype(float)); a.plot(f, s, color=C_RTL, linewidth=1.0, label="ModelSim (gập)")
    a.set_title(f"Phổ – {filt}", loc="left", color=INK); a.set_xlabel("Tần số (kHz)")
    a.set_xlim(0, 24); a.set_ylim(-130, -10); a.legend(loc="upper right", fontsize=8)
ax[0].set_ylabel("dBFS")
fig.tight_layout(); fig.savefig(os.path.join(RES, "wav_spectrum.png")); plt.close(fig)
print("wrote results/wav_spectrum.png")
