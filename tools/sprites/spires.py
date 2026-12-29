"""The Bell Spires (air world): wind-swept towers and broken bridges.
Run: python3 tools/sprites/spires.py [preview.png]

assets/backdrop/spires/  sky (storm slate with racing cloud streaks), sun (pale
                         sun behind a cloud bar), far (needle spires), mid
                         (belfries with bells, a broken bridge between them),
                         near (parapet, weathervanes, torn pennants streaming
                         downwind); 640x360, world floor at y 216
assets/tiles/spires/     earth (pale limestone ashlar), cobble_top (verdigris
                         copper coping), slab (plank bridge with rope lashing),
                         brick (stone column), cracked_wall (cracked masonry)
assets/sprites/storm_crow.png  24x20: perch x2, caw x1, dive x2
assets/sprites/bell_mimic.png  20x22: idle x2, crouch x1, hop x1
assets/nest/banner_spires.png  24x36 Nest door banner (bell and gust)
"""
import math, os, random, sys
from PIL import Image, ImageDraw

ROOT = os.path.join(os.path.dirname(__file__), "..", "..")
W, H, FLOOR = 640, 360, 216
BAYER = [[0, 8, 2, 10], [12, 4, 14, 6], [3, 11, 1, 9], [15, 7, 13, 5]]

def hx(s, a=255):
    s = s.lstrip("#"); return (int(s[0:2], 16), int(s[2:4], 16), int(s[4:6], 16), a)

def mix(c1, c2, t):
    return tuple(int(c1[i] + (c2[i] - c1[i]) * t) for i in range(3)) + (255,)

INK = hx("10121c")
LIME, LIME_D, LIME_L = hx("6a6c78"), hx("434552"), hx("868896")      # weathered limestone
COPPER, COPPER_D, COPPER_L = hx("3a8a7a"), hx("1e5048"), hx("7ac8b0") # verdigris
BRASS, BRASS_D, BRASS_L = hx("c8962a"), hx("7a5414"), hx("f0d070")
WOODC, WOOD_D, WOOD_L = hx("6a4a30"), hx("3e2a1a"), hx("8e6a46")
ROPE = hx("b8a070")

def outline(im, col=INK):
    p = im.load(); w, h = im.size; add = []
    for y in range(h):
        for x in range(w):
            if p[x, y][3]:
                continue
            for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                nx, ny = x + dx, y + dy
                if 0 <= nx < w and 0 <= ny < h and p[nx, ny][3] == 255:
                    add.append((x, y)); break
    for x, y in add:
        p[x, y] = col
    return im

def ground(p, y0, col):
    for y in range(y0, H):
        for x in range(W):
            p[x, y] = col

# ---------------------------------------------------------------- backdrop
def sky():
    im = Image.new("RGBA", (W, H)); p = im.load()
    stops = [(0, hx("1a1e30")), (100, hx("2e3650")), (170, hx("4a5472")), (225, hx("7a8098")), (H, hx("7a8098"))]
    for y in range(H):
        for i in range(len(stops) - 1):
            if stops[i][0] <= y < stops[i + 1][0] or i == len(stops) - 2:
                y0, c0 = stops[i]; y1, c1 = stops[i + 1]; break
        t = (y - y0) / max(1, y1 - y0)
        for x in range(W):
            tt = t + (BAYER[y % 4][x % 4] / 16 - 0.5) / 4
            p[x, y] = mix(c0, c1, min(1, max(0, round(tt * 4) / 4)))
    # racing cloud streaks, slanting slightly: the wind blows left
    rnd = random.Random(5)
    for _ in range(70):
        y = rnd.randint(14, 190); x0 = rnd.randrange(W); ln = rnd.randint(30, 110)
        col = mix(p[x0, y], hx("b8bcd0"), rnd.uniform(0.25, 0.55))
        for i in range(ln):
            x = (x0 + i) % W; yy = y + i // 40
            if 0 <= yy < H and (i < 4 or i > ln - 4 or BAYER[yy % 4][x % 4] < 12):
                p[x, yy] = col
            if i % 3 == 0 and 0 <= yy + 1 < H and BAYER[(yy + 1) % 4][x % 4] < 5:
                p[x, yy + 1] = mix(p[x, yy + 1], col, 0.5)
    return im

