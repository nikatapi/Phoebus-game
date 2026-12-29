"""The Concert Stage: backdrop layers, tiles, falling plane, drum kit.
Run: python3 tools/sprites/stage.py [preview.png]

assets/backdrop/stage/  constructivist night: sky (flat slate, light beam),
                        sun (a disc of concentric lines), far (skyline of tall
                        muted bars), mid (truss towers, faceless audience),
                        near (amp stacks, monitors, mic stands); 640x360,
                        world floor at y 216 like backdrop.py
assets/tiles/stage/     earth (stage skirt), cobble_top (deck edge with
                        hazard tape and footlights), slab (aluminium truss),
                        brick (speaker cabinet), cracked_wall (cracked amp stack)
assets/stage/plane.png  40x22 x2 frames (propeller), nose right; rotated in game
assets/stage/drumkit.png  72x52 kit on a riser, bottom = floor
assets/stage/door.png   36x56 the stage's doors (start and finale), bottom = floor
No real brands: cabinets, kit and plane are generic shapes.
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

INK = hx("0b0612")
MAGENTA, CYAN, AMBER = hx("ff3cac"), hx("3cd8ff"), hx("ffb03c")

def blend_px(p, x, y, col, amount):
    r, g, b, a = p[x, y]
    p[x, y] = (int(r + (col[0] - r) * amount), int(g + (col[1] - g) * amount), int(b + (col[2] - b) * amount), max(a, 255))

def outline(im, col=INK):
    p = im.load(); w, h = im.size; add = []
    for y in range(h):
        for x in range(w):
            if p[x, y][3]:
                continue
            for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                nx, ny = x + dx, y + dy
                if 0 <= nx < w and 0 <= ny < h and p[nx, ny][3]:
                    add.append((x, y)); break
    for x, y in add:
        p[x, y] = col
    return im

# ---------------------------------------------------------------- backdrop
# Constructivist night (owner direction): flat geometry, a muted palette of
# slate-teal, ochre, cream, grey-green and one rust red, a fine paper grain.
# A sun disc drawn in concentric lines hangs behind a skyline of tall
# coloured bars; faceless figures watch from the floor; Feebus's gold and
# the red plane are the warm accents.
SLATE, SLATE_L, SLATE_D = hx("1e2a34"), hx("2a3a46"), hx("141c24")
CREAM, CREAM_D = hx("d8c8a0"), hx("8f8a78")
BAR_COLS = ["4a6a6a", "c89a4a", "8a9a9a", "5a8a8a", "d8c8a0", "b0482e", "6a8080", "a08a5a"]
FACE, HAIR = hx("d8d0c0"), hx("10161c")

def grain(im, amount=7, seed=5):
    """Fine paper grain: nudge every opaque pixel's brightness a little."""
    rnd = random.Random(seed); p = im.load()
    for y in range(im.height):
        for x in range(im.width):
            r, g, b, a = p[x, y]
            if a:
                n = rnd.randint(-amount, amount)
                p[x, y] = (max(0, min(255, r + n)), max(0, min(255, g + n)), max(0, min(255, b + n)), a)
    return im

def ground(p, y0, col):
    for y in range(y0, H):
        for x in range(W):
            p[x, y] = col

def sky():
    """Flat slate night with a pale diagonal light beam and faint scratches."""
    im = Image.new("RGBA", (W, H), SLATE); d = ImageDraw.Draw(im)
    d.polygon([(W, 0), (W, 70), (250, 200), (330, 0)], fill=SLATE_L)
    rnd = random.Random(2); p = im.load()
    for _ in range(26):                                                   # long vertical scratches
        x = rnd.randrange(W); y0 = rnd.randrange(0, 120); ln = rnd.randrange(40, 160)
        for y in range(y0, min(H, y0 + ln), 1):
            if rnd.random() < 0.7:
                blend_px(p, x, y, CREAM, 0.08)
    return grain(im, 6, 1)

