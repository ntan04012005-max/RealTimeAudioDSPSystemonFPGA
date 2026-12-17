# -*- coding: utf-8 -*-
"""Hinh minh hoa cho bao cao Lab 2 -> results/fig_*.png"""
import os
import sys
import numpy as np
import matplotlib
matplotlib.use("Agg")
import matplotlib.pyplot as plt
from matplotlib.patches import FancyBboxPatch, Circle, Rectangle

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
RES = os.path.join(ROOT, "results")
sys.path.insert(0, os.path.join(ROOT, "scripts"))
import design_filters_model as m

INK, GREY, BLUE, ORANGE, GREEN = "#2b2b2b", "#8a8a8a", "#2a78d6", "#eb6834", "#1baf7a"
GRID = "#e4e2dc"
plt.rcParams.update({"font.size": 10, "axes.grid": True, "grid.color": GRID, "axes.spines.top": False,
                     "axes.spines.right": False, "axes.edgecolor": "#b9b7ae", "legend.frameon": False,
                     "figure.dpi": 150})
FS = 48000


def save(fig, name):
    fig.tight_layout(); fig.savefig(os.path.join(RES, name)); plt.close(fig); print("wrote", name)


# ------------------------------------------------------------------ 1. thiet ke he so FIR
N, FC = 64, 2500
n = np.arange(N) - (N - 1) / 2
ideal = 2 * FC / FS * np.sinc(2 * FC / FS * n)
win = np.kaiser(N, 6.0)
fig, ax = plt.subplots(1, 3, figsize=(12, 3.4))
k = np.arange(N)
ax[0].stem(k, ideal, linefmt=GREY, markerfmt="o", basefmt=" "); ax[0].set_title("(a) Sinc lý tưởng (cắt 64 điểm)", loc="left")
ax[1].plot(k, win, color=GREEN, lw=2); ax[1].set_title("(b) Cửa sổ Kaiser β = 6", loc="left")
ax[2].stem(k, m.HQ, linefmt=BLUE, markerfmt="o", basefmt=" "); ax[2].set_title("(c) h[k] = (a)×(b), chuẩn hóa, ×2^19", loc="left")
for a in ax:
    a.set_xlabel("tap k")
for a in (ax[0], ax[2]):
    for line in a.get_lines():
        line.set_markersize(3)
ax[2].annotate("h[31] = h[32] = 54 317", xy=(31.5, 54317), xytext=(38, 48000), fontsize=8.5,
               arrowprops=dict(arrowstyle="->", color=INK))
ax[2].annotate("h[0] = h[63] = −61", xy=(0, -61), xytext=(2, 15000), fontsize=8.5,
               arrowprops=dict(arrowstyle="->", color=INK))
save(fig, "fig_fir_coef_design.png")


# ------------------------------------------------------------------ 2. cac khau IIR
def H(c, f):
    z = np.exp(-2j * np.pi * f / FS)
    c = [v / 2 ** 18 for v in c]
    return np.abs((c[0] + c[1] * z + c[2] * z * z) / (1 - c[3] * z - c[4] * z * z))


f = np.linspace(20, 12000, 1200)
h1, h2 = H(m.IQ[0], f), H(m.IQ[1], f)
fig, ax = plt.subplots(figsize=(8, 3.8))
ax.plot(f / 1000, 20 * np.log10(h1), color=GREEN, lw=1.6, label="khâu 1 (Q = 0,54)")
ax.plot(f / 1000, 20 * np.log10(h2), color=ORANGE, lw=1.6, label="khâu 2 (Q = 1,31)")
ax.plot(f / 1000, 20 * np.log10(h1 * h2), color=BLUE, lw=2.4, label="cả bộ lọc = khâu 1 × khâu 2")
ax.axvline(1.5, color=GREY, ls="--", lw=1); ax.text(1.55, -55, "fc = 1,5 kHz", fontsize=8.5, color=GREY)
ax.set_ylim(-70, 8); ax.set_xlim(0, 12); ax.set_xlabel("Tần số (kHz)"); ax.set_ylabel("Độ lợi (dB)")
ax.set_title("IIR Butterworth bậc 4 = 2 khâu bậc 2 nối tiếp", loc="left")
ax.legend(loc="upper right")
save(fig, "fig_iir_sections.png")

