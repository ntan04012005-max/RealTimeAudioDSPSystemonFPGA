# -*- coding: utf-8 -*-
"""Ve cac hinh do tu ket qua mo phong RTL (sim/out/*.txt do run_eq.do va run_top.do tao ra):
   results/rtl_freq.png     dap ung tan so cua eq_core, tinh tu dap ung xung, so voi thiet ke
   results/rtl_tones3.png   dua vao 100 Hz + 1 kHz + 10 kHz, 7 cach chinh gain: dang song ra va muc tung tone
   results/rtl_music.png    pho cua ban nhac thu qua eq_core voi 4 cach chinh
   results/rtl_system.png   toan he thong (eq_top + mo hinh codec): vao / ra cua tung canh"""
import os
import sys
import numpy as np
import matplotlib
matplotlib.use("Agg")
import matplotlib.pyplot as plt

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import design_eq as de

ROOT = os.path.dirname(HERE)
OUT = os.path.join(ROOT, "sim", "out")
RES = os.path.join(ROOT, "results")
FS = de.FS
C = {"bass": "#2a78d6", "mid": "#1baf7a", "treble": "#eb6834", "in": "#a3a29c", "ink": "#33322e"}
plt.rcParams.update({"font.size": 10, "axes.grid": True, "grid.color": "#e4e2dc", "axes.spines.top": False,
                     "axes.spines.right": False, "legend.frameon": False, "figure.dpi": 150})


def load(name):
    """doc cac cot cnt, x, y, clip cua mot lan chay eq_core"""
    return np.loadtxt(os.path.join(OUT, f"{name}_rtl.txt"), dtype=np.int64)


def db(v):
    return 20 * np.log10(np.abs(v) + 1e-12)


def tone_db(sig, f):
    n = len(sig); t = np.arange(n) / FS
    return db(2 * np.sum(sig * np.exp(-2j * np.pi * f * t)) / n / 32767)


# ---------------------------------------------------------------- 1. dap ung tan so tinh tu dap ung xung
f = np.logspace(np.log10(20), np.log10(20000), 600)
hb = de.band_resp(f, de.SECS)
fig, ax = plt.subplots(figsize=(9, 4.4))
cases = [("impulse_bass_p12", (12, 0, 0), C["bass"], "bass +12 dB"), ("impulse_mid_m12", (0, -12, 0), C["mid"], "mid −12 dB"),
         ("impulse_treble_p12", (0, 0, 12), C["treble"], "treble +12 dB"), ("impulse_flat", (0, 0, 0), C["ink"], "tất cả 0 dB")]
print("frequency response measured on the RTL (impulse, 6 dB headroom removed):")
for name, g, col, lab in cases:
    r = load(name)
    imp = 16384
    H = np.fft.rfft(r[:, 2]) / imp * 2                    # x2: bu lai 6 dB headroom
    fr = np.fft.rfftfreq(len(r), 1 / FS)
    k = (fr >= 20)
    ax.semilogx(fr[k], db(H[k]), color=col, lw=2.0, label=f"RTL: {lab}")
    gl = [10 ** (v / 20) for v in g]
    Hd = gl[0] * hb["bass"] + gl[1] * hb["mid"] + gl[2] * hb["treble"]
    ax.semilogx(f, db(Hd), color="white", lw=0.9, ls=(0, (3, 2)))
    msg = []
    for ft in (100, 1000, 10000):
        i = np.argmin(np.abs(fr - ft))
        j = np.argmin(np.abs(f - ft))
        msg.append(f"{ft} Hz {db(H[i]):+6.2f} dB (design {db(Hd[j]):+6.2f})")
    print(f"   {lab:14s}: " + " | ".join(msg))
ax.plot([], [], color=C["ink"], lw=0.9, ls=(0, (3, 2)), label="thiết kế (Python, nét đứt trắng)")
ax.set_xlim(20, 20000); ax.set_ylim(-18, 16)
ax.axvline(de.F1, color="#999", lw=0.8); ax.axvline(de.F2, color="#999", lw=0.8)
ax.set_xlabel("Tần số (Hz)"); ax.set_ylabel("Độ lợi (dB)")
ax.set_title("Đáp ứng tần số đo trên RTL (FFT đáp ứng xung của eq_core)", loc="left")
ax.legend(loc="lower left", fontsize=8.5, ncol=2)
fig.tight_layout(); fig.savefig(os.path.join(RES, "rtl_freq.png")); plt.close(fig)