def sun_disc(r=118):
    """The sun: a disc of concentric cream lines, every other one fainter."""
    size = 2 * r + 2
    im = Image.new("RGBA", (size, size), (0, 0, 0, 0)); d = ImageDraw.Draw(im)
    for k in range(0, r, 3):
        col = CREAM if (k // 3) % 2 == 0 else CREAM_D
        d.ellipse((1 + k, 1 + k, size - 2 - k, size - 2 - k), outline=col, width=1)
    return im

def far():
    """A skyline of tall flat bars in muted colours, each with a light edge;
    the layer tiles, so the bars repeat every 640 px."""
    im = Image.new("RGBA", (W, H), (0, 0, 0, 0)); d = ImageDraw.Draw(im)
    rnd = random.Random(7)
    x = 4
    while x < W - 26:
        w = rnd.choice((16, 20, 22, 26))
        top = int(40 + 110 * (0.5 + 0.5 * math.sin(x / 95.0 + 1.3)) + rnd.randint(-20, 20))
        col = hx(rnd.choice(BAR_COLS))
        d.rectangle((x, top, x + w, 210), fill=col)
        d.rectangle((x, top, x + 1, 210), fill=mix(col, hx("ffffff"), 0.18))
        d.rectangle((x + w - 1, top, x + w, 210), fill=mix(col, hx("000000"), 0.25))
        if rnd.random() < 0.3:                                            # a few with a band across
            by = top + rnd.randint(10, 40); d.rectangle((x, by, x + w, by + 3), fill=SLATE_D)
        x += w + rnd.choice((2, 6, 10, 24))
    ground(im.load(), 210, SLATE_D)
    return grain(im, 6, 2)

def figure(d, x, base, h, body):
    """A faceless figure: angular dark hair, a blank pale face, sloped
    shoulders, a long plain coat, pale hands."""
    hw, hh = h * 0.10, h * 0.20
    top = base - h
    d.polygon([(x - hw, top + hh * 0.25), (x - hw * 0.6, top), (x + hw * 0.6, top), (x + hw, top + hh * 0.25),
               (x + hw * 0.85, top + hh), (x - hw * 0.85, top + hh)], fill=HAIR)
    d.polygon([(x - hw * 0.8, top + hh * 0.32), (x + hw * 0.8, top + hh * 0.32), (x + hw * 0.72, top + hh),
               (x - hw * 0.72, top + hh)], fill=FACE)
    d.rectangle((x - hw * 0.35, top + hh, x + hw * 0.35, top + hh * 1.25), fill=mix(FACE, HAIR, 0.3))
    sy = top + hh * 1.2
    d.polygon([(x - hw * 0.5, sy), (x + hw * 0.5, sy), (x + hw * 2.3, sy + h * 0.07), (x + hw * 2.1, base),
               (x - hw * 2.1, base), (x - hw * 2.3, sy + h * 0.07)], fill=body)
    for hx_ in (x - hw * 2.25, x + hw * 1.85):
        d.rectangle((hx_, base - h * 0.32, hx_ + hw * 0.4, base - h * 0.32 + hw * 0.5), fill=FACE)

def mid():
    """Two thin cream truss towers and a quiet audience of faceless
    figures, one of them in a rust-red sweater."""
    im = Image.new("RGBA", (W, H), (0, 0, 0, 0)); d = ImageDraw.Draw(im)
    for tx in (60, 380):
        d.rectangle((tx, 60, tx + 8, 212), outline=CREAM_D)
        for y in range(60, 204, 8):
            d.line((tx + 1, y, tx + 7, y + 8), fill=CREAM_D)
    for x, h, col in ((110, 70, hx("1a242c")), (150, 64, hx("24303a")), (250, 74, hx("b0482e")),
                      (470, 68, hx("1a242c")), (520, 62, hx("24303a")), (600, 72, hx("1a242c"))):
        figure(d, x, 214, h, col)
    ground(im.load(), 214, SLATE_D)
    return grain(im, 5, 3)

def amp_stack(d, p, x, base, rows=2):
    for r in range(rows):
        y1 = base - r * 25; y0 = y1 - 24
        d.rectangle((x, y0, x + 34, y1), fill=hx("141018"), outline=hx("2a2230"))
        for yy in range(y0 + 3, y1 - 2):
            for xx in range(x + 3, x + 32):
                if (xx + yy) % 2 == 0:
                    p[xx, yy] = hx("221a28")
        for cx, cy in ((x + 2, y0 + 1), (x + 31, y0 + 1), (x + 2, y1 - 2), (x + 31, y1 - 2)):
            d.rectangle((cx - 1, cy, cx + 2, cy + 1), fill=hx("6a6a78"))    # corner caps
    d.rectangle((x + 4, base - rows * 25 - 8, x + 30, base - rows * 25), fill=hx("1c1620"), outline=hx("2a2230"))
    for k in range(5):                                                    # knobs
        p[x + 8 + k * 5, base - rows * 25 - 4] = hx("c9a227")

def mic_stand(d, x, base, h):
    d.line((x, base, x, base - h), fill=hx("3a3a48"))
    d.line((x - 6, base, x, base - 6), fill=hx("3a3a48")); d.line((x + 6, base, x, base - 6), fill=hx("3a3a48"))
    d.line((x, base - h, x + 10, base - h - 5), fill=hx("3a3a48"))
    d.rectangle((x + 10, base - h - 8, x + 12, base - h - 4), fill=hx("5a5a68"))

def wedge(d, x, base):
    d.polygon([(x, base), (x + 20, base), (x + 20, base - 6), (x + 4, base - 12)], fill=hx("141018"), outline=hx("2a2230"))

def near():
    im = Image.new("RGBA", (W, H), (0, 0, 0, 0)); d = ImageDraw.Draw(im); p = im.load()
    base = FLOOR + 2
    for x in (24, 268, 506):
        amp_stack(d, p, x, base)
    for x in (150, 410):
        mic_stand(d, x, base, 34)
    for x in (190, 340, 590):
        wedge(d, x, base)
    for k in range(0, W, 2):                                              # cables on the floor
        y = base - 1 + int(1.5 * math.sin(k * 0.05))
        p[k, y] = hx("1c1424")
    ground(p, base, SLATE_D)
    return im

def door():
    """The stage's exit, 36x56 like the Nest door: a flat painted door in a
    cream frame, slate panel with three tall bars like the skyline, a rust
    band across, a round brass knob."""
    im = Image.new("RGBA", (36, 56), (0, 0, 0, 0)); d = ImageDraw.Draw(im)
    d.rectangle((0, 0, 35, 55), fill=CREAM_D)
    d.rectangle((1, 1, 34, 55), fill=CREAM)
    d.rectangle((4, 4, 31, 55), fill=hx("24303a"))
    for x, top, col in ((7, 10, "5a8a8a"), (14, 6, "d8c8a0"), (21, 14, "c89a4a")):
        d.rectangle((x, top, x + 5, 55), fill=hx(col))
        d.line((x, top, x, 55), fill=mix(hx(col), hx("ffffff"), 0.18))
    d.rectangle((4, 32, 31, 35), fill=hx("b0482e"))
    d.ellipse((27, 37, 31, 41), fill=hx("e8dcc0"), outline=hx("10161c"))
    d.line((4, 55, 31, 55), fill=hx("10161c"))
    return grain(im, 5, 13)

# ---------------------------------------------------------------- tiles
def tile_earth():
    im = Image.new("RGBA", (32, 32)); p = im.load()
    for y in range(32):
        for x in range(32):
            pleat = x % 8
            c = hx("1e1626") if pleat in (0, 1) else hx("0e0a12") if pleat == 7 else hx("161020")
            if BAYER[y % 4][x % 4] > 13:
                c = hx("120c18")
            p[x, y] = c
    return im

def tile_deck():
    im = Image.new("RGBA", (32, 8)); p = im.load()
    for x in range(32):
        p[x, 0] = hx("7a5a44")
        p[x, 1] = hx("4a3424") if x % 16 else hx("2a1c14")
        p[x, 2] = hx("3a2818") if x % 16 else hx("2a1c14")
        for y in (3, 4):
            p[x, y] = hx("e8c030") if ((x + y) // 3) % 2 == 0 else hx("1a1414")
        for y in (5, 6, 7):
            p[x, y] = hx("120c16")
    for bx in (8, 24):                                                    # footlights
        p[bx, 6] = AMBER; p[bx + 1, 6] = AMBER; p[bx, 5] = hx("ffe8b0")
    return im

def tile_truss():
    im = Image.new("RGBA", (32, 12), (0, 0, 0, 0)); d = ImageDraw.Draw(im)
    for y, c in ((0, hx("2a2a34")), (1, hx("c0c8d0")), (2, hx("7a7a88")), (9, hx("c0c8d0")), (10, hx("7a7a88")), (11, hx("2a2a34"))):
        d.line((0, y, 31, y), fill=c)
    for x0 in (0, 16):
        d.line((x0, 3, x0 + 7, 8), fill=hx("8a8a98")); d.line((x0 + 8, 8, x0 + 15, 3), fill=hx("8a8a98"))
        d.line((x0, 3, x0, 8), fill=hx("5a5a68"))
    return im

def tile_speaker():
    im = Image.new("RGBA", (16, 16)); p = im.load()
    for y in range(16):
        for x in range(16):
            edge = x in (0, 15) or y in (0, 15)
            p[x, y] = hx("0c080e") if edge else (hx("2a2030") if (x + y) % 2 == 0 else hx("1e1624"))
            r = math.hypot(x - 7.5, y - 7.5)
            if 5.2 < r < 6.4:
                p[x, y] = hx("0e0a12")
            elif r < 2:
                p[x, y] = hx("3a3044")
    p[1, 1] = p[14, 1] = p[1, 14] = p[14, 14] = hx("6a6a78")
    return im

def cracked_stack():
    im = Image.new("RGBA", (16, 48)); 
    for k in range(3):
        im.paste(tile_speaker(), (0, k * 16))
    p = im.load()
    crack = [(7, 2), (8, 6), (6, 10), (8, 14), (9, 19), (7, 24), (6, 29), (8, 33), (9, 38), (7, 43), (8, 47)]
    for (x0, y0), (x1, y1) in zip(crack, crack[1:]):
        for t in range(0, 11):
            x = round(x0 + (x1 - x0) * t / 10); y = round(y0 + (y1 - y0) * t / 10)
            if 0 <= y < 48:
                p[x, y] = hx("ff8a1c"); 
                if x + 1 < 16: p[x + 1, y] = hx("ffd25a") if t % 3 == 0 else hx("7a2a10")
    return im

# ---------------------------------------------------------------- sprites
PLANE_W, PLANE_H = 40, 22

def plane(k):
    """A red prop plane, nose right. Drawn on a 28x16 design grid scaled 1.4x."""
    im = Image.new("RGBA", (PLANE_W, PLANE_H), (0, 0, 0, 0)); d = ImageDraw.Draw(im); p = im.load()
    S = 1.4
    def P(pts): return [(round(x * S), round(y * S)) for x, y in pts]
    def L(x0, y0, x1, y1, c): d.line(P([(x0, y0), (x1, y1)]), fill=c)
    RED, RED_D, CREAM, CREAM_D = hx("c0302a"), hx("7a141c"), hx("efe3c6"), hx("a89870")
    d.polygon(P([(2, 1), (7, 7), (2, 8)]), fill=RED)                       # tail fin
    d.line(P([(3, 2), (6, 6)]), fill=hx("e05040"))
    d.ellipse(tuple(round(v * S) for v in (3, 6, 25, 12)), fill=RED)       # fuselage
    d.ellipse(tuple(round(v * S) for v in (5, 6, 24, 9)), fill=hx("d84038"))
    L(6, 11, 22, 11, RED_D); L(7, 12, 20, 12, RED_D)
    L(6, 9, 22, 9, CREAM)                                                  # stripe
    d.rectangle(tuple(round(v * S) for v in (15, 5.5, 19, 7)), fill=hx("86c8ee"))  # cockpit
    p[round(15.5 * S), round(5.8 * S)] = hx("f2fbff")
    L(1, 9, 7, 9, CREAM)                                                   # tailplane
    d.polygon(P([(11, 10), (18, 10), (15, 15), (8, 15)]), fill=CREAM)     # wing
    L(8, 15, 15, 15, CREAM_D)
    d.rectangle(tuple(round(v * S) for v in (24, 8, 25.5, 10)), fill=hx("5a5a68"))  # nose cone
    px = round(26.5 * S)
    if k == 0:
        d.line((px, 2, px, PLANE_H - 3), fill=hx("a0a8b0")); d.line((px + 1, 2, px + 1, 4), fill=hx("d8dce4"))
    else:
        for y in range(5, PLANE_H - 5):
            p[px, y] = hx("d8dce4", 120); p[px + 1, y] = hx("d8dce4", 70)
    outline(im)
    return im

def drumkit():
    im = Image.new("RGBA", (72, 52), (0, 0, 0, 0)); d = ImageDraw.Draw(im); p = im.load()
    SHELL, SHELL_D, SHELL_L = hx("8a1830"), hx("5a0e20"), hx("c03048")
    HEAD, CHROME, GOLD, GOLD_D = hx("e8dcc0"), hx("a0a8b0"), hx("d8b040"), hx("8a6a20")
    # riser
    d.rectangle((0, 44, 71, 51), fill=hx("1a1218")); d.line((0, 44, 71, 44), fill=hx("4a3a44"))
    for x in range(2, 70, 6):
        p[x, 48] = hx("3a2a34")
    # hi-hat (left) and crash (right) stands + cymbals
    d.line((7, 14, 7, 43), fill=CHROME); d.line((3, 43, 7, 38), fill=CHROME); d.line((11, 43, 7, 38), fill=CHROME)
    d.ellipse((0, 12, 14, 15), fill=GOLD, outline=GOLD_D); d.line((1, 16, 13, 16), fill=GOLD_D)
    d.line((65, 8, 65, 43), fill=CHROME); d.line((61, 43, 65, 38), fill=CHROME); d.line((69, 43, 65, 38), fill=CHROME)
    d.polygon([(54, 7), (70, 3), (71, 5), (55, 9)], fill=GOLD, outline=GOLD_D)
    # floor tom (right)
    d.rectangle((48, 24, 61, 39), fill=SHELL); d.line((48, 24, 61, 24), fill=HEAD); d.line((48, 25, 61, 25), fill=CHROME)
    d.line((49, 26, 49, 38), fill=SHELL_L); d.line((61, 26, 61, 38), fill=SHELL_D)
    d.line((50, 39, 49, 43), fill=CHROME); d.line((59, 39, 60, 43), fill=CHROME)
    # snare (left)
    d.rectangle((11, 26, 24, 31), fill=CHROME); d.line((11, 26, 24, 26), fill=HEAD)
    for x in range(12, 24, 3):
        d.line((x, 27, x, 31), fill=hx("6a6a78"))
    d.line((17, 31, 13, 43), fill=CHROME); d.line((18, 31, 22, 43), fill=CHROME)
    # bass drum (centre), front head with a gold feather emblem
    cx, cy, r = 36, 31, 13
    d.ellipse((cx - r, cy - r, cx + r, cy + r), fill=SHELL, outline=SHELL_D)
    d.ellipse((cx - r + 2, cy - r + 2, cx + r - 2, cy + r - 2), fill=HEAD)
    d.ellipse((cx - r + 2, cy - r + 2, cx + r - 2, cy + r - 2), outline=CHROME)
    d.line((cx - 5, cy + 5, cx + 4, cy - 6), fill=GOLD_D)                  # feather quill
    for i in range(1, 8):
        x, y = cx - 5 + i * 9 / 8, cy + 5 - i * 11 / 8
        d.line((x, y, x - 3 + i * 0.2, y - 1), fill=GOLD); d.line((x, y, x + 2, y + 2), fill=GOLD)
    # rack tom on top of the bass drum
    d.rectangle((38, 12, 48, 19), fill=SHELL); d.line((38, 12, 48, 12), fill=HEAD)
    d.line((38, 13, 38, 19), fill=SHELL_L); d.line((48, 13, 48, 19), fill=SHELL_D); d.line((42, 19, 40, 22), fill=CHROME)
    outline(im)
    return im

if __name__ == "__main__":
    out_b = os.path.join(ROOT, "assets", "backdrop", "stage"); out_t = os.path.join(ROOT, "assets", "tiles", "stage")
    out_s = os.path.join(ROOT, "assets", "stage")
    layers = {"sky": sky(), "sun": sun_disc(), "far": far(), "mid": mid(), "near": near()}
    for n, im in layers.items():
        im.save(os.path.join(out_b, n + ".png"))
    tiles = {"earth": tile_earth(), "cobble_top": tile_deck(), "slab": tile_truss(), "brick": tile_speaker(), "cracked_wall": cracked_stack()}
    from crypt_theme import remap, hx as h3
    MUTED = {"earth": ([(0, h3("141c24")), (.5, h3("24343e")), (1, h3("5a6a70"))], 1.6),
             "cobble_top": ([(0, h3("141c24")), (.35, h3("4a6a6a")), (.7, h3("c89a4a")), (1, h3("f0e4c0"))], 1.2),
             "slab": ([(0, h3("1e2a34")), (.5, h3("8f8a78")), (1, h3("e8dcc0"))], 1.2),
             "brick": ([(0, h3("10161c")), (.5, h3("2a3a46")), (1, h3("8a9a9a"))], 1.4),
             "cracked_wall": ([(0, h3("10161c")), (.5, h3("2a3a46")), (1, h3("c89a4a"))], 1.4)}
    tiles = {n: grain(remap(im, *MUTED[n]), 5, 9) for n, im in tiles.items()}
    for n, im in tiles.items():
        im.save(os.path.join(out_t, n + ".png"))
    pl = Image.new("RGBA", (PLANE_W * 2, PLANE_H)); pl.paste(plane(0), (0, 0)); pl.paste(plane(1), (PLANE_W, 0))
    pl.save(os.path.join(out_s, "plane.png"))
    kit = drumkit(); kit.save(os.path.join(out_s, "drumkit.png"))
    door().save(os.path.join(out_s, "door.png"))
    if len(sys.argv) > 1:
        comp = layers["sky"].copy()
        sun = layers["sun"]; comp.alpha_composite(sun, (int(W * 0.73) - sun.width // 2, 95 - sun.height // 2))
        for n in ("far", "mid", "near"):
            comp.alpha_composite(layers[n])
        for x in range(0, W, 32):                                       # stage deck
            for y in range(FLOOR + 8, H, 32):
                comp.alpha_composite(tiles["earth"], (x, y))
            comp.alpha_composite(tiles["cobble_top"], (x, FLOOR))
        for x in range(200, 296, 32):
            comp.alpha_composite(tiles["slab"], (x, FLOOR - 70))
        for y in range(FLOOR - 48, FLOOR, 16):
            comp.alpha_composite(tiles["brick"], (120, y))
        comp.alpha_composite(kit, (480, FLOOR - 52 + 8))
        fd = os.path.join(ROOT, "assets", "sprites", "feebus_drums.png")
        if os.path.exists(fd):
            dr = Image.open(fd).crop((0, 0, 40, 40))
            under = Image.new("RGBA", comp.size); under.alpha_composite(dr, (480 + 16, FLOOR - 52 + 8 - 14))
            under.alpha_composite(kit, (480, FLOOR - 52 + 8)); comp.alpha_composite(under)
        p2 = plane(0).rotate(-35, resample=Image.NEAREST, expand=True)
        comp.alpha_composite(p2, (360, 90))
        comp.resize((W * 2, H * 2), Image.NEAREST).save(sys.argv[1])
    print("stage art done")