def pale_sun():
    """A white-gold sun half hidden by a torn cloud bar. 100x100."""
    im = Image.new("RGBA", (100, 100), (0, 0, 0, 0)); p = im.load(); d = ImageDraw.Draw(im)
    cx, cy, r = 50, 44, 17
    for y in range(100):
        for x in range(100):
            dd = math.hypot(x - cx, y - cy)
            if dd <= r:
                p[x, y] = mix(hx("fff8e0"), hx("e8d8a8"), dd / r)
            elif dd <= r + 16:
                k = 1 - (dd - r) / 16
                if k * 12 > BAYER[y % 4][x % 4] + 1:
                    p[x, y] = hx("e8e0c8", 140)
    for y0, x0, x1 in ((46, 10, 92), (52, 22, 98), (40, 30, 70)):  # cloud bars
        d.rectangle((x0, y0, x1, y0 + 3), fill=hx("6a7290"))
        d.line((x0, y0, x1, y0), fill=hx("9aa0b8"))
    return im

def spire(d, x, base, h, w, col, lit):
    d.rectangle((x - w, base - h, x + w, base), fill=col)
    d.line((x - w, base - h, x - w, base), fill=lit)
    d.polygon([(x - w - 1, base - h), (x + w + 1, base - h), (x, base - h - w * 4)], fill=col)
    d.line((x - w - 1, base - h, x, base - h - w * 4), fill=lit)
    d.line((x, base - h - w * 4, x, base - h - w * 4 - 5), fill=col)

def far():
    """A forest of needle spires on a far crag."""
    im = Image.new("RGBA", (W, H), (0, 0, 0, 0)); d = ImageDraw.Draw(im); p = im.load()
    col, lit = hx("424a66"), hx("5a6482")
    for x in range(W):
        top = int(190 + 6 * math.sin(2 * math.pi * x / W * 2) + 3 * math.sin(2 * math.pi * x / W * 7))
        for y in range(top, H):
            p[x, y] = col
    rnd = random.Random(2)
    for k in range(22):
        x = int(k * W / 22 + rnd.uniform(-5, 5))
        spire(d, x, 196, rnd.randint(30, 80), rnd.randint(2, 4), col, lit)
    ground(p, 206, hx("3a405a"))
    return im

