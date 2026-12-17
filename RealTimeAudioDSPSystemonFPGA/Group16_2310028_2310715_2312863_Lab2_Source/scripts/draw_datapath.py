# -*- coding: utf-8 -*-
"""So do khoi datapath Lab 2 -> results/datapath_lab2.png"""
import os
import matplotlib
matplotlib.use("Agg")
import matplotlib.pyplot as plt
from matplotlib.patches import FancyBboxPatch

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
INK, GREY, BL = "#2b2b2b", "#666666", "#2a78d6"
C = {"ctrl": "#e8eef8", "gen": "#e6f4ea", "filt": "#fdeee4", "codec": "#f3e8f6", "io": "#f2f2f2", "mux": "#fff6d6"}

fig, ax = plt.subplots(figsize=(17, 9.2))
ax.set_xlim(0, 170); ax.set_ylim(0, 92); ax.axis("off")


def box(x, y, w, h, text, kind, fs=9.5):
    ax.add_patch(FancyBboxPatch((x, y), w, h, boxstyle="round,pad=0.4,rounding_size=1.2",
                                fc=C[kind], ec=INK, lw=1.2))
    ax.text(x + w / 2, y + h / 2, text, ha="center", va="center", fontsize=fs, color=INK, linespacing=1.3)


def line(pts, color=INK, ls="-"):
    xs, ys = zip(*pts)
    ax.plot(xs, ys, color=color, lw=1.3, linestyle=ls, solid_capstyle="butt")


def arrow(x0, y0, x1, y1, color=INK):
    ax.annotate("", xy=(x1, y1), xytext=(x0, y0),
                arrowprops=dict(arrowstyle="-|>", color=color, lw=1.3, shrinkA=0, shrinkB=0))


def label(x, y, t, color=INK, fs=8, ha="center", bold=False):
    ax.text(x, y, t, fontsize=fs, color=color, ha=ha, va="bottom", fontweight="bold" if bold else "normal")


def frame(x, y, w, h, title, color):
    ax.add_patch(FancyBboxPatch((x, y), w, h, boxstyle="round,pad=0.3,rounding_size=2",
                                fc="none", ec=color, lw=1.4, linestyle=(0, (5, 3))))
    ax.text(x + 1.5, y + h - 1.0, title, fontsize=9, color=color, fontweight="bold", va="top")


frame(22, 33, 50, 49, "Bộ tạo sóng + nhiễu (Lab 1)", "#2f7d46")
frame(80, 18, 44, 70, "Bộ lọc (Lab 2) – 4 bộ chạy song song", "#b5562a")

# ---- clock, dieu khien nguoi dung
box(2, 76, 15, 9, "CLOCK_50\n50 MHz", "io")
box(2, 62, 15, 9, "PLL\n50 → 12 MHz", "ctrl")
arrow(9.5, 76, 9.5, 71)
label(9.5, 58.3, "clk 12 MHz cho mọi khối")
box(2, 42, 15, 12, "KEY[3:0]\nSW[9:0]", "io")
box(2, 24, 15, 12, "debounce\n+ control_unit", "ctrl")
arrow(9.5, 42, 9.5, 36)
box(2, 6, 15, 10, "hex_display\nHEX5..HEX0", "ctrl")
arrow(9.5, 24, 9.5, 16); label(13.6, 19, "F, A, n, r")

# ---- bo tao song
box(25, 64, 16, 10, "nco\n(32 bit, pha)", "gen")
box(46, 64, 22, 10, "wave_shaper\nsin / vuông / tam giác\nrăng cưa / ECG", "gen", fs=8.5)
arrow(41, 69, 46, 69); label(43.5, 69.4, "phase")
box(25, 48, 16, 10, "noise_gen\ntrắng / tone", "gen")
box(46, 50, 22, 9, "chọn nguồn\nSW7", "mux")
box(46, 37, 22, 9, "mixer\nA·wave + n·noise\n(bão hòa 16 bit)", "gen", fs=8.5)
arrow(57, 64, 57, 59); label(61.5, 60.2, "wave 16b")
arrow(57, 50, 57, 46)
line([(33, 48), (33, 43.5)]); arrow(33, 43.5, 46, 43.5); label(39.5, 43.8, "noise 16b")
# control_unit -> nco, noise_gen, mixer
line([(17, 30), (21, 30), (21, 69)]); arrow(21, 69, 25, 69); label(23, 69.4, "inc")
line([(21, 53), (24, 53)]); arrow(24, 53, 25, 53); label(23, 53.4, "inc")
line([(21, 39.5), (45, 39.5)]); arrow(45, 39.5, 46, 39.5); label(25.5, 39.8, "A, n")

