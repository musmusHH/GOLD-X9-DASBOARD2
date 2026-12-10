"""
GOLD X9 - PREVIEW RENDERER (authoritative visual spec)

Phase 1 (raster): every skin, plate, icon, gauge and chart is drawn into an
                  ARGB canvas with the same primitives the MQL4 renderer uses.
Phase 2 (text):   all strings are drawn on top, mirroring OBJ_LABEL objects.

The MQL4 module (Gold_X9_UI_Premium.mqh) reproduces both phases 1:1, so this
PNG is an honest preview of the terminal output.
"""
from __future__ import annotations

import math
import os
import sys

from PIL import Image, ImageDraw

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from gx9_ui import *          # noqa: F401,F403
import gx9_ui as U
from gx9_icons import *      # noqa: F401,F403
import gx9_icons as IC

# ---------------------------------------------------------------------------
# sample state (mirrors what the EA feeds the panel)
# ---------------------------------------------------------------------------
SAMPLE = dict(
    symbol="XAUUSD", tf="M5", session="New York",
    clock="18:42:17", date="2026.12.09", countdown="00:17:43",
    balance=1248.75, equity=1265.40, free_margin=1220.15,
    margin_level=612.3, daily_dd=1.24, total_dd=4.87,
    max_daily_dd=10.0, max_total_dd=50.0, risk_status="SAFE", max_risk=2.0,
    sl_protect=True,
    trades=[dict(ticket=48271, type="BUY", lots=0.10, open=2654.72,
                 sl=2651.20, tp=2663.50, profit=24.80)],
    strategies=[
        (1, "D1", False, False, False, 2650.12, 2646.20, 2658.80, "OK"),
        (2, "D1", True, False, False, 2651.20, 2647.30, 2659.90, "PEND"),
        (3, "H4", False, True, False, 2652.10, 2648.20, 2660.70, "OK"),
        (4, "H4", False, False, True, 2650.95, 2647.80, 2659.30, "OK"),
        (5, "H1", False, True, False, 2651.70, 2647.90, 2660.80, "OK"),
        (7, "M15", True, False, True, 2653.10, 2649.50, 2662.30, "PEND"),
        (8, "M15", False, True, False, 2653.50, 2649.90, 2662.70, "OK"),
        (9, "M15", False, False, True, 2654.20, 2650.70, 2663.40, "OK"),
    ],
    kpi=dict(total_trades=247, win_rate=84.6, profit_factor=2.15, net=2847.60),
    perf=[("Today", 12, 10, 2, 185.60, 83.3),
          ("This Week", 64, 55, 9, 872.30, 85.9),
          ("This Month", 128, 108, 20, 1584.20, 84.4),
          ("Total", 247, 209, 38, 2847.60, 84.6)],
    pa_period="ALL",
    equity_pct=0.52,
)


# ---------------------------------------------------------------------------
def px(v, s):
    return int(round(v * s))


_ANCHOR = {"ca": "ma", "cm": "mm", "ra": "ra", "la": "la", "lm": "lm",
           "rm": "rm", "ma": "ma", "mm": "mm", "ms": "ms", "rs": "rs", "ls": "ls"}
TEXT_QUEUE = []


def Tx(img, xy, text, size, color, weight=600, anchor="la"):
    TEXT_QUEUE.append((xy[0], xy[1], text, max(6, int(round(size))), color,
                       weight, _ANCHOR.get(anchor, "la")))


def flush_text(img):
    for (x, y, text, size, color, weight, anchor) in TEXT_QUEUE:
        U.draw_text(img, (int(round(x)), int(round(y))), text, size, color, weight, anchor)
    TEXT_QUEUE.clear()


def TxtW(text, size, weight=600):
    return U.text_w(text, max(6, int(round(size))), weight)


def fit(size, text, maxw, weight=700, floor=8):
    """Shrink a font size until the string fits maxw (mirrors MQL4 AutoFit())."""
    sz = size
    while sz > floor and TxtW(text, sz, weight) > maxw:
        sz -= 0.5
    return sz


def cell(x, y, text, size, color, weight=500, maxw=0, anchor="la"):
    """Queue a table cell; the text auto-shrinks so columns never collide."""
    sz = size
    if maxw > 0:
        sz = fit(size, text, maxw, weight, max(6, size * 0.62))
    Tx(None, (x, y), text, sz, color, weight, anchor)


GOLD_TEXT = (255, 199, 84)
GOLD_TEXT_SH = (92, 54, 8)


def gold_title(img, xy, text, size, anchor="la"):
    """Metallic gold caption: warm drop shadow + bright gold face."""
    x, y = xy
    sz = max(6, int(round(size)))
    TEXT_QUEUE.append((x + 1, y + 1, text, sz, GOLD_TEXT_SH, 700, anchor))
    TEXT_QUEUE.append((x, y, text, sz, GOLD_TEXT, 700, anchor))


