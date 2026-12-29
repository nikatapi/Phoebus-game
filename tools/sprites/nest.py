"""The Nest hub: interior wall art and props. World-space pixel art (drawn at
the same pixel size as characters). Run: python3 tools/sprites/nest.py [preview.png]

room.png covers world x -24..784, y -260..40 (origin at world (-24, -260));
the floor surface is world y 0 = image y 260.
"""
import math, os, random, sys
from PIL import Image, ImageDraw

def hx(s, a=255):
    s = s.lstrip("#"); return (int(s[0:2], 16), int(s[2:4], 16), int(s[4:6], 16), a)

BAYER = [[0, 8, 2, 10], [12, 4, 14, 6], [3, 11, 1, 9], [15, 7, 13, 5]]
RW, RH, FLOOR = 808, 300, 260
OX = 24  # image x of world x 0

STONE = [hx("3a2626"), hx("332122"), hx("44302c"), hx("241618")]  # base, dark, light, mortar
WOOD = [hx("5a3a24"), hx("4a2e1c"), hx("6e4a2e"), hx("2e1c12")]
GOLD = hx("c9a227"); GOLD_D = hx("6e5410"); GOLD_L = hx("f0d27a")
FLAME = [hx("fff0b0"), hx("ffd25a"), hx("ff8a1c")]

def dither_circle(p, cx, cy, r, col, density, w, h):
    for y in range(cy - r, cy + r + 1):
        for x in range(cx - r, cx + r + 1):
            if 0 <= x < w and 0 <= y < h and (x - cx) ** 2 + (y - cy) ** 2 <= r * r:
                fall = 1 - math.hypot(x - cx, y - cy) / r
                if fall * density * 16 > BAYER[y % 4][x % 4]:
                    p[x, y] = col

