"""Title screen art. Run: python3 tools/sprites/title.py [preview.png]

Writes assets/title/:
  logo.png       "Feebus" / "Carderinius" in Jersey 15, subtitle in Jersey 10 (OFL, assets/fonts),
                 gold with a dark outline and crimson drop shadow, 1:1 screen pixels
  glass.png      the giant broken drinking glass (shown at 3x)
  drums.png      the abandoned drum kit (shown at 3x)
Fonts render without anti-aliasing so every pixel is hard-edged.
"""
import math, os, random, sys
from PIL import Image, ImageDraw, ImageFont

ROOT = os.path.join(os.path.dirname(__file__), "..", "..")
FONTS = os.path.join(ROOT, "assets", "fonts")
OUT = os.path.join(ROOT, "assets", "title")
SUBTITLE = "A tale of broken glasses and tons of retro games"

def hx(s, a=255):
    s = s.lstrip("#"); return (int(s[0:2], 16), int(s[2:4], 16), int(s[4:6], 16), a)

INK = hx("1a1012"); BLOOD = hx("7a141c")
GOLD = [hx("fff0b0"), hx("f0d27a"), hx("c9a227"), hx("8a6a18")]   # top .. bottom bands
PARCH = hx("efe3c6")

# ------------------------------------------------------------------ logo
def text_mask(text, font_file, size):
    f = ImageFont.truetype(os.path.join(FONTS, font_file), size)
    l, t, r, b = f.getbbox(text)
    m = Image.new("L", (r - l + 8, b - t + 8), 0)
    d = ImageDraw.Draw(m); d.fontmode = "1"   # no anti-aliasing
    d.text((4 - l, 4 - t), text, font=f, fill=255)
    return m

def styled(mask, bands, px=2, shadow=True):
    """Fill with horizontal colour bands, add a px-wide outline and a crimson shadow."""
    w, h = mask.size
    pad = px * 3
    out = Image.new("RGBA", (w + pad * 2, h + pad * 2), (0, 0, 0, 0))
    mp = mask.load()
    ys = [y for y in range(h) for x in range(w) if mp[x, y]]
    y0, y1 = min(ys), max(ys)
    fill = Image.new("RGBA", (w, h), (0, 0, 0, 0)); fp = fill.load()
    for y in range(h):
        k = (y - y0) / max(1, y1 - y0)
        c = bands[min(len(bands) - 1, int(k * len(bands)))]
        for x in range(w):
            if mp[x, y]:
                fp[x, y] = c
    solid = Image.new("RGBA", (w, h), INK)
    if shadow:
        sh = Image.new("RGBA", (w, h), BLOOD)
        for dx, dy in ((px * 2, px * 2), (px * 2 + px, px * 2)):
            out.paste(sh, (pad + dx, pad + dy), mask)
    for dx in range(-px, px + 1, px):
        for dy in range(-px, px + 1, px):
            out.paste(solid, (pad + dx, pad + dy), mask)
    out.alpha_composite(fill, (pad, pad))
    return out

