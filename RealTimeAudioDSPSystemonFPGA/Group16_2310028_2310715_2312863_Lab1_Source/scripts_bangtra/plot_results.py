# -*- coding: utf-8 -*-
"""
Vẽ kết quả mô phỏng thành ảnh, đặt trong sim/out/plots/.

  scope_*.png        : "máy hiện sóng ảo" cho từng kịch bản của tb_top
                       (mẫu được giải mã từ đường I2S, đúng như chip WM8731 nhận)
  scope_overview.png : tất cả kịch bản trên một trang
  shaper.png         : 5 dạng sóng trong một chu kỳ (tb_wave_shaper)
  noise.png          : nhiễu trắng / nhiễu tone và phổ của chúng (tb_noise)

Chạy sau khi mô phỏng xong:  python scripts/plot_results.py
"""
import glob
import os
import re

import matplotlib
matplotlib.use("Agg")
import matplotlib.pyplot as plt
import numpy as np

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = os.path.join(ROOT, "sim", "out")
PLOTS = os.path.join(OUT, "plots")
FS = 48000.0
FULL24 = 2 ** 23

SCENARIOS = [
    ("sine_1k", "Sine 1 kHz (mặc định)"),
    ("square_1k", "Square 1 kHz, duty 50 %"),
    ("square_1k_duty25", "Square 1 kHz, duty 25 %"),
    ("triangle_1k", "Triangle 1 kHz"),
    ("sawtooth_1k", "Sawtooth 1 kHz"),
    ("sine_2k", "Sine 2 kHz (KEY3 với bước 1000 Hz)"),
    ("ecg_100", "ECG 100 nhịp/s"),
    ("sine_1k_white", "Sine 1 kHz + nhiễu trắng (5 kHz)"),
    ("sine_1k_tone5k", "Sine 1 kHz + nhiễu tone 5 kHz"),
    ("saturation", "Biên độ max + nhiễu max: bị cắt (clip), không lật dấu"),
]

SCOPE_BG = "#0d1a14"
SCOPE_GRID = "#2e4a3c"
TRACE = "#f2d33a"


def load(name):
    path = os.path.join(OUT, f"{name}.txt")
    if not os.path.exists(path):
        return None
    return np.loadtxt(path, comments="#")


def spectrum(x):
    """Phổ biên độ (dBFS) với cửa sổ Hann. x phải đã chuẩn hóa: full scale = 1."""
    n = len(x)
    w = np.hanning(n)
    X = np.abs(np.fft.rfft((x - np.mean(x)) * w)) / (np.sum(w) / 2)
    f = np.fft.rfftfreq(n, 1 / FS)
    return f, 20 * np.log10(np.maximum(X, 1e-9))


def peak_freq(x):
    """Tần số của vạch phổ lớn nhất (zero-padding + nội suy parabol)."""
    n = len(x)
    pad = 16 * n
    w = np.hanning(n)
    X = np.abs(np.fft.rfft((x - np.mean(x)) * w, pad))
    k = int(np.argmax(X[1:]) + 1)
    if 1 <= k < len(X) - 1:
        a, b, c = np.log(X[k - 1] + 1e-12), np.log(X[k] + 1e-12), np.log(X[k + 1] + 1e-12)
        k = k + 0.5 * (a - c) / (a - 2 * b + c)
    return k * FS / pad


def rpeak_freq(x):
    """Nhịp ECG = 1 / khoảng cách trung bình giữa các đỉnh R."""
    thr = 0.6 * x.max()
    idx = np.where((x[:-1] < thr) & (x[1:] >= thr))[0]
    return FS / np.mean(np.diff(idx)) if len(idx) > 1 else float("nan")


def thd_percent(x, f0):
    """THD: tổng công suất hài 2..6 so với hài cơ bản."""
    n = len(x)
    w = np.hanning(n)
    X = np.abs(np.fft.rfft((x - np.mean(x)) * w)) ** 2
    df = FS / n

    def band_power(f):
        k = int(round(f / df))
        return X[max(k - 3, 0):k + 4].sum()

    fund = band_power(f0)
    harm = sum(band_power(h * f0) for h in range(2, 7) if h * f0 < FS / 2)
    return 100 * np.sqrt(harm / fund) if fund > 0 else float("nan")


def draw_scope(ax, x, title, ms_per_div=None):
    t_ms = np.arange(len(x)) / FS * 1000
    y = x / FULL24
    ax.set_facecolor(SCOPE_BG)
    ax.step(t_ms, y, where="post", color=TRACE, lw=1.1)
    ax.set_ylim(-1.1, 1.1)
    window = len(x) / FS * 1000
    ax.set_xlim(0, window)
    ax.set_xticks(np.linspace(0, window, 11))
    ax.set_yticks(np.linspace(-1, 1, 9))
    ax.grid(True, color=SCOPE_GRID, lw=0.6)
    ax.tick_params(labelsize=7)
    ax.set_title(title, fontsize=10)
    ax.set_xlabel("thời gian (ms)", fontsize=8)
    ax.set_ylabel("biên độ (× full scale)", fontsize=8)


