"""
GOLD X9 - PREMIUM BLACK & GOLD DESIGN SYSTEM
==================================================================
Single source of truth for the dashboard visual language.

This module is the *design canvas*: it rasterizes every skin exactly the
way the MQL4 module (Gold_X9_UI_Premium.mqh) does at runtime, so the
preview PNG and the live terminal agree pixel for pixel.

Everything here is measured from the approved reference
(docs/UI_DISCREPANCY_REPORT.md) - not invented.

Layout is expressed in REFERENCE LOGICAL UNITS (1672 x 941) and scaled by
one factor, exactly as PanelGeometry() does in MQL4.
"""
from __future__ import annotations

import math
from dataclasses import dataclass

from PIL import Image, ImageDraw, ImageFont

# ----------------------------------------------------------------------------
# 1. PALETTE  (sampled from the approved reference)
# ----------------------------------------------------------------------------
GOLD_HI = (255, 238, 170)   # metallic highlight
GOLD_L  = (250, 202, 92)    # gold light
GOLD    = (222, 164, 46)    # gold base
GOLD_D  = (146, 98, 18)     # gold shadow
GOLD_DD = (78, 50, 8)       # gold deep
AMBER   = (255, 184, 48)

BG_PAGE = (10, 11, 13)
PANEL_T = (23, 25, 29)      # panel gradient top
PANEL_B = (13, 14, 17)      # panel gradient bottom
PANEL_W = (26, 22, 16)      # warm tint at the very bottom
CARD_T  = (27, 31, 37)
CARD_B  = (15, 19, 24)
HDR_T   = (26, 29, 34)
HDR_B   = (18, 20, 24)
INSET   = (8, 9, 11)
LINE    = (44, 48, 55)
LINE_W  = (58, 46, 24)

TXT_HI  = (240, 244, 250)
TXT     = (214, 221, 231)
TXT_MUT = (138, 148, 163)
TXT_DIM = (92, 101, 114)

GREEN   = (34, 226, 122)
GREEN_D = (12, 96, 52)
RED     = (255, 74, 92)
RED_D   = (104, 20, 28)
CYAN    = (46, 196, 232)
BLUE    = (64, 150, 245)
PURPLE  = (138, 120, 255)

CHART_BG   = (5, 7, 10)
CHART_GRID = (24, 28, 34)

BTN_RED    = (58, 12, 16)
BTN_GREEN  = (8, 40, 24)
BTN_AMBER  = (44, 26, 8)
BTN_BLUE   = (12, 30, 52)
BTN_PURPLE = (32, 18, 56)
BTN_TEAL   = (8, 34, 46)
BTN_SLATE  = (22, 25, 31)


def mix(a, b, t):
    t = 0.0 if t < 0 else (1.0 if t > 1 else t)
    return (int(a[0] + (b[0] - a[0]) * t),
            int(a[1] + (b[1] - a[1]) * t),
            int(a[2] + (b[2] - a[2]) * t))


def shade(c, f):
    return (max(0, min(255, int(c[0] * f))),
            max(0, min(255, int(c[1] * f))),
            max(0, min(255, int(c[2] * f))))


# ----------------------------------------------------------------------------
# 2. LAYOUT  (mirrored 1:1 by PanelGeometry() in MQL4)
# ----------------------------------------------------------------------------
REF_W = 1672.0
REF_H = 941.0


@dataclass
class Rect:
    x: int
    y: int
    w: int
    h: int

    @property
    def r(self):
        return self.x + self.w

    @property
    def b(self):
        return self.y + self.h


@dataclass
class Layout:
    s: float
    W: int
    H: int
    brand: Rect
    account: Rect
    risk: Rect
    trades: Rect
    strat: Rect
    telemetry: Rect
    chart: Rect          # outer chart bezel
    plot: Rect           # plotting surface (native candles live here)
    cmdbar: Rect
    dock: Rect
    pa_head: Rect
    pa_kpi: Rect
    pa_perf: Rect
    pa_equity: Rect
    time_axis: Rect      # native MT4 date scale strip


# ---- reference geometry (measured from the approved design) ----------------
REF_BRAND = (12, 11, 470, 74)
REF_ACCOUNT = (12, 94, 470, 150)
REF_RISK = (12, 252, 470, 150)
REF_TRADES = (12, 410, 470, 110)
REF_STRAT = (12, 527, 470, 369)

