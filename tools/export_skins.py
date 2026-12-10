#!/usr/bin/env python3
"""Export every generated skin as a PNG sprite.

The EA rasterizes the same skins at runtime through ResourceCreate() at the
exact pixel size the chart needs, so these files are *reference assets*: they
document the material system, feed the HTML/markdown report and can be used to
eyeball a material change without launching MT4.
"""
import os, sys
from PIL import Image

sys.path.insert(0, os.path.dirname(__file__))
import gx9_ui as U
import gx9_icons as IC

OUT = os.path.join(os.path.dirname(__file__), "..", "assets", "skins")


def save(name, w, h, draw):
    c = U.Canvas(w, h, (0, 0, 0))
    draw(c)
    img = Image.frombytes("RGB", (w, h), bytes([v for p in c.px for v in p]))
    os.makedirs(OUT, exist_ok=True)
    path = os.path.join(OUT, name + ".png")
    img.save(path)
    return path


def main():
    made = []
    made.append(save("panel_skin", 470, 150, lambda c: U.panel_skin(
        c, U.Rect(0, 0, 470, 150), 11, rim="both", header=38, bright=1.0)))
    made.append(save("panel_headerless", 470, 110, lambda c: U.panel_skin(
        c, U.Rect(0, 0, 470, 110), 11, rim="both", bright=1.0)))
    made.append(save("card_skin", 108, 110, lambda c: U.card_skin(
        c, U.Rect(0, 0, 108, 110), 9, accent=(44, 36, 18),
        top=U.mix(U.CARD_T, (44, 36, 18), 0.30), bot=U.mix(U.CARD_B, (44, 36, 18), 0.18))))
    made.append(save("chip_selected", 56, 28, lambda c: U.chip_skin(
        c, U.Rect(0, 0, 56, 28), True)))
    made.append(save("chip_idle", 56, 28, lambda c: U.chip_skin(
        c, U.Rect(0, 0, 56, 28), False)))
    for nm, base, glow in (("dock_red", U.BTN_RED, (255, 84, 96)),
                           ("dock_green", U.BTN_GREEN, (52, 226, 132)),
                           ("dock_amber", U.BTN_AMBER, (255, 168, 48)),
                           ("dock_blue", U.BTN_BLUE, (56, 196, 246)),
                           ("dock_purple", U.BTN_PURPLE, (214, 120, 255)),
                           ("dock_teal", U.BTN_TEAL, (78, 214, 232))):
        made.append(save(nm, 72, 95, lambda c, b=base, g=glow: U.button_skin(
            c, U.Rect(0, 0, 72, 95), b, g, 10)))
        made.append(save(nm + "_hover", 72, 95, lambda c, b=base, g=glow: U.button_skin(
            c, U.Rect(0, 0, 72, 95), b, g, 10, hover=True)))
    made.append(save("dock_disabled", 72, 95, lambda c: U.button_skin(
        c, U.Rect(0, 0, 72, 95), (24, 26, 30), (96, 101, 110), 10)))
    # glyph sheet
    glyphs = [("gear", IC.gear), ("shield", IC.shield), ("wallet", IC.wallet),
              ("trophy", IC.trophy), ("eq", IC.eq_icon), ("kpi_bars", IC.kpi_bars),
              ("coins", IC.coins)]
    def sheet(c):
        for i, (_, fn) in enumerate(glyphs):
            fn(c, 6 + i * 34, 6, 28)
    made.append(save("glyph_sheet", 34 * len(glyphs) + 12, 40, sheet))
    for p in made:
        print("wrote", os.path.relpath(p))


if __name__ == "__main__":
    main()
