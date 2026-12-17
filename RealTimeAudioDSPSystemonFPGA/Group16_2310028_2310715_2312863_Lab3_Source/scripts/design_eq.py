# -*- coding: utf-8 -*-
"""Lab 3 - equalizer am thanh 3 dai: thiet ke bo phan tan, chon so dau cham tinh va mo hinh khop tung bit.

Cac dai (fs = 48 kHz):  bass < 250 Hz,  mid 250 Hz - 4 kHz,  treble > 4 kHz
Bo phan tan: Linkwitz-Riley bac 4 (hai khau Butterworth bac 2 noi tiep, Q = 1/sqrt 2)
    bass   = LP(250) * LP(250) * AP(4k)        (khau thong tat giu bass cung pha voi hai dai kia tai 4 kHz)
    chung  = HP(250) * HP(250)
    mid    = chung * LP(4k) * LP(4k)
    treble = chung * HP(4k) * HP(4k)
 -> 9 biquad (dang truc tiep I) + 3 gain;  khi ca 3 gain = 0 dB:  bass + mid + treble = AP(250)*AP(4k)  (bien do phang)

Dau cham tinh (RTL phai khop tung bit):
    mau         16 bit co dau
    he so       CW = 27 bit co dau, CF = 24 bit phan le (Q2.24), luu theo thu tu b0 b1 b2 -a1 -a2
    trang thai  SW = 27 bit co dau, ngo vao mang loc = x << (G - 1)   (G = 10 bit bao ve, -1 la 6 dB headroom)
    biquad      y = sat_SW((tong c*op + 2^(CF-1)) >> CF)
    gain        GW = 16 bit khong dau, GF = 12 bit phan le, -12 .. +12 dB, moi nac 3 dB
    ngo ra      s = sat_SW((g_b*y_b + g_m*y_m + g_t*y_t + 2^(GF-1)) >> GF),  out = sat16((s + 2^(G-1)) >> G)

Chay: python scripts/design_eq.py      -> results/*.png, results/design_summary.txt
"""
import os
import numpy as np
import matplotlib
matplotlib.use("Agg")
import matplotlib.pyplot as plt

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
RES = os.path.join(ROOT, "results")
os.makedirs(RES, exist_ok=True)

FS, F1, F2 = 48000, 250.0, 4000.0
QB = 1 / np.sqrt(2)
CW, CF, SW, G, GW, GF = 27, 24, 27, 10, 16, 12
GAINS_DB = list(range(-12, 13, 3))                       # 9 muc


# ---------------------------------------------------------------- thiet ke biquad (RBJ / song tuyen tinh, LP, HP, AP cung prewarp)
def biquad(kind, f0, q=QB):
    w = 2 * np.pi * f0 / FS
    al, cw = np.sin(w) / (2 * q), np.cos(w)
    a = np.array([1 + al, -2 * cw, 1 - al])
    if kind == "lp":
        b = np.array([(1 - cw) / 2, 1 - cw, (1 - cw) / 2])
    elif kind == "hp":
        b = np.array([(1 + cw) / 2, -(1 + cw), (1 + cw) / 2])
    elif kind == "ap":
        b = np.array([1 - al, -2 * cw, 1 + al])
    return b / a[0], a / a[0]


# mang loc: (ten, loai, f0, ngo vao) ; ngo vao = 'x' hoac so thu tu cua khau dung truoc
NET = [("bass LP250 #1", "lp", F1, "x"), ("bass LP250 #2", "lp", F1, 0), ("bass AP4k", "ap", F2, 1),
       ("HP250 #1", "hp", F1, "x"), ("HP250 #2", "hp", F1, 3),
       ("mid LP4k #1", "lp", F2, 4), ("mid LP4k #2", "lp", F2, 5),
       ("treble HP4k #1", "hp", F2, 4), ("treble HP4k #2", "hp", F2, 7)]
BAND_OUT = {"bass": 2, "mid": 6, "treble": 8}
SECS = [biquad(k, f) for _, k, f, _ in NET]