# ---------------------------------------------------------------- 2. ba tone, 7 cach chinh
r = load("tones3")
x, y = r[:, 1], r[:, 2]
seg = 4800
labels = ["phẳng", "bass +12", "bass −12", "mid +12", "mid −12", "treble +12", "treble −12"]
fig, ax = plt.subplots(2, 1, figsize=(11, 6.2), gridspec_kw={"height_ratios": [1.1, 1]})
t = np.arange(len(y)) / FS
ax[0].plot(t, x / 32768, color=C["in"], lw=0.4, label="vào x")
ax[0].plot(t, y / 32768, color=C["ink"], lw=0.4, label="ra y (RTL)")
for i, lab in enumerate(labels):
    ax[0].axvline(i * seg / FS, color="#999", lw=0.7)
    ax[0].text((i + 0.5) * seg / FS, 1.02, lab, ha="center", va="bottom", fontsize=8.5)
ax[0].set_xlim(0, len(y) / FS); ax[0].set_ylim(-1.05, 1.15)
ax[0].set_xlabel("Thời gian (s)"); ax[0].set_ylabel("Biên độ (FS)")
ax[0].legend(loc="lower right", fontsize=8.5, ncol=2)
w = 0.26
lv = np.zeros((7, 3))
for i in range(7):
    a = slice(i * seg + 1200, (i + 1) * seg)                # bo 25 ms dau (cho bo loc on dinh)
    for j, ft in enumerate((100, 1000, 10000)):
        lv[i, j] = tone_db(y[a], ft) - tone_db(x[a], ft)
for j, (ft, k) in enumerate(((100, "bass"), (1000, "mid"), (10000, "treble"))):
    ax[1].bar(np.arange(7) + (j - 1) * w, lv[:, j] + 30, bottom=-30, width=w - 0.02, color=C[k],
              label=f"tone {ft} Hz ({k})")
ax[1].set_xticks(range(7)); ax[1].set_xticklabels(labels)
ax[1].set_ylim(-30, 10); ax[1].set_ylabel("Ra so với vào (dB)")
ax[1].axhline(-6, color="#999", lw=0.8, ls="--")
ax[1].text(6.45, -5.5, "−6 dB = headroom", ha="right", fontsize=8)
ax[1].legend(loc="lower center", bbox_to_anchor=(0.5, 1.0), fontsize=8.5, ncol=3)
fig.suptitle("3 tone qua eq_core (RTL): mỗi nút chỉnh chỉ làm đổi tone thuộc dải của nó", x=0.01, ha="left", fontsize=11)
fig.tight_layout(); fig.savefig(os.path.join(RES, "rtl_tones3.png")); plt.close(fig)
print("tones3: output level minus input level (dB), columns 100 Hz / 1 kHz / 10 kHz")
for lab, v in zip(labels, lv):
    print(f"   {lab:11s} " + "  ".join(f"{u:+6.1f}" for u in v))

# ---------------------------------------------------------------- 3. pho cua ban nhac
# moi phan tu cua vector music co mot cach chinh rieng; cung doan do duoc cho chay qua mo hinh khop tung
# bit voi ca 3 gain = 0 dB, nen ti so hai pho chinh la phan thay doi do equalizer RTL tao ra.
r = load("music")
xm, y = r[:, 1], r[:, 2].astype(float)
yflat = de.eq_model(xm, (0, 0, 0)).astype(float)
q = len(y) // 4
N = 4096
win = np.hanning(N)
fr = np.fft.rfftfreq(N, 1 / FS)


def spec(sig):
    n = len(sig) // N
    return np.mean([np.abs(np.fft.rfft(sig[i * N:(i + 1) * N] * win)) ** 2 for i in range(n)], axis=0)


