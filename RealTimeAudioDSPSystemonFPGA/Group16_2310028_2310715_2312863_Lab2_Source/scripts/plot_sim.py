# -*- coding: utf-8 -*-
"""Hinh cho bao cao, ve tu ket qua mo phong RTL trong sim/out
(ngo ra cua ban gap; ngo ra ban goc giong het, xem cot
y_fb / y_ff). Ghi ra results/sim_*.png.
    python scripts/plot_sim.py"""
import os
import numpy as np
import matplotlib
matplotlib.use("Agg")
import matplotlib.pyplot as plt

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT, RES = os.path.join(ROOT, "sim", "out"), os.path.join(ROOT, "results")
FS = 48000
C_IN, C_FIR, C_IIR = "#9a9890", "#2a78d6", "#eb6834"       # vao mau xam, FIR xanh duong, IIR cam
INK, GRID = "#33322e", "#e4e2dc"
plt.rcParams.update({"font.size": 10, "axes.edgecolor": "#b9b7ae", "axes.labelcolor": INK,
                     "xtick.color": INK, "ytick.color": INK, "axes.grid": True, "grid.color": GRID,
                     "grid.linewidth": 0.8, "axes.spines.top": False, "axes.spines.right": False,
                     "legend.frameon": False, "lines.linewidth": 1.6, "figure.dpi": 150})


def load(vec):
    f = np.loadtxt(os.path.join(OUT, vec + "_rtl_fir.txt"), dtype=np.int64)
    i = np.loadtxt(os.path.join(OUT, vec + "_rtl_iir.txt"), dtype=np.int64)
    n = min(len(f), len(i))
    assert np.array_equal(f[:, 2], f[:, 3]), "FIR baseline and folded differ"
    return f[:n, 1], f[:n, 3], i[:n, 1]                   # x, FIR gap, IIR gap


def spectrum_db(x, nfft=4096):
    """Pho bien do trung binh (cua so Hann), tinh theo dBFS cua sine toan thang."""
    w = np.hanning(nfft)
    segs = [x[k:k + nfft] for k in range(0, len(x) - nfft + 1, nfft // 2)]
    mag = np.mean([np.abs(np.fft.rfft(s * w)) for s in segs], axis=0)
    return np.fft.rfftfreq(nfft, 1 / FS), 20 * np.log10(2 * mag / np.sum(w) / 32768 + 1e-9)


def finish(fig, name):
    fig.tight_layout()
    fig.savefig(os.path.join(RES, name))
    plt.close(fig)
    print("wrote results/" + name)


# 1. sine 1 kHz + tone 5 kHz: dang song va pho
x, yf, yi = load("sine1k_tone5k")
fig, (a1, a2) = plt.subplots(2, 1, figsize=(8, 6.2))
t0 = 2400; seg = slice(t0, t0 + 144)                      # 3 ms sau qua trinh qua do
tm = (np.arange(len(x)) / FS * 1000)[seg]
a1.plot(tm, x[seg], color=C_IN, label="Vào: sin 1 kHz + nhiễu 5 kHz")
a1.plot(tm, yf[seg], color=C_FIR, label="Ra FIR (gập)")
a1.plot(tm, yi[seg], color=C_IIR, label="Ra IIR (gập)")
a1.set_xlabel("Thời gian (ms)"); a1.set_ylabel("Giá trị mẫu (16 bit)")
a1.set_title("Mô phỏng RTL: sóng sin có nhiễu qua bộ lọc", loc="left", color=INK)
a1.legend(loc="upper right", ncol=3, fontsize=8.5)
for sig, c, lab in ((x, C_IN, "Vào"), (yf, C_FIR, "Ra FIR"), (yi, C_IIR, "Ra IIR")):
    f, d = spectrum_db(sig[1200:].astype(float), 2048)
    a2.plot(f / 1000, d, color=c, label=lab)
a2.set_xlim(0, 24); a2.set_ylim(-120, 5)
a2.set_xlabel("Tần số (kHz)"); a2.set_ylabel("Biên độ (dBFS)")
a2.set_title("Phổ: tone 5 kHz bị loại, sin 1 kHz giữ nguyên", loc="left", color=INK)
a2.legend(loc="upper right", ncol=3, fontsize=8.5)
finish(fig, "sim_sine_tone5k.png")

# 2. dap ung tan so do tu dap ung xung cua RTL
x, yf, yi = load("impulse")
amp = x[0]
nf = 8192
f = np.fft.rfftfreq(nf, 1 / FS)
fig, ax = plt.subplots(figsize=(8, 4))
ax.plot(f / 1000, 20 * np.log10(np.abs(np.fft.rfft(yf / amp, nf)) + 1e-9), color=C_FIR, label="FIR 64 tap")
ax.plot(f / 1000, 20 * np.log10(np.abs(np.fft.rfft(yi / amp, nf)) + 1e-9), color=C_IIR,
        label="IIR Butterworth bậc 4")
ax.set_xlim(0, 24); ax.set_ylim(-100, 5)
ax.set_xlabel("Tần số (kHz)"); ax.set_ylabel("Độ lợi (dB)")
ax.set_title("Đáp ứng tần số đo từ đáp ứng xung của RTL", loc="left", color=INK)
ax.legend(loc="upper right")
finish(fig, "sim_freq_response_rtl.png")

# 3. dap ung xung va dap ung bac thang
fig, (a1, a2) = plt.subplots(1, 2, figsize=(9, 3.6))
n = np.arange(100)
a1.plot(n, yf[:100], color=C_FIR, label="FIR"); a1.plot(n, yi[:100], color=C_IIR, label="IIR")
a1.set_title("Đáp ứng xung (vào 32767 tại n = 0)", loc="left", color=INK)
a1.set_xlabel("Mẫu n"); a1.legend()
xs, yfs, yis = load("step")
n = np.arange(len(xs))
a2.plot(n, xs, color=C_IN, label="Vào"); a2.plot(n, yfs, color=C_FIR, label="FIR")
a2.plot(n, yis, color=C_IIR, label="IIR")
a2.set_title("Đáp ứng bậc thang", loc="left", color=INK)
a2.set_xlabel("Mẫu n"); a2.legend(loc="lower right")
finish(fig, "sim_impulse_step.png")

# 4. mau am thanh: pho vao / ra
x, yf, yi = load("audio_noisy")
fig, ax = plt.subplots(figsize=(8, 4))
for sig, c, lab in ((x, C_IN, "Vào: âm thanh + nhiễu trắng + tone 6 kHz"), (yf, C_FIR, "Ra FIR"),
                    (yi, C_IIR, "Ra IIR")):
    f, d = spectrum_db(sig.astype(float))
    ax.plot(f / 1000, d, color=c, label=lab, linewidth=1.3)
ax.set_xlim(0, 24); ax.set_ylim(-130, -10)
ax.set_xlabel("Tần số (kHz)"); ax.set_ylabel("Biên độ (dBFS)")
ax.set_title("Mẫu âm thanh 2 s qua bộ lọc (mô phỏng RTL)", loc="left", color=INK)
ax.legend(loc="upper right", fontsize=8.5)
finish(fig, "sim_audio_spectrum.png")