# ------------------------------------------------------------------ ham ho tro ve so do cau truc


class D:
    def __init__(self, w, h, title):
        self.fig, self.ax = plt.subplots(figsize=(w, h))
        self.ax.set_xlim(0, w * 10); self.ax.set_ylim(0, h * 10); self.ax.axis("off")
        self.ax.set_title(title, loc="left", fontsize=11, color=INK)

    def box(self, x, y, w, h, t, fc="#f4f4f4", fs=9):
        self.ax.add_patch(FancyBboxPatch((x - w / 2, y - h / 2), w, h, boxstyle="round,pad=0.2,rounding_size=0.6",
                                         fc=fc, ec=INK, lw=1.1))
        self.ax.text(x, y, t, ha="center", va="center", fontsize=fs, color=INK)

    def op(self, x, y, s, r=1.6):
        self.ax.add_patch(Circle((x, y), r, fc="white", ec=INK, lw=1.1))
        self.ax.text(x, y, s, ha="center", va="center", fontsize=11, color=INK)

    def ar(self, x0, y0, x1, y1, color=INK):
        self.ax.annotate("", xy=(x1, y1), xytext=(x0, y0),
                         arrowprops=dict(arrowstyle="-|>", color=color, lw=1.1, shrinkA=0, shrinkB=0))

    def ln(self, pts, color=INK):
        xs, ys = zip(*pts); self.ax.plot(xs, ys, color=color, lw=1.1)

    def t(self, x, y, s, fs=8.5, color=INK, ha="center"):
        self.ax.text(x, y, s, fontsize=fs, color=color, ha=ha, va="center")


# ------------------------------------------------------------------ 3. FIR chuyen vi (minh hoa 4 tap)
d = D(12, 4.2, "FIR gốc dạng chuyển vị (minh họa 4 tap; bài làm 64 tap)")
xs = [20, 45, 70, 95]
yin, ym, ya = 34, 22, 10
d.t(4, yin, "x[n]", 10); d.ln([(7, yin), (98, yin)])
for i, xx in enumerate(xs):
    d.ln([(xx, yin), (xx, ym + 1.6)]); d.ar(xx, ym + 3, xx, ym + 1.6)
    d.op(xx, ym, "×"); d.t(xx + 3.6, ym + 2.6, f"h[{i}]", 9, BLUE)
    d.ar(xx, ym - 1.6, xx, ya + 1.6)
    d.op(xx, ya, "+")
for i in range(3):
    x0, x1 = xs[i + 1], xs[i]
    d.box((x0 + x1) / 2, ya, 7, 4.5, "z⁻¹\n(thanh ghi)", "#fdeee4", 7.5)
    d.ar(x0 - 1.6, ya, (x0 + x1) / 2 + 3.5, ya); d.ar((x0 + x1) / 2 - 3.5, ya, x1 + 1.6, ya)
    d.t((x0 + x1) / 2, ya - 4.6, f"s[{i + 1}]", 8, ORANGE)
d.ar(xs[0] - 1.6, ya, 6, ya); d.t(3, ya, "y[n]", 10)
d.t(60, 3.2, "Mỗi tích chỉ qua 1 bộ cộng rồi vào thanh ghi ⇒ đường dài nhất luôn là 1 phép nhân-cộng, dù có 64 tap.", 8.5, GREY)
save(d.fig, "fig_fir_transposed.png")