REF_TELEMETRY = (483, 11, 705, 74)
REF_CHART = (483, 90, 705, 610)
REF_CMDBAR = (483, 708, 705, 65)
REF_DOCK = (483, 784, 705, 113)

REF_PA_HEAD = (1197, 11, 460, 53)
REF_PA_KPI = (1197, 72, 460, 126)
REF_PA_PERF = (1197, 208, 460, 270)
REF_PA_EQ = (1197, 485, 460, 411)

REF_RIGHT_EDGE = 1657
REF_BOTTOM = 896


def geometry(W: int, H: int, price_scale: int = 0, date_scale: int = 30) -> Layout:
    """Single-scale layout: everything derives from one factor, exactly as
    PanelGeometry() does in MQL4."""
    avail_w = max(600, W - price_scale)
    s = min(avail_w / REF_RIGHT_EDGE, (H - date_scale) / REF_BOTTOM)
    s = max(0.50, min(s, 1.45))

    def R(t):
        return Rect(int(round(t[0] * s)), int(round(t[1] * s)),
                    int(round(t[2] * s)), int(round(t[3] * s)))

    brand = R(REF_BRAND)
    account = R(REF_ACCOUNT)
    risk = R(REF_RISK)
    trades = R(REF_TRADES)
    strat = R(REF_STRAT)

    # right column is right-aligned to the price scale
    right_edge = int(round(REF_RIGHT_EDGE * s))
    pa_head = R(REF_PA_HEAD)
    pa_kpi = R(REF_PA_KPI)
    pa_perf = R(REF_PA_PERF)
    pa_eq = R(REF_PA_EQ)
    for r in (pa_head, pa_kpi, pa_perf, pa_eq):
        r.x = right_edge - r.w

    telemetry = R(REF_TELEMETRY)
    chart = R(REF_CHART)
    cmdbar = R(REF_CMDBAR)
    dock = R(REF_DOCK)

    # center column stretches with the window (left panel + equity column fixed)
    cx = brand.r + int(round(9 * s))
    cw = pa_head.x - int(round(9 * s)) - cx
    for r, ref in ((telemetry, REF_TELEMETRY), (chart, REF_CHART),
                   (cmdbar, REF_CMDBAR), (dock, REF_DOCK)):
        r.x = cx
        r.w = cw

    # --- bottom-anchored center stack: when the window is squarer than the
    # design the dock is pinned to the chart bottom and the tall columns
    # stretch to meet it (mirrors PanelGeometry() in MQL4).
    bottom_y = H - date_scale - int(round(11 * s))
    dock.y = bottom_y - dock.h
    cmdbar.y = dock.y - int(round(5 * s)) - cmdbar.h
    chart.y = int(round(REF_CHART[1] * s))
    chart.h = (cmdbar.y - int(round(5 * s))) - chart.y
    telemetry.y = int(round(REF_TELEMETRY[1] * s))

    tall_bottom = dock.y + dock.h

    hdr_h = int(round(40 * s))
    axis_w = int(round(62 * s))          # in-bezel price ruler
    plot = Rect(chart.x + int(round(12 * s)), chart.y + hdr_h + int(round(10 * s)),
                chart.w - int(round(24 * s)) - axis_w, 0)
    plot.h = chart.b - int(round(40 * s)) - plot.y

    time_axis = Rect(chart.x, plot.b, chart.w, int(round(40 * s)))

    # left column bottom-anchored so density never collapses
    strat.h = tall_bottom - strat.y
    pa_eq.h = tall_bottom - pa_eq.y

    return Layout(s, W, H, brand, account, risk, trades, strat,
                  telemetry, chart, plot, cmdbar, dock,
                  pa_head, pa_kpi, pa_perf, pa_eq, time_axis)


