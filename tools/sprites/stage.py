"""The Concert Stage: backdrop layers, tiles, falling plane, drum kit.
Run: python3 tools/sprites/stage.py [preview.png]

assets/backdrop/stage/  sky, sun (mirror ball), far (arena stands full of
                        phone lights), mid (lighting truss, LED screens),
                        near (amp stacks, monitors, mic stands); 640x360,
                        world floor at y 216 like backdrop.py
assets/tiles/stage/     earth (stage skirt), cobble_top (deck edge with
                        hazard tape and footlights), slab (aluminium truss),
                        brick (speaker cabinet), cracked_wall (cracked amp stack)
assets/stage/plane.png  40x22 x2 frames (propeller), nose right; rotated in game
assets/stage/drumkit.png  72x52 kit on a riser, bottom = floor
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
def sky():
    im = Image.new("RGBA", (W, H)); p = im.load()
    stops = [(0, hx("07040e")), (120, hx("140a24")), (190, hx("2c0f38")), (230, hx("4a1446")), (H, hx("4a1446"))]
    for y in range(H):
        for i in range(len(stops) - 1):
            if stops[i][0] <= y < stops[i + 1][0] or i == len(stops) - 2:
                y0, c0 = stops[i]; y1, c1 = stops[i + 1]; break
        t = (y - y0) / max(1, y1 - y0)
        for x in range(W):
            tt = t + (BAYER[y % 4][x % 4] / 16 - 0.5) / 4     # dithered bands
            p[x, y] = mix(c0, c1, min(1, max(0, round(tt * 4) / 4)))
    # light beams from the rig, fanning down (periodic in x so the layer tiles)
    for k, (bx, col, lean) in enumerate([(70, MAGENTA, 0.35), (210, CYAN, -0.25), (350, AMBER, 0.2), (500, MAGENTA, -0.35), (600, CYAN, 0.15)]):
        for y in range(30, FLOOR + 10):
            d = (y - 30)
            cx = bx + lean * d
            half = 3 + d * 0.16
            fade = 0.30 * (1 - d / (FLOOR + 10)) + 0.06
            for x in range(int(cx - half), int(cx + half) + 1):
                edge = 1 - abs(x - cx) / half
                if edge * fade * 16 * 2.2 > BAYER[y % 4][x % 4] + 4:
                    blend_px(p, x % W, y, col, 0.32 + 0.3 * edge)
    rnd = random.Random(7)
    for _ in range(60):                                  # arena ceiling lights
        x, y = rnd.randrange(W), rnd.randrange(4, 110)
        p[x, y] = hx("ffe8b0") if rnd.random() < 0.3 else hx("8a6aa0")
    return im

def mirror_ball():
    im = Image.new("RGBA", (100, 100), (0, 0, 0, 0)); d = ImageDraw.Draw(im); p = im.load()
    cx, cy, r = 50, 30, 18
    d.line((cx, 0, cx, cy - r), fill=hx("6a6a78"))
    for y in range(cy - r, cy + r + 1):
        for x in range(cx - r, cx + r + 1):
            dx, dy = x - cx, y - cy
            if dx * dx + dy * dy > r * r:
                continue
            light = 1 - (math.hypot(dx + 8, dy + 8) / (r * 1.8))      # lit from upper left
            tile = ((x // 3) + (y // 3)) % 3
            v = max(0, min(1, light + (0.12 if tile == 0 else -0.08 if tile == 1 else 0)))
            col = mix(hx("2a2838"), hx("d8dcf0"), v)
            if x % 3 == 0 or y % 3 == 0:
                col = mix(col, hx("14121c"), 0.45)                    # mirror grout
            p[x, y] = col
    rnd = random.Random(3)
    for _ in range(7):                                                 # glints
        a = rnd.uniform(0, 2 * math.pi); rr = rnd.uniform(4, r - 4)
        x, y = int(cx + rr * math.cos(a)), int(cy + rr * math.sin(a))
        p[x, y] = hx("ffffff")
    for k in range(10):                                                # sparkles around it
        a = k * 2 * math.pi / 10 + 0.3; rr = r + 9 + (k % 3) * 6
        x, y = int(cx + rr * math.cos(a)), int(cy + rr * math.sin(a))
        col = [MAGENTA, CYAN, AMBER, hx("ffffff")][k % 4]
        if 1 <= x < 99 and 1 <= y < 99:
            p[x, y] = col
            for ddx, ddy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                p[x + ddx, y + ddy] = col[:3] + (150,)
    return im

def ground(p, y0, col):
    for y in range(y0, H):
        for x in range(W):
            p[x, y] = col

def far():
    """Arena stands curving round, dotted with phone lights."""
    im = Image.new("RGBA", (W, H), (0, 0, 0, 0)); p = im.load()
    rnd = random.Random(11)
    for x in range(W):
        top = int(128 + 10 * math.sin(2 * math.pi * x / W) + 4 * math.sin(6 * math.pi * x / W))
        for y in range(top, H):
            tier = (y - top) // 18
            p[x, y] = hx("140a20") if (y - top) % 18 else hx("1e1030")
    for y in range(132, 206, 3):
        for x in range(W):
            top = 128 + 10 * math.sin(2 * math.pi * x / W) + 4 * math.sin(6 * math.pi * x / W)
            if y > top + 2 and rnd.random() < 0.05 + 0.1 * (y - 130) / 80:
                p[x, y] = rnd.choice([hx("f2fbff"), hx("9ae8ff"), hx("ffe08a"), hx("6a4a8a"), hx("6a4a8a")])
    ground(p, 206, hx("0e0818"))
    return im

def truss_v(d, x, y0, y1, w=12):
    d.rectangle((x, y0, x + w, y1), outline=hx("4a4a58"))
    d.line((x + 1, y0, x + 1, y1), fill=hx("8a8a98")); d.line((x + w - 1, y0, x + w - 1, y1), fill=hx("5a5a68"))
    for y in range(y0, y1 - w, w):
        d.line((x + 1, y, x + w - 1, y + w), fill=hx("5a5a68")); d.line((x + w - 1, y + w, x + 1, y + 2 * w), fill=hx("5a5a68"))

def mid():
    """Lighting rig: towers, a top truss with lamps, LED screens."""
    im = Image.new("RGBA", (W, H), (0, 0, 0, 0)); d = ImageDraw.Draw(im); p = im.load()
    # LED screens with an equaliser
    for sx0, sx1 in ((150, 330), (450, 600)):
        d.rectangle((sx0 - 3, 100, sx1 + 3, 190), fill=hx("16141e"), outline=hx("3a3a48"))
        for x in range(sx0, sx1 + 1, 2):
            level = 0.5 + 0.35 * math.sin(x * 0.11) + 0.15 * math.sin(x * 0.37 + 1)
            top = int(186 - level * 80)
            for y in range(102, 188, 2):
                if y >= top:
                    t = (y - 102) / 86
                    p[x, y] = mix(MAGENTA, CYAN, t)
                else:
                    p[x, y] = hx("221c2c")
        d.line((sx0 + (sx1 - sx0) // 2, 190, sx0 + (sx1 - sx0) // 2, 214), fill=hx("3a3a48"), width=3)
    # towers and top truss (top truss spans the full width so the layer tiles)
    for tx in (60, 380):
        truss_v(d, tx, 40, 214)
    d.rectangle((0, 38, W - 1, 50), fill=None, outline=hx("4a4a58"))
    d.line((0, 39, W - 1, 39), fill=hx("8a8a98")); d.line((0, 49, W - 1, 49), fill=hx("5a5a68"))
    for x in range(0, W, 12):
        d.line((x, 39, x + 6, 49), fill=hx("5a5a68")); d.line((x + 6, 49, x + 12, 39), fill=hx("5a5a68"))
    # lamps hanging from the truss, each with a glow
    cols = [MAGENTA, CYAN, AMBER, hx("f2fbff")]
    for k, lx in enumerate(range(20, W, 40)):
        col = cols[k % 4]
        for y in range(52, 80):
            for x in range(lx - 12, lx + 13):
                dist = math.hypot(x - (lx + 2), y - 61)
                if dist < 12 and (1 - dist / 12) * 10 > BAYER[y % 4][x % 4] + 3:
                    blend_px(p, x % W, y, col, 0.35)
        d.rectangle((lx - 1, 50, lx + 5, 51), fill=hx("2a2a34"))
        d.rectangle((lx - 2, 52, lx + 6, 60), fill=hx("1a1a22"), outline=hx("3a3a48"))
        d.rectangle((lx, 60, lx + 4, 61), fill=col)
    ground(p, 214, hx("0b0612"))
    return im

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
    ground(p, base, INK)
    return im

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
    layers = {"sky": sky(), "sun": mirror_ball(), "far": far(), "mid": mid(), "near": near()}
    for n, im in layers.items():
        im.save(os.path.join(out_b, n + ".png"))
    tiles = {"earth": tile_earth(), "cobble_top": tile_deck(), "slab": tile_truss(), "brick": tile_speaker(), "cracked_wall": cracked_stack()}
    for n, im in tiles.items():
        im.save(os.path.join(out_t, n + ".png"))
    pl = Image.new("RGBA", (PLANE_W * 2, PLANE_H)); pl.paste(plane(0), (0, 0)); pl.paste(plane(1), (PLANE_W, 0))
    pl.save(os.path.join(out_s, "plane.png"))
    kit = drumkit(); kit.save(os.path.join(out_s, "drumkit.png"))
    if len(sys.argv) > 1:
        comp = layers["sky"].copy()
        comp.alpha_composite(layers["sun"], (int(W * 0.73) - 50, 95 - 50))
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