# ------------------------------------------------------------------ 4. FIR gap (mot lan MAC + cay cong)
d = D(12.6, 5.2, "FIR gập FOLD = 8: 8 làn MAC giống nhau chạy song song, mỗi làn 8 nhịp")
d.box(14, 40, 20, 7, "thanh ghi dịch\nd[0..63] (64 mẫu)", "#e8eef8")
d.box(14, 26, 20, 7, "bộ đếm nhịp c\n0 → 7", "#fff6d6")
d.box(42, 40, 16, 7, "mux 8:1\nd[8p + c]", "#fff6d6")
d.box(42, 26, 16, 7, "ROM 8 hệ số\nh[8p + c]", "#fff6d6")
d.ar(24, 40, 34, 40); d.ln([(24, 26), (28, 26), (28, 33)]); d.ar(28, 33, 42, 36.5)
d.ar(28, 26, 34, 26)
d.op(62, 33, "×"); d.ar(50, 40, 60.9, 34.2); d.ar(50, 26, 60.9, 31.8)
d.op(76, 33, "+"); d.ar(63.6, 33, 74.4, 33)
d.box(92, 33, 12, 7, "acc[p]\n40 bit", "#fdeee4")
d.ar(77.6, 33, 86, 33)
d.ln([(98, 33), (101, 33), (101, 20), (76, 20), (76, 31.4)])
d.ar(76, 30.8, 76, 31.4)
d.t(88, 17.5, "c = 0: xóa acc về 0", 8, GREY)
d.ax.add_patch(Rectangle((30, 14), 76, 33, fill=False, ec=BLUE, lw=1.0, ls="--"))
d.t(68, 49.5, "1 làn MAC (p = 0 … 7, có 8 làn như thế)", 8.5, BLUE)
d.box(115, 33, 10, 16, "cây cộng\n8 tổng con\n→ làm tròn\n→ bão hòa", "#e6f4ea", 8)
d.ar(106, 33, 110, 33)
d.t(115, 21, "y[n]", 10); d.ar(115, 25, 115, 23)
d.t(60, 5, "Sau 8 nhịp: 8 làn × 8 nhịp = 64 phép nhân. Nhịp 9 cộng 8 tổng con, nhịp 10 xuất y.", 8.5, GREY)
save(d.fig, "fig_fir_folded.png")

# ------------------------------------------------------------------ 5. khau biquad IIR DF-I
d = D(11.6, 4.8, "Một khâu bậc 2 (biquad) dạng Direct Form I")
d.t(4, 40, "v[n]", 10); d.ln([(7, 40), (20, 40)])
for i, (yy, lab) in enumerate([(40, "b0"), (28, "b1"), (16, "b2")]):
    d.op(28, yy, "×"); d.t(28, yy + 3.2, lab, 9, BLUE)
    d.ar(20, yy, 26.4, yy)
    d.ar(29.6, yy, 52.4, 40 if i == 0 else yy)
d.box(20, 34, 7, 4, "z⁻¹", "#fdeee4", 8); d.box(20, 22, 7, 4, "z⁻¹", "#fdeee4", 8)
d.ln([(20, 40), (20, 36)]); d.ln([(20, 32), (20, 28)]); d.ln([(20, 28), (20, 24)]); d.ln([(20, 20), (20, 16)])
d.t(14, 28, "x1", 8.5, ORANGE); d.t(14, 16, "x2", 8.5, ORANGE)
d.box(54, 28, 6, 30, "Σ", "#e6f4ea", 14)
d.ln([(57, 40), (95, 40)]); d.ar(94, 40, 96, 40); d.t(97, 40, "y[n] (ra khâu)", 10, ha="left")
d.ln([(88, 40), (88, 36)]); d.box(88, 34, 7, 4, "z⁻¹", "#fdeee4", 8); d.ln([(88, 32), (88, 28)])
d.box(88, 22, 7, 4, "z⁻¹", "#fdeee4", 8); d.ln([(88, 28), (88, 24)]); d.ln([(88, 20), (88, 16)])
d.t(94, 28, "y1", 8.5, ORANGE); d.t(94, 16, "y2", 8.5, ORANGE)
for yy, lab in [(28, "−a1"), (16, "−a2")]:
    d.op(76, yy, "×"); d.t(76, yy + 3.2, lab, 9, BLUE)
    d.ar(88, yy, 77.6, yy); d.ar(74.4, yy, 57, yy if yy == 28 else 18)
