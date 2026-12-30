"""Touch-button medallions + icons, styled like the gilded HUD.
Run: python3 tools/sprites/ui.py [preview.png]
Outputs assets/ui/btn_<size>.png / btn_<size>_pressed.png (frames) and
assets/ui/icon_<name>.png (icons, drawn on top by the game).
"""
import math, os, sys
sys.path.insert(0, os.path.dirname(__file__))
from pixelkit import parse, Frame, hexc
from PIL import Image

GOLD = hexc("c9a227"); GOLD_D = hexc("6e5410"); GOLD_L = hexc("f0d27a")
INK = hexc("1a1012")

def medallion(r, pressed=False):
    s = 2 * r + 4
    im = Image.new("RGBA", (s, s), (0, 0, 0, 0)); p = im.load()
    c = (s - 1) / 2
    fill = hexc("1a1214", 200 if pressed else 120)
    inner = hexc("3a2a20", 220 if pressed else 150)
    for y in range(s):
        for x in range(s):
            d = math.hypot(x - c, y - c)
            if d <= r - 3:
                p[x, y] = fill
                if r - 5 < d:
                    p[x, y] = inner
            elif d <= r - 2:
                p[x, y] = GOLD_L if (pressed or y < c) else GOLD
            elif d <= r - 1:
                p[x, y] = GOLD
            elif d <= r:
                p[x, y] = GOLD_D
    # four rivets, like the HUD frame corners
    for a in (45, 135, 225, 315):
        rx = round(c + (r - 1.5) * math.cos(math.radians(a))); ry = round(c + (r - 1.5) * math.sin(math.radians(a)))
        for dx, dy in ((0, 0), (1, 0), (0, 1), (-1, 0), (0, -1)):
            p[rx + dx, ry + dy] = GOLD_L if (dx, dy) == (0, 0) else GOLD_D
    return im

PAL = {"x": hexc("efe3c6"), "X": hexc("b8a47a"), "r": hexc("e0602a"), "y": hexc("ffd25a"), "o": INK}

ICONS = {
    "lasso": """
....XXXXX....
..XXx...xXX..
.Xx.......xX.
Xx.........xX
X...........X
Xx.........xX
.Xx.......xX.
..XXx...xXX..
....XXXxX....
.......xX....
......xX.....
.....xX......
...xxX.......
.xxX.........
""",
    "play": """
..xx.........
..xxxx.......
..xxyyxx.....
..xxyyyyxx...
..xxyyyyyyxx.
..xxyyyyyyyyx
..xxyyyyyyxx.
..xxyyyyxx...
..xxyyxx.....
..xxxx.......
..xx.........
""",
    "door": """
....xxxxx....
..xxyyyyyxx..
.xyyyyyyyyyx.
.xyyxyyyxyyx.
xyyyxyyyxyyyx
xyyyxyyyxyyyx
xyyyxyyyxxyyx
xyyyxyyyxxyyx
xyyyxyyyxyyyx
xyyyxyyyxyyyx
xyyyxyyyxyyyx
xxxxxxxxxxxxx
""",
    "left": """
......xx
.....xxx
....xxx.
...xxx..
..xxx...
.xxx....
xxxx....
.xxx....
..xxx...
...xxx..
....xxx.
.....xxx
......xx
""",
    "jump": """
.......xx.......
......xxxx......
.....xxxxxx.....
....xxxxxxxx....
...xxx.xx.xxx...
..xx...xx...xx..
X......xx......X
XX.....xx.....XX
XXX....xx....XXX
.XXX...xx...XXX.
..XXX..xx..XXX..
...XX..xx..XX...
.......xx.......
""",
    "attack": """
.y.........xx..
..y.......xxxx.
...y.....xXxxx.
.........xXXx..
y.y.....xXXx...
.......xXXx....
......xXXx.....
.....xXXx......
....xXXx.......
...xXXx........
..xXXx.........
..xXx..........
...x...........
""",
    "pause": """
xxx...xxx
xXx...xXx
xXx...xXx
xXx...xXx
xXx...xXx
xXx...xXx
xXx...xXx
xXx...xXx
xxx...xxx
""",
    "swap": """
...xxxxxx..
..xx....xx.
.xx......xx
.x.....xxxxx
.x......xxx.
.x.......x..
..x.......x.
.xxx......x.
xxxxx.....x.
xx......xx.
.xx....xx..
..xxxxxx...
""",
    "aries": """
.xxx.....xxx.
xx.xx...xx.xx
x...xx.xx...x
x....xxx....x
.x....x....x.
......x......
......x......
......x......
......x......
......x......
.....xxx.....
""",
    "taurus": """
x...........x
.xx.......xx.
...xxxxxxx...
..xx.....xx..
.xx.......xx.
.x.........x.
.x.........x.
.xx.......xx.
..xx.....xx..
...xxxxxxx...
.............
""",
    "aquarius": """
.............
.............
..x...x...x..
.x.x.x.x.x.x.
x...x...x...x
.............
..x...x...x..
.x.x.x.x.x.x.
x...x...x...x
.............
.............
""",
    "cancer": """
....xxxxxxx..
..xx.......x.
.xxx.........
xxxxx........
.xxx.........
.............
.........xxx.
........xxxxx
.........xxx.
.x.......xx..
..xxxxxxx....
""",
    "star": """
......x......
......x......
.....xxx.....
.....xXx.....
xxxxxxXxxxxxx
.xxXXXXXXXxx.
...xxXXXxx...
...xxXxXxx...
..xxx...xxx..
..xx.....xx..
.x.........x.
""",
}

def icon(name):
    g = parse(ICONS[name])
    f = Frame(len(g[0]) + 2, len(g) + 2)
    f.stamp(g, 1, 1)
    f.outline("o")
    return f.image(PAL)

if __name__ == "__main__":
    out = os.path.join(os.path.dirname(__file__), "..", "..", "assets", "ui")
    made = []
    for r in (17, 26, 32, 38):
        for pressed in (False, True):
            im = medallion(r, pressed)
            n = f"btn_{r}{'_pressed' if pressed else ''}.png"
            im.save(os.path.join(out, n)); made.append(im)
    icons = {n: icon(n) for n in ICONS}
    icons["right"] = icons["left"].transpose(Image.FLIP_LEFT_RIGHT)
    for n, im in icons.items():
        im.save(os.path.join(out, f"icon_{n}.png"))
    if len(sys.argv) > 1:
        bg = Image.new("RGBA", (420, 90), (59, 26, 31, 255))
        x = 4
        for n, r in (("left", 26), ("right", 26), ("jump", 32), ("attack", 26), ("aries", 26), ("swap", 17)):
            m = medallion(r)
            bg.alpha_composite(m, (x, 45 - m.height // 2))
            ic = icons[n]
            bg.alpha_composite(ic, (x + (m.width - ic.width) // 2, 45 - ic.height // 2))
            x += m.width + 6
        m = medallion(32, True); bg.alpha_composite(m, (x, 45 - m.height // 2))
        bg.resize((bg.width * 3, bg.height * 3), Image.NEAREST).save(sys.argv[1])
    print("ui", len(made), "frames", list(icons))