# ----------------------------------------------------------------------------
# 3. RASTER PRIMITIVES (ported verbatim to MQL4)
# ----------------------------------------------------------------------------
class Canvas:
    """ARGB canvas + the exact primitives the MQL4 renderer implements."""

    def __init__(self, w, h, bg=(0, 0, 0)):
        self.w, self.h = w, h
        self.px = [bg] * (w * h)

    # -- raw ----------------------------------------------------------------
    def set(self, x, y, c):
        x = int(x)
        y = int(y)
        if 0 <= x < self.w and 0 <= y < self.h:
            self.px[y * self.w + x] = c

    def blend(self, x, y, c, a):
        x = int(x)
        y = int(y)
        a = int(a)
        if not (0 <= x < self.w and 0 <= y < self.h) or a <= 0:
            return
        if a >= 255:
            self.px[y * self.w + x] = c
            return
        i = y * self.w + x
        d = self.px[i]
        k = a / 255.0
        self.px[i] = (int(d[0] + (c[0] - d[0]) * k),
                      int(d[1] + (c[1] - d[1]) * k),
                      int(d[2] + (c[2] - d[2]) * k))

    def get(self, x, y):
        if 0 <= x < self.w and 0 <= y < self.h:
            return self.px[y * self.w + x]
        return (0, 0, 0)

    def hline(self, x0, x1, y, c, a=255):
        x0, x1, y = int(x0), int(x1), int(y)
        if x1 < x0:
            x0, x1 = x1, x0
        for x in range(x0, x1 + 1):
            self.blend(x, y, c, a)

    def vline(self, x, y0, y1, c, a=255):
        x, y0, y1 = int(x), int(y0), int(y1)
        if y1 < y0:
            y0, y1 = y1, y0
        for y in range(y0, y1 + 1):
            self.blend(x, y, c, a)

    def vgrad(self, x0, y0, x1, y1, top, bot):
        hh = max(1, y1 - y0)
        for y in range(y0, y1 + 1):
            c = mix(top, bot, (y - y0) / hh)
            self.hline(x0, x1, y, c)

    def glow_h(self, x0, x1, y, c, radius, strength=210, up=False, down=False):
        """Warm bloom around a 1px light line."""
        for r in range(1, radius + 1):
            a = int(strength * (1.0 - r / (radius + 1.0)) ** 2.2)
            if a <= 1:
                continue
            if up or not down:
                self.hline(x0, x1, y - r, c, a)
            if down or not up:
                self.hline(x0, x1, y + r, c, a)

    # -- rounded rect -------------------------------------------------------
    def rrect(self, x, y, w, h, r, top, bot=None, warm=None):
        if bot is None:
            bot = top
        if w < 2 or h < 2:
            return
        r = max(0, min(r, w // 2, h // 2))
        for yy in range(h):
            t = yy / max(1, h - 1)
            c = mix(top, bot, t)
            if warm is not None:
                c = mix(c, warm, t * t * 0.55)
            for xx in range(w):
                if r > 0:
                    dx = 0
                    dy = 0
                    if xx < r:
                        dx = r - xx - 0.5
                    elif xx >= w - r:
                        dx = xx - (w - r) + 0.5
                    if yy < r:
                        dy = r - yy - 0.5
                    elif yy >= h - r:
                        dy = yy - (h - r) + 0.5
                    if dx > 0 and dy > 0:
                        d = math.hypot(dx, dy)
                        if d > r:
                            continue
                        a = 255 if d < r - 1 else int(255 * (r - d))
                        self.blend(x + xx, y + yy, c, a)
                        continue
                self.set(x + xx, y + yy, c)

    def rframe(self, x, y, w, h, r, top, mid, bot, alpha=255, inset=0):
        """Anti-aliased 1px metallic outline on a rounded rect."""
        x += inset
        y += inset
        w -= 2 * inset
        h -= 2 * inset
        if w < 2 or h < 2:
            return
        for yy in range(h):
            t = yy / max(1, h - 1)
            c = mix(top, bot, t) if t > 0.5 else mix(top, mid, t * 2)
            for xx in range(w):
                on = False
                aa = 255
                dx = 0
                dy = 0
                if xx < r:
                    dx = r - xx - 0.5
                elif xx >= w - r:
                    dx = xx - (w - r) + 0.5
                if yy < r:
                    dy = r - yy - 0.5
                elif yy >= h - r:
                    dy = yy - (h - r) + 0.5
                if dx > 0 and dy > 0:
                    d = math.hypot(dx, dy)
                    if abs(d - r) <= 0.75:
                        on = True
                        aa = int(255 * (1.0 - abs(d - r) / 0.9))
                elif dx > 0:
                    if abs(dx - r) <= 0.75:
                        on = True
                        aa = int(255 * (1.0 - abs(dx - r) / 0.9))
                elif dy > 0:
                    if abs(dy - r) <= 0.75:
                        on = True
                        aa = int(255 * (1.0 - abs(dy - r) / 0.9))
                else:
                    if xx == 0 or xx == w - 1 or yy == 0 or yy == h - 1:
                        on = True
                if on:
                    self.blend(x + xx, y + yy, c, int(alpha * aa / 255))

    # -- additive light (screen blend) --------------------------------------
    def add(self, x, y, c, a):
        """Screen-blend a warm light onto the surface (no alpha, no grey haze)."""
        x, y, a = int(x), int(y), int(a)
        if not (0 <= x < self.w and 0 <= y < self.h) or a <= 0:
            return
        if a > 255:
            a = 255
        i = y * self.w + x
        d = self.px[i]
        k = a / 255.0
        self.px[i] = (min(255, int(d[0] + (c[0] - d[0] * c[0] / 255.0) * k)),
                      min(255, int(d[1] + (c[1] - d[1] * c[1] / 255.0) * k)),
                      min(255, int(d[2] + (c[2] - d[2] * c[2] / 255.0) * k)))

    def add_hline(self, x0, x1, y, c, a):
        for x in range(int(x0), int(x1) + 1):
            self.add(x, y, c, a)

    def add_ring(self, cx, cy, r0, r1, c, a0, a1, arc_only=False):
        """Concentric additive bloom ring (all channels light up softly)."""
        cx, cy = int(cx), int(cy)
        for r in range(int(r0), int(r1) + 1):
            t = (r - r0) / max(1.0, (r1 - r0))
            aa = int(a0 + (a1 - a0) * t)
            if aa <= 0:
                continue
            n = max(24, int(r * 7))
            for i in range(n):
                ang = math.pi * 2 * i / n
                if arc_only and math.sin(ang) < -0.25:
                    continue
                self.add(cx + math.cos(ang) * r, cy + math.sin(ang) * r, c, aa)

    def hgrad_line(self, x0, x1, y, a, b, peak=1.0):
        n = max(1, x1 - x0)
        for x in range(x0, x1 + 1):
            t = (x - x0) / n
            k = math.sin(math.pi * t) ** 0.8 * peak
            self.blend(x, y, mix(a, b, t), int(255 * k))


# ----------------------------------------------------------------------------
# 4. PANEL SKIN
#    layer 1  outer bloom halo      (warm light bleeding onto the desk)
#    layer 2  body gradient         (charcoal -> obsidian -> warm bottom)
#    layer 3  inner bevel           (dark inset + top glass lift)
#    layer 4  metallic rim          (1px, light top / mid sides / bright bottom)
#    layer 5  rim light             (bottom sweep + top whisper + corner bloom)
#    layer 6  header plate          (tinted band + hairline separator)
# ----------------------------------------------------------------------------
def panel_skin(c: Canvas, r: Rect, rad=11, rim="both", header=0, bright=1.0,
               tint=None, hdr_tint=(38, 31, 18)):
    x, y, w, h = r.x, r.y, r.w, r.h
    rad = max(3, rad)

    # 1 - outer bloom (additive, so it glows instead of fogging)
    c.add_ring(x + w / 2, y + h / 2, max(w, h) * 0.5 + 6, max(w, h) * 0.5 + 6 + 7 + rad,
               GOLD, int(40 * bright), 0, True)

    # 2 - body
    top = tint or PANEL_T
    c.rrect(x, y, w, h, rad, top, PANEL_B, warm=PANEL_W)
    # deeper vignette at the sides so the centre reads brighter
    for i in range(4):
        c.hline(x + 1, x + w - 2, y + i, (34, 36, 42), 40 - i * 8)

    # 3 - inner bevel
    c.rframe(x + 2, y + 2, w - 4, h - 4, max(2, rad - 2), (52, 56, 64), (28, 30, 36), (16, 18, 22), 210)
    for i in range(2):
        c.hline(x + rad, x + w - rad - 1, y + 2 + i, (140, 148, 164), 30 - i * 12)

    # 4 - metallic rim: dark outer edge + bright inner edge (2px read)
    c.rframe(x, y, w, h, rad, shade(GOLD_D, 1.5), shade(GOLD_D, 1.15),
             shade(GOLD, 1.05), 255)
    c.rframe(x + 1, y + 1, w - 2, h - 2, max(2, rad - 1),
             shade(GOLD_HI, 0.92 * bright), shade(GOLD_L, 0.78 * bright),
             GOLD_HI, 255)

    # 5 - rim light (the reference signature: bright bottom sweep + corner bloom)
    if rim in ("bottom", "both"):
        c.hline(x + rad - 2, x + w - rad + 1, y + h - 1,
                mix(GOLD_HI, (255, 255, 255), 0.45), 255)
        c.hline(x + rad - 2, x + w - rad + 1, y + h - 2, GOLD_HI, int(210 * bright))
        for k in range(1, 10):
            aa = int(120 * bright * (1 - k / 10.0) ** 2.6)
            c.add_hline(x + rad - 1, x + w - rad, y + h - 1 - k, (255, 176, 56), aa)
        for k in range(1, 4):
            c.add_hline(x + rad - 1, x + w - rad, y + h - 1 + k, (255, 150, 40),
                        int(60 * bright * (1 - k / 4.0)))
    if rim in ("top", "both"):
        c.hgrad_line(x + int(w * 0.12), x + int(w * 0.88), y, GOLD_D, GOLD_D, 0.9)

    # 6 - header plate (a visibly distinct band, like the reference)
    if header > 0:
        for i in range(header - 1):
            t = i / max(1, header - 2)
            c.hline(x + 3, x + w - 4, y + 3 + i,
                    mix(mix(PANEL_T, hdr_tint, 0.72), shade(PANEL_T, 0.92), t), 255)
        c.hline(x + 4, x + w - 5, y + header, (96, 74, 34), 235)
        c.hline(x + 4, x + w - 5, y + header + 1, (10, 11, 13), 220)
        c.add_hline(x + rad, x + w - rad, y + header, GOLD, 60)


def card_skin(c: Canvas, r: Rect, rad=9, accent=None, top=CARD_T, bot=CARD_B):
    x, y, w, h = r.x, r.y, r.w, r.h
    if accent:
        c.add_ring(x + w / 2, y + h / 2, max(w, h) * 0.5 + 3, max(w, h) * 0.5 + 7,
                   accent, 22, 0, True)
    c.rrect(x, y, w, h, rad, top, bot)
    c.rframe(x, y, w, h, rad, (74, 79, 90), (50, 54, 62), (36, 39, 45), 245)
    for i in range(2):
        c.hline(x + rad, x + w - rad - 1, y + 1 + i, (150, 158, 172), 22 - i * 9)
    if accent:
        c.add_hline(x + 2, x + w - 3, y + 1, accent, 70)
        c.add_hline(x + 2, x + w - 3, y + h - 2, accent, 40)


# ----------------------------------------------------------------------------
# 5. BUTTON SKIN (dock) - reference: vertical colour ramp + gloss + bright rim
# ----------------------------------------------------------------------------
def button_skin(c: Canvas, r: Rect, base, glow, rad=9, pressed=False, hover=False):
    """Reference-accurate dock button: near-black tinted well, hairline
    bright coloured frame, soft colour bloom around the glyph."""
    x, y, w, h = r.x, r.y, r.w, r.h
    face = shade(base, 1.15)
    faceT = mix(face, (0, 0, 0), 0.25)
    faceB = mix(face, (0, 0, 0), 0.72)
    # 1 - outer bloom (additive, not a blur)
    c.add_ring(x + w / 2, y + h / 2, max(w, h) * 0.50, max(w, h) * 0.50 + 7,
               glow, 54 if hover else 34, 0, True)
    # 2 - face
    c.rrect(x, y, w, h, rad, faceT, faceB)
    # 3 - top gloss ribbon
    gh = max(3, h // 2)
    for i in range(gh):
        t = i / max(1, gh - 1)
        c.hline(x + rad, x + w - rad - 1, y + 1 + i, (255, 255, 255),
                int(26 * (1 - t) * (1.5 if hover else 1.0)))
    # 4 - frame: bright outer + dark inner bevel
    c.rframe(x, y, w, h, rad, mix(glow, (255, 255, 255), 0.35),
             shade(glow, 0.85), shade(glow, 0.70), 255 if hover else 226)
    c.rframe(x + 1, y + 1, w - 2, h - 2, max(1, rad - 1),
             mix(glow, (0, 0, 0), 0.55), mix(glow, (0, 0, 0), 0.72),
             mix(glow, (0, 0, 0), 0.60), 150)
    # 5 - rims
    c.add_hline(x + rad, x + w - rad, y + h - 1, glow, 170 if hover else 110)
    c.add_hline(x + rad, x + w - rad, y, glow, 90 if hover else 55)
    if pressed:
        for i in range(3):
            c.hline(x + rad, x + w - rad - 1, y + 2 + i, (0, 0, 0), 60)


def chip_skin(c: Canvas, r: Rect, selected, accent=GOLD_L, rad=6):
    x, y, w, h = r.x, r.y, r.w, r.h
    if selected:
        c.rrect(x, y, w, h, rad, (110, 84, 32), (56, 38, 10))
        c.rrect(x + 1, y + 1, w - 2, max(2, h // 2), max(0, rad - 1), (162, 124, 46), (110, 84, 32))
        c.rframe(x, y, w, h, rad, (255, 226, 140), GOLD_L, shade(GOLD_D, 1.2), 255)
        c.add_hline(x + rad, x + w - rad, y + h - 1, GOLD_HI, 120)
        c.add_hline(x + rad, x + w - rad, y, GOLD_HI, 80)
    else:
        c.rrect(x, y, w, h, rad, (36, 39, 46), (18, 20, 24))
        c.rframe(x, y, w, h, rad, (86, 91, 101), (56, 60, 68), (38, 41, 47), 235)
        c.add_hline(x + rad, x + w - rad, y + 1, (150, 158, 172), 26)


# ----------------------------------------------------------------------------
# 6. GAUGE (risk telemetry arcs)
# ----------------------------------------------------------------------------
def gauge(c: Canvas, cx, cy, radius, thick, pct, color, segs=25, gap=0.30):
    """Segmented 270-degree arc. pct is a *perceptual* fill (sqrt of the
    drawdown/limit ratio) so small drawdowns stay legible, exactly like the
    approved reference."""
    """Segmented 270-degree arc gauge with rounded caps and a lit top edge."""
    pct = max(0.0, min(1.0, pct))
    a0, a1 = math.radians(140), math.radians(400)
    total = a1 - a0
    seg_ang = total / float(segs)
    for i in range(segs):
        t0 = a0 + i * seg_ang + seg_ang * gap * 0.5
        t1 = a0 + (i + 1) * seg_ang - seg_ang * gap * 0.5
        on = (i + 0.5) / segs <= pct
        base = color if on else (38, 42, 48)
        for a in [t0 + (t1 - t0) * q / 24.0 for q in range(25)]:
            for k in range(thick):
                rr = radius - k
                tt = k / max(1, thick - 1)
                col = mix(mix(base, (255, 255, 255), 0.55 * (1 - tt) ** 2), shade(base, 0.55), tt)
                c.blend(int(cx + math.cos(a) * rr), int(cy + math.sin(a) * rr), col, 255)
        # rounded caps
        for cap in (t0, t1):
            for k in range(thick):
                rr = radius - thick // 2 - k
                c.blend(int(cx + math.cos(cap) * rr), int(cy + math.sin(cap) * rr),
                        shade(base, 0.8), 255)


# ----------------------------------------------------------------------------
# 7. FONT HELPERS
# ----------------------------------------------------------------------------
_FONTS = {}
FONT_DIR = "assets/fonts"


def font(size, weight=600):
    key = (size, weight)
    if key in _FONTS:
        return _FONTS[key]
    name = {400: "400", 500: "500", 600: "600", 700: "700", 800: "800"}[weight]
    path = f"{FONT_DIR}/inter-latin-{name}-normal.ttf"
    f = ImageFont.truetype(path, size)
    _FONTS[key] = f
    return f


def mono(size, weight=500):
    key = ("m", size, weight)
    if key in _FONTS:
        return _FONTS[key]
    f = ImageFont.truetype(f"{FONT_DIR}/jetbrains-mono-latin-{weight}-normal.ttf", size)
    _FONTS[key] = f
    return f


def draw_text(img: Image.Image, xy, text, size, color, weight=600, anchor="la", font_obj=None):
    d = ImageDraw.Draw(img)
    f = font_obj or font(size, weight)
    d.text(xy, text, font=f, fill=color, anchor=anchor)


def text_w(text, size, weight=600):
    f = font(size, weight)
    return f.getlength(text)
