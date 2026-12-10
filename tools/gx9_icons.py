"""
GOLD X9 - ICON LIBRARY
Every glyph is drawn with the same primitives the MQL4 renderer has
(pixel, hline, vline, rrect, rframe, blend), so the port is mechanical.
"""
from __future__ import annotations

import math

from gx9_ui import (Canvas, GOLD, GOLD_D, GOLD_DD, GOLD_HI, GOLD_L, mix, shade,
                    GREEN, RED, AMBER, CYAN, BLUE, PURPLE, TXT, TXT_MUT,
                    PANEL_B, CARD_B)


# ---------------------------------------------------------------------------
# brand / section marks
# ---------------------------------------------------------------------------
def gold_bars(c: Canvas, x, y, s):
    """Three stacked gold bullion bars - the Gold X9 mark."""
    def bar(bx, by, bw, bh, depth):
        for i in range(bh):
            t = i / max(1, bh - 1)
            col = mix(GOLD_HI, GOLD, t * 0.85)
            ww = bw - int(i * 0.18)
            c.hline(bx - ww // 2, bx + ww // 2, by + i, col)
        for i in range(depth):
            t = i / max(1, depth - 1)
            col = mix(GOLD_L, GOLD_D, t)
            extra = int(i * 0.24)
            c.hline(bx - bw // 2 - extra, bx + bw // 2 + extra, by + bh + i, col)
        c.hline(bx - bw // 2 + 1, bx + bw // 2 - 1, by, (255, 252, 224), 255)
        c.hline(bx - bw // 2 + 1, bx - bw // 2 + int(bw * 0.34), by + bh,
                mix(GOLD_HI, (255, 255, 255), 0.35), 255)

    bw = max(6, int(s * 0.34))
    bh = max(3, int(s * 0.12))
    dp = max(3, int(s * 0.14))
    bar(x + s // 2, y + bh // 2 + 1, bw, bh, dp)
    bar(x + int(s * 0.22), y + int(s * 0.50), bw, bh, int(dp * 1.15))
    bar(x + int(s * 0.78), y + int(s * 0.50), bw, bh, int(dp * 1.15))


def table(c, x, y, s, col=GOLD):
    rows = 3
    for r in range(rows):
        yy = y + 2 + r * max(3, (s - 3) // rows)
        c.hline(x + 1, x + s - 2, yy, mix(GOLD_HI, GOLD_D, 0.15 + r * 0.18), 255)
        for q in range(3):
            if q:
                c.vline(x + 1 + q * (s - 3) // 3, yy - max(2, s // 5), yy, shade(GOLD, 0.85), 235)


def shield(c, x, y, s, col=GOLD):
    """Badge/shield: rounded top plate tapering to a point (reference mark)."""
    cx = x + s // 2
    top = y + 1
    hh = max(8, int(s * 0.86))
    half = int(s * 0.42)
    for i in range(hh):
        t = i / max(1, hh - 1)
        ww = half if t < 0.52 else int(half * (1 - (t - 0.52) / 0.48) ** 0.85)
        if i < 2:                      # rounded shoulders
            ww = int(half * (0.62 + 0.38 * (i / 2.0)))
        c.hline(cx - ww, cx + ww, top + i, mix(GOLD_HI, GOLD_D, t * 0.9))
    # rim light on the left flank
    for i in range(hh):
        t = i / max(1, hh - 1)
        ww = half if t < 0.52 else int(half * (1 - (t - 0.52) / 0.48) ** 0.85)
        c.blend(cx - ww, top + i, (255, 250, 216), 150)
    # inner dark cut + bolt
    bw = max(2, int(s * 0.11))
    c.vline(cx, top + int(hh * 0.24), top + int(hh * 0.56), (28, 20, 6), bw)
    c.hline(cx - bw // 2, cx + bw // 2, top + int(hh * 0.66), (28, 20, 6), bw)


def wallet(c, x, y, s, col=GOLD):
    w, hh = max(6, int(s * 0.86)), max(5, int(s * 0.62))
    ox, oy = x + (s - w) // 2, y + (s - hh) // 2
    for i in range(hh):
        t = i / max(1, hh - 1)
        c.hline(ox, ox + w, oy + i, mix(GOLD_HI, GOLD_D, t * 0.8))
    c.hline(ox, ox + w, oy, GOLD_HI, 255)
    c.hline(ox, ox + w, oy + hh - 1, shade(GOLD_DD, 1.3), 255)
    # clasp plate
    cw = max(3, int(w * 0.30))
    chh = max(3, int(hh * 0.42))
    for i in range(chh):
        c.hline(ox + w - cw, ox + w - 1, oy + hh // 2 - chh // 2 + i,
                mix(GOLD_L, GOLD_D, i / max(1, chh)))
    c.hline(ox + w - cw, ox + w - 1, oy + hh // 2 - chh // 2, GOLD_HI, 255)


def gear(c, x, y, s, col=GOLD):
    cx, cy = x + s / 2.0, y + s / 2.0
    r_out, r_in = s * 0.48, s * 0.30
    for yy in range(s):
        for xx in range(s):
            dx, dy = xx + 0.5 - s / 2.0, yy + 0.5 - s / 2.0
            d = math.hypot(dx, dy)
            ang = math.atan2(dy, dx)
            tooth = (math.cos(ang * 8) * 0.5 + 0.5) ** 1.6
            rr = r_in + (r_out - r_in) * (0.30 + 0.70 * tooth)
            if d <= rr:
                if d < r_out * 0.30:
                    continue
                c.blend(x + xx, y + yy, mix(GOLD_HI, GOLD_D, (d / r_out) ** 1.4), 255)


def trophy(c, x, y, s, col=GOLD):
    cx = x + s // 2
    bw = int(s * 0.56)
    top = y + int(s * 0.06)
    hh = int(s * 0.40)
    for i in range(hh):
        t = i / max(1, hh - 1)
        ww = int(bw / 2 * (1 - t * 0.42))
        c.hline(cx - ww, cx + ww, top + i, mix(GOLD_HI, GOLD, t))
    c.hline(cx - bw // 2, cx + bw // 2, top, (255, 250, 220), 255)
    # handles
    for side in (-1, 1):
        hx = cx + side * (bw // 2)
        for i in range(int(s * 0.16)):
            c.blend(hx + side * (1 + i // 3), top + int(s * 0.08) + i, GOLD, 255)
            c.blend(hx + side * (1 + i // 3), top + int(s * 0.22) - i, GOLD, 255)
    # stem
    c.vline(cx, top + hh, y + int(s * 0.68), GOLD_L, 2)
    # base
    for i in range(int(s * 0.09)):
        ww = int(s * 0.20 - i * 0.5)
        c.hline(cx - ww, cx + ww, y + int(s * 0.68) + i, mix(GOLD_L, GOLD_D, i / 6))


def close_x(c, x, y, s, col=(168, 148, 120)):
    n = max(3, s)
    for i in range(n):
        c.blend(x + i, y + i, col, 235)
        c.blend(x + i, y + i + 1, col, 150)
        c.blend(x + n - 1 - i, y + i, col, 235)
        c.blend(x + n - 1 - i, y + i + 1, col, 150)


def check(c, x, y, s, col=GREEN):
    n = max(4, int(s))
    # long arm
    for i in range(int(n * 0.55)):
        xx = x + int(n * 0.30) + i
        yy = y + int(n * 0.62) - int(i * 1.15)
        c.blend(xx, yy, col, 255)
        c.blend(xx, yy + 1, col, 210)
    # short arm
    for i in range(int(n * 0.34)):
        c.blend(x + i, y + int(n * 0.34) + i, col, 255)
        c.blend(x + i, y + int(n * 0.34) + i + 1, col, 210)


def col_dash(c, x, y, s, col=(120, 130, 145)):
    c.hline(x - max(1, s // 4), x + max(1, s // 4), y, col, 235)


def dot(c, cx, cy, r, col, glow=True):
    if glow:
        for k in range(2, max(3, r + 2)):
            for i in range(0, 360, 4):
                a = math.radians(i)
                c.blend(int(cx + math.cos(a) * (r + k)), int(cy + math.sin(a) * (r + k)),
                        col, int(30 / (k - 1)))
    for yy in range(-r, r + 1):
        for xx in range(-r, r + 1):
            if xx * xx + yy * yy <= r * r:
                c.blend(cx + xx, cy + yy, col, 255)
    c.blend(cx - max(1, r // 2), cy - max(1, r // 2), mix(col, (255, 255, 255), 0.5), 200)


def bars(c, x, y, s, col=GREEN, n=4):
    bw = max(2, s // (n * 2 + 1))
    for i in range(n):
        hh = max(2, int(s * (0.34 + 0.20 * i)))
        bx = x + i * (bw + max(1, bw // 2))
        for k in range(hh):
            c.hline(bx, bx + bw - 1, y + s - 1 - k, mix(col, shade(col, 0.5), k / max(1, hh)), 255)


# ---------------------------------------------------------------------------
# telemetry glyphs
# ---------------------------------------------------------------------------
def clock(c, x, y, s, col):
    cx, cy, r = x + s / 2.0, y + s / 2.0, s / 2.0 - 1
    for i in range(0, 360 * 2):
        a = math.radians(i / 2.0)
        c.blend(int(cx + math.cos(a) * r), int(cy + math.sin(a) * r), col, 255)
        c.blend(int(cx + math.cos(a) * (r - 1)), int(cy + math.sin(a) * (r - 1)), col, 190)
    c.vline(int(cx), int(cy - r * 0.52), int(cy), col, 255)
    c.hline(int(cx), int(cx + r * 0.55), int(cy), col, 255)


def calendar(c, x, y, s, col):
    c.rrect(x + 1, y + 2, s - 1, s - 2, 2, (0, 0, 0), (0, 0, 0))  # no-op keep signature
    c.rframe(x + 1, y + 2, s - 2, s - 3, 2, col, shade(col, 0.8), shade(col, 0.65), 255)
    c.hline(x + 2, x + s - 3, y + 2, col, 235)
    c.hline(x + 2, x + s - 3, y + 3, shade(col, 0.8), 235)
    c.hline(x + 2, x + s - 3, y + int(s * 0.34), shade(col, 0.9), 235)
    for i in range(2):
        c.vline(x + 3 + i * (s - 7), y, y + 3, col, 255)


def tf_bars(c, x, y, s, col):
    bars(c, x, y, s, GOLD_L, 4)


def globe(c, x, y, s, col):
    cx, cy, r = x + s / 2.0, y + s / 2.0, s / 2.0 - 1
    for i in range(0, 360 * 2):
        a = math.radians(i / 2.0)
        c.blend(int(cx + math.cos(a) * r), int(cy + math.sin(a) * r), col, 255)
        c.blend(int(cx + math.cos(a) * (r - 1)), int(cy + math.sin(a) * (r - 1)), col, 170)
    # meridians / equator
    c.hline(int(cx - r * 0.92), int(cx + r * 0.92), int(cy), col, 200)
    c.vline(int(cx), int(cy - r * 0.95), int(cy + r * 0.95), col, 170)
    for k in (0.55,):
        for i in range(0, 360):
            a = math.radians(i)
            c.blend(int(cx + math.cos(a) * r * k), int(cy + math.sin(a) * r), col, 120)


def hourglass(c, x, y, s, col):
    cx = x + s // 2
    c.hline(cx - s // 3, cx + s // 3, y + 1, col, 255)
    c.hline(cx - s // 3, cx + s // 3, y + s - 2, col, 255)
    for i in range(2, s - 2):
        t = (i - 2) / max(1, s - 5)
        ww = int((s // 3) * (1 - abs(t * 2 - 1)))
        if ww >= 0:
            c.hline(cx - ww, cx + ww, y + i, col, 215)


def search(c, x, y, s, col):
    cx, cy, r = x + s * 0.42, y + s * 0.42, s * 0.30
    for i in range(0, 360 * 2):
        a = math.radians(i / 2.0)
        c.blend(int(cx + math.cos(a) * r), int(cy + math.sin(a) * r), col, 255)
        c.blend(int(cx + math.cos(a) * (r - 1)), int(cy + math.sin(a) * (r - 1)), col, 180)
    for i in range(int(s * 0.44)):
        c.blend(int(cx + r * 0.75 + i * 0.75), int(cy + r * 0.75 + i * 0.75), col, 255)
        c.blend(int(cx + r * 0.75 + i * 0.75) + 1, int(cy + r * 0.75 + i * 0.75), col, 255)


def gear_small(c, x, y, s, col=None):
    gear(c, x, y, s, col or (208, 214, 224))


def expand(c, x, y, s, col):
    g = max(3, s // 3)
    x2, y2 = x + s - 1, y + s - 1
    for t in range(2):
        c.hline(x, x + g - 1, y + t, col, 255)
        c.vline(x + t, y, y + g - 1, col, 255)
        c.hline(x2 - g + 1, x2, y + t, col, 255)
        c.vline(x2 - t, y, y + g - 1, col, 255)
        c.hline(x, x + g - 1, y2 - t, col, 255)
        c.vline(x + t, y2 - g + 1, y2, col, 255)
        c.hline(x2 - g + 1, x2, y2 - t, col, 255)
        c.vline(x2 - t, y2 - g + 1, y2, col, 255)


def chev(c, x, y, s, col, dirn=1):
    for i in range(s):
        c.blend(x + i, y - i, col, 235)
        c.blend(x + i, y + i, col, 235)


# ---------------------------------------------------------------------------
# command bar glyphs
# ---------------------------------------------------------------------------
def grid(c, x, y, s, col=GOLD):
    cell = max(2, (s - 2) // 4)
    for r in range(4):
        for q in range(4):
            if (r + q) % 2 == 0:
                bx, by = x + 1 + q * cell, y + 1 + r * cell
                c.hline(bx, min(x + s - 2, bx + cell - 2), by, col, 255)
                c.hline(bx, min(x + s - 2, bx + cell - 2), by + 1, shade(col, 0.75), 255)


def orders(c, x, y, s, col):
    c.rframe(x + 2, y + 2, s - 4, s - 4, 1, col, shade(col, 0.8), shade(col, 0.7), 235)
    for i in range(3):
        yy = y + 5 + i * max(2, (s - 10) // 3)
        c.hline(x + 5, x + s - 6, yy, col, 235)


def swings(c, x, y, s, col):
    pts = [(0.10, 0.72), (0.32, 0.44), (0.52, 0.60), (0.70, 0.26), (0.92, 0.44)]
    prev = None
    for (px_, py_) in pts:
        cur = (x + px_ * s, y + py_ * s)
        if prev:
            n = int(max(abs(cur[0] - prev[0]), abs(cur[1] - prev[1])) * 2) + 1
            for i in range(n + 1):
                t = i / n
                xx = int(prev[0] + (cur[0] - prev[0]) * t)
                yy = int(prev[1] + (cur[1] - prev[1]) * t)
                c.blend(xx, yy, col, 255)
                c.blend(xx + 1, yy, col, 200)
        prev = cur


def highlow(c, x, y, s, col):
    hs = [0.46, 0.74, 0.56, 0.90]
    bw = max(2, (s - 6) // 5)
    for i, hh in enumerate(hs):
        bx = x + 2 + i * (bw + max(1, bw // 2))
        top = y + s - 2 - int(s * hh)
        for k in range(y + s - 2 - top):
            c.hline(bx, bx + bw - 1, top + k, mix(col, shade(col, 0.55), k / max(1, int(s * hh))), 255)


def nav(c, x, y, s, col, kind):
    if kind == "first":
        c.vline(x, y + 1, y + s - 2, col, 255)
        for i in range((s - 3) // 2):
            c.hline(x + 2 + i, x + s - 2 - i, y + s // 2 - i, col, 255)
            c.hline(x + 2 + i, x + s - 2 - i, y + s // 2 + i, col, 255)
    elif kind == "last":
        c.vline(x + s - 1, y + 1, y + s - 2, col, 255)
        for i in range((s - 3) // 2):
            c.hline(x + 1 + i, x + s - 3 - i, y + s // 2 - i, col, 255)
            c.hline(x + 1 + i, x + s - 3 - i, y + s // 2 + i, col, 255)
    elif kind == "play":
        for i in range(int(s * 0.72)):
            t = i / max(1, int(s * 0.72))
            ww = int((1 - abs(t * 2 - 1)) * s * 0.34)
            c.hline(x + 2, x + 2 + ww, y + 1 + i, col, 255)


# ---------------------------------------------------------------------------
# KPI art
# ---------------------------------------------------------------------------
def kpi_bars(c, x, y, s, col=GOLD):
    hs = [0.46, 0.86, 0.64]
    bw = max(3, s // 5)
    for i, hh in enumerate(hs):
        bx = x + i * (bw + max(2, bw // 2))
        top = y + s - int(s * hh)
        for k in range(int(s * hh)):
            c.hline(bx, bx + bw - 1, top + k, mix(GOLD_HI, GOLD_D, k / max(1, int(s * hh))), 255)
        c.hline(bx, bx + bw - 1, top, (255, 248, 210), 255)


def kpi_eq(c, x, y, s, col=PURPLE):
    hs = [0.34, 0.55, 0.78, 0.62]
    bw = max(2, s // 7)
    for i, hh in enumerate(hs):
        bx = x + i * (bw + max(1, bw // 2))
        top = y + s - int(s * hh)
        for k in range(int(s * hh)):
            c.hline(bx, bx + bw - 1, top + k, mix(mix(col, (255, 255, 255), 0.30), shade(col, 0.55), k / max(1, int(s * hh))), 255)


def win_ring(c, x, y, s, pct):
    cx, cy, r = x + s // 2, y + s // 2, s // 2 - 2
    for i in range(0, 360 * 2):
        a = math.radians(i / 2.0 - 90)
        on = (i / 720.0) <= pct
        col = GREEN if on else (24, 52, 38)
        for k in range(4):
            c.blend(int(cx + math.cos(a) * (r - k)), int(cy + math.sin(a) * (r - k)), col, 255)
    # arrow head (play-like)
    for i in range(int(s * 0.26)):
        t = i / max(1, int(s * 0.26))
        ww = int((1 - abs(t * 2 - 1)) * s * 0.14)
        c.hline(cx - int(s * 0.06), cx - int(s * 0.06) + ww, cy - int(s * 0.13) + i, GREEN, 255)


def coins(c, x, y, s, col=GOLD_L):
    w = int(s * 0.84)
    hh = max(3, int(s * 0.18))
    for i in range(3):
        cy = y + s - hh - i * int(s * 0.21)
        for k in range(hh):
            c.hline(x + (s - w) // 2, x + (s - w) // 2 + w, cy + k, mix(GOLD_HI, GOLD_D, k / max(1, hh)))
        c.hline(x + (s - w) // 2, x + (s - w) // 2 + w, cy, (255, 250, 214), 255)
        c.hline(x + (s - w) // 2, x + (s - w) // 2 + w, cy + hh - 1, shade(GOLD_DD, 1.4), 255)


def eq_icon(c, x, y, s):
    for i in range(s - 2):
        t = i / max(1, s - 3)
        ww = int((s * 0.34) * t)
        c.hline(x + 2, x + 2 + ww, y + s - 2 - i, GOLD, 255)
    pts = [(0.05, 0.78), (0.32, 0.58), (0.55, 0.66), (0.78, 0.32), (0.98, 0.18)]
    prev = None
    for (px_, py_) in pts:
        cur = (x + 2 + px_ * (s - 4), y + py_ * s)
        if prev:
            n = int(max(abs(cur[0] - prev[0]), abs(cur[1] - prev[1])) * 2) + 1
            for i in range(n + 1):
                t = i / n
                xx = int(prev[0] + (cur[0] - prev[0]) * t)
                yy = int(prev[1] + (cur[1] - prev[1]) * t)
                c.blend(xx, yy, GOLD_L, 255)
                c.blend(xx, yy + 1, GOLD, 200)
        prev = cur


def equity_graph(c, x, y, w, h, seed_pct=0.52):
    """Cyan equity line + area fill + gold dashed HWM staircase."""
    import random
    rnd = random.Random(7)
    n = max(40, w // 4)
    eq = []
    v = 0.10
    for i in range(n):
        t = i / (n - 1)
        v = 0.10 + 0.72 * (t ** 0.9) + (rnd.random() - 0.5) * 0.055
        eq.append(min(0.97, max(0.02, v)))
    # HWM staircase (running max, quantised)
    hw = []
    cm = 0.0
    for vv in eq:
        if vv > cm:
            cm = vv
        hw.append(min(0.99, cm + 0.06))
    # --- SMOOTH (r8): resample to pixel width, then a radius-4 box blur twice.
    # Mirrors PU_EquityCurve(); the raw series stepped once per trade and read
    # as a jagged comb in the panel.
    rs = []
    for xx in range(w):
        fv = xx / w * (n - 1)
        i0 = int(fv); i1 = min(i0 + 1, n - 1); fr = fv - i0
        rs.append(eq[i0] * (1 - fr) + eq[i1] * fr)
    for _ in range(2):
        t = rs[:]
        for q in range(4, w - 4):
            rs[q] = sum(t[q - 4:q + 5]) / 9.0
    # area fill
    for xx in range(w):
        yv = y + h - int(rs[xx] * h)
        for yy in range(yv, y + h):
            t = (yy - yv) / max(1, y + h - yv)
            c.blend(x + xx, yy, (26, 104, 190), int(150 * (1 - t) ** 1.3 + 26))
    # line
    for xx in range(w - 1):
        y0 = y + h - int(rs[xx] * h)
        y1 = y + h - int(rs[min(xx + 1, w - 1)] * h)
        c.vline(x + xx, min(y0, y1), max(y0, y1), (58, 190, 240), 255)
        c.blend(x + xx, min(y0, y1), (150, 230, 255), 255)
    # gold dashed HWM
    for xx in range(w):
        idx = int(xx / w * (n - 1))
        if (xx // 5) % 2 == 0:
            yy = y + h - int(hw[idx] * h)
            c.blend(x + xx, yy, GOLD_L, 240)
            c.blend(x + xx, yy + 1, shade(GOLD, 0.8), 120)


# ---------------------------------------------------------------------------
# dock action glyphs
# ---------------------------------------------------------------------------
def big_x(c, x, y, s, col=RED):
    th = max(2, s // 5)
    for i in range(s - 2):
        for k in range(th):
            c.blend(x + 1 + i, y + 1 + i + k - th // 2, col, 255)
            c.blend(x + s - 2 - i, y + 1 + i + k - th // 2, col, 255)


def cart(c, x, y, s, col=GREEN):
    u = s / 22.0
    # handle
    c.vline(x + 1 * u, y + 2 * u, y + 6 * u, col, 2)
    c.hline(x + 1 * u, x + 4 * u, y + 2 * u, col, 2)
    # basket
    for i in range(int(11 * u)):
        t = i / max(1, int(11 * u))
        c.hline(x + 4 * u, x + 20 * u - i * 0.35 * u, y + 6 * u + i, col, 255)
    # rim
    c.hline(x + 4 * u, x + 20 * u, y + 6 * u, mix(col, (255, 255, 255), 0.4), 255)
    # vertical ribs
    for q in (7, 11, 15):
        c.vline(x + q * u, y + 8 * u, y + 13 * u, shade(col, 0.55), 220)
    c.hline(x + 5 * u, x + 19 * u, y + 15 * u, mix(col, (0, 0, 0), 0.25), 255)
    # wheels
    for wx in (8, 17):
        for yy in range(-2, 3):
            for xx in range(-2, 3):
                if xx * xx + yy * yy <= 4:
                    c.blend(x + wx * u + xx, y + 18 * u + yy, col, 255)


def trash(c, x, y, s, col=AMBER):
    u = s / 22.0
    c.hline(x + 3 * u, x + 19 * u, y + 5 * u, mix(col, (255, 255, 255), 0.30), 255)
    c.hline(x + 3 * u, x + 19 * u, y + 6 * u, shade(col, 0.8), 255)
    c.hline(x + 8 * u, x + 14 * u, y + 2 * u, col, 255)
    c.vline(x + 8 * u, y + 2 * u, y + 4 * u, col, 220)
    c.vline(x + 14 * u, y + 2 * u, y + 4 * u, col, 220)
    for i in range(int(13 * u)):
        t = i / max(1, int(13 * u))
        ins = int(t * 1.6 * u)
        c.hline(x + 4 * u + ins, x + 18 * u - ins, y + 7 * u + i, mix(col, shade(col, 0.42), t), 255)
    for q in (8, 11, 14):
        c.vline(x + q * u, y + 9 * u, y + 17 * u, (26, 18, 6), 200)


def scale(c, x, y, s, col=CYAN):
    u = s / 22.0
    cx = x + 11 * u
    c.vline(cx, y + 3 * u, y + 19 * u, col, 2)
    c.hline(x + 3 * u, x + 19 * u, y + 5 * u, col, 2)
    c.hline(cx - 3 * u, cx + 3 * u, y + 19 * u, col, 2)
    for side in (-1, 1):
        px_ = cx + side * 7 * u
        c.vline(px_, y + 5 * u, y + 11 * u, col, 1)
        c.hline(px_ - 3.5 * u, px_ + 3.5 * u, y + 11 * u, col, 255)
        for i in range(int(2.5 * u)):
            c.hline(px_ - 3.5 * u + i, px_ + 3.5 * u - i, y + 12 * u + i, shade(col, 0.75), 220)


def trail(c, x, y, s, col=PURPLE):
    u = s / 22.0
    pts = [(2, 18), (7, 11), (10, 14), (16, 6), (20, 3)]
    prev = None
    for (ax, ay) in pts:
        cur = (x + ax * u, y + ay * u)
        if prev:
            n = int(max(abs(cur[0] - prev[0]), abs(cur[1] - prev[1])) * 1.5) + 1
            for i in range(n + 1):
                t = i / n
                xx = prev[0] + (cur[0] - prev[0]) * t
                yy = prev[1] + (cur[1] - prev[1]) * t
                c.blend(xx, yy, col, 255)
                c.blend(xx, yy + 1, col, 220)
                c.blend(xx + 1, yy, col, 140)
        prev = cur
    # arrow head
    for i in range(int(4 * u)):
        c.hline(x + (19 * u - i), x + 21 * u, y + 3 * u + i, col, 255)
        c.hline(x + (19 * u - i), x + 21 * u, y + 3 * u - i, col, 255)


def pause(c, x, y, s, col=BLUE):
    u = s / 22.0
    for k in (0, 1):
        bx = x + (6 + k * 6) * u
        for i in range(int(13 * u)):
            t = i / max(1, int(13 * u))
            c.hline(bx, bx + 3 * u, y + 4 * u + i,
                    mix(mix(col, (255, 255, 255), 0.35), shade(col, 0.65), t), 255)


def play(c, x, y, s, col=GREEN):
    u = s / 22.0
    for i in range(int(15 * u)):
        t = i / max(1, int(15 * u))
        ww = (1 - abs(t * 2 - 1)) * 8 * u
        c.hline(x + 6 * u, x + 6 * u + ww, y + 3.5 * u + i,
                mix(mix(col, (255, 255, 255), 0.30), shade(col, 0.7), t), 255)


def power(c, x, y, s, col=CYAN):
    u = s / 22.0
    cx, cy, r = x + 11 * u, y + 12 * u, 7.2 * u
    for i in range(0, 720):
        a = math.radians(i / 2.0)
        # leave a gap at the top
        if -math.pi / 2 - 0.42 < a < -math.pi / 2 + 0.42:
            continue
        for k in range(2):
            c.blend(cx + math.cos(a) * (r - k), cy + math.sin(a) * (r - k), col, 255)
    c.vline(cx, y + 2 * u, y + 10 * u, col, 2)


def candles(c, x, y, w, h, seed=11):
    """Preview stand-in for the native MT4 candles (MQL4 draws the real ones)."""
    import random
    rnd = random.Random(seed)
    n = max(18, w // 11)
    bw = max(2, int(w / n * 0.62))
    price = 0.30
    bars = []
    t = 0.30
    for i in range(n):
        t = min(0.97, max(0.03, t + 0.0045 + (rnd.random() - 0.44) * 0.05))
        o = t
        cl = min(0.99, max(0.02, t + (rnd.random() - 0.48) * 0.055))
        hi = min(0.995, max(o, cl) + rnd.random() * 0.022)
        lo = max(0.005, min(o, cl) - rnd.random() * 0.022)
        bars.append((o, cl, hi, lo))
        t = cl
    step = w / n
    for i, (o, cl, hi, lo) in enumerate(bars):
        cx = int(x + i * step + step / 2)
        up = cl >= o
        col = (16, 200, 96) if up else (238, 62, 74)
        col2 = (10, 150, 72) if up else (176, 40, 52)
        yy = lambda p: int(y + h - p * h)
        c.vline(cx, yy(hi), yy(lo), col2, 255)
        top, bot = yy(max(o, cl)), yy(min(o, cl))
        for yy2 in range(top, bot + 1):
            tt = (yy2 - top) / max(1, bot - top)
            c.hline(cx - bw // 2, cx + bw // 2, yy2, mix(col, col2, tt * 0.75), 255)