# ---- duong x (mixer -> cac bo loc, va -> khong loc)
line([(57, 37), (57, 30.5), (121, 30.5), (121, 46)]); arrow(121, 46, 126, 46, GREY)
label(60, 31, "x (16 bit, 48 kHz)", bold=True, ha="left", fs=8.5)
line([(76, 30.5), (76, 77)])
label(118, 28.4, "x (bypass)", GREY, 7.5)

# ---- cac bo loc
fy = [72, 60, 45, 33.5]
names = ["FIR gốc\n64 bộ nhân, trễ 1 clk", "FIR gập (FOLD = 8)\n8 bộ nhân × 8 nhịp, trễ 10 clk",
         "IIR gốc\n2 biquad, 10 bộ nhân, trễ 3 clk", "IIR gập\n1 bộ nhân × 10 nhịp, trễ 11 clk"]
for yy, nm in zip(fy, names):
    box(83, yy, 30, 9.5, nm, "filt", fs=8.5)
    line([(76, yy + 4.75), (82, yy + 4.75)]); arrow(82, yy + 4.75, 83, yy + 4.75)
    line([(113, yy + 4.75), (118, yy + 4.75)])
line([(118, fy[0] + 4.75), (118, fy[3] + 4.75)])
line([(118, 57), (125, 57)]); arrow(125, 57, 126, 57)
label(121.5, 57.4, "4 ngõ ra", fs=7.5)
box(83, 20.5, 30, 6.5, "so sánh y_fb = y_ff, y_ib = y_if  →  LEDR9", "mux", fs=8)

# ---- bo chon ngo ra, I2S, codec
box(126, 42, 16, 30, "chọn ngõ ra\n\nSW[9:8]\n00 bypass (x)\n01 FIR\n10 IIR\n\nKEY1:\ngập / gốc", "mux", fs=8.5)
box(146, 57, 18, 10, "i2s_tx\nBCLK 2,4 MHz\nLRCK 48 kHz", "codec", fs=8.5)
arrow(142, 62, 146, 62); label(144, 62.4, "y")
box(146, 30, 18, 20, "WM8731\n(codec)\n\nDAC → LINE OUT\nADC ← LINE IN", "codec", fs=8.5)
arrow(155, 57, 155, 50); label(159, 52.5, "DACDAT")
box(146, 76, 18, 9, "LINE OUT\nmáy hiện sóng / loa", "io", fs=8.5)
line([(164, 40), (167, 40), (167, 80.5)]); arrow(167, 80.5, 164, 80.5)
box(146, 6, 18, 10, "codec_init\n+ i2c_master_wr", "codec", fs=8.5)
arrow(155, 16, 155, 30); label(160.5, 20, "I2C 100 kHz\n(cấu hình 1 lần)")

# ---- duong Line-in (mau xanh)
box(126, 6, 16, 10, "i2s_rx\nLine-in 24 bit", "codec", fs=8.5)
line([(146, 34), (134, 34), (134, 16.5)], BL); arrow(134, 16.5, 134, 16, BL); label(137.5, 25, "ADCDAT", BL)
line([(126, 11), (73.5, 11), (73.5, 54.5), (69, 54.5)], BL); arrow(69, 54.5, 68, 54.5, BL)
label(100, 11.4, "Line-in: nhạc từ laptop (16 bit cao)", BL)

ax.set_title("Sơ đồ datapath hệ thống Lab 2 trên kit DE10-Standard", fontsize=13, color=INK, loc="left")
fig.tight_layout()
out = os.path.join(ROOT, "results", "datapath_lab2.png")
fig.savefig(out, dpi=170)
print("wrote", out)