def logo():
    # Jersey 15 at whole multiples of its 15 px grid, Jersey 10 at 2x for the subtitle
    a = styled(text_mask("Feebus", "Jersey15-Regular.ttf", 60), GOLD, 3)
    b = styled(text_mask("Carderinius", "Jersey15-Regular.ttf", 45), GOLD, 3)
    c = styled(text_mask(SUBTITLE, "Jersey10-Regular.ttf", 20), [PARCH], 1, shadow=False)
    W = max(a.width, b.width, c.width)
    gap = -8
    H = a.height + b.height + c.height + 2 * gap
    im = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    im.alpha_composite(a, ((W - a.width) // 2, 0))
    im.alpha_composite(b, ((W - b.width) // 2, a.height + gap))
    im.alpha_composite(c, ((W - c.width) // 2, a.height + b.height + 2 * gap))
    return im

# ------------------------------------------------------------------ giant broken glass
def glass():
    """Giant broken tumbler: a deep bite out of the right side of the rim,
    a star crack where something hit it, shards scattered at its foot.
    The leak from the crack is animated in code (CRACK_AT in title_screen.gd)."""
    GW, H, OX = 60, 74, 16          # glass width, image height, glass x offset
    W = GW + OX * 2
    im = Image.new("RGBA", (W, H), (0, 0, 0, 0)); p = im.load(); d = ImageDraw.Draw(im)
    RIM, EDGE, SHADE = hx("e8f6fc"), hx("b8d4e2"), hx("6a8aa0")
    TINT, WATER, WATER_L, WATER_D = hx("9ab4c4", 60), hx("3f86c0", 215), hx("86c8ee", 235), hx("24507e", 225)
    top, bot = 2, H - 3
    rnd = random.Random(11)
    mid = OX + GW // 2
    rim = {}
    for x in range(W):
        rx = x - OX
        bite = max(0, 30 - abs(rx - 42) * 2) if 26 < rx < 58 else 0      # the big missing chunk
        jag = (3, 0, 5, 1, 4, 0, 2)[rx % 7] if bite else rnd.choice((0, 0, 1))
        rim[x] = top + bite + jag
    water_y = top + 24
    def half(y):
        return 30 - round((y - top) / (bot - top) * 6)
    for y in range(top, bot + 1):
        hw = half(y); x0, x1 = mid - hw, mid - 1 + hw
        for x in range(x0, x1 + 1):
            if y < rim[x]:
                continue
            base = y >= bot - 5
            if x in (x0, x0 + 1) or (base and y >= bot - 1):
                c = EDGE
            elif x in (x1, x1 - 1):
                c = SHADE
            elif base:
                c = hx("c8e0ec", 150) if (x + y) % 3 else EDGE
            elif y == water_y + (1 if x > mid else 0):
                c = WATER_L
            elif y > water_y:
                c = WATER_D if x > x1 - 8 else WATER
                if (x * 3 + y) % 17 == 0:
                    c = WATER_L
            else:
                c = TINT
            p[x, y] = c
    for x in range(W):                                    # glinting broken edge
        y = rim[x]
        if top <= y < bot and p[x, y][3] > 0:
            p[x, y] = RIM
            if y + 1 < H and p[x, y + 1][3] and y < water_y:
                p[x, y + 1] = EDGE
    for y in range(top + 6, bot - 6):                     # tall reflections on the left
        hw = half(y); x0 = mid - hw
        for x, a in ((x0 + 4, 200), (x0 + 5, 200), (x0 + 9, 110)):
            if p[x, y][3] and (y % 23) < 19 and y >= rim[x] + 2:
                p[x, y] = hx("ffffff", a)
    cx, cy = mid + 14, top + 44                           # impact point, low on the right
    for ang in (0.1, 1.2, 2.3, 3.2, 4.3, 5.3):
        L = rnd.randint(8, 16); x, y = cx, cy
        for i in range(L):
            x += math.cos(ang) + rnd.uniform(-0.4, 0.4); y += math.sin(ang) + rnd.uniform(-0.4, 0.4)
            xi, yi = round(x), round(y)
            if 0 <= xi < W and 0 <= yi < H and p[xi, yi][3]:
                p[xi, yi] = RIM
    for r in (3, 6):
        for t in range(0, 360, 12):
            xi = round(cx + r * math.cos(math.radians(t))); yi = round(cy + r * math.sin(math.radians(t)))
            if p[xi, yi][3] and t % 48:
                p[xi, yi] = EDGE
    # puddle where the leak lands, and shards on the ground either side
    d.ellipse((mid + 22, H - 4, mid + 42, H - 1), fill=hx("3f86c0", 200))
    d.line((mid + 25, H - 3, mid + 33, H - 3), fill=hx("86c8ee", 230))
    for sx, pts in ((OX - 12, [(0, 3), (4, 0), (6, 3)]), (OX - 4, [(0, 3), (2, 1), (5, 3)]),
                    (W - 14, [(0, 3), (3, -1), (7, 3)]), (W - 5, [(0, 3), (1, 1), (3, 3)])):
        poly = [(sx + a, H - 2 - 3 + b) for a, b in pts]
        d.polygon(poly, fill=EDGE)
        p[poly[1][0], poly[1][1]] = RIM
    out = Image.new("RGBA", (W, H), (0, 0, 0, 0)); op = out.load()
    for y in range(H):
        for x in range(W):
            if p[x, y][3] == 0 and any(0 <= x + dx < W and 0 <= y + dy < H and p[x + dx, y + dy][3] >= 150
                                       for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1))):
                op[x, y] = INK
    out.alpha_composite(im)
    print("crack at", (cx, cy), "glass right wall x at crack", mid - 1 + half(cy))
    return out

# ------------------------------------------------------------------ abandoned drum kit
def drums():
    W, H = 72, 46
    im = Image.new("RGBA", (W, H), (0, 0, 0, 0)); d = ImageDraw.Draw(im); p = im.load()
    SHELL, SHELL_D, SHELL_L = hx("6a1a22"), hx("40101a"), hx("8a2a30")
    CHROME, CHROME_D = hx("b8c0c8"), hx("6a7078")
    HEAD, HEAD_D = hx("d8cfb4"), hx("a89e84")
    BRASS, BRASS_D = hx("c9a227"), hx("7a5e14")
    WOOD = hx("c8a070")
    G = H - 2   # ground row
    # fallen cymbal stand lying diagonally, cymbal on the ground at left
    d.line((4, G - 1, 26, G - 9), fill=CHROME_D, width=1); d.line((5, G, 27, G - 8), fill=CHROME)
    d.ellipse((0, G - 5, 18, G), fill=BRASS, outline=BRASS_D)
    d.line((3, G - 3, 15, G - 3), fill=hx("e8c860")); p[9, G - 3] = BRASS_D
    # bass drum standing, front head torn
    bx, by, r = 38, G - 16, 15
    d.ellipse((bx - r, by - r, bx + r, by + r), fill=SHELL, outline=CHROME_D)
    d.ellipse((bx - r + 2, by - r + 2, bx + r - 2, by + r - 2), fill=HEAD)
    d.ellipse((bx - 6, by - 5, bx + 4, by + 6), fill=SHELL_D)               # the hole
    for a, l in ((0.5, 9), (2.0, 8), (3.6, 7), (5.0, 9)):                    # tear lines
        d.line((bx - 1, by, bx - 1 + l * math.cos(a), by + l * math.sin(a)), fill=HEAD_D)
    for t in range(0, 360, 45):                                             # lugs
        x = round(bx + (r - 1) * math.cos(math.radians(t))); y = round(by + (r - 1) * math.sin(math.radians(t)))
        p[x, y] = CHROME
    d.line((bx - 10, G, bx - 13, G - 4), fill=CHROME_D); d.line((bx + 10, G, bx + 13, G - 4), fill=CHROME_D)  # spurs
    # floor tom knocked over on its side, right
    tx, ty = 62, G - 6
    d.rectangle((tx - 9, ty - 5, tx + 8, ty + 5), fill=SHELL, outline=INK)
    d.line((tx - 8, ty - 4, tx + 7, ty - 4), fill=SHELL_L)
    d.ellipse((tx + 5, ty - 6, tx + 10, ty + 6), fill=HEAD, outline=CHROME_D)
    d.line((tx - 9, ty - 5, tx - 9, ty + 5), fill=CHROME); d.line((tx - 5, ty + 5, tx - 8, G + 1), fill=CHROME_D)
    # snare tilted against the bass drum
    sx, sy = 20, G - 7
    d.polygon([(sx - 7, sy - 2), (sx + 6, sy - 5), (sx + 7, sy + 3), (sx - 6, sy + 6)], fill=CHROME_D, outline=INK)
    d.line((sx - 6, sy - 2, sx + 6, sy - 5), fill=HEAD)
    d.line((sx - 5, sy + 1, sx + 6, sy - 1), fill=CHROME)
    # crossed sticks on the ground
    d.line((44, G, 58, G - 3), fill=WOOD); d.line((47, G - 3, 60, G), fill=WOOD)
    p[58, G - 3] = HEAD; p[60, G] = HEAD
    # cobweb between bass drum and tom
    for i in range(5):
        d.line((bx + r - 2, by - r + 3 + i * 2, tx - 2, ty - 5), fill=hx("c8c8d0", 90))
    # outline everything
    out = Image.new("RGBA", (W, H), (0, 0, 0, 0)); op = out.load()
    for y in range(H):
        for x in range(W):
            if p[x, y][3] == 0 and any(0 <= x + dx < W and 0 <= y + dy < H and p[x + dx, y + dy][3] > 150
                                       for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1))):
                op[x, y] = INK
    out.alpha_composite(im)
    return out

if __name__ == "__main__":
    os.makedirs(OUT, exist_ok=True)
    lg, gl, dr = logo(), glass(), drums()
    lg.save(os.path.join(OUT, "logo.png")); gl.save(os.path.join(OUT, "glass.png")); dr.save(os.path.join(OUT, "drums.png"))
    if len(sys.argv) > 1:
        bd = os.path.join(ROOT, "assets", "backdrop", "crypt")
        comp = Image.open(os.path.join(bd, "sky.png")).convert("RGBA")
        comp.alpha_composite(Image.open(os.path.join(bd, "sun.png")), (440, 40))
        for n in ("far", "mid", "near"):
            comp.alpha_composite(Image.open(os.path.join(bd, n + ".png")))
        t = os.path.join(ROOT, "assets", "tiles", "crypt")
        e, c = Image.open(os.path.join(t, "earth.png")), Image.open(os.path.join(t, "cobble_top.png"))
        for x in range(0, 640, 32):
            comp.alpha_composite(e, (x, 312)); comp.alpha_composite(e, (x, 344)); comp.alpha_composite(c, (x, 311))
        g3 = gl.resize((gl.width * 3, gl.height * 3), Image.NEAREST)
        comp.alpha_composite(g3, (320 - g3.width // 2, 314 - g3.height))
        d3 = dr.resize((dr.width * 3, dr.height * 3), Image.NEAREST)
        comp.alpha_composite(d3, (640 - d3.width - 8, 316 - d3.height))
        pose = Image.open(os.path.join(ROOT, "assets", "sprites", "feebus_pose.png")).crop((0, 0, 40, 48))
        p3 = pose.resize((120, 144), Image.NEAREST)
        comp.alpha_composite(p3, (40, 314 - 144 + 6))
        comp.alpha_composite(lg, (320 - lg.width // 2, 8))
        comp.resize((1280, 720), Image.NEAREST).save(sys.argv[1])
    print("title art", lg.size, gl.size, dr.size)