# ---------------------------------------------------------------------------
# 1. BRAND STRIP
# ---------------------------------------------------------------------------
def draw_brand(c, img, L, S):
    b = L.brand
    panel_skin(c, b, px(12, S), rim="bottom", bright=1.25)
    IC.gold_bars(c, b.x + px(14, S), b.y + px(8, S), px(50, S))
    # live pill
    pw, phh = px(74, S), px(27, S)
    pxr = b.r - px(15, S) - pw
    pyr = b.y + (b.h - phh) // 2
    c.rrect(pxr, pyr, pw, phh, px(13, S), (16, 52, 33), (10, 32, 22))
    c.rframe(pxr, pyr, pw, phh, px(13, S), (110, 255, 170), GREEN, shade(GREEN, 0.55), 240)
    c.add_hline(pxr + 6, pxr + pw - 7, pyr + phh - 1, GREEN, 70)
    IC.bars(c, pxr + px(11, S), pyr + px(7, S), px(13, S), GREEN, 4)
    Tx(img, (pxr + px(30, S), pyr + phh // 2 + 1), "Active", px(12.5, S), GREEN, 700, "lm")
    return dict(title=(b.x + px(70, S), b.y + px(9, S)),
                sub=(b.x + px(71, S), b.y + px(42, S)))


# ---------------------------------------------------------------------------
# 2. ACCOUNT OVERVIEW
# ---------------------------------------------------------------------------
def panel_head(c, img, r, icon, title, S, close_btn=False, hdr=None, size=16.5, tint=None):
    hdr = hdr if hdr else px(38, S)
    panel_skin(c, r, px(11, S), rim="both", header=hdr, bright=0.98, tint=tint)
    icon(c, r.x + px(15, S), r.y + (hdr - px(22, S)) // 2, px(22, S))
    gold_title(img, (r.x + px(45, S), r.y + hdr // 2 - px(10, S)), title, px(size, S))
    if close_btn:
        IC.close_x(c, r.r - px(24, S), r.y + px(14, S), px(10, S), (168, 142, 108))
    return hdr


def draw_account(c, img, L, S, D):
    a = L.account
    hdr = panel_head(c, img, a, IC.table, "Account Overview", S)
    rows = [
        ("Balance", "$" + f"{D['balance']:,.2f}", TXT_HI, "Margin Level",
         f"{D['margin_level']:.1f}%", GREEN if D["margin_level"] > 200 else AMBER),
        ("Equity", "$" + f"{D['equity']:,.2f}", TXT_HI, "Daily DD",
         f"-{D['daily_dd']:.2f}%", RED),
        ("Free Margin", "$" + f"{D['free_margin']:,.2f}", TXT_HI, "Total DD",
         f"-{D['total_dd']:.2f}%", RED),
    ]
    top = a.y + hdr + px(5, S)
    rh = (a.b - top - px(6, S)) / 3.0
    c.vline(a.x + px(243, S), top + px(3, S), a.b - px(9, S), (56, 50, 38), 160)
    for i, (l1, v1, col1, l2, v2, col2) in enumerate(rows):
        y = top + int(i * rh) + px(4, S)
        cell(a.x + px(17, S), y, l1, px(14, S), TXT, 500, px(96, S))
        cell(a.x + px(230, S), y, v1, px(14.5, S), col1, 700, px(104, S), "ra")
        cell(a.x + px(256, S), y, l2, px(14, S), TXT, 500, px(98, S))
        cell(a.x + px(452, S), y, v2, px(14.5, S), col2, 700, px(96, S), "ra")


# ---------------------------------------------------------------------------
# 3. RISK TELEMETRY
# ---------------------------------------------------------------------------
def draw_risk(c, img, L, S, D):
    rk = L.risk
    hdr = panel_head(c, img, rk, IC.shield, "Risk Telemetry", S, close_btn=True)
    gy = rk.y + hdr + px(58, S)
    specs = [(rk.x + px(78, S), D["daily_dd"], D["max_daily_dd"], "Daily DD", GREEN),
             (rk.x + px(203, S), D["total_dd"], D["max_total_dd"], "Total DD", AMBER)]
    for (gx, val, mx, lbl, base) in specs:
        # perceptual fill: sqrt compresses the huge headroom (10% / 50% limits)
        # so a 1.24% drawdown still reads as a visible arc, as in the reference
        u = max(0.0, val) / max(0.01, mx)          # true limit utilisation
        pct = min(1.0, math.sqrt(u))
        col = RED if u >= 0.75 else (AMBER if u >= 0.45 else base)
        gauge(c, gx, gy, px(46, S), max(5, px(8, S)), pct, col, segs=22)
        Tx(img, (gx, gy - px(10, S)), f"{val:.2f}%", px(18, S), TXT_HI, 700, "mm")
        Tx(img, (gx, gy + px(12, S)), lbl, px(12, S), TXT, 500, "mm")
    c.vline(rk.x + px(140, S), rk.y + hdr + px(16, S), rk.b - px(20, S), (52, 46, 34), 140)
    c.vline(rk.x + px(252, S), rk.y + hdr + px(16, S), rk.b - px(20, S), (52, 46, 34), 140)

    rows = [("Risk Status", D["risk_status"], GREEN, GREEN),
            ("Max Risk", f"{D['max_risk']:.1f}%", AMBER, AMBER),
            ("SL Protection", "ON" if D["sl_protect"] else "OFF", GREEN, GREEN)]
    ry = rk.y + hdr + px(16, S)
    rh = (rk.h - hdr - px(26, S)) / 3.0
    for i, (lbl, val, col, dc) in enumerate(rows):
        y = ry + int(i * rh)
        IC.dot(c, rk.x + px(272, S), y + px(10, S), max(3, px(6, S)), dc)
        Tx(img, (rk.x + px(288, S), y + px(2, S)), lbl, px(13.5, S), TXT, 500)
        Tx(img, (rk.r - px(16, S), y + px(2, S)), val, px(13.5, S), col, 700, "ra")


# ---------------------------------------------------------------------------
# 4. OPEN TRADES
# ---------------------------------------------------------------------------
def draw_trades(c, img, L, S, D):
    tr = L.trades
    hdr = panel_head(c, img, tr, IC.wallet, f"Open Trades ({len(D['trades'])})", S, close_btn=True)
    # reference column anchors (units) + right edges
    ccols = [("Ticket", 18, 18, 96), ("Type", 91, 91, 128), ("Lots", 133, 133, 172),
             ("Open Price", 178, 178, 248), ("SL", 252, 252, 300), ("TP", 305, 305, 352)]
    praw = REF_TRADES[2]
    profit_x = 470 - 16
    hy = tr.y + hdr + px(12, S)
    for name, cx, _, xr in ccols:
        cell(tr.x + px(cx, S), hy, name, px(13, S), TXT, 600, px(xr - cx, S))
    cell(tr.x + px(profit_x, S), hy, "Profit", px(13, S), TXT, 600, px(96, S), "ra")
    c.hline(tr.x + px(14, S), tr.r - px(15, S), hy + px(19, S), (56, 52, 42), 190)
    ry = hy + px(27, S)
    for i, t in enumerate(D["trades"][:2]):
        y = ry + i * px(26, S)
        cell(tr.x + px(18, S), y, "#" + str(t["ticket"]), px(13, S), TXT, 500, px(78, S))
        cell(tr.x + px(91, S), y, t["type"], px(13, S),
             GREEN if t["type"] == "BUY" else RED, 700, px(37, S))
        cell(tr.x + px(133, S), y, f"{t['lots']:.2f}", px(13, S), TXT_HI, 500, px(39, S))
        cell(tr.x + px(178, S), y, f"{t['open']:.2f}", px(13, S), TXT_HI, 500, px(72, S))
        cell(tr.x + px(252, S), y, f"{t['sl']:.2f}", px(13, S), TXT_HI, 500, px(50, S))
        cell(tr.x + px(306, S), y, f"{t['tp']:.2f}", px(13, S), TXT_HI, 500, px(50, S))
        pc = GREEN if t["profit"] >= 0 else RED
        cell(tr.x + px(profit_x, S), y,
             f"{'+' if t['profit']>=0 else '-'}{abs(t['profit']):.2f}",
             px(13, S), pc, 700, px(92, S), "ra")


# ---------------------------------------------------------------------------
# 5. NINE STRATEGIES  (dynamic rows, reference metrics)
# ---------------------------------------------------------------------------
def draw_strategies(c, img, L, S, D):
    st = L.strat
    hdr = panel_head(c, img, st, IC.gear, "9 Strategies Status", S, size=17)

    cols = [("#", 20, "ca"), ("TF", 58, "ca"), ("Pending", 104, "ca"),
            ("Buy", 154, "ca"), ("Sell", 194, "ca"), ("Entry", 222, "la"),
            ("SL", 336, "ra"), ("TP", 396, "ra"), ("Status", 456, "ra")]
    hy = st.y + hdr + px(14, S)
    for name, cx, an in cols:
        maxw = px(58, S) if an == "ra" else (px(52, S) if an == "la" else px(72, S))
        hx = (st.r - px(14, S)) if name == "Status" else (st.x + px(cx, S))
        cell(hx, hy, name, px(13.5, S), TXT, 600, maxw, an)
    c.hline(st.x + px(12, S), st.r - px(13, S), hy + px(21, S), (58, 54, 44), 210)

    rows = D["strategies"]
    ry = hy + px(33, S)
    avail = st.b - px(10, S) - ry
    pitch = min(avail / 9.0, px(34, S))
    ry = ry + (avail - pitch * 9) / 2.0
    for i, (sid, tf, pend, buy, sell, entry, sl, tp, status) in enumerate(rows):
        y = ry + i * pitch
        if i % 2 == 0:
            c.rrect(st.x + px(10, S), int(y - pitch * 0.10), st.w - px(20, S),
                    int(pitch * 0.94), px(3, S), (22, 23, 27), (19, 20, 24))
        ty = y + pitch * 0.25
        Tx(img, (st.x + px(20, S), ty), str(sid), px(13, S), TXT_HI, 600, "ca")
        Tx(img, (st.x + px(58, S), ty), tf, px(13, S), TXT_HI, 600, "ca")
        my = int(ty + px(9, S))
        if pend:
            IC.check(c, st.x + px(98, S), int(ty - px(2, S)), px(15, S), GREEN)
        else:
            IC.col_dash(c, st.x + px(104, S), my, px(10, S))
        if buy:
            IC.check(c, st.x + px(148, S), int(ty - px(2, S)), px(15, S), GREEN)
        else:
            IC.col_dash(c, st.x + px(154, S), my, px(10, S))
        if sell:
            IC.check(c, st.x + px(188, S), int(ty - px(2, S)), px(15, S), AMBER)
        else:
            IC.col_dash(c, st.x + px(194, S), my, px(10, S))
        cell(st.x + px(222, S), ty, f"{entry:.2f}", px(13, S), TXT_HI, 500, px(55, S), "la")
        cell(st.x + px(336, S), ty, f"{sl:.2f}", px(13, S), TXT_HI, 500, px(56, S), "ra")
        cell(st.x + px(396, S), ty, f"{tp:.2f}", px(13, S), TXT_HI, 500, px(56, S), "ra")
        scol = GREEN if status == "OK" else (AMBER if status == "PEND" else TXT_MUT)
        cell(st.x + st.w - px(14, S), ty, status, px(12.5, S), scol, 700, px(44, S), "ra")


# ---------------------------------------------------------------------------
# 6. TELEMETRY
# ---------------------------------------------------------------------------
def draw_telemetry(c, img, L, S, D):
    t = L.telemetry
    panel_skin(c, t, px(12, S), rim="both", bright=1.05)
    cells = [("clock", "Clock", D["clock"], TXT_HI, 133, 22),
             ("calendar", "Date", D["date"], TXT_HI, 150, 22),
             ("tf_bars", "TF", D["tf"], GOLD_L, 110, 20),
             ("globe", "Session", D["session"], TXT_HI, 145, 22),
             ("hourglass", "Countdown", D["countdown"], TXT_HI, 0, 21)]
    x = t.x + px(12, S)
    for i, (icon, lbl, val, col, adv, vsz) in enumerate(cells):
        iw = px(17, S)
        getattr(IC, icon)(c, x, t.y + px(15, S), iw, (200, 206, 216))
        # caption is clipped to its own cell, value is RIGHT-pinned inside it
        cellw = px(adv, S) if adv > 0 else (t.r - x)
        capw = max(cellw - iw - px(13, S), px(20, S))
        Tx(img, (x + iw + px(7, S), t.y + px(16, S)), lbl,
           fit(px(12.5, S), lbl, capw, 500, px(9, S)), (208, 214, 224), 500)
        vmax = max(cellw - px(16, S), px(24, S))
        vsz2 = fit(px(vsz, S), val, vmax, 700, px(10, S))
        Tx(img, (x + cellw - px(8, S), t.y + px(40, S)), val, vsz2, col, 700, "ra")
        if adv > 0:
            nx = x + px(adv, S)
            c.vline(nx, t.y + px(16, S), t.b - px(17, S), (80, 74, 62), 170)
            c.vline(nx + 1, t.y + px(16, S), t.b - px(17, S), (13, 14, 17), 170)
            x = nx + px(14, S)


# ---------------------------------------------------------------------------
# 7. CHART FRAME + HEADER + COMMAND BAR
# ---------------------------------------------------------------------------
def draw_chart(c, img, L, S, D):
    ch = L.chart
    hdr = px(40, S)
    panel_skin(c, ch, px(12, S), rim="both", header=hdr, bright=1.45,
               hdr_tint=(28, 33, 44))
    IC.gold_bars(c, ch.x + px(15, S), ch.y + px(8, S), px(24, S))
    Tx(img, (ch.x + px(46, S), ch.y + hdr // 2 - px(8, S)), f"{D['symbol']} - {D['tf']}",
       px(16, S), TXT_HI, 700)
    x2 = ch.x + px(46, S) + TxtW(f"{D['symbol']} - {D['tf']}", px(16, S), 700) + px(12, S)
    c.vline(x2, ch.y + px(11, S), ch.y + px(29, S), (86, 82, 72), 200)
    Tx(img, (x2 + px(12, S), ch.y + hdr // 2 - px(8, S)), "Demo Account",
       px(15, S), TXT, 500)

    bx = ch.r - px(14, S)
    bw = px(32, S)
    for kind in ("gear_small", "expand", "search"):
        bx -= bw + px(6, S)
        c.rrect(bx, ch.y + px(8, S), bw, px(24, S), px(5, S), (34, 37, 44), (20, 22, 27))
        c.rframe(bx, ch.y + px(8, S), bw, px(24, S), px(5, S), (92, 97, 107), (58, 62, 70), (38, 41, 47), 235)
        getattr(IC, kind)(c, bx + px(8, S), ch.y + px(12, S), px(16, S), (214, 219, 229))
    rw = px(92, S)
    bx -= rw + px(9, S)
    c.rrect(bx, ch.y + px(8, S), rw, px(24, S), px(12, S), (26, 32, 31), (17, 20, 22))
    c.rframe(bx, ch.y + px(8, S), rw, px(24, S), px(12, S), (86, 96, 92), (50, 58, 57), (34, 40, 40), 235)
    IC.dot(c, bx + px(15, S), ch.y + px(20, S), max(3, px(5, S)), GREEN)
    Tx(img, (bx + px(27, S), ch.y + px(20, S) - px(7, S)), "Replay", px(13, S), TXT_HI, 600)

    # plotting surface
    pl = L.plot
    c.rrect(pl.x, pl.y, pl.w, pl.h, px(3, S), CHART_BG, (4, 6, 9))
    c.rframe(pl.x, pl.y, pl.w, pl.h, px(3, S), (58, 62, 70), (40, 43, 50), (28, 30, 35), 255)
    # inner recess shadow
    c.hline(pl.x + 1, pl.x + pl.w - 2, pl.y + 1, (0, 0, 0), 120)
    # VIRTUAL CHART: the EA rasterises its own bars into this rect
    # (PU_VirtualChart); the native terminal chart is never visible.
    for gi in range(1, 5):
        yy = pl.y + pl.h * gi // 5
        for gx in range(pl.x + 2, pl.r - 2, px(3, S)):
            c.blend(gx, yy, (40, 47, 58), 190)
    for gj in range(1, 4):
        xx = pl.x + pl.w * gj // 4
        for gy in range(pl.y + 2, pl.b - 2, px(3, S)):
            c.blend(xx, gy, (34, 40, 50), 170)
    IC.candles(c, pl.x + px(2, S), pl.y + px(2, S), pl.w - px(4, S),
               pl.h - px(4, S))
    # in-bezel price ruler: labels are mapped from the virtual chart's own
    # price window (g_pu_vc_hi / g_pu_vc_lo), so ticks line up with the bars
    rx0 = pl.r
    rx1 = ch.r - px(12, S)
    for xx in range(rx0, rx1):
        for yy in range(pl.y + 1, pl.b - 1):
            c.blend(xx, yy, (10, 12, 16), 255)
    c.vline(rx0, pl.y + 1, pl.b - 2, (44, 48, 56), 210)
    steps = 5
    for k in range(steps + 1):
        pv = 2640.0 + k * 5.0
        yy = pl.y + pl.h - int(pl.h * (k / steps))
        c.hline(rx0 + 1, rx0 + px(5, S), yy, (58, 62, 70), 200)
        Ty = max(pl.y + px(4, S), min(yy - px(13, S), pl.b - px(18, S)))
        Tx(img, (rx1 - px(5, S), Ty), f"{pv:,.2f}",
           fit(px(11.5, S), f"{pv:,.2f}", px(54, S), 500, px(9, S)), TXT_MUT, 500, "ra")

    # dashed order levels + labels (drawn by the EA on the real chart)
    # the right edge of the tags is pinned to the plot window, not the ruler
    ax_pad = px(60, S)
    for (lv, col, txt) in ((0.80, GREEN, "TP  " + "2663.50"),
                           (0.55, CYAN, "Entry " + "2654.20"),
                           (0.30, RED, "SL  " + "2650.70")):
        yy = int(pl.y + pl.h * (1 - lv))
        for xx in range(pl.x + px(2, S), pl.r - px(2, S), px(9, S)):
            c.hline(xx, min(xx + px(4, S), pl.r - 2), yy, col, 220)
        lw = px(78, S)
        tx0 = pl.r - px(3, S) - lw
        c.rrect(tx0, yy - px(9, S), lw, px(18, S), px(2, S),
                shade(col, 0.55), shade(col, 0.30))
        c.rframe(tx0, yy - px(9, S), lw, px(18, S), px(2, S),
                 col, col, shade(col, 0.6), 255)
        cell(tx0 + px(5, S), yy - px(7, S), txt,
             px(10.5, S), (255, 255, 255), 700, lw - px(9, S))

    # time ruler under the plot (MQL4 maps these from the raster bar indices)
    times = ["09 Dec 16:30", "09 Dec 17:30", "09 Dec 18:30", "09 Dec 19:30"]
    ty = pl.b + px(10, S)
    for k, ts in enumerate(times):
        xx = pl.x + px(4, S) + int((pl.w - px(8, S) - px(60, S)) * k / (len(times) - 1))
        an = "la" if k == 0 else ("ra" if k == len(times) - 1 else "ma")
        Tx(img, (xx, ty), ts, fit(px(11.5, S), ts, px(90, S), 500, px(9, S)),
           TXT_MUT, 500, an)

    # command bar
    cb = L.cmdbar
    panel_skin(c, cb, px(12, S), rim="none", bright=0.35, tint=(19, 22, 28))
    c.rframe(cb.x + 1, cb.y + 1, cb.w - 2, cb.h - 2, px(10, S), (46, 49, 57), (30, 32, 38), (22, 24, 28), 245)
    hh = px(40, S)
    y = cb.y + (cb.h - hh) // 2
    # widths are proportional to the bar so the row never overflows
    w_chip_narrow = int(round(cb.w * 0.0640))
    w_chip_wide = int(round(cb.w * 0.0695))
    w_tool = int(round(cb.w * 0.0730))
    w_nav = int(round(cb.w * 0.0470))
    gap = int(round(cb.w * 0.0072))
    # the tool cluster gets whatever the chips and the nav cluster leave free
    nx_pin = cb.r - px(9, S) - (3 * w_nav + 2 * gap) - px(9, S)
    fit_w = (nx_pin - (cb.x + px(9, S) + 7 * (w_chip_narrow + gap) + px(12, S))
             - 3 * gap) // 4
    w_tool = max(px(40, S), min(w_tool, fit_w))
    x = cb.x + px(9, S)
    for tf in ["M1", "M5", "M15", "M30", "H1", "H4", "D1"]:
        w = w_chip_narrow if len(tf) < 3 else w_chip_wide
        sel = tf == D["tf"]
        chip_skin(c, U.Rect(x, y, w, hh), sel)
        Tx(img, (x + w // 2, y + hh // 2 - px(9, S)), tf, px(13.5, S),
           GOLD_HI if sel else TXT_HI, 700, "ma")
        x += w + gap
    c.vline(x + px(3, S), y + px(3, S), y + hh - px(3, S), (70, 70, 78), 190)
    x += px(12, S)
    for kind, lbl in [("grid", "Grid"), ("orders", "Orders"),
                      ("swings", "Swings"), ("highlow", "High-Low")]:
        w = w_tool
        c.rrect(x, y, w, hh, px(6, S), (36, 39, 46), (20, 22, 27))
        c.rframe(x, y, w, hh, px(6, S), (96, 101, 111), (58, 62, 70), (38, 41, 47), 235)
        getattr(IC, kind)(c, x + px(8, S), y + px(4, S), px(16, S), (226, 230, 238))
        Tx(img, (x + w // 2, y + px(25, S)), lbl,
           fit(px(10.5, S), lbl, w - px(10, S), 600, px(8, S)), TXT, 600, "ma")
        x += w + gap
    # navigation cluster is pinned to the right edge of the bar
    nx = cb.r - px(9, S) - (3 * w_nav + 2 * gap)
    c.vline(nx - px(9, S), y + px(3, S), y + hh - px(3, S), (70, 70, 78), 190)
    for kind in ("first", "play", "last"):
        c.rrect(nx, y, w_nav, hh, px(6, S), (36, 39, 46), (20, 22, 27))
        c.rframe(nx, y, w_nav, hh, px(6, S), (100, 105, 115), (60, 64, 72), (38, 41, 47), 235)
        IC.nav(c, nx + w_nav // 2 - px(8, S), y + px(12, S), px(16, S), (230, 234, 242), kind)
        nx += w_nav + gap


# ---------------------------------------------------------------------------
# 8. DOCK
# ---------------------------------------------------------------------------
# glyph accents sampled from the approved reference
GLOW_X      = (255, 84, 96)
GLOW_CART_B = (52, 226, 132)
GLOW_CART_S = (255, 94, 108)
GLOW_TRASH  = (255, 168, 48)
GLOW_SCALE  = (56, 196, 246)
GLOW_TRAIL  = (214, 120, 255)
GLOW_PAUSE  = (78, 214, 232)
GLOW_PLAY   = (48, 226, 124)
GLOW_RESET  = (72, 214, 240)

DOCK = [
    ("big_x", "Close\nAll", BTN_RED, GLOW_X),
    ("cart", "Close\nBuys", BTN_GREEN, GLOW_CART_B),
    ("cart", "Close\nSells", BTN_RED, GLOW_CART_S),
    ("trash", "Delete\nPending", BTN_AMBER, GLOW_TRASH),
    ("scale", "Breakeven", BTN_BLUE, GLOW_SCALE),
    ("trail", "Trailing\nH-Line", BTN_PURPLE, GLOW_TRAIL),
    ("pause", "Pause", BTN_TEAL, GLOW_PAUSE),
    ("play", "Resume", (8, 40, 24), GLOW_PLAY),
    ("power", "Reset\nHalt", BTN_TEAL, GLOW_RESET),
]


def draw_dock(c, img, L, S):
    dk = L.dock
    panel_skin(c, dk, px(11, S), rim="both", bright=0.6, tint=(17, 19, 23))
    c.rframe(dk.x + 2, dk.y + 2, dk.w - 4, dk.h - 4, px(10, S), (40, 42, 48), (26, 28, 32), (20, 22, 26), 220)
    n = len(DOCK)
    gap = px(8, S)
    x0 = dk.x + px(9, S)
    bw = (dk.w - px(18, S) - gap * (n - 1)) // n
    bh = dk.h - px(18, S)
    by = dk.y + px(9, S)
    for i, (ic, label, base, glow) in enumerate(DOCK):
        x = x0 + i * (bw + gap)
        button_skin(c, U.Rect(x, by, bw, bh), base, glow, px(10, S))
        lines = label.split("\n")
        if len(lines) == 1:
            getattr(IC, ic)(c, x + bw // 2 - px(13, S), by + px(9, S), px(26, S), glow)
            Tx(img, (x + bw // 2, by + bh - px(27, S)), lines[0],
               fit(px(12.5, S), lines[0], bw - px(8, S), 700, px(8, S)), TXT_HI, 700, "ma")
        else:
            getattr(IC, ic)(c, x + bw // 2 - px(12, S), by + px(7, S), px(24, S), glow)
            for li, ln in enumerate(lines):
                Tx(img, (x + bw // 2, by + bh - px(35, S) + li * px(15, S)), ln,
                   px(12.5, S), TXT_HI, 700, "ma")


# ---------------------------------------------------------------------------
# 9. PROFIT ANALYSER
# ---------------------------------------------------------------------------
def money_short(v):
    a = abs(v)
    sign = "+" if v >= 0 else "-"
    if a >= 1_000_000:
        return f"{sign}${a/1_000_000:.2f}M"
    if a >= 1_000:
        return f"{sign}${a/1_000:.2f}K"
    return f"{sign}${a:,.2f}"


def draw_pa(c, img, L, S, D):
    ph = L.pa_head
    panel_skin(c, ph, px(12, S), rim="both", bright=1.0)
    IC.trophy(c, ph.x + px(15, S), ph.y + px(13, S), px(25, S))
    gold_title(img, (ph.x + px(47, S), ph.y + ph.h // 2 - px(11, S)), "Profit Analyzer", px(18, S))
    chips = ["ALL", "TODAY", "W1", "MN"]
    base_w = [46, 56, 36, 36]
    pad = 14
    cw = [max(px(w, S), int(TxtW(c, px(12.5, S), 700)) + px(pad, S)) for c, w in zip(chips, base_w)]
    x = ph.r - px(12, S) - sum(cw) - px(5, S) * 3
    for i, lb in enumerate(chips):
        chip_skin(c, U.Rect(x, ph.y + px(12, S), cw[i], px(28, S)), i == 0)
        Tx(img, (x + cw[i] // 2, ph.y + px(12, S) + px(7, S)), lb, px(12.5, S),
           GOLD_HI if i == 0 else TXT, 700, "ma")
        x += cw[i] + px(5, S)

    pk = L.pa_kpi
    panel_skin(c, pk, px(11, S), rim="both", bright=0.8)
    n = 4
    gap = px(7, S)
    inset = px(8, S)
    cw4 = (pk.w - 2 * inset - gap * (n - 1)) // n
    ch4 = pk.h - 2 * px(8, S)
    kpis = [("Total Trades", str(D["kpi"]["total_trades"]), TXT_HI, "bars", (GOLD, (44, 36, 18))),
            ("Win Rate", f"{D['kpi']['win_rate']:.1f}%", GREEN, "ring", (GREEN, (10, 46, 30))),
            ("Profit Factor", f"{D['kpi']['profit_factor']:.2f}", TXT_HI, "eq", (PURPLE, (26, 24, 52))),
            ("Net Profit", money_short(D['kpi']['net']), GREEN, "coins", (GOLD, (44, 34, 18)))]
    for i, (lbl, val, col, art, accent) in enumerate(kpis):
        x = pk.x + inset + i * (cw4 + gap)
        y = pk.y + px(8, S)
        card_skin(c, U.Rect(x, y, cw4, ch4), px(9, S), accent=accent[1],
                  top=mix(CARD_T, accent[1], 0.30), bot=mix(CARD_B, accent[1], 0.18))
        Tx(img, (x + cw4 // 2, y + px(12, S)), lbl,
           fit(px(12.5, S), lbl, cw4 - px(10, S), 600, px(9, S)), TXT, 600, "ma")
        vs = fit(px(19, S), val, cw4 - px(12, S), 700, px(9, S))
        Tx(img, (x + cw4 // 2, y + px(33, S)), val, vs, col, 700, "ma")
        ay = y + ch4 - px(48, S)
        if art == "bars":
            IC.kpi_bars(c, x + cw4 // 2 - px(16, S), ay, px(33, S))
        elif art == "ring":
            IC.win_ring(c, x + cw4 // 2 - px(20, S), ay - px(1, S), px(40, S),
                        D["kpi"]["win_rate"] / 100.0)
        elif art == "eq":
            IC.kpi_eq(c, x + cw4 // 2 - px(16, S), ay, px(33, S))
        else:
            IC.coins(c, x + cw4 // 2 - px(19, S), ay, px(38, S))

    pf = L.pa_perf
    panel_skin(c, pf, px(11, S), rim="both", header=px(40, S), bright=0.95, tint=(21, 23, 28))
    gold_title(img, (pf.x + px(16, S), pf.y + px(12, S)), "Recent Performance", px(15, S))
    hy = pf.y + px(48, S)
    PW = REF_PA_PERF[2]
    cols = [("Period", 18, 18, 90, "la"), ("Trades", 152, 90, 62, "ra"),
            ("Wins", 216, 156, 58, "ra"), ("Losses", 288, 218, 68, "ra"),
            ("Profit", 386, 292, 92, "ra"), ("Win %", PW - 18, 390, 48, "ra")]
    for name, cx, xl, maxw, an in cols:
        cell(pf.x + px(cx, S), hy, name, px(13.5, S), TXT, 600,
             px(cx - xl, S) if an == "ra" else px(maxw, S), an)
    c.hline(pf.x + px(14, S), pf.r - px(15, S), hy + px(20, S), (58, 54, 44), 190)
    ry = hy + px(28, S)
    rh = (pf.b - px(10, S) - ry) / 4.0
    for i, (per, tr_, wn, ls, profit, wr) in enumerate(D["perf"]):
        y = ry + int(i * rh) + px(4, S)
        if i % 2 == 0:
            c.rrect(pf.x + px(9, S), int(ry + i * rh), pf.w - px(18, S),
                    int(rh * 0.96), px(3, S), (24, 25, 30), (20, 21, 26))
        cell(pf.x + px(18, S), y, per, px(13.5, S), TXT_HI, 500, px(72, S))
        cell(pf.x + px(152, S), y, str(tr_), px(13.5, S), TXT_HI, 500, px(62, S), "ra")
        cell(pf.x + px(216, S), y, str(wn), px(13.5, S), TXT_HI, 500, px(58, S), "ra")
        cell(pf.x + px(288, S), y, str(ls), px(13.5, S), TXT_HI, 500, px(68, S), "ra")
        cell(pf.x + px(386, S), y, f"+${profit:,.2f}", px(13.5, S), GREEN, 700, px(94, S), "ra")
        cell(pf.x + px(PW - 18, S), y, f"{wr:.1f}%", px(13.5, S), GREEN, 700, px(48, S), "ra")


# ---------------------------------------------------------------------------
# 10. EQUITY CURVE
# ---------------------------------------------------------------------------
def draw_equity(c, img, L, S, D):
    eq = L.pa_equity
    hdr = px(38, S)
    panel_skin(c, eq, px(12, S), rim="both", header=hdr, bright=1.3, hdr_tint=(32, 28, 20))
    IC.eq_icon(c, eq.x + px(15, S), eq.y + px(9, S), px(22, S))
    gold_title(img, (eq.x + px(43, S), eq.y + px(9, S)), "Equity Curve", px(17, S))
    lx = eq.r - px(158, S)
    IC.dot(c, lx, eq.y + px(20, S), max(2, px(4, S)), (56, 168, 235))
    Tx(img, (lx + px(10, S), eq.y + px(12, S)), "Equity", px(12.5, S), TXT, 500)
    lx += px(70, S)
    IC.dot(c, lx, eq.y + px(20, S), max(2, px(4, S)), GOLD_L)
    Tx(img, (lx + px(10, S), eq.y + px(12, S)), "HWM", px(12.5, S), TXT, 500)

    bx = eq.x + px(14, S)
    by = eq.y + hdr + px(10, S)
    bw = eq.w - px(28, S) - px(46, S)
    bh = eq.h - hdr - px(10, S) - px(74, S)
    c.rrect(bx, by, bw, bh, px(4, S), (9, 13, 20), (8, 11, 17))
    c.rframe(bx, by, bw, bh, px(4, S), (52, 57, 68), (34, 38, 46), (26, 29, 35), 255)
    for i in range(1, 4):
        c.hline(bx + 1, bx + bw - 2, by + bh * i // 4, (28, 33, 43), 255)
        c.vline(bx + bw * i // 4, by + 1, by + bh - 2, (28, 33, 43), 255)
    IC.equity_graph(c, bx + 2, by + 2, bw - 4, bh - 4)
    for i, v in enumerate([1300, 1200, 1100, 1000, 900]):
        cell(bx + bw + px(9, S), by + bh * i // 4 - px(8, S), f"{v:,}", px(13, S), TXT, 500,
             px(40, S))
    for i, lb in enumerate(["Nov 15", "Nov 29", "Dec 06", "Dec 09"]):
        xx = bx + bw * i // 3
        an = "la" if i == 0 else ("ra" if i == 3 else "ma")
        Tx(img, (xx, by + bh + px(9, S)), lb, px(12.5, S), TXT_MUT, 500, an)

    byy = eq.b - px(48, S)
    widths = [px(122, S), px(122, S), px(122, S)]
    bx2 = eq.x + px(14, S)
    for i, lb in enumerate(["ALL", "TODAY", "HWM"]):
        r = U.Rect(bx2, byy, widths[i], px(34, S))
        if i == 0:
            c.rrect(r.x, r.y, r.w, r.h, px(7, S), (104, 78, 28), (52, 36, 8))
            c.rrect(r.x + 1, r.y + 1, r.w - 2, r.h // 2, px(6, S), (146, 112, 40), (104, 78, 28))
            c.rframe(r.x, r.y, r.w, r.h, px(7, S), GOLD_HI, GOLD_L, shade(GOLD_D, 1.3), 255)
            c.add_hline(r.x + 6, r.x + r.w - 7, r.y + r.h - 1, GOLD_HI, 90)
            Tx(img, (r.x + r.w // 2, r.y + px(8, S)), lb, px(14, S), (255, 236, 176), 700)
        else:
            c.rrect(r.x, r.y, r.w, r.h, px(7, S), (38, 41, 48), (21, 23, 28))
            c.rframe(r.x, r.y, r.w, r.h, px(7, S), (96, 101, 111), (60, 64, 72), (38, 41, 47), 240)
            Tx(img, (r.x + r.w // 2, r.y + px(8, S)), lb, px(14, S), TXT, 600)
        bx2 += r.w + px(9, S)
    ex = eq.r - px(11, S) - px(34, S)
    c.rrect(ex, byy, px(34, S), px(34, S), px(7, S), (38, 41, 48), (21, 23, 28))
    c.rframe(ex, byy, px(34, S), px(34, S), px(7, S), (96, 101, 111), (60, 64, 72), (38, 41, 47), 240)
    IC.expand(c, ex + px(9, S), byy + px(9, S), px(16, S), TXT)


# ---------------------------------------------------------------------------
def render(W=1672, H=941):
    L = geometry(W, H)
    S = L.s
    c = Canvas(W, H, BG_PAGE)
    img = Image.new("RGB", (W, H), BG_PAGE)

    # page: obsidian desk with a warm bloom rising from the bottom
    c.vgrad(0, 0, W - 1, H - 1, (14, 14, 16), (8, 8, 9))
    for i in range(int(170 * S)):
        a = int(30 * (1 - i / (170 * S)) ** 2.6)
        c.add_hline(0, W - 1, H - 1 - i, (255, 150, 40), a)
    for i in range(int(80 * S)):
        a = int(12 * (1 - i / (80 * S)) ** 2)
        c.add_hline(0, W - 1, i, (120, 130, 150), a)

    D = dict(SAMPLE)
    TEXT_QUEUE.clear()
    title_xy = draw_brand(c, img, L, S)
    draw_account(c, img, L, S, D)
    draw_risk(c, img, L, S, D)
    draw_trades(c, img, L, S, D)
    draw_strategies(c, img, L, S, D)
    draw_telemetry(c, img, L, S, D)
    draw_chart(c, img, L, S, D)
    draw_dock(c, img, L, S)
    draw_pa(c, img, L, S, D)
    draw_equity(c, img, L, S, D)

    img = Image.frombytes("RGB", (W, H), bytes([v for p in c.px for v in p]))
    flush_text(img)
    # brand wordmark on top of everything
    tx, ty = title_xy["title"]
    U.draw_text(img, (int(tx + 1), int(ty + 1)), "Gold X9", max(6, px(25, S)),
                GOLD_TEXT_SH, 800)
    U.draw_text(img, (int(tx), int(ty)), "Gold X9", max(6, px(25, S)), GOLD_TEXT, 800)
    U.draw_text(img, (int(tx + 1), int(title_xy["sub"][1])), "Multi-Strategy EA v5.44",
                max(6, px(13, S)), TXT, 500)
    return c, img, L


if __name__ == "__main__":
    W = int(sys.argv[1]) if len(sys.argv) > 1 else 1672
    H = int(sys.argv[2]) if len(sys.argv) > 2 else 941
    out = sys.argv[3] if len(sys.argv) > 3 else "preview/gold_x9_premium.png"
    os.makedirs(os.path.dirname(out) or ".", exist_ok=True)
    c, img, L = render(W, H)
    img.save(out)
    print("wrote", out, img.size)