fig, ax = plt.subplots(figsize=(9, 4.4))
print("music: median change in each band (RTL output vs flat model, bins with energy):")
for i, (g, lab, col) in enumerate((((12, 0, 0), "bass +12 dB", C["bass"]), ((0, -12, 0), "mid −12 dB", C["mid"]),
                                    ((0, 0, 12), "treble +12 dB", C["treble"])), start=1):
    a0 = i * q + 2400                                     # bo 50 ms sau khi doi gain (cho bo loc on dinh)
    pr, pf = spec(y[a0:(i + 1) * q]), spec(yflat[a0:(i + 1) * q])
    keep = (pf > pf.max() * 1e-5) & (fr >= 30)            # chi giu cac tan so thap hon dinh toi da 50 dB
    ax.semilogx(fr[keep], 10 * np.log10(pr[keep] / pf[keep]), "o", ms=3.2, color=col, alpha=0.75, label=f"RTL: {lab}")
    gl = [10 ** (v / 20) for v in g]
    Hd = gl[0] * hb["bass"] + gl[1] * hb["mid"] + gl[2] * hb["treble"]
    ax.semilogx(f, db(Hd), color=col, lw=1.0)
    d = 10 * np.log10(pr[keep] / pf[keep]); fk = fr[keep]
    print(f"   {lab:14s}: <150 Hz {np.median(d[fk < 150]):+5.1f} | 500-2k {np.median(d[(fk > 500) & (fk < 2000)]):+5.1f}"
          f" | >7 kHz {np.median(d[fk > 7000]):+5.1f} dB")
ax.plot([], [], color=C["ink"], lw=1.0, label="thiết kế (đường liền)")
ax.set_xlim(30, 20000); ax.set_ylim(-16, 16)
ax.axvline(de.F1, color="#999", lw=0.8); ax.axvline(de.F2, color="#999", lw=0.8)
ax.set_xlabel("Tần số (Hz)"); ax.set_ylabel("Phổ ra / phổ lúc phẳng (dB)")
ax.set_title("Bản nhạc thử qua eq_core (RTL): mức thay đổi tại các tần số có trong bản nhạc", loc="left")
ax.legend(loc="lower left", fontsize=8.5, ncol=2)
fig.tight_layout(); fig.savefig(os.path.join(RES, "rtl_music.png")); plt.close(fig)

# ---------------------------------------------------------------- 4. toan he thong, theo tung canh
rows = np.loadtxt(os.path.join(OUT, "top_frames.txt"), dtype=np.int64)
scene, xs, out = rows[:, 0], rows[:, 1], rows[:, 4] >> 8
xs = np.concatenate([[0], xs[:-1]])                       # ngo ra cua khung k ung voi ngo vao cua khung k-1
names = ["1. Line-in, phẳng", "2. bass +12 dB", "3. mid −12 dB", "4. treble +12 dB", "5. bypass (SW9)",
         "6. tone nội, tất cả −6 dB, headroom 12 dB"]
fig, axs = plt.subplots(3, 2, figsize=(11, 7.2), sharey=True)
for s, a in zip(range(1, 7), axs.flat):
    idx = np.where(scene == s)[0][-480:]                    # 10 ms cuoi cua canh
    tt = np.arange(len(idx)) / FS * 1000
    a.plot(tt, xs[idx] / 32768, color=C["in"], lw=0.8, label="vào (Line-in / tone)")
    a.plot(tt, out[idx] / 32768, color=C["ink"], lw=1.0, label="ra DAC (RTL)")
    a.set_title(names[s - 1], loc="left", fontsize=9.5)
    a.set_ylim(-1, 1)
for a in axs[-1]:
    a.set_xlabel("Thời gian (ms)")
for a in axs[:, 0]:
    a.set_ylabel("Biên độ (FS)")
axs[0, 0].legend(loc="lower left", fontsize=8, ncol=2)
fig.suptitle("Mô phỏng toàn hệ thống eq_top + codec giả: 10 ms cuối của mỗi cảnh", x=0.01, ha="left", fontsize=11)
fig.tight_layout(); fig.savefig(os.path.join(RES, "rtl_system.png")); plt.close(fig)
print("figures written to results/: rtl_freq.png rtl_tones3.png rtl_music.png rtl_system.png")
