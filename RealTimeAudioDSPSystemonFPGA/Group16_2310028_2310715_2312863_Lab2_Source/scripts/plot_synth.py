# -*- coding: utf-8 -*-
"""Hinh danh doi theo he so gap tu synth/results.csv -> results/synth_tradeoff.png"""
import csv, os
import matplotlib
matplotlib.use("Agg")
import matplotlib.pyplot as plt
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
rows = {r["design"]: r for r in csv.DictReader(open(os.path.join(ROOT, "synth", "results.csv")))}
INK, GRID, BLUE, GRAY = "#33322e", "#e4e2dc", "#2a78d6", "#9a9890"
plt.rcParams.update({"font.size": 10, "axes.grid": True, "grid.color": GRID, "axes.spines.top": False,
                     "axes.spines.right": False, "axes.edgecolor": "#b9b7ae", "legend.frameon": False,
                     "figure.dpi": 150, "lines.linewidth": 1.8})
folds = [2, 4, 8, 16, 32, 64]
f = [rows[f"fir_folded_f{k}"] for k in folds]
b = rows["fir_baseline"]
fig, axs = plt.subplots(1, 3, figsize=(11, 3.6))
for ax, key, title, logy in ((axs[0], "DSP", "Khối DSP", False), (axs[1], "ALM", "ALM (logic)", False),
                             (axs[2], "throughput_Msps", "Throughput (triệu mẫu/s)", True)):
    ax.plot(folds, [float(r[key]) for r in f], "o-", color=BLUE, markersize=5, label="FIR gập")
    ax.axhline(float(b[key]), color=GRAY, linestyle="--", linewidth=1.4, label="FIR gốc")
    ax.set_xscale("log", base=2); ax.set_xticks(folds); ax.set_xticklabels(folds)
    if logy: ax.set_yscale("log"); ax.axhline(0.048, color="#eb6834", linewidth=1.4, label="Yêu cầu 48 kHz")
    ax.set_xlabel("Hệ số gập FOLD"); ax.set_title(title, loc="left", color=INK); ax.legend(fontsize=8)
fig.suptitle("FIR 64 tap: đánh đổi tài nguyên - tốc độ theo hệ số gập (Cyclone V, Quartus)", x=0.01, ha="left",
             color=INK, fontsize=11)
fig.tight_layout(); fig.savefig(os.path.join(ROOT, "results", "synth_tradeoff.png")); print("ok")