def lancet(d, x, y, w, h, col):
    d.rectangle((x, y + w // 2, x + w - 1, y + h), fill=col)
    d.pieslice((x, y, x + w - 1, y + w), 180, 360, fill=col)

def room():
    rnd = random.Random(8)
    im = Image.new("RGBA", (RW, RH), STONE[0]); p = im.load(); d = ImageDraw.Draw(im)
    # stone blocks 16x8, staggered, toned per block
    for by in range(0, RH, 8):
        off = 8 if (by // 8) % 2 else 0
        for bx in range(-off, RW, 16):
            tone = rnd.choice((STONE[0], STONE[0], STONE[1], STONE[2]))
            d.rectangle((bx + 1, by + 1, bx + 15, by + 7), fill=tone)
            d.line((bx + 1, by + 1, bx + 14, by + 1), fill=STONE[2] if tone != STONE[2] else hx("50382f"))
    for y in range(RH):  # mortar lines
        for x in range(RW):
            if y % 8 == 0:
                p[x, y] = STONE[3]
    # gothic windows onto the dusk
    for wx in (OX + 150, OX + 410):
        wy, ww, wh = 70, 40, 100
        lancet(d, wx - 4, wy - 4, ww + 8, wh + 8, hx("5a4440"))       # stone frame
        lancet(d, wx - 2, wy - 2, ww + 4, wh + 4, hx("2a1c1c"))
        sky = [hx("57222b"), hx("77302f"), hx("9a4235"), hx("bd5e40"), hx("d98a55")]
        for y in range(wy, wy + wh + 1):
            t = (y - wy) / wh * (len(sky) - 1); i = min(int(t), len(sky) - 2); f = t - i
            for x in range(wx, wx + ww):
                inside = y >= wy + ww // 2 or (x - (wx + ww / 2 - 0.5)) ** 2 + (y - (wy + ww / 2)) ** 2 <= (ww / 2) ** 2
                if inside:
                    p[x, y] = sky[i + 1] if f * 16 > BAYER[y % 4][x % 4] else sky[i]
        d.line((wx + ww // 2, wy, wx + ww // 2, wy + wh), fill=hx("2a1c1c"), width=2)  # mullion
        d.line((wx, wy + 52, wx + ww, wy + 52), fill=hx("2a1c1c"), width=2)
        d.rectangle((wx - 6, wy + wh + 2, wx + ww + 5, wy + wh + 6), fill=hx("5a4440"))  # sill
        for y in range(wy + wh + 8, FLOOR):  # warm light falling from the window
            spread = (y - wy - wh) // 5
            for x in range(wx - spread, wx + ww + spread):
                if 0 <= x < RW and (x + y) % 3 == 0 and BAYER[y % 4][x % 4] < 6:
                    r, g, b, a = p[x, y]; p[x, y] = (min(255, r + 26), min(255, g + 12), b, a)
    # ceiling beams and posts
    d.rectangle((0, 0, RW, 14), fill=WOOD[1]); d.line((0, 14, RW, 14), fill=WOOD[3])
    d.line((0, 2, RW, 2), fill=WOOD[2])
    for px in (OX - 12, OX + 290, OX + 600, OX + 760):
        d.rectangle((px, 14, px + 12, FLOOR), fill=WOOD[1])
        d.line((px + 1, 14, px + 1, FLOOR), fill=WOOD[2]); d.line((px + 12, 14, px + 12, FLOOR), fill=WOOD[3])
        for sgn in (-1, 1):  # braces
            d.line((px + 6, 50, px + 6 + sgn * 36, 14), fill=WOOD[1], width=5)
    # zodiac banner between the windows
    bx, by = OX + 266, 34
    d.rectangle((bx - 4, by - 2, bx + 64, by + 1), fill=WOOD[2])
    d.polygon([(bx, by), (bx + 60, by), (bx + 60, by + 96), (bx + 30, by + 84), (bx, by + 96)], fill=hx("7a141c"))
    d.line((bx + 2, by, bx + 2, by + 94), fill=hx("9a2028")); d.line((bx + 58, by, bx + 58, by + 94), fill=hx("50101a"))
    cx, cy = bx + 30, by + 40
    d.ellipse((cx - 22, cy - 22, cx + 22, cy + 22), outline=GOLD, width=2)
    d.ellipse((cx - 13, cy - 13, cx + 13, cy + 13), outline=GOLD_D)
    for k in range(12):
        a = math.radians(k * 30 - 90)
        x0, y0 = cx + 13 * math.cos(a), cy + 13 * math.sin(a); x1, y1 = cx + 21 * math.cos(a), cy + 21 * math.sin(a)
        d.line((x0, y0, x1, y1), fill=GOLD_D)
        mx, my = cx + 17 * math.cos(a + math.radians(15)), cy + 17 * math.sin(a + math.radians(15))
        p[int(mx), int(my)] = GOLD_L
    d.ellipse((cx - 4, cy - 4, cx + 4, cy + 4), fill=GOLD)
    # candle sconces
    for sx in (OX + 110, OX + 236, OX + 380, OX + 520, OX + 672):
        sy = 150
        dither_circle(p, sx, sy - 6, 26, hx("6a4030"), 0.55, RW, RH)
        dither_circle(p, sx, sy - 6, 14, hx("8a5a38"), 0.6, RW, RH)
        d.rectangle((sx - 5, sy + 6, sx + 5, sy + 8), fill=hx("2a2228"))
        d.line((sx, sy + 8, sx, sy + 14), fill=hx("2a2228")); d.line((sx - 4, sy + 14, sx + 4, sy + 14), fill=hx("2a2228"))
        d.rectangle((sx - 2, sy - 3, sx + 2, sy + 5), fill=hx("e8dcc0")); d.line((sx + 2, sy - 3, sx + 2, sy + 5), fill=hx("b8a47a"))
        for i, c in enumerate(FLAME[::-1]):
            d.ellipse((sx - 2 + i * 0.5, sy - 10 + i, sx + 2 - i * 0.5, sy - 4), fill=c)
    # Feebus's straw nest on the floor, left side
    nx, ny = OX + 70, FLOOR
    d.ellipse((nx - 50, ny - 26, nx + 50, ny + 6), fill=hx("6b5230"))
    d.ellipse((nx - 42, ny - 30, nx + 42, ny - 14), fill=hx("3a2a18"))
    for _ in range(140):
        a = rnd.uniform(math.pi * 0.05, math.pi * 0.95); r = rnd.uniform(36, 50)
        x0 = nx + math.cos(a) * r * rnd.choice((-1, 1)); y0 = ny - 10 - rnd.uniform(-12, 12)
        L = rnd.uniform(6, 14); t = rnd.uniform(-0.6, 0.6)
        d.line((x0, y0, x0 + L * math.cos(t), y0 + L * math.sin(t)), fill=rnd.choice((hx("8a6c3c"), hx("a8884a"), hx("5a4428"))))
    d.ellipse((nx - 14, ny - 30, nx + 6, ny - 20), fill=hx("cdb88e"))   # a pillow of breast feathers
    d.ellipse((nx + 8, ny - 28, nx + 18, ny - 20), fill=hx("e8dcc0"))   # an egg-shaped... CD-shaped? keepsake
    # floor shadow line
    d.line((0, FLOOR - 1, RW, FLOOR - 1), fill=STONE[3])
    return im

def console(frame=0):
    """CRT TV on a crate with a generic console box. 52x44, feet on bottom row."""
    im = Image.new("RGBA", (52, 44), (0, 0, 0, 0)); d = ImageDraw.Draw(im)
    o = hx("1a1012")
    d.rectangle((4, 28, 47, 43), fill=WOOD[0], outline=o)                    # crate
    d.line((5, 35, 46, 35), fill=WOOD[3]); d.line((5, 29, 46, 29), fill=WOOD[2])
    d.line((6, 30, 45, 42), fill=WOOD[1]); d.line((45, 30, 6, 42), fill=WOOD[1])
    d.rectangle((8, 4, 39, 28), fill=hx("4a4450"), outline=o)               # TV body
    d.line((9, 5, 38, 5), fill=hx("6a6470"))
    d.line((14, 3, 8, -3), fill=o); d.line((30, 3, 36, -3), fill=o)          # antenna (clipped is fine)
    d.line((16, 4, 12, 0), fill=hx("8a8a8a")); d.line((30, 4, 34, 0), fill=hx("8a8a8a"))
    scr = hx("6ad0c0") if frame == 0 else hx("5ac0b0")
    d.rounded_rectangle((11, 8, 32, 24), radius=3, fill=hx("1a2a2a"))
    d.rounded_rectangle((12, 9, 31, 23), radius=3, fill=scr)
    for y in range(10 + frame, 23, 2):                                       # scanlines
        d.line((13, y, 30, y), fill=hx("4aa898"))
    d.text((16, 9), "?", fill=hx("e8fff8"))
    d.rectangle((34, 10, 37, 12), fill=hx("c0302a")); d.rectangle((34, 15, 37, 16), fill=o)   # knobs
    d.rectangle((34, 19, 37, 20), fill=o)
    d.rectangle((40, 22, 50, 28), fill=hx("2e2c34"), outline=o)              # console box
    d.line((41, 25, 49, 25), fill=hx("c0302a"))
    return im

SHELF_COLS, SHELF_ROWS, SHELF_ROW_H = 3, 2, 30

def shelf(slots=5):
    """Two planks, three slots on the top one: cartridge i sits in column
    i % 3 of row i // 3 (nest.gd places them the same way)."""
    w = 14 + SHELF_COLS * 26
    im = Image.new("RGBA", (w, 34 + SHELF_ROW_H * (SHELF_ROWS - 1)), (0, 0, 0, 0)); d = ImageDraw.Draw(im); o = hx("1a1012")
    for r in range(SHELF_ROWS):
        y = r * SHELF_ROW_H
        d.rectangle((0, y + 24, w - 1, y + 29), fill=WOOD[2], outline=o)
        d.line((1, y + 25, w - 2, y + 25), fill=hx("8a6240"))
        for bx in (6, w - 10):                                                # brackets
            d.polygon([(bx, y + 29), (bx + 4, y + 29), (bx + 4, y + 33), (bx, y + 31)], fill=hx("2a2228"))
    for i in range(slots):                                                    # empty slot marks
        sx = 9 + (i % SHELF_COLS) * 26; sy = 8 + (i // SHELF_COLS) * SHELF_ROW_H
        d.rectangle((sx, sy, sx + 19, sy + 15), outline=hx("3a2626"))
    return im

def door():
    im = Image.new("RGBA", (36, 56), (0, 0, 0, 0)); d = ImageDraw.Draw(im); o = hx("1a1012")
    lancet(d, 0, 0, 36, 55, hx("5a4440"))
    lancet(d, 4, 4, 28, 51, WOOD[1])
    for x in range(8, 32, 6):
        d.line((x, 10, x, 55), fill=WOOD[3])
    for y in (20, 40):
        d.rectangle((4, y, 31, y + 2), fill=hx("2a2228"))
    d.ellipse((22, 29, 27, 34), outline=hx("8a8a8a"))
    return im

def banner(kind):
    """Hanging banner above a door, 24x36: iron rod, cloth with a swallowtail
    hem and gold trim, and the emblem of the world the door leads to:
    a flame for the Burning Nave, a falling drop over waves for the Drowned Crypt."""
    W, H = 24, 36
    im = Image.new("RGBA", (W, H), (0, 0, 0, 0)); d = ImageDraw.Draw(im); p = im.load(); o = hx("1a1012")
    cloth, shade, light = {"nave": (hx("7a141c"), hx("50101a"), hx("9a2028")),
                           "crypt": (hx("1c3a5a"), hx("10243c"), hx("2e5a80")),
                           "stage": (hx("4a1a6a"), hx("2e1046"), hx("6a2a90"))}.get(kind, (hx("444444"),) * 3)
    top, bot, notch = 4, H - 2, 6
    d.polygon([(2, top), (W - 3, top), (W - 3, bot), (W // 2, bot - notch), (2, bot)], fill=cloth, outline=o)
    d.line((3, top + 1, 3, bot - 1), fill=light); d.line((W - 4, top + 1, W - 4, bot - 1), fill=shade)
    d.line((5, top + 3, W - 6, top + 3), fill=GOLD_D)                          # gold trim band
    d.line((5, bot - 8, W // 2, bot - 8 - notch // 2 + 3), fill=GOLD_D)
    d.line((W // 2, bot - 8 - notch // 2 + 3, W - 6, bot - 8), fill=GOLD_D)
    d.rectangle((0, 1, W - 1, 3), fill=hx("2a2228"), outline=o)                # iron rod
    for x in (0, W - 2):
        d.rectangle((x, 0, x + 1, 4), fill=hx("5a5258"))                        # finials
    cx, cy = W // 2 - 1, 15
    if kind == "nave":
        d.polygon([(cx, cy - 7), (cx + 4, cy - 1), (cx + 5, cy + 3), (cx + 2, cy + 6), (cx - 3, cy + 6),
                   (cx - 5, cy + 3), (cx - 4, cy - 2), (cx - 2, cy - 4), (cx - 1, cy - 1)], fill=hx("ff8a1c"))
        d.polygon([(cx, cy - 2), (cx + 2, cy + 2), (cx + 2, cy + 5), (cx - 2, cy + 5), (cx - 2, cy + 2)], fill=hx("ffd25a"))
        p[cx, cy + 4] = hx("fff0b0")
    elif kind == "stage":
        # crossed drumsticks under a spark
        for x0, x1 in ((cx - 5, cx + 5), (cx + 5, cx - 5)):
            d.line((x0, cy - 5, x1, cy + 6), fill=hx("e8dcc0"))
        p[cx - 5, cy - 5] = hx("fff1d6"); p[cx + 5, cy - 5] = hx("fff1d6")
        for dx, dy in ((0, -9), (-1, -8), (1, -8), (0, -7)):
            p[cx + dx, cy + dy] = hx("ff3cac")
        for i, y in enumerate((cy + 8, cy + 10)):                              # stage lights
            for x in range(5, W - 5, 4):
                p[x + i * 2, y] = [hx("ff3cac"), hx("3cd8ff"), hx("ffb03c")][(x // 4 + i) % 3]
    else:
        d.polygon([(cx, cy - 7), (cx + 3, cy - 2), (cx + 4, cy + 1), (cx + 2, cy + 4), (cx - 2, cy + 4),
                   (cx - 4, cy + 1), (cx - 3, cy - 2)], fill=hx("86c8ee"))
        p[cx - 1, cy - 1] = hx("f2fbff"); p[cx - 2, cy] = hx("f2fbff")
        for i, y in enumerate((cy + 7, cy + 10)):                               # waves
            for x in range(4, W - 4):
                if (x + i * 2) % 4 in (0, 1):
                    p[x, y - ((x + i * 2) % 4)] = hx("86c8ee")
    return im

if __name__ == "__main__":
    out = os.path.join(os.path.dirname(__file__), "..", "..", "assets", "nest")
    rm = room(); rm.save(os.path.join(out, "room.png"))
    c = Image.new("RGBA", (104, 44)); c.paste(console(0), (0, 0)); c.paste(console(1), (52, 0))
    c.save(os.path.join(out, "console.png"))
    sh = shelf(); sh.save(os.path.join(out, "shelf.png"))
    dr = door(); dr.save(os.path.join(out, "door.png"))
    for k in ("nave", "crypt", "stage"):
        banner(k).save(os.path.join(out, f"banner_{k}.png"))
    if len(sys.argv) > 1:
        prev = rm.copy()
        prev.alpha_composite(console(0), (OX + 290 - 26, 260 - 44))
        prev.alpha_composite(sh, (OX + 380, 170))
        prev.alpha_composite(dr, (OX + 560 - 18, 260 - 56))
        prev.alpha_composite(banner("nave"), (OX + 560 - 12, 260 - 96))
        prev.alpha_composite(dr, (OX + 214 - 18, 260 - 56))
        prev.alpha_composite(banner("crypt"), (OX + 214 - 12, 260 - 96))
        prev.alpha_composite(dr, (OX + 508 - 18, 260 - 56))
        prev.alpha_composite(banner("stage"), (OX + 508 - 12, 260 - 96))
        for x, k in ((636, "catacombs"), (708, "spires")):   # banners from catacombs.py / spires.py
            prev.alpha_composite(dr, (OX + x - 18, 260 - 56))
            prev.alpha_composite(Image.open(os.path.join(out, f"banner_{k}.png")), (OX + x - 12, 260 - 96))
        prev.resize((RW * 2, RH * 2), Image.NEAREST).save(sys.argv[1])
    print("nest art done")