d.t(55, 4, "y = b0·v + b1·x1 + b2·x2 + (−a1)·y1 + (−a2)·y2 : 5 phép nhân, nhớ 4 giá trị", 9, GREY)
save(d.fig, "fig_iir_biquad.png")

# ------------------------------------------------------------------ 6. datapath IIR gap
d = D(12, 4.6, "IIR gập: 1 bộ nhân + 1 bộ cộng dồn, bộ đếm (sec, k) chọn toán hạng và hệ số")
d.box(14, 34, 22, 14, "trạng thái\nkhâu 0: x1 x2 y1 y2\nkhâu 1: x1 x2 y1 y2\n+ thanh ghi v", "#e8eef8", 8.5)
d.box(14, 13, 22, 7, "bộ đếm sec (0,1), k (0…4)", "#fff6d6", 8.5)
d.box(42, 34, 14, 8, "mux toán hạng\n(theo k)", "#fff6d6", 8.5)
d.box(42, 16, 14, 8, "ROM 10 hệ số\n5·sec + k", "#fff6d6", 8.5)
d.ar(25, 34, 35, 34); d.ar(25, 13, 35, 16)
d.op(60, 25, "×"); d.ar(49, 34, 58.8, 26.2); d.ar(49, 16, 58.8, 23.8)
d.op(73, 25, "+"); d.ar(61.6, 25, 71.4, 25)
d.box(87, 25, 11, 7, "acc 49 bit", "#fdeee4", 8.5)
d.ar(74.6, 25, 81.5, 25)
d.ln([(92.5, 25), (95, 25), (95, 12), (73, 12), (73, 23.4)]); d.ar(73, 22.8, 73, 23.4)
d.t(84, 9.5, "k = 0: xóa acc", 8, GREY)
d.box(108, 25, 13, 12, "k = 4:\nlàm tròn, bão hòa\n→ cập nhật trạng thái\n→ v khâu sau", "#e6f4ea", 8)
d.ar(95, 25, 101.5, 25)
d.ln([(108, 31), (108, 43), (14, 43), (14, 41)]); d.ar(14, 41.5, 14, 41)
d.t(60, 45, "ghi lại trạng thái / v", 8, GREY)
save(d.fig, "fig_iir_folded.png")

# ------------------------------------------------------------------ 7. dong thoi gian gap trong mot chu ky mau
fig, ax = plt.subplots(figsize=(11, 3.2))
rows = [("FIR gốc (64 nhân)", 1, BLUE), ("FIR gập (8 nhân)", 10, BLUE), ("IIR gốc (10 nhân)", 3, ORANGE), ("IIR gập (1 nhân)", 11, ORANGE)]
for r, (lab, busy, c) in enumerate(rows):
    y = len(rows) - 1 - r
    ax.broken_barh([(8, busy)], (y - 0.3, 0.6), color=c)
    ax.broken_barh([(8 + busy, 250 - 8 - busy)], (y - 0.3, 0.6), color="#eeeeee")
    ax.text(8 + busy + 2, y, f"bận {busy} clk", va="center", fontsize=8.5, color=INK)
ax.set_yticks(range(len(rows))); ax.set_yticklabels([r[0] for r in rows][::-1])
ax.axvline(0, color=GREY, lw=1); ax.axvline(250, color=GREY, lw=1)
ax.text(0, 3.75, "mẫu n tới", fontsize=8.5, ha="left", color=GREY); ax.text(248, 3.75, "mẫu n+1 tới", fontsize=8.5, ha="right", color=GREY)
ax.set_xlim(-2, 256); ax.set_ylim(-0.7, 4.1); ax.set_xlabel("chu kỳ clock 12 MHz trong 1 chu kỳ mẫu (250 clk = 20,8 µs)")
ax.grid(axis="y", visible=False)
ax.set_title("Quỹ thời gian 250 clock: bản gốc rảnh gần hết, bản gập dùng thêm vài clock để bớt bộ nhân", loc="left", fontsize=10.5)
save(fig, "fig_folding_timeline.png")