def belfry(d, p, x, base, h, w=40):
    """Square bell tower with an open belfry showing a hanging bell."""
    stone, lit, dark = hx("2e3448"), hx("4a5270"), hx("1c2030")
    d.rectangle((x, base - h, x + w, base), fill=stone)
    d.line((x, base - h, x, base), fill=lit)
    for y in range(base - h + 6, base, 10):                     # courses
        d.line((x + 1, y, x + w - 1, y), fill=dark)
    ox, oy = x + 8, base - h + 8                                 # belfry opening
    d.rectangle((ox, oy + 6, ox + w - 16, oy + 28), fill=hx("10121c"))
    d.pieslice((ox, oy, ox + w - 16, oy + 12), 180, 360, fill=hx("10121c"))
    bx = ox + (w - 16) // 2
    d.line((bx, oy + 2, bx, oy + 10), fill=hx("2a2a2a"))
    d.polygon([(bx - 4, oy + 10), (bx + 4, oy + 10), (bx + 7, oy + 22), (bx - 7, oy + 22)], fill=COPPER_D)
    d.line((bx - 4, oy + 10, bx - 7, oy + 22), fill=COPPER)
    d.polygon([(x - 3, base - h), (x + w + 3, base - h), (x + w // 2, base - h - 30)], fill=COPPER_D)
    d.line((x - 3, base - h, x + w // 2, base - h - 30), fill=COPPER)
    d.line((x + w // 2, base - h - 30, x + w // 2, base - h - 38), fill=hx("2a2a2a"))

def mid():
    """Belfries, and between two of them a rope bridge snapped in the middle."""
    im = Image.new("RGBA", (W, H), (0, 0, 0, 0)); d = ImageDraw.Draw(im); p = im.load()
    base = 214
    for x, h in ((40, 150), (220, 120), (420, 170), (560, 110)):
        belfry(d, p, x, base, h)
    # broken bridge from the first tower toward the second: planks dangling
    y0 = base - 100
    for i in range(0, 62, 4):
        sag = int(10 * math.sin(math.pi * i / 124))
        d.rectangle((80 + i, y0 + sag, 82 + i, y0 + sag + 2), fill=WOOD_D)
    d.line((80, y0 - 6, 142, y0 + 2), fill=hx("2a2a30"))
    for i in range(0, 40, 4):                                    # the far half, hanging down
        d.rectangle((219 - 3, y0 + 20 + i - 40, 219, y0 + 21 + i - 40), fill=WOOD_D)
    d.line((219, y0 - 6, 216, y0 + 2), fill=hx("2a2a30"))
    # a second, intact bridge between the tall towers
    for i in range(0, 100, 4):
        sag = int(8 * math.sin(math.pi * i / 100))
        d.rectangle((461 + i, base - 130 + sag, 463 + i, base - 128 + sag), fill=WOOD_D)
    for x in range(W):
        top = int(206 + 4 * math.sin(2 * math.pi * x / W * 3))
        for y in range(top, H):
            p[x, y] = hx("23283a")
    return im

def pennant(d, x, y, ln, col):
    """Torn pennant streaming left (downwind) from a pole top."""
    pts = [(x, y), (x - ln, y + 2), (x - ln + 4, y + 4), (x - ln, y + 7), (x, y + 8)]
    d.polygon(pts, fill=col)

def near():
    """Parapet with crenellations, weathervanes, pennants and a gargoyle."""
    im = Image.new("RGBA", (W, H), (0, 0, 0, 0)); d = ImageDraw.Draw(im); p = im.load()
    stone, lit = hx("1c2030"), hx("343c56")
    base = FLOOR + 2
    for x in range(0, W):
        merlon = (x // 14) % 2 == 0
        top = base - (26 if merlon else 18)
        for y in range(top, base):
            p[x, y] = stone
        p[x, top] = lit
    for px, col in ((60, hx("8a2a3a")), (300, hx("c8962a")), (500, hx("3a8a7a"))):
        d.line((px, base - 26, px, base - 70), fill=stone, width=2)
        pennant(d, px, base - 70, 26, col)
    for vx in (180, 430):                                        # weathervanes
        d.line((vx, base - 26, vx, base - 58), fill=stone)
        d.line((vx - 9, base - 52, vx + 9, base - 52), fill=stone)
        d.polygon([(vx - 9, base - 55), (vx - 13, base - 52), (vx - 9, base - 49)], fill=stone)
        d.polygon([(vx + 3, base - 60), (vx + 12, base - 57), (vx + 3, base - 54)], fill=stone)   # rooster tail
        d.ellipse((vx - 2, base - 62, vx + 2, base - 58), fill=stone)
    # a squat gargoyle on a merlon
    gx = 560
    d.polygon([(gx, base - 26), (gx + 16, base - 26), (gx + 18, base - 36), (gx + 10, base - 40), (gx + 2, base - 36)], fill=stone)
    d.polygon([(gx + 2, base - 36), (gx - 4, base - 44), (gx + 6, base - 39)], fill=stone)
    p[gx + 12, base - 35] = hx("c8962a")
    ground(p, base, INK)
    return im

# ---------------------------------------------------------------- tiles
def tile_ashlar():
    """Pale limestone blocks, staggered, weathered. 32x32."""
    im = Image.new("RGBA", (32, 32)); p = im.load()
    rnd = random.Random(17)
    for y in range(32):
        for x in range(32):
            row = y // 8; off = 8 if row % 2 else 0
            bx = (x + off) % 16
            if y % 8 == 0 or bx == 0:
                p[x, y] = LIME_D
            else:
                c = LIME if BAYER[y % 4][x % 4] < 13 else mix(LIME, LIME_D, 0.4)
                if y % 8 == 1 or bx == 1:
                    c = LIME_L
                if rnd.random() < 0.012:
                    c = LIME_D
                p[x, y] = c
    return im

def tile_coping():
    """Verdigris copper coping along the top edge. 32x8."""
    im = Image.new("RGBA", (32, 8), (0, 0, 0, 0)); p = im.load()
    for x in range(32):
        p[x, 0] = COPPER_L
        p[x, 1] = COPPER if x % 8 else COPPER_D
        p[x, 2] = COPPER
        p[x, 3] = COPPER_D
        for y in range(4, 8):
            p[x, y] = LIME if (x + y) % 7 else LIME_D
    for x in (3, 14, 25):                                 # green streaks running down
        p[x, 4] = COPPER; p[x, 5] = mix(COPPER, LIME, 0.5)
    return im

def tile_planks():
    """A plank bridge: boards lashed with rope over a beam. 32x12."""
    im = Image.new("RGBA", (32, 12), (0, 0, 0, 0)); p = im.load(); d = ImageDraw.Draw(im)
    for x0 in range(0, 32, 8):
        d.rectangle((x0, 2, x0 + 6, 7), fill=WOODC)
        d.line((x0, 2, x0 + 6, 2), fill=WOOD_L)
        d.line((x0 + 6, 2, x0 + 6, 7), fill=WOOD_D)
        p[x0 + 3, 4] = WOOD_D
    d.rectangle((0, 8, 31, 10), fill=WOOD_D)              # beam under the boards
    for x in range(0, 32, 8):                             # rope lashings
        p[x + 1, 1] = ROPE; p[x + 2, 1] = ROPE; p[x + 1, 8] = ROPE
    outline(im)
    return im

def tile_column():
    """Narrow stone column. 16x16."""
    im = Image.new("RGBA", (16, 16)); p = im.load()
    for y in range(16):
        for x in range(16):
            c = LIME_L if x < 3 else (LIME if x < 12 else LIME_D)
            if x in (0, 15) or y in (0, 8):
                c = LIME_D
            if 5 <= x <= 10 and (x - 5) % 2 == 0 and y not in (0, 8):
                c = mix(c, LIME_D, 0.35)                   # fluting
            p[x, y] = c
    return im

def cracked_masonry():
    im = Image.new("RGBA", (16, 48))
    for k in range(3):
        im.paste(tile_column(), (0, k * 16))
    p = im.load()
    crack = [(8, 0), (6, 7), (9, 13), (7, 20), (5, 26), (8, 31), (10, 37), (7, 43), (8, 47)]
    for (x0, y0), (x1, y1) in zip(crack, crack[1:]):
        for t in range(11):
            x = round(x0 + (x1 - x0) * t / 10); y = round(y0 + (y1 - y0) * t / 10)
            p[x, y] = hx("e8f4ff")                         # daylight through the crack
            if x + 1 < 16:
                p[x + 1, y] = hx("3a3e50")
    return im

# ---------------------------------------------------------------- enemies
CR_W, CR_H = 24, 20
CROW = {"k": hx("1a1a24"), "g": hx("3a3a50"), "h": hx("5a5a78"), "y": hx("e8c040"), "r": hx("ff4a3a"), "w": hx("e8e8f0")}

def crow(pose, k=0):
    """Storm crow, facing right. pose: perch, caw, dive."""
    im = Image.new("RGBA", (CR_W, CR_H), (0, 0, 0, 0)); d = ImageDraw.Draw(im); p = im.load()
    K, G, Hh, Y, R = CROW["k"], CROW["g"], CROW["h"], CROW["y"], CROW["r"]
    if pose in ("perch", "caw"):
        d.ellipse((6, 7, 17, 17), fill=K)                             # body
        d.polygon([(6, 12), (0, 15 + k), (7, 16)], fill=K)            # tail
        d.ellipse((13, 3, 20, 10), fill=K)                            # head
        d.line((8, 10, 15, 14), fill=G); d.line((8, 12, 14, 16), fill=G)   # folded wing
        p[9, 9] = Hh; p[14, 4] = Hh
        if pose == "caw":
            d.polygon([(20, 5), (24, 3), (21, 7)], fill=Y)
            d.polygon([(20, 7), (24, 10), (20, 8)], fill=Y)
            p[17, 5] = R; p[18, 5] = R
        else:
            d.polygon([(20, 6), (24, 7), (20, 8)], fill=Y)
            p[17, 5] = CROW["w"]; p[18, 5] = R
        for fx in (10, 13):                                           # feet
            d.line((fx, 17, fx, 19), fill=Y)
    else:  # dive: wings swept back, beak forward and down
        d.polygon([(3, 6), (17, 9), (21, 13), (16, 15), (4, 11)], fill=K)
        up = (k == 0)
        if up:
            d.polygon([(6, 8), (2, 0), (14, 8)], fill=K); d.line((6, 8, 3, 1), fill=G)
        else:
            d.polygon([(6, 11), (1, 18), (14, 11)], fill=K); d.line((6, 11, 2, 17), fill=G)
        d.polygon([(21, 12), (24, 15), (20, 14)], fill=Y)
        p[18, 11] = R; p[17, 11] = R
        d.polygon([(4, 8), (0, 6), (0, 11)], fill=K)                  # tail
    outline(im, hx("0a0a12"))
    return im

BM_W, BM_H = 20, 22

def bell_mimic(pose, k=0):
    """A small verdigris bell that hops on its clapper, with a scowl."""
    im = Image.new("RGBA", (BM_W, BM_H), (0, 0, 0, 0)); d = ImageDraw.Draw(im); p = im.load()
    squash = {"idle": 0, "crouch": 3, "hop": -2}[pose]
    lift = 3 if pose == "hop" else 0
    base = BM_H - 3 - lift
    top = 2 + squash - (0 if pose != "idle" else k)
    half_top, half_bot = 3, 8 + (1 if pose == "crouch" else 0)
    for y in range(top, base + 1):
        t = (y - top) / max(1, base - top)
        half = round(half_top + (half_bot - half_top) * t * t)
        for x in range(10 - half, 10 + half):
            c = COPPER_L if x < 10 - half + 2 else (COPPER if x < 10 + half - 2 else COPPER_D)
            p[x, y] = c
    d.line((10 - half_bot - 1, base, 10 + half_bot, base), fill=BRASS)   # brass lip
    d.line((10 - half_bot - 1, base - 1, 10 + half_bot, base - 1), fill=BRASS_D)
    d.rectangle((8, top - 2, 11, top), fill=BRASS)                         # crown loop
    ey = top + (base - top) // 2
    for ex in (7, 12):
        p[ex, ey] = hx("ffe060"); p[ex, ey + 1] = INK
    d.line((6, ey - 2, 8, ey - 1), fill=INK); d.line((13, ey - 1, 15, ey - 2), fill=INK)   # angry brows
    d.line((8, ey + 4, 12, ey + 4), fill=INK)
    # clapper peeking below the lip, used as a leg
    cx = 10 + (1 if pose == "hop" else 0)
    d.line((cx, base + 1, cx, base + 2 + lift), fill=hx("3a3a3a"))
    d.ellipse((cx - 1, base + 1 + lift, cx + 1, base + 3 + lift), fill=hx("5a5a5a"))
    outline(im)
    return im

def banner():
    """Nest banner: storm-blue cloth, a brass bell with gust lines."""
    BW, BH = 24, 36
    im = Image.new("RGBA", (BW, BH), (0, 0, 0, 0)); d = ImageDraw.Draw(im); p = im.load(); o = hx("1a1012")
    cloth, shade, light = hx("3a4a6a"), hx("26324a"), hx("566a90")
    GOLD_D = hx("6e5410")
    top, bot, notch = 4, BH - 2, 6
    d.polygon([(2, top), (BW - 3, top), (BW - 3, bot), (BW // 2, bot - notch), (2, bot)], fill=cloth, outline=o)
    d.line((3, top + 1, 3, bot - 1), fill=light); d.line((BW - 4, top + 1, BW - 4, bot - 1), fill=shade)
    d.line((5, top + 3, BW - 6, top + 3), fill=GOLD_D)
    d.line((5, bot - 8, BW // 2, bot - 8 - notch // 2 + 3), fill=GOLD_D)
    d.line((BW // 2, bot - 8 - notch // 2 + 3, BW - 6, bot - 8), fill=GOLD_D)
    d.rectangle((0, 1, BW - 1, 3), fill=hx("2a2228"), outline=o)
    for x in (0, BW - 2):
        d.rectangle((x, 0, x + 1, 4), fill=hx("5a5258"))
    cx, cy = BW // 2 - 1, 14
    d.polygon([(cx - 2, cy - 5), (cx + 2, cy - 5), (cx + 5, cy + 4), (cx - 5, cy + 4)], fill=BRASS)
    d.line((cx - 2, cy - 5, cx - 5, cy + 4), fill=BRASS_L)
    d.line((cx - 6, cy + 4, cx + 6, cy + 4), fill=BRASS_D)
    p[cx, cy + 6] = BRASS_D; p[cx, cy - 6] = BRASS
    for i, y in enumerate((cy + 9, cy + 12)):                   # gust lines
        d.line((5 + i * 2, y, BW - 7, y), fill=hx("c8d0e0"))
        p[BW - 7, y - 1] = hx("c8d0e0")
    return im

def sheet(rows, cw, ch):
    cols = max(len(r) for r in rows)
    im = Image.new("RGBA", (cw * cols, ch * len(rows)), (0, 0, 0, 0))
    for j, r in enumerate(rows):
        for i, f in enumerate(r):
            im.alpha_composite(f, (i * cw, j * ch))
    return im

# Spooky-cute palette: every layer is drawn as above, then gradient-mapped
# by brightness (crypt_theme.remap). Sky blue and lilac backdrop (roofs and
# pennants kept as accents); warm rose masonry and honey planks in front.
from crypt_theme import remap as _remap, hx as _hx
CANDY = {
    "sky":  ([(0, _hx("2a3a8a")), (.35, _hx("4a70d0")), (.7, _hx("9ab8ff")), (.9, _hx("e0d8ff")), (1, _hx("fff4fa"))], 1.3),
    "sun":  ([(0, _hx("ffd0e8")), (.6, _hx("fff0f8")), (1, _hx("ffffff"))], 1.0),
    "far":  ([(0, _hx("4a4a9a")), (.5, _hx("9a90d8")), (1, _hx("ece6ff"))], 1.4),
    "mid":  ([(0, _hx("383a80")), (.5, _hx("7a70c0")), (1, _hx("d8d0ff"))], 1.4),
    "near": ([(0, _hx("1e2058")), (.5, _hx("4a4a98")), (1, _hx("a8a8f0"))], 1.4),
    "earth":      ([(0, _hx("4a2040")), (.45, _hx("b06a88")), (.8, _hx("ffc0d0")), (1, _hx("fff0f4"))], 1.3),
    "brick":      ([(0, _hx("4a2040")), (.45, _hx("b06a88")), (.8, _hx("ffc0d0")), (1, _hx("fff0f4"))], 1.3),
    "cracked_wall": ([(0, _hx("4a2040")), (.45, _hx("b06a88")), (.8, _hx("ffc0d0")), (1, _hx("fff0f4"))], 1.3),
    "cobble_top": ([(0, _hx("5a2a50")), (.5, _hx("e090b0")), (1, _hx("fff4f8"))], 1.3),
    "slab":       ([(0, _hx("5a2a10")), (.45, _hx("d08a3a")), (.8, _hx("ffd890")), (1, _hx("fff6d8"))], 1.4),
}

def candy(name, im):
    stops, gain = CANDY[name]
    return _remap(im, stops, gain, accents=name in ("far", "mid", "near"))

if __name__ == "__main__":
    out_b = os.path.join(ROOT, "assets", "backdrop", "spires"); out_t = os.path.join(ROOT, "assets", "tiles", "spires")
    out_s = os.path.join(ROOT, "assets", "sprites"); out_n = os.path.join(ROOT, "assets", "nest")
    for o in (out_b, out_t):
        os.makedirs(o, exist_ok=True)
    layers = {"sky": sky(), "sun": pale_sun(), "far": far(), "mid": mid(), "near": near()}
    layers = {n: candy(n, im) for n, im in layers.items()}
    for n, im in layers.items():
        im.save(os.path.join(out_b, n + ".png"))
    tiles = {"earth": tile_ashlar(), "cobble_top": tile_coping(), "slab": tile_planks(), "brick": tile_column(),
             "cracked_wall": cracked_masonry()}
    tiles = {n: candy(n, im) for n, im in tiles.items()}
    for n, im in tiles.items():
        im.save(os.path.join(out_t, n + ".png"))
    crows = sheet([[crow("perch", 0), crow("perch", 1)], [crow("caw")], [crow("dive", 0), crow("dive", 1)]], CR_W, CR_H)
    crows.save(os.path.join(out_s, "storm_crow.png"))
    bells = sheet([[bell_mimic("idle", 0), bell_mimic("idle", 1)], [bell_mimic("crouch")], [bell_mimic("hop")]], BM_W, BM_H)
    bells.save(os.path.join(out_s, "bell_mimic.png"))
    banner().save(os.path.join(out_n, "banner_spires.png"))
    if len(sys.argv) > 1:
        comp = layers["sky"].copy()
        comp.alpha_composite(layers["sun"], (int(W * 0.73) - 50, 95 - 50))
        for n in ("far", "mid", "near"):
            comp.alpha_composite(layers[n])
        for x in range(0, W, 32):
            for y in range(FLOOR + 8, H, 32):
                comp.alpha_composite(tiles["earth"], (x, y))
            comp.alpha_composite(tiles["cobble_top"], (x, FLOOR))
        for x in range(200, 296, 32):
            comp.alpha_composite(tiles["slab"], (x, FLOOR - 70))
        for y in range(FLOOR - 48, FLOOR, 16):
            comp.alpha_composite(tiles["brick"], (120, y))
        comp.alpha_composite(tiles["cracked_wall"], (150, FLOOR - 40))
        comp.alpha_composite(crows.crop((0, 0, CR_W, CR_H)), (400, FLOOR - CR_H))
        comp.alpha_composite(crows.crop((0, CR_H * 2, CR_W, CR_H * 3)), (300, 120))
        comp.alpha_composite(bells.crop((0, 0, BM_W, BM_H)), (460, FLOOR - BM_H + 2))
        comp.alpha_composite(banner(), (590, 40))
        big = comp.resize((W * 2, H * 2), Image.NEAREST)
        spr = Image.new("RGBA", (200, 90), (70, 80, 110, 255))
        spr.alpha_composite(crows.resize((crows.width * 2, crows.height * 2), Image.NEAREST), (2, 2))
        spr.alpha_composite(bells.resize((bells.width * 2, bells.height * 2), Image.NEAREST), (110, 2))
        big.alpha_composite(spr.resize((600, 270), Image.NEAREST), (0, 0))
        big.save(sys.argv[1])
    print("spires art done")