def quant_coefs(b, a):
    """b0 b1 b2 -a1 -a2 duoi dang so nguyen CW bit"""
    c = [b[0], b[1], b[2], -a[1], -a[2]]
    q = [int(round(v * (1 << CF))) for v in c]
    assert all(-(1 << (CW - 1)) <= v < (1 << (CW - 1)) for v in q)
    return q


QSECS = [quant_coefs(b, a) for b, a in SECS]
GAIN_Q = [int(round(10 ** (d / 20) * (1 << GF))) for d in GAINS_DB]
assert max(GAIN_Q) < (1 << GW)


def resp(b, a, f):
    z = np.exp(-1j * 2 * np.pi * f / FS)
    return (b[0] + b[1] * z + b[2] * z * z) / (a[0] + a[1] * z + a[2] * z * z)


def band_resp(f, secs):
    """dap ung phuc cua ba dai (dung he so thuc hoac he so da luong tu)"""
    h = []
    for i, (_, _, _, src) in enumerate(NET):
        hin = 1.0 if src == "x" else h[src]
        h.append(hin * resp(*secs[i], f))
    return {k: h[v] for k, v in BAND_OUT.items()}


def qsecs_as_ba():
    out = []
    for q in QSECS:
        c = [v / (1 << CF) for v in q]
        out.append((np.array(c[:3]), np.array([1.0, -c[3], -c[4]])))
    return out


# ---------------------------------------------------------------- mo hinh khop tung bit
def sat(v, bits):
    lo, hi = -(1 << (bits - 1)), (1 << (bits - 1)) - 1
    return max(lo, min(hi, v))


def eq_model(x, gains_db, hr12=0, settings=None, clip_out=None):
    """x: mau 16 bit; gains_db: (bass, mid, treble) theo dB, la boi cua 3 trong khoang -12..12;
    hr12 = 1 chon headroom 12 dB (ngo vao x << (G-2)) thay cho 6 dB (x << (G-1)).
    settings: (tuy chon) mang cach chinh cua tung mau (hr12, idx_bass, idx_mid, idx_treble), idx 0..8 = -12..+12 dB.
    clip_out: (tuy chon) list, them 1 neu mau bi bao hoa o ngo ra, 0 neu khong."""
    if settings is None:
        idx = [GAINS_DB.index(g) for g in gains_db]
        settings = [(hr12, idx[0], idx[1], idx[2])] * len(x)
    st = [[0, 0, 0, 0] for _ in NET]                     # x1 x2 y1 y2 cua tung khau
    out = np.zeros(len(x), dtype=np.int64)
    for n, xn in enumerate(np.asarray(x, dtype=np.int64)):
        hr, ib, im, it = settings[n]
        gq = (GAIN_Q[ib], GAIN_Q[im], GAIN_Q[it])
        v0 = int(xn) << (G - 2 if hr else G - 1)
        y = []
        for i, (_, _, _, src) in enumerate(NET):
            v = v0 if src == "x" else y[src]
            c = QSECS[i]; x1, x2, y1, y2 = st[i]
            acc = c[0] * v + c[1] * x1 + c[2] * x2 + c[3] * y1 + c[4] * y2
            yi = sat((acc + (1 << (CF - 1))) >> CF, SW)
            st[i] = [v, x1, yi, y1]
            y.append(yi)
        acc = gq[0] * y[BAND_OUT["bass"]] + gq[1] * y[BAND_OUT["mid"]] + gq[2] * y[BAND_OUT["treble"]]
        s_raw = (acc + (1 << (GF - 1))) >> GF
        s = sat(s_raw, SW)
        o_raw = (s + (1 << (G - 1))) >> G
        out[n] = sat(o_raw, 16)
        if clip_out is not None:
            clip_out.append(int(s != s_raw or out[n] != o_raw))
    return out


