"""Collectible sprites: cartridge, CD, controller. Generic designs, no brands.
Run: python3 tools/sprites/items.py [preview.png]
"""
import math, os, sys
sys.path.insert(0, os.path.dirname(__file__))
from pixelkit import parse, Frame, hexc, sheet, preview

PAL = {
    "o": hexc("1a1012"),
    "G": hexc("8d8a94"), "g": hexc("5f5c66"), "l": hexc("c2bfc8"),
    "R": hexc("b3202a"), "r": hexc("7a141c"), "y": hexc("ffd25a"), "w": hexc("fff6e0"),
    # CD
    "S": hexc("cfd3dc"), "s": hexc("9aa0ad"), "1": hexc("ff8fb0"), "2": hexc("8fd0ff"),
    "3": hexc("b8ff9a"), "4": hexc("ffe28f"),
    # controller
    "K": hexc("3a3740"), "k": hexc("24222a"), "B": hexc("4361ee"), "Y": hexc("ffd25a"),
    "Q": hexc("3fbf6a"),
}

CART = parse("""
.GGGGGGGGGGG.
GlllllllllllG
GlRRRRRRRRRlG
GlRwRRRRRRRlG
GlRRyyyRRRRlG
GlRRRRRRRRRlG
GlrrrrrrrrrlG
GlllllllllllG
GGGGGGGGGGGGG
GgGgGgGgGgGgG
GGGGGGGGGGGGG
.gggg...gggg.
""")
CART_SHINE = parse("""
.GGGGGGGGGGG.
GlllllllllllG
GlRRRRRRRwwlG
GlRwRRRRwwRlG
GlRRyyywwRRlG
GlRRRRwwRRRlG
GlrrrrrrrrrlG
GlllllllllllG
GGGGGGGGGGGGG
GgGgGgGgGgGgG
GGGGGGGGGGGGG
.gggg...gggg.
""")

def cd(rot):
    f = Frame(16, 16)
    c = 7.5
    bands = "1234"
    for y in range(16):
        for x in range(16):
            dx, dy = x - c, y - c
            r = math.hypot(dx, dy)
            if r > 7.4 or r < 1.4:
                continue
            if r < 2.6:
                f.px[y][x] = "s"
            elif 3.4 < r < 6.4:
                a = (math.atan2(dy, dx) + rot) % (2 * math.pi)
                f.px[y][x] = bands[int(a / (math.pi / 2))] if (int(a * 2.5) % 3 == 0) else "S"
            else:
                f.px[y][x] = "S" if dy < 0 else "s"
    f.px[3][5] = "w"; f.px[4][4] = "w"
    f.outline("o")
    return f

PAD = parse("""
...KKKKKKKKKKKK...
.KKKKKKKKKKKKKKKK.
KKKkKKKKKKKKKYKKKK
KKkkkKKggKKKBKQKKK
KKKkKKKKKKKKKRKKKK
KKKKKKKKKKKKKKKKKK
.KKKKK......KKKKK.
..KKK........KKK..
""")
PAD_GLOW = parse("""
...KKKKKKKKKKKK...
.KKKKKKKKKKKKKKKK.
KKKkKKKKKKKKKwKKKK
KKkkkKKggKKKwKwKKK
KKKkKKKKKKKKKwKKKK
KKKKKKKKKKKKKKKKKK
.KKKKK......KKKKK.
..KKK........KKK..
""")

def framed(g, w=20, h=16):
    f = Frame(w, h)
    f.stamp(g, (w - len(g[0])) // 2, (h - len(g)) // 2)
    f.outline("o")
    return f

if __name__ == "__main__":
    root = os.path.join(os.path.dirname(__file__), "..", "..")
    rows = {
        "cartridge": [framed(CART), framed(CART), framed(CART_SHINE), framed(CART)],
        "cd": [cd(k * math.pi / 2) for k in range(4)],
        "controller": [framed(PAD), framed(PAD), framed(PAD_GLOW), framed(PAD)],
    }
    previews = []
    for name, fr in rows.items():
        w = fr[0].w
        im = sheet([fr], w, 16, PAL)
        im.save(os.path.join(root, "assets", "sprites", f"{name}.png"))
        previews.append(preview(im, 6))
        print(name, im.size)
    if len(sys.argv) > 1:
        from PIL import Image
        out = Image.new("RGBA", (max(p.width for p in previews), sum(p.height + 12 for p in previews)), (59, 26, 31, 255))
        y = 0
        for p in previews:
            out.alpha_composite(p, (0, y)); y += p.height + 12
        out.save(sys.argv[1])
