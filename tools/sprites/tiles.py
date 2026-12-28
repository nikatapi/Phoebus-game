"""Seamless ground tiles for greybox levels (tiled with texture repeat).
Run: python3 tools/sprites/tiles.py [preview.png]
"""
import os, random, sys
sys.path.insert(0, os.path.dirname(__file__))
from pixelkit import hexc
from PIL import Image

EARTH = [hexc("2b211d"), hexc("33271f"), hexc("241b17"), hexc("3d2f26")]
STONE = [hexc("8a7560"), hexc("6f5d4b"), hexc("a8927a"), hexc("3b2f27")]  # base, shade, light, mortar
MOSS = hexc("4d5a2e")
BRICK = [hexc("5a4a3c"), hexc("463a2f"), hexc("6e5c4a"), hexc("2a211b")]

def earth(size=32, seed=1):
    rnd = random.Random(seed)
    im = Image.new("RGBA", (size, size), EARTH[0]); p = im.load()
    for _ in range(size * size // 5):
        p[rnd.randrange(size), rnd.randrange(size)] = rnd.choice(EARTH[1:])
    for _ in range(5):  # buried pebbles, wrapping so the tile stays seamless
        x, y = rnd.randrange(size), rnd.randrange(size)
        for dx, dy in ((0, 0), (1, 0), (0, 1), (1, 1)):
            p[(x + dx) % size, (y + dy) % size] = EARTH[3]
        p[x % size, (y - 1) % size] = hexc("4a3a2e")
    return im

def cobble_top(w=32, h=8, seed=2):
    """Two staggered courses of flat cobbles with mortar, lit top, moss."""
    rnd = random.Random(seed)
    im = Image.new("RGBA", (w, h), STONE[3]); p = im.load()
    courses = [(1, 3, 0), (4, 3, 4)]  # (top y, height, x offset)
    for y0, ch, off in courses:
        x = 0
        while x < w:
            cw = rnd.choice((7, 8, 9, 10))
            if w - x < 12:
                cw = w - x  # last stone closes the tile exactly
            for xx in range(x + 1, x + cw):
                for yy in range(y0, y0 + ch):
                    if xx in (x + 1, x + cw - 1) and yy in (y0, y0 + ch - 1):
                        continue
                    c = STONE[2] if yy == y0 else (STONE[1] if yy == y0 + ch - 1 else STONE[0])
                    p[(xx + off) % w, yy] = c
            x += cw
    for xx in range(w):
        p[xx, 0] = STONE[2] if p[xx, 1] != STONE[3] else STONE[3]
    for _ in range(3):
        mx = rnd.randrange(w)
        p[mx, 0] = MOSS; p[(mx + 1) % w, 0] = MOSS
    return im

def slab(w=32, h=12, seed=3):
    rnd = random.Random(seed)
    im = Image.new("RGBA", (w, h), STONE[1]); p = im.load()
    for xx in range(w):
        p[xx, 0] = STONE[2]; p[xx, 1] = STONE[0]; p[xx, h - 1] = STONE[3]; p[xx, h - 2] = BRICK[1]
    for bx in (0, 16):
        for yy in range(h):
            p[bx, yy] = STONE[3]
    for _ in range(14):
        p[rnd.randrange(w), rnd.randrange(3, h - 2)] = rnd.choice((STONE[0], BRICK[0]))
    return im

def brick(w=16, h=16, cracked=False, seed=4):
    rnd = random.Random(seed)
    im = Image.new("RGBA", (w, h), BRICK[0]); p = im.load()
    for yy in range(h):
        row = yy // 4
        for xx in range(w):
            off = 0 if row % 2 == 0 else 4
            if yy % 4 == 3 or (xx + off) % 8 == 7:
                p[xx, yy] = BRICK[3]
            elif yy % 4 == 0:
                p[xx, yy] = BRICK[2]
            elif rnd.random() < 0.12:
                p[xx, yy] = BRICK[1]
    return im

def cracked_wall(w=16, h=48):
    im = Image.new("RGBA", (w, h))
    tile = brick()
    for y in range(0, h, 16):
        im.paste(tile, (0, y))
    p = im.load()
    path = [(8, 0), (7, 4), (9, 9), (6, 14), (8, 19), (11, 24), (8, 29), (5, 34), (7, 40), (9, 47)]
    for (x0, y0), (x1, y1) in zip(path, path[1:]):
        for t in range(0, 11):
            x = round(x0 + (x1 - x0) * t / 10); y = round(y0 + (y1 - y0) * t / 10)
            p[x, y] = hexc("140d0b")
            if x + 1 < w: p[x + 1, y] = hexc("ff7a1a") if y % 7 == 0 else hexc("2a1a14")
    return im

WOOD = [hexc("5a3a24"), hexc("4a2e1c"), hexc("6e4a2e"), hexc("2e1c12")]  # base, shade, light, gap

def planks(w=32, h=32, seed=6):
    """Floorboards seen from the side: horizontal boards with grain and nails."""
    rnd = random.Random(seed)
    im = Image.new("RGBA", (w, h), WOOD[0]); p = im.load()
    for y in range(h):
        board = y // 8
        for x in range(w):
            if y % 8 == 7:
                p[x, y] = WOOD[3]
            elif y % 8 == 0:
                p[x, y] = WOOD[2]
            elif rnd.random() < 0.18:
                p[x, y] = WOOD[1]
        joint = (board * 13) % w
        if y % 8 != 7:
            p[joint, y] = WOOD[3]
    for y in range(3, h, 8):
        p[(y * 7) % w, y] = hexc("8a8a8a")
    return im

def plank_top(w=32, h=6):
    """Polished beam edge on top of a wooden floor."""
    im = Image.new("RGBA", (w, h), WOOD[2]); p = im.load()
    for x in range(w):
        p[x, 0] = hexc("8a6240"); p[x, h - 1] = WOOD[3]; p[x, h - 2] = WOOD[1]
    return im

if __name__ == "__main__":
    out_dir = os.path.join(os.path.dirname(__file__), "..", "..", "assets", "tiles")
    tiles = {"earth": earth(), "cobble_top": cobble_top(), "slab": slab(), "brick": brick(),
             "cracked_wall": cracked_wall(), "planks": planks(), "plank_top": plank_top()}
    for n, im in tiles.items():
        im.save(os.path.join(out_dir, f"{n}.png"))
    if len(sys.argv) > 1:
        # mock platform: 3x earth wide, cobble lip, plus a slab and a wall
        mock = Image.new("RGBA", (160, 90), (59, 26, 31, 255))
        for x in range(0, 128, 32):
            for y in range(40, 90, 32):
                mock.alpha_composite(tiles["earth"], (x, y))
            mock.alpha_composite(tiles["cobble_top"], (x, 38))
        for x in (20, 52):
            mock.alpha_composite(tiles["slab"], (x, 10))
        mock.alpha_composite(tiles["cracked_wall"], (136, 40))
        mock.resize((640, 360), Image.NEAREST).save(sys.argv[1])
    print("tiles", list(tiles))