def eq_float(x, gains_db):
    """cung mang loc nhung tinh bang so thuc (moc so sanh de do nhieu lam tron)"""
    g = [10 ** (d / 20) for d in gains_db]
    st = [[0.0] * 4 for _ in NET]
    out = np.zeros(len(x))
    for n, xn in enumerate(np.asarray(x, dtype=float)):
        v0 = xn / 2
        y = []
        for i, (_, _, _, src) in enumerate(NET):
            v = v0 if src == "x" else y[src]
            b, a = SECS[i]; x1, x2, y1, y2 = st[i]
            yi = b[0] * v + b[1] * x1 + b[2] * x2 - a[1] * y1 - a[2] * y2
            st[i] = [v, x1, yi, y1]; y.append(yi)
        out[n] = g[0] * y[BAND_OUT["bass"]] + g[1] * y[BAND_OUT["mid"]] + g[2] * y[BAND_OUT["treble"]]
    return out


if __name__ == "__main__":
    lines = []
    P = lambda s="": (print(s), lines.append(s))
    f = np.logspace(np.log10(20), np.log10(20000), 1500)
    db = lambda h: 20 * np.log10(np.abs(h) + 1e-15)

    # ---------------- do on dinh / do chinh xac
    P("=== 9 biquads (b0 b1 b2 -a1 -a2, Q2.24 integers) ===")
    worst_r = 0
    for (name, k, f0, src), q in zip(NET, QSECS):
        r = np.max(np.abs(np.roots([1.0, -q[3] / (1 << CF), -q[4] / (1 << CF)])))
        worst_r = max(worst_r, r)
        P(f"{name:16s} in={str(src):2s}  {q}   pole radius {r:.6f}")
    P(f"largest pole radius after quantisation: {worst_r:.6f}  (< 1: stable)")

    bf, bq = band_resp(f, SECS), band_resp(f, qsecs_as_ba())
    s_f = bf["bass"] + bf["mid"] + bf["treble"]
    s_q = bq["bass"] + bq["mid"] + bq["treble"]
    P(f"sum of the 3 bands at 0 dB, float coefs : {db(s_f).min():+.4f} .. {db(s_f).max():+.4f} dB")
    P(f"sum of the 3 bands at 0 dB, Q2.24 coefs : {db(s_q).min():+.4f} .. {db(s_q).max():+.4f} dB")
    P(f"max change of any band caused by coefficient rounding: "
      f"{max(np.max(np.abs(db(bq[k]) - db(bf[k]))[db(bf[k]) > -60]) for k in bq):.5f} dB")

    # bo phan tan Butterworth bac 2 thuong, de so sanh
    lp1, hp1, lp2, hp2 = biquad("lp", F1), biquad("hp", F1), biquad("lp", F2), biquad("hp", F2)
    bw = {"bass": resp(*lp1, f), "mid": resp(*hp1, f) * resp(*lp2, f), "treble": resp(*hp2, f)}
    s_bw = bw["bass"] + bw["mid"] + bw["treble"]
    P(f"same split with single Butterworth 2nd order: {db(s_bw).min():+.2f} .. {db(s_bw).max():+.2f} dB (not flat)")

    P("\n=== band gains (float design) ===")
    for fr in (50, 100, 250, 1000, 4000, 10000):
        h = band_resp(np.array([fr]), SECS)
        P(f"{fr:6d} Hz:  bass {db(h['bass'])[0]:7.2f} dB   mid {db(h['mid'])[0]:7.2f} dB   treble {db(h['treble'])[0]:7.2f} dB")

    P("\n=== gain table (GW=16, GF=12) ===")
    P("  ".join(f"{d:+d}dB={g}" for d, g in zip(GAINS_DB, GAIN_Q)))

    # ---------------- nhieu lam tron cua mo hinh dau cham tinh so voi so thuc
    rng = np.random.default_rng(1)
    n = 24000
    t = np.arange(n) / FS
    chirp = 0.5 * np.sin(2 * np.pi * (20 * t + (20000 - 20) / (2 * t[-1]) * t * t))
    xs = np.round(32767 * (chirp + 0.2 * rng.uniform(-1, 1, n))).astype(np.int64)
    P("\n=== fixed-point model vs floating point (chirp 20 Hz-20 kHz + white noise) ===")
    for gs in [(0, 0, 0), (12, 0, 0), (0, -12, 0), (0, 0, 12), (-12, 12, -12)]:
        yq = eq_model(xs, gs)
        yf = eq_float(xs, gs)
        clip = np.mean(np.abs(yf) > 32767) * 100
        ok = np.abs(yf) <= 32767
        err = yq[ok] - yf[ok]
        P(f"gains {str(gs):15s}: error rms {np.sqrt(np.mean(err ** 2)):.3f} LSB, max {np.max(np.abs(err)):.2f} LSB, "
          f"samples clipped {clip:.2f} %")

    # ---------------- ve hinh
    C = {"bass": "#2a78d6", "mid": "#1baf7a", "treble": "#eb6834"}
    plt.rcParams.update({"font.size": 10, "axes.grid": True, "grid.color": "#e4e2dc", "axes.spines.top": False,
                         "axes.spines.right": False, "legend.frameon": False, "figure.dpi": 150})
    fig, ax = plt.subplots(1, 2, figsize=(12, 4.2), sharey=True)
    for k, lab in (("bass", "Bass (LP 250 Hz · AP 4 kHz)"), ("mid", "Mid (HP 250 Hz · LP 4 kHz)"), ("treble", "Treble (HP 4 kHz)")):
        ax[0].semilogx(f, db(bq[k]), color=C[k], lw=1.8, label=lab)
    ax[0].semilogx(f, db(s_q), color="#33322e", lw=2.4, ls="--", label="Tổng 3 dải (gain 0 dB)")
    ax[0].set_title("Linkwitz–Riley bậc 4: tổng phẳng", loc="left")
    for k in ("bass", "mid", "treble"):
        ax[1].semilogx(f, db(bw[k]), color=C[k], lw=1.8)
    ax[1].semilogx(f, db(s_bw), color="#33322e", lw=2.4, ls="--", label="Tổng 3 dải")
    ax[1].set_title("Butterworth bậc 2 thường: tổng bị lệch", loc="left")
    for a in ax:
        a.set_xlim(20, 20000); a.set_ylim(-40, 6); a.set_xlabel("Tần số (Hz)"); a.axvline(F1, color="#999", lw=0.8); a.axvline(F2, color="#999", lw=0.8)
        a.legend(loc="lower center", fontsize=8.5)
    ax[0].set_ylabel("Độ lợi (dB)")
    fig.tight_layout(); fig.savefig(os.path.join(RES, "eq_bands.png")); plt.close(fig)

    fig, ax = plt.subplots(figsize=(9, 4.2))
    settings = [((0, 0, 0), "#33322e", "tất cả 0 dB"), ((12, 0, 0), C["bass"], "bass +12 dB"),
                ((0, -12, 0), C["mid"], "mid −12 dB"), ((0, 0, 12), C["treble"], "treble +12 dB"),
                ((-6, 6, -6), "#e87ba4", "bass −6, mid +6, treble −6")]
    for gs, col, lab in settings:
        g = [10 ** (d / 20) for d in gs]
        h = g[0] * bq["bass"] + g[1] * bq["mid"] + g[2] * bq["treble"]
        ax.semilogx(f, db(h), color=col, lw=2, label=lab)
    ax.set_xlim(20, 20000); ax.set_ylim(-15, 15); ax.set_xlabel("Tần số (Hz)"); ax.set_ylabel("Độ lợi (dB)")
    ax.set_title("Đáp ứng của equalizer với một số cách chỉnh gain (hệ số Q2.24)", loc="left")
    ax.legend(loc="lower left", fontsize=8.5, ncol=2)
    fig.tight_layout(); fig.savefig(os.path.join(RES, "eq_settings.png")); plt.close(fig)

    open(os.path.join(RES, "design_summary.txt"), "w", encoding="utf-8").write("\n".join(lines) + "\n")
    print("\nwrote results/eq_bands.png, results/eq_settings.png, results/design_summary.txt")