def scope_figures():
    rows = []
    overview = []
    for key, title in SCENARIOS:
        x = load(f"top_{key}")
        if x is None:
            continue
        f0 = rpeak_freq(x) if key.startswith("ecg") else peak_freq(x)
        vpp = (x.max() - x.min()) / FULL24
        info = f"f ≈ {f0:,.1f} Hz   |   Vpp = {vpp:.3f} FS"
        if key.startswith("square"):
            info += f"   |   duty đo = {100 * np.mean(x > 0):.1f} %"
        if key in ("sine_1k", "sine_2k"):
            info += f"   |   THD = {thd_percent(x, f0):.3f} %"
        if key == "saturation":
            info += f"   |   số mẫu bị clip = {int(np.sum(np.abs(x) >= 32767 * 256))}"
        rows.append((title, info))
        if key == "saturation":
            x = x[:240]
            title += " (zoom 5 ms)"
        overview.append((key, title, x))

        fig, (a1, a2) = plt.subplots(2, 1, figsize=(10, 6.2), gridspec_kw={"height_ratios": [3, 2]})
        draw_scope(a1, x, f"{title}\n{info}")
        f, db = spectrum(x / FULL24)
        a2.plot(f / 1000, db, color="#4b3f94", lw=1)
        a2.set_xlim(0, 24)
        a2.set_ylim(-120, 5)
        a2.set_xlabel("tần số (kHz)", fontsize=8)
        a2.set_ylabel("dBFS", fontsize=8)
        a2.grid(True, alpha=0.35)
        a2.tick_params(labelsize=7)
        a2.set_title("Phổ (FFT)", fontsize=9)
        fig.tight_layout()
        fig.savefig(os.path.join(PLOTS, f"scope_{key}.png"), dpi=120)
        plt.close(fig)

    if overview:
        n = len(overview)
        cols = 2
        r = (n + cols - 1) // cols
        fig, axes = plt.subplots(r, cols, figsize=(12, 2.6 * r))
        for ax, (key, title, x) in zip(axes.flat, overview):
            draw_scope(ax, x, title)
        for ax in list(axes.flat)[n:]:
            ax.axis("off")
        fig.suptitle("Máy hiện sóng ảo - mẫu giải mã từ đường I2S (tb_top)", fontsize=13)
        fig.tight_layout()
        fig.savefig(os.path.join(PLOTS, "scope_overview.png"), dpi=110)
        plt.close(fig)
    return rows


def shaper_figure():
    path = os.path.join(OUT, "shaper.txt")
    if not os.path.exists(path):
        return
    d = np.loadtxt(path, comments="#")
    deg = d[:, 0] * 360 / 1024
    names = ["Sine", "Square (duty 50 %)", "Triangle", "Sawtooth", "ECG"]
    fig, axes = plt.subplots(5, 1, figsize=(9, 10), sharex=True)
    for i, ax in enumerate(axes):
        ax.plot(deg, d[:, i + 1] / 32768, color="#8a3a2a", lw=1.3)
        ax.set_ylabel(names[i], fontsize=9)
        ax.set_ylim(-1.1, 1.1)
        ax.grid(True, alpha=0.35)
    axes[-1].set_xlabel("pha (độ) - 1024 điểm / chu kỳ")
    fig.suptitle("wave_shaper: 5 dạng sóng trong một chu kỳ (tb_wave_shaper)")
    fig.tight_layout()
    fig.savefig(os.path.join(PLOTS, "shaper.png"), dpi=110)
    plt.close(fig)


def noise_figure():
    files = [("noise_white_24k", "Nhiễu trắng, cập nhật 24 kHz"),
             ("noise_white_1k", "Nhiễu trắng, cập nhật 1 kHz"),
             ("noise_tone_3k", "Nhiễu tone 3 kHz")]
    data = [(t, load(k)) for k, t in files]
    data = [(t, x) for t, x in data if x is not None]
    if not data:
        return
    fig, axes = plt.subplots(len(data), 2, figsize=(11, 3 * len(data)))
    for row, (title, x) in zip(np.atleast_2d(axes), data):
        n = 400
        row[0].step(np.arange(n) / FS * 1000, x[:n] / 32768, where="post", color="#1f6f5c", lw=0.9)
        row[0].set_title(title, fontsize=10)
        row[0].set_xlabel("ms", fontsize=8)
        row[0].set_ylim(-1.1, 1.1)
        row[0].grid(True, alpha=0.35)
        f, db = spectrum(x / 32768)
        row[1].plot(f / 1000, db, color="#4b3f94", lw=0.8)
        row[1].set_xlim(0, 24)
        row[1].set_ylim(-100, 0)
        row[1].set_title("Phổ", fontsize=10)
        row[1].set_xlabel("kHz", fontsize=8)
        row[1].grid(True, alpha=0.35)
    fig.tight_layout()
    fig.savefig(os.path.join(PLOTS, "noise.png"), dpi=110)
    plt.close(fig)


def results_from_log():
    path = os.path.join(OUT, "sim.log")
    if not os.path.exists(path):
        return []
    with open(path, encoding="utf-8", errors="replace") as f:
        return re.findall(r"RESULT (\S+) (PASS|FAIL)(.*)", f.read())


if __name__ == "__main__":
    os.makedirs(PLOTS, exist_ok=True)
    results = results_from_log()
    print("\n=========== KẾT QUẢ MÔ PHỎNG ===========")
    for name, status, rest in results:
        print(f"  {status:4}  {name:16} {rest.strip()}")
    if results and all(s == "PASS" for _, s, _ in results):
        print("  => TẤT CẢ ĐỀU PASS")
    elif results:
        print("  => CÓ TESTBENCH FAIL - xem sim/out/sim.log")

    shaper_figure()
    noise_figure()
    rows = scope_figures()
    print("\n=========== ĐO TRÊN MÁY HIỆN SÓNG ẢO ===========")
    for title, info in rows:
        print(f"  {title:52} {info}")
    print(f"\nẢnh đã lưu trong: {PLOTS}")
    for p in sorted(glob.glob(os.path.join(PLOTS, "*.png"))):
        print("   ", os.path.basename(p))
