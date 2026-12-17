# -*- coding: utf-8 -*-
"""Mo hinh FIR / IIR chinh xac tung bit, doc he so truc tiep tu cac file
include cua RTL (rtl/fir_coefs.vh, rtl/iir_coefs.vh), nen phep kiem tra luon
dung dung he so cua phan cung. Phep tinh giong design_filters.py."""
import os
import re
import numpy as np

RTL = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), "rtl")
FIR_F, IIR_F, ST_W, GUARD = 19, 18, 26, 8


def _coefs(name):
    txt = open(os.path.join(RTL, name)).read()
    return [int(v) for v in re.findall(r"^\s*\d+:\s*\w+\s*=\s*(-?\d+);", txt, re.M)]


HQ = np.array(_coefs("fir_coefs.vh"), dtype=np.int64)
_iq = _coefs("iir_coefs.vh")
IQ = [_iq[5 * s:5 * s + 5] for s in range(len(_iq) // 5)]


def sat(v, bits):
    lo, hi = -(1 << (bits - 1)), (1 << (bits - 1)) - 1
    return np.minimum(np.maximum(v, lo), hi)


def fir_model(x):
    x = np.asarray(x, dtype=np.int64)
    acc = np.convolve(x, HQ)[:len(x)]
    return sat((acc + (1 << (FIR_F - 1))) >> FIR_F, 16)


def iir_model(x):
    out = np.zeros(len(x), dtype=np.int64)
    st = [[0, 0, 0, 0] for _ in IQ]
    for i, xi in enumerate(np.asarray(x, dtype=np.int64)):
        v = int(xi) << GUARD
        for s, c in enumerate(IQ):
            x1, x2, y1, y2 = st[s]
            acc = c[0] * v + c[1] * x1 + c[2] * x2 + c[3] * y1 + c[4] * y2
            y = int(sat(np.int64((acc + (1 << (IIR_F - 1))) >> IIR_F), ST_W))
            st[s] = [v, x1, y, y1]
            v = y
        out[i] = sat((v + (1 << (GUARD - 1))) >> GUARD, 16)
    return out
