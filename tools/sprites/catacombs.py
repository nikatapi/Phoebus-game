"""The Root Catacombs (earth world): dead forest above, ossuary below.
Run: python3 tools/sprites/catacombs.py [preview.png]

assets/backdrop/catacombs/  sky (sulphur-green fog), sun (a sick green moon),
                            far (dead forest ridge), mid (gnarled trunks with
                            hanging roots), near (ossuary arches stacked with
                            skulls); 640x360, world floor at y 216
assets/tiles/catacombs/     earth (root-veined soil with buried bones),
                            cobble_top (moss and grass lip), slab (lashed bone
                            bridge), brick (stacked skulls), cracked_wall
                            (cracked skull wall), crumble (bone bridge, cracked)
assets/sprites/skull_roller.png  16x16: roll x4, dazed x2
assets/sprites/root_snapper.png  24x34: buried x2, rise x3, snap x2
assets/nest/banner_catacombs.png 24x36 Nest door banner (skull and roots)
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

INK = hx("0a0c08")
BONE, BONE_D, BONE_L = hx("cfc6a0"), hx("8a8260"), hx("efe8c8")
MOSS, MOSS_D, MOSS_L = hx("4a6a2a"), hx("2a3e18"), hx("7a9a3a")
SOIL, SOIL_D, SOIL_L = hx("2e2216"), hx("1c150e"), hx("43321e")
ROOTC, ROOT_D = hx("4a3424"), hx("2a1c12")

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
    stops = [(0, hx("080b07")), (110, hx("141c10")), (175, hx("243018")), (225, hx("3e4c26")), (H, hx("3e4c26"))]
    for y in range(H):
        for i in range(len(stops) - 1):
            if stops[i][0] <= y < stops[i + 1][0] or i == len(stops) - 2:
                y0, c0 = stops[i]; y1, c1 = stops[i + 1]; break
        t = (y - y0) / max(1, y1 - y0)
        for x in range(W):
            tt = t + (BAYER[y % 4][x % 4] / 16 - 0.5) / 4
            p[x, y] = mix(c0, c1, min(1, max(0, round(tt * 4) / 4)))
    # drifting fog bands (periodic in x so the layer tiles)
    for band_y, amp, col in ((150, 6, hx("4a5a32")), (188, 4, hx("5a6a3a"))):
        for x in range(W):
            cy = band_y + amp * math.sin(2 * math.pi * x / W * 2) + 2 * math.sin(2 * math.pi * x / W * 5)
            for y in range(int(cy - 8), int(cy + 8)):
                k = 1 - abs(y - cy) / 8
                if k * 9 > BAYER[y % 4][x % 4] + 2:
                    q = p[x, y]; p[x, y] = mix(q, col, 0.45)
    rnd = random.Random(21)
    for _ in range(26):                                   # a few dim stars through the fog
        x, y = rnd.randrange(W), rnd.randrange(4, 90)
        p[x, y] = hx("8a9a6a")
    return im

def moon():
    """A swollen green moon with a crow-black branch across it. 100x100."""
    im = Image.new("RGBA", (100, 100), (0, 0, 0, 0)); p = im.load(); d = ImageDraw.Draw(im)
    cx, cy, r = 50, 46, 22
    for y in range(100):
        for x in range(100):
            dd = math.hypot(x - cx, y - cy)
            if dd <= r:
                shade = (x - cx + y - cy) / (2 * r)
                col = mix(hx("e2e8a8"), hx("9aa868"), max(0, min(1, 0.35 + shade)))
                p[x, y] = col
            elif dd <= r + 10:
                k = 1 - (dd - r) / 10
                if k * 10 > BAYER[y % 4][x % 4] + 2:
                    p[x, y] = hx("6a7a44", 170)
    for (mx, my, mr) in ((42, 40, 4), (58, 52, 3), (47, 56, 2), (60, 37, 2)):   # craters
        d.ellipse((mx - mr, my - mr, mx + mr, my + mr), fill=hx("a8b474"))
    # a dead branch reaching across
    pts = [(0, 70), (18, 64), (34, 58), (52, 56), (70, 50), (86, 40), (99, 36)]
    for (x0, y0), (x1, y1) in zip(pts, pts[1:]):
        d.line((x0, y0, x1, y1), fill=hx("0e120a"), width=2)
    for bx, by, ex, ey in ((34, 58, 40, 46), (52, 56, 56, 66), (70, 50, 74, 38), (18, 64, 14, 54)):
        d.line((bx, by, ex, ey), fill=hx("0e120a"))
    return im

def far():
    """Dead forest on a ridge: bare spiky crowns, thin as hair."""
    im = Image.new("RGBA", (W, H), (0, 0, 0, 0)); d = ImageDraw.Draw(im); p = im.load()
    col = hx("1a2414")
    tops = []
    for x in range(W):
        top = int(172 + 8 * math.sin(2 * math.pi * x / W) + 5 * math.sin(2 * math.pi * x / W * 3 + 1))
        tops.append(top)
        for y in range(top, H):
            p[x, y] = col
    rnd = random.Random(4)
    for k in range(46):
        x = int(k * W / 46 + rnd.uniform(-4, 4)) % W
        h = rnd.randint(18, 42); base = tops[x]
        d.line((x, base, x, base - h), fill=col)
        for j in range(4):                               # bare branches fanning up
            by = base - h + j * h // 5
            ln = (h - j * h // 5) // 3 + 2
            for s in (-1, 1):
                d.line((x, by + 4, (x + s * ln) % W, by - ln // 2), fill=col)
    ground(p, 206, hx("141c10"))
    return im

def gnarled_tree(d, x, base, h, col, lit):
    """Thick trunk that splits into crooked limbs; roots clawing the ground."""
    pts = [(x, base)]
    cx = x
    for i in range(1, 6):
        cx += random.Random(x + i).randint(-3, 3)
        pts.append((cx, base - h * i // 5))
    for i, ((x0, y0), (x1, y1)) in enumerate(zip(pts, pts[1:])):
        wdt = 9 - i
        d.line((x0, y0, x1, y1), fill=col, width=max(2, wdt))
        d.line((x0 + wdt // 2, y0, x1 + wdt // 2, y1), fill=lit)
    tx, ty = pts[-1]
    for ang, ln in ((-140, 34), (-40, 40), (-100, 26), (-70, 22), (-160, 18), (-20, 20)):
        a = math.radians(ang)
        ex, ey = tx + ln * math.cos(a), ty + ln * math.sin(a)
        d.line((tx, ty, ex, ey), fill=col, width=3)
        for t2 in (0.55, 0.8):                           # twigs
            sx, sy = tx + ln * t2 * math.cos(a), ty + ln * t2 * math.sin(a)
            d.line((sx, sy, sx + 8 * math.cos(a - 0.7), sy + 8 * math.sin(a - 0.7)), fill=col)
    for s in (-1, 1):                                    # roots
        d.line((x, base - 6, x + s * 16, base), fill=col, width=3)
        d.line((x, base - 3, x + s * 26, base + 1), fill=col, width=2)

def mid():
    """Gnarled dead trees with roots dangling from their limbs, and hanging moss."""
    im = Image.new("RGBA", (W, H), (0, 0, 0, 0)); d = ImageDraw.Draw(im); p = im.load()
    col, lit = hx("1e1a12"), hx("3a3a22")
    for x, h in ((70, 120), (250, 150), (420, 110), (560, 140)):
        gnarled_tree(d, x, 212, h, col, lit)
    rnd = random.Random(9)
    for _ in range(40):                                  # moss strands hanging from limbs
        x = rnd.randrange(W); y = rnd.randint(70, 130); ln = rnd.randint(6, 22)
        for yy in range(y, y + ln):
            if 0 <= yy < H and p[x, y][3]:
                p[x, yy] = hx("3a4a24") if yy % 3 else hx("4e6030")
    for x in range(W):                                   # rolling mound
        top = int(208 + 3 * math.sin(2 * math.pi * x / W * 4))
        for y in range(top, H):
            p[x, y] = hx("161208")
    return im

def skull(p, x, y, col=BONE, dark=BONE_D, eye=INK):
    """5x5 pixel skull at (x, y) top-left."""
    rows = [".ccc.", "ccccc", "cecec", "ccccc", ".c.c."]
    for j, row in enumerate(rows):
        for i, ch in enumerate(row):
            if ch == ".":
                continue
            xx, yy = x + i, y + j
            if 0 <= xx < W and 0 <= yy < H:
                p[xx, yy] = eye if ch == "e" else (dark if j >= 3 else col)

def near():
    """Ossuary ruins: low broken walls with skulls packed in their niches,
    leaning grave markers and bone piles, low enough to show the trees."""
    im = Image.new("RGBA", (W, H), (0, 0, 0, 0)); d = ImageDraw.Draw(im); p = im.load()
    stone, stone_l, stone_d = hx("2a2a1e"), hx("48482e"), hx("1a1a12")
    base = FLOOR + 2
    rnd = random.Random(13)
    for wx, ww, wh in ((10, 96, 46), (230, 70, 34), (380, 120, 54), (560, 60, 28)):
        prof = [wh - rnd.randint(0, 14) if (i // 6) % 3 else wh for i in range(ww)]   # broken top
        for i in range(ww):
            x = (wx + i) % W
            for y in range(base - prof[i], base):
                p[x, y] = stone
            p[x, base - prof[i]] = stone_l
        for sx in range(wx + 4, wx + ww - 8, 8):         # niches, each with a skull
            for sy in range(base - wh + 10, base - 8, 10):
                if base - prof[sx - wx] < sy - 2:
                    d.rectangle((sx, sy, sx + 6, sy + 7), fill=stone_d)
                    skull(p, sx + 1, sy + 2, hx("a8a080"), hx("6a6448"))
    for gx in (140, 200, 330, 520, 610):                 # leaning grave markers
        lean = rnd.choice((-1, 1))
        for y in range(base - 22, base):
            off = lean * (base - y) // 8
            for x in range(gx + off, gx + off + 3):
                p[x % W, y] = stone
        d.line((gx - 4 + lean * 2, base - 16, gx + 6 + lean * 2, base - 16), fill=stone, width=2)
    for k in range(60):                                  # bone piles
        bx = rnd.randrange(W); by = base - rnd.randint(1, 6)
        if rnd.random() < 0.35:
            skull(p, bx % (W - 5), by - 4, hx("8a846a"), hx("5a5640"))
        else:
            d.line((bx, by, bx + rnd.randint(4, 9), by - rnd.randint(-2, 2)), fill=hx("7a7458"))
    ground(p, base, INK)
    return im

# ---------------------------------------------------------------- tiles
def tile_earth():
    """Dark soil veined with roots, the odd buried bone."""
    im = Image.new("RGBA", (32, 32)); p = im.load(); d = ImageDraw.Draw(im)
    rnd = random.Random(31)
    for y in range(32):
        for x in range(32):
            p[x, y] = SOIL if BAYER[y % 4][x % 4] < 11 else SOIL_D
            if rnd.random() < 0.04:
                p[x, y] = SOIL_L
    # roots wander across, wrapping at the edges so the tile repeats
    for y0, amp, ph in ((6, 3, 0.0), (19, 4, 1.7), (27, 2, 3.1)):
        for x in range(32):
            y = int(y0 + amp * math.sin(2 * math.pi * x / 32 + ph))
            p[x, y % 32] = ROOTC; p[x, (y + 1) % 32] = ROOT_D
    d.line((9, 12, 15, 14), fill=BONE_D); p[9, 11] = BONE_D; p[15, 15] = BONE_D   # buried bone
    p[24, 22] = BONE_D; p[25, 22] = BONE_D; p[24, 23] = BONE_D                     # a knucklebone
    return im

def tile_moss():
    """Moss and grass lip with roots poking out under it. 32x8."""
    im = Image.new("RGBA", (32, 8), (0, 0, 0, 0)); p = im.load()
    for x in range(32):
        tuft = (x * 7) % 5
        top = 1 if tuft in (0, 3) else 2
        if tuft == 1:
            p[x, 0] = MOSS_L
        for y in range(top, 5):
            p[x, y] = MOSS_L if y == top else (MOSS if y < 4 else MOSS_D)
        for y in range(5, 8):
            p[x, y] = SOIL if (x + y) % 5 else ROOTC
    for x in (5, 18, 27):                                # roots dangling from the lip
        p[x, 6] = ROOTC; p[x, 7] = ROOT_D
    return im

def tile_bone_bridge(cracked=False):
    """Femurs lashed side by side with dark cord. 32x12."""
    im = Image.new("RGBA", (32, 12), (0, 0, 0, 0)); p = im.load(); d = ImageDraw.Draw(im)
    for x0 in range(0, 32, 8):
        d.rectangle((x0 + 1, 2, x0 + 6, 9), fill=BONE)
        d.line((x0 + 1, 2, x0 + 6, 2), fill=BONE_L)
        d.line((x0 + 1, 9, x0 + 6, 9), fill=BONE_D)
        d.line((x0 + 6, 2, x0 + 6, 9), fill=BONE_D)
        for kx in (x0 + 0, x0 + 6):                      # knobbly ends
            p[kx, 1] = BONE; p[kx + 1, 1] = BONE_L; p[kx, 10] = BONE_D; p[kx + 1, 10] = BONE_D
    for y in (4, 7):                                     # cord lashings
        for x in range(32):
            if x % 8 in (0, 7):
                continue
            p[x, y] = ROOT_D if (x + y) % 2 else ROOTC
    if cracked:
        for x, y in ((4, 3), (5, 4), (4, 5), (5, 6), (20, 3), (21, 4), (20, 6), (21, 7), (13, 8), (12, 7)):
            p[x, y] = hx("4a4230")
        p[28, 2] = (0, 0, 0, 0); p[29, 2] = (0, 0, 0, 0)
    outline(im)
    return im

def tile_skulls():
    """Skulls stacked in a wall, packed with dark earth. 16x16."""
    im = Image.new("RGBA", (16, 16), SOIL_D); p = im.load()
    rows = [".ccccc.", "ccccccc", "cceccec", "ccccccc", ".cdcdc."]
    for ox, oy in ((0, 1), (8, 1), (4, 9), (-4, 9), (12, 9)):
        for j, row in enumerate(rows):
            for i, ch in enumerate(row):
                x, y = ox + i, oy + j
                if ch == "." or not (0 <= x < 16 and 0 <= y < 16):
                    continue
                p[x, y] = INK if ch == "e" else (BONE_D if ch == "d" or j == 4 else (BONE_L if j == 0 else BONE))
    return im

def cracked_skulls():
    im = Image.new("RGBA", (16, 48))
    for k in range(3):
        im.paste(tile_skulls(), (0, k * 16))
    p = im.load()
    crack = [(7, 0), (9, 6), (6, 12), (8, 18), (10, 24), (7, 30), (5, 36), (8, 42), (9, 47)]
    for (x0, y0), (x1, y1) in zip(crack, crack[1:]):
        for t in range(11):
            x = round(x0 + (x1 - x0) * t / 10); y = round(y0 + (y1 - y0) * t / 10)
            p[x, y] = hx("9adc5a")                         # sickly green glow in the crack
            if x + 1 < 16:
                p[x + 1, y] = hx("e0ffb0") if t % 3 == 0 else hx("2a4a14")
    return im

# ---------------------------------------------------------------- enemies
SKULL_FACE = [
    "....bbbbb.....",
    "..bbLLLbbbb...",
    ".bLLbbbbbbbb..",
    ".bLbbbbbbbbbd.",
    "bbbbbbbbbbbbbd",
    "bbeeebbbbeeebd",
    "bbeegbbbbegebd",
    "bbeeebbbbeeebd",
    "bbbbbbnnbbbbbd",
    ".bbbbbnnbbbbd.",
    "..bdbbbbbbdd..",
    "..btbtbtbtbd..",
    "...dddddddd...",
    "..............",
]

def skull_roller(k, dazed=False):
    """A skull rolling forward: the face turns 90 degrees per frame. 16x16."""
    im = Image.new("RGBA", (16, 16), (0, 0, 0, 0)); p = im.load()
    pal = {"b": BONE, "L": BONE_L, "d": BONE_D, "e": INK, "n": INK, "t": INK,
           "g": hx("6a7a44") if dazed else hx("b8ff60")}
    for j, row in enumerate(SKULL_FACE):
        for i, ch in enumerate(row):
            if ch != ".":
                p[1 + i, 1 + j] = pal[ch]
    for x, y in ((3, 3), (4, 2), (5, 2)):                 # moss cap
        p[x, y] = MOSS_L if x == 5 else MOSS
    if dazed:
        im = im.rotate(8 if k == 0 else -8, resample=Image.NEAREST)
        p = im.load()
        for sx, sy in ((1, 0), (13, 1)):                  # stars circling
            p[sx, sy] = hx("ffe08a"); p[sx + 1, sy + 1] = hx("ffe08a")
    else:
        im = im.rotate(-90 * k, resample=Image.NEAREST)  # clockwise: rolling right
    outline(im)
    return im

SN_W, SN_H = 24, 34

def root_snapper(stage, k):
    """A gnarled root-maw. stage: 0 buried (tuft), 1 rising (k=0..2), 2 up/snapping."""
    im = Image.new("RGBA", (SN_W, SN_H), (0, 0, 0, 0)); d = ImageDraw.Draw(im); p = im.load()
    base = SN_H - 1
    if stage == 0:
        # a mound of turned soil with a twitching root tip
        d.ellipse((5, base - 4, 18, base + 3), fill=SOIL_L)
        d.line((7, base - 3, 16, base - 3), fill=hx("5a4428"))
        tip = 11 + (1 if k else -1)
        d.line((11, base - 3, tip, base - 8), fill=ROOTC, width=2)
        p[tip, base - 9] = MOSS_L
        outline(im); return im
    h = [10, 18, 26][k] if stage == 1 else 27
    top = base - h
    # twisted stalk: two braided roots
    for y in range(top + 8, base + 1):
        w = 3 + (base - y) // 8
        sway = int(1.5 * math.sin(y * 0.5))
        for x in range(12 - w + sway, 12 + w + sway):
            p[x, y] = ROOTC if (x + y // 2) % 4 else ROOT_D
        p[12 - w + sway, y] = hx("6a4c34")
    # the maw: two jaws of bark with thorn teeth
    open_ = 0 if stage == 1 else (5 if k == 0 else 1)
    jy = top + 6
    d.polygon([(3, jy - open_), (21, jy - open_ - 2), (19, jy - open_ - 7), (8, jy - open_ - 8)], fill=ROOTC)
    d.polygon([(3, jy + open_), (21, jy + open_ + 2), (17, jy + open_ + 6), (6, jy + open_ + 5)], fill=ROOTC)
    d.line((8, jy - open_ - 8, 19, jy - open_ - 7), fill=hx("6a4c34"))
    if open_ > 1:
        d.rectangle((5, jy - open_ + 1, 19, jy + open_ - 1), fill=hx("3a0e0a"))
    for tx in range(5, 20, 3):                           # thorn teeth
        p[tx, jy - open_ + 1] = BONE_L; p[tx + 1, jy - open_ + 2 if open_ > 1 else jy] = BONE
        p[tx + 1, jy + open_ - 1] = BONE_L
    p[15, jy - open_ - 5] = hx("d8ff60"); p[16, jy - open_ - 5] = hx("d8ff60")   # eye
    p[15, jy - open_ - 4] = INK
    for lx, ly in ((4, jy - open_ - 6), (2, jy - open_ - 9)):                    # leaf
        p[lx, ly] = MOSS; p[lx - 1, ly - 1] = MOSS_L
    d.ellipse((4, base - 3, 20, base + 3), fill=SOIL_L)  # churned soil at its foot
    outline(im)
    return im

def banner():
    """Nest banner: moss-green cloth, a skull with roots growing through it."""
    BW, BH = 24, 36
    im = Image.new("RGBA", (BW, BH), (0, 0, 0, 0)); d = ImageDraw.Draw(im); p = im.load(); o = hx("1a1012")
    cloth, shade, light = hx("2e4a1c"), hx("1c3010"), hx("44662a")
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
    cx, cy = BW // 2 - 1, 15
    rows = [".bbbbb.", "bbbbbbb", "beebeeb", "bbbbbbb", ".bdbdb."]
    for j, row in enumerate(rows):
        for i, ch in enumerate(row):
            if ch != ".":
                p[cx - 3 + i, cy - 4 + j] = INK if ch == "e" else (BONE_D if ch == "d" else BONE)
    for (x0, y0, x1, y1) in ((cx - 3, cy + 1, cx - 7, cy + 9), (cx + 3, cy + 1, cx + 6, cy + 8), (cx, cy - 4, cx + 2, cy - 8)):
        d.line((x0, y0, x1, y1), fill=hx("8a6a44"))
    p[cx + 2, cy - 9] = MOSS_L
    return im

def sheet(rows, cw, ch):
    """rows: list of frame lists -> one animation per row."""
    cols = max(len(r) for r in rows)
    im = Image.new("RGBA", (cw * cols, ch * len(rows)), (0, 0, 0, 0))
    for j, r in enumerate(rows):
        for i, f in enumerate(r):
            im.alpha_composite(f, (i * cw, j * ch))
    return im

# Spooky-cute palette: every layer is drawn as above, then gradient-mapped
# by brightness (crypt_theme.remap). Cool green-teal backdrop with glowing
# accents kept; warm ground (lime moss on terracotta earth, bone bridges).
from crypt_theme import remap as _remap, hx as _hx
CANDY = {
    "sky":  ([(0, _hx("1a5a5a")), (.35, _hx("2e8a7a")), (.7, _hx("6ad0a8")), (.9, _hx("c0f8d8")), (1, _hx("f4fff0"))], 2.4),
    "sun":  ([(0, _hx("8af0c8")), (.6, _hx("e0fff0")), (1, _hx("ffffff"))], 1.0),
    "far":  ([(0, _hx("3a8a78")), (.5, _hx("6ac0a0")), (1, _hx("d0fce8"))], 2.0),
    "mid":  ([(0, _hx("24645e")), (.5, _hx("44a088")), (1, _hx("a8f4d4"))], 1.9),
    "near": ([(0, _hx("123e40")), (.5, _hx("2a7068")), (1, _hx("7ae0c0"))], 1.8),
    "earth":      ([(0, _hx("2a120c")), (.4, _hx("6a2e1a")), (.75, _hx("b8603a")), (1, _hx("ffb080"))], 1.6),
    "cobble_top": ([(0, _hx("1e3a10")), (.45, _hx("5aa030")), (.8, _hx("b0f060")), (1, _hx("f0ffc0"))], 1.4),
    "slab":       ([(0, _hx("4a3020")), (.45, _hx("c8a070")), (.8, _hx("f8e8c0")), (1, _hx("ffffff"))], 1.3),
    "crumble":    ([(0, _hx("4a3020")), (.45, _hx("c8a070")), (.8, _hx("f8e8c0")), (1, _hx("ffffff"))], 1.3),
    "brick":      ([(0, _hx("3a2a20")), (.45, _hx("a88a68")), (.8, _hx("f0e0c0")), (1, _hx("ffffff"))], 1.3),
    "cracked_wall": ([(0, _hx("3a2a20")), (.45, _hx("a88a68")), (.8, _hx("f0e0c0")), (1, _hx("ffffff"))], 1.3),
}

def candy(name, im):
    stops, gain = CANDY[name]
    return _remap(im, stops, gain, accents=name in ("far", "mid", "near"))

if __name__ == "__main__":
    out_b = os.path.join(ROOT, "assets", "backdrop", "catacombs"); out_t = os.path.join(ROOT, "assets", "tiles", "catacombs")
    out_s = os.path.join(ROOT, "assets", "sprites"); out_n = os.path.join(ROOT, "assets", "nest")
    for o in (out_b, out_t):
        os.makedirs(o, exist_ok=True)
    random.seed(1)
    layers = {"sky": sky(), "sun": moon(), "far": far(), "mid": mid(), "near": near()}
    layers = {n: candy(n, im) for n, im in layers.items()}
    for n, im in layers.items():
        im.save(os.path.join(out_b, n + ".png"))
    tiles = {"earth": tile_earth(), "cobble_top": tile_moss(), "slab": tile_bone_bridge(), "brick": tile_skulls(),
             "cracked_wall": cracked_skulls(), "crumble": tile_bone_bridge(True)}
    tiles = {n: candy(n, im) for n, im in tiles.items()}
    for n, im in tiles.items():
        im.save(os.path.join(out_t, n + ".png"))
    roller = sheet([[skull_roller(k) for k in range(4)], [skull_roller(k, True) for k in range(2)]], 16, 16)
    roller.save(os.path.join(out_s, "skull_roller.png"))
    snapper = sheet([[root_snapper(0, k) for k in range(2)], [root_snapper(1, k) for k in range(3)],
                     [root_snapper(2, k) for k in range(2)]], SN_W, SN_H)
    snapper.save(os.path.join(out_s, "root_snapper.png"))
    banner().save(os.path.join(out_n, "banner_catacombs.png"))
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
        for x in (330, 362):
            comp.alpha_composite(tiles["crumble"], (x, FLOOR - 40))
        for y in range(FLOOR - 48, FLOOR, 16):
            comp.alpha_composite(tiles["brick"], (120, y))
        comp.alpha_composite(tiles["cracked_wall"], (150, FLOOR - 40))
        comp.alpha_composite(roller.crop((0, 0, 16, 16)), (420, FLOOR - 16))
        comp.alpha_composite(snapper.crop((0, SN_H * 2, SN_W, SN_H * 3)), (470, FLOOR - SN_H + 2))
        comp.alpha_composite(snapper.crop((0, 0, SN_W, SN_H)), (520, FLOOR - SN_H + 2))
        comp.alpha_composite(banner(), (590, 40))
        big = comp.resize((W * 2, H * 2), Image.NEAREST)
        sprites = Image.new("RGBA", (300, 120), (40, 46, 30, 255))
        sprites.alpha_composite(roller.resize((roller.width * 3, roller.height * 3), Image.NEAREST), (4, 4))
        sprites.alpha_composite(snapper.resize((snapper.width * 2, snapper.height * 2), Image.NEAREST)
                                .crop((0, 0, 150, 120)), (110, 0))
        big.alpha_composite(sprites.resize((600, 240), Image.NEAREST), (0, 0))
        big.save(sys.argv[1])
    print("catacombs art done")
