"""Enemy + projectile sprite sheets. Run: python3 tools/sprites/enemies.py [preview.png]
All face right; the game flips them. Feet on the bottom pixel row.
Ash Serpent (patrol), Drake Whelp (fire-spitter), Ember Salamander (charger),
Shattered Tumbler (walking broken glass) and Plague Mote (floating virus),
the Drowned Crypt enemies.
"""
import math, os, sys
sys.path.insert(0, os.path.dirname(__file__))
from pixelkit import parse, Frame, hexc, sheet, preview
from PIL import Image

PAL = {
    "o": hexc("1a1012"),
    # Ash Serpent
    "V": hexc("4f5a3c"), "v": hexc("343d27"), "U": hexc("c46a2a"), "t": hexc("c0302a"),
    "e": hexc("ffcc33"),
    # Drake Whelp
    "D": hexc("7a2a20"), "d": hexc("4a1814"), "W": hexc("5a1f22"), "w": hexc("3a1216"),
    "B": hexc("c9a25a"), "l": hexc("d8c8a8"), "m": hexc("1a1012"),
    "E": hexc("ff7a1a"), "y": hexc("ffd25a"), "h": hexc("fff0b0"),
    # Ember Salamander
    "L": hexc("5e4a3a"), "s": hexc("ffa030"), "k": hexc("3a2c22"),
    # Shattered Tumbler (glass is the light rim; the inside is faintly tinted)
    "G": hexc("cfe4ee"), "g": hexc("7f9fb2"), "c": hexc("9ab4c4", 70), "H": hexc("ffffff"),
    "a": hexc("3f86c0"), "A": hexc("86c8ee"), "q": hexc("24507e"), "n": hexc("101820"), "r": hexc("d8343c"),
    # Plague Mote
    "P": hexc("86b040"), "p": hexc("4c7426"), "j": hexc("2e4a18"), "R": hexc("c8303e"), "Y": hexc("e8f070"),
}

# --- Ash Serpent: body drawn along a travelling sine wave -------------------
def serpent(phase, w=26, h=10):
    f = Frame(w, h)
    base = h - 3
    length = 19
    for i in range(length):           # i=0 tail ... head end at right
        x = 1 + i
        amp = 1.1 if i < length - 4 else 0.4
        y = base + amp * math.sin(phase + i * 0.55) - (1.0 if i >= length - 3 else 0)
        thick = 0.8 + min(i, 8) * 0.22   # taper toward the tail
        top = int(round(y - thick))
        for yy in range(top, int(round(y)) + 1):
            if 0 <= yy < h:
                f.px[yy][x] = "v" if yy == top else "V"
        by = int(round(y)) + 1        # belly stripe
        if 0 <= by < h and i > 2:
            f.px[by][x] = "U"
    # head
    hx, hy = 1 + length, base - 3
    for dx, dy, c in [(0, 0, "V"), (1, 0, "V"), (2, 0, "V"), (0, 1, "V"), (1, 1, "V"),
                      (2, 1, "V"), (3, 1, "V"), (0, -1, "v"), (1, -1, "v"), (0, 2, "U"), (1, 2, "U"), (2, 2, "U")]:
        f.px[hy + dy][hx + dx] = c
    f.px[hy][hx + 1] = "e"
    if int(phase * 2) % 2 == 0:       # tongue flick on alternate frames
        f.px[hy + 1][hx + 4] = "t"; f.px[hy][hx + 5] = "t"; f.px[hy + 2][hx + 5] = "t"
    f.outline("o")
    return f

# --- Drake Whelp ---------------------------------------------------------------
DRAKE = parse("""
............l.........
...........lD.l.......
..W.......DDDDD.......
.WW......DDDDDDD......
WwW.....DDdDDDeDD.....
WwWW....DDDDDDDDDDD...
WWwWW...DDDDDDDmmDD...
.WWwWW...DDDDDDDDD....
..WWwWW..dDDDDDD......
...WWWWWdDDDBBDD......
....WWWdDDDBBBBDd.....
.....WdDDDDBBBBDDd....
...ddDDDDDDBBBBDDd....
..dDDDDDDDDBBBDDDd....
.dDD.dDDDDDDBBDDd.....
dDd...dDDDDDDDDd......
dd.....dDDd.dDDd......
.......dDDd..dDD......
......ddddd.dddd......
""")

def drake(state=None):
    g = [list(r) for r in DRAKE]
    if state == "warn1":
        g[6][15] = "E"; g[6][16] = "E"; g[10][12] = "E"; g[11][13] = "E"
    elif state == "warn2":
        g[6][15] = "y"; g[6][16] = "y"; g[10][12] = "y"; g[11][12] = "E"; g[11][13] = "y"; g[12][12] = "E"
    elif state == "fire":
        g[6][15] = "y"; g[6][16] = "h"
        g[5][19] = "E"; g[6][19] = "y"; g[7][19] = "E"; g[6][20] = "h"; g[6][21] = "y"
        g[2][3] = "."; g[3][2] = "."  # wing flinch
    return ["".join(r) for r in g]

# --- Ember Salamander --------------------------------------------------------
SAL_BODY = parse("""
..............LLL.....
...LL.......LLLLLLe...
LLLLLLLsLLLLsLLLLLLL..
....LLLLLLsLLLLLLLLLL.
""")
SAL_LEGS = [parse("""
.....s...L....s...L...
....L.....L..L.....L..
...kk......kkk.....kk.
"""), parse("""
......sL.......sL.....
......LL.......LL.....
.....kkk......kkk.....
""")]
SAL_REAR = parse("""
...............LLL....
..............LLLLLe..
.............LLLLLLLL.
..LL........LLsLLL....
LLLLLLLsLLLLsLLLL.....
....LLLLLLsLLLLL......
......L.L....L.L......
.....L...L..L...L.....
""")

def salamander(legs=0, rear=False):
    f = Frame(24, 10)
    if rear:
        f.stamp(SAL_REAR, 1, 10 - len(SAL_REAR))
    else:
        f.stamp(SAL_LEGS[legs], 1, 7)
        f.stamp(SAL_BODY, 1, 3)
    f.outline("o")
    return f

# --- Fireball ----------------------------------------------------------------
FIRE_A = parse("""
...EEy....
.dEEyyy...
dEEyyhyy..
.dEEyyy...
...EEy....
""")
FIRE_B = parse("""
....Ey....
.ddEyyy...
ddEyyhhy..
.ddEyyy...
....Ey....
""")

# --- Shattered Tumbler: a broken drinking glass on two shard legs -------------
def tumbler(step, w=18, h=22):
    f = Frame(w, h)
    top, bot = 2, h - 5                      # glass spans rows top..bot
    rim = [4, 0, 2, 5, 1, 3, 0, 4, 2, 0, 5, 1]  # jagged broken rim, per column
    slosh = (0, 1, 0, -1)[step]
    for y in range(top, bot + 1):
        k = (y - top) / (bot - top)
        half = 6 - round(k * 1.5)            # tapers toward the base
        x0, x1 = 9 - half, 8 + half
        for x in range(x0, x1 + 1):
            col = x - x0
            if y < top + rim[col % len(rim)]:
                continue                     # broken-off bit of rim
            if y == top + rim[col % len(rim)] and y < top + 7:
                f.px[y][x] = "G"             # glinting broken edge
                continue
            wall = x in (x0, x1) or y >= bot - 1
            surface = top + 7 + (slosh if x < 9 else -slosh)
            if wall:
                ch = "G" if x == x0 or y == bot else "g"
            elif y == surface:
                ch = "A"
            elif y > surface:
                ch = "q" if x >= x1 - 1 else "a"
            else:
                ch = "c"
            f.px[y][x] = ch
    for y in range(top + 3, bot - 2):        # highlight streak on the left wall
        x0 = 9 - (6 - round((y - top) / (bot - top) * 1.5))
        if f.px[y][x0 + 2] in ("c", "a"):
            f.px[y][x0 + 2] = "H"
    for y, x in ((top + 5, 13), (top + 6, 12), (top + 7, 13), (top + 8, 12), (top + 9, 13)):
        f.px[y][x] = "G"                     # crack running down the glass
    # angry eyes and brows, in the water so they read on the dark backdrop
    ey = top + 10
    for ex in (7, 11):
        f.px[ey][ex] = "n"; f.px[ey][ex + 1] = "r"; f.px[ey + 1][ex] = "n"; f.px[ey + 1][ex + 1] = "n"
    f.px[ey - 2][6] = "n"; f.px[ey - 1][7] = "n"; f.px[ey - 1][8] = "n"
    f.px[ey - 1][11] = "n"; f.px[ey - 1][12] = "n"; f.px[ey - 2][13] = "n"
    f.px[ey + 4][9] = "n"; f.px[ey + 3][10] = "n"; f.px[ey + 4][11] = "n"   # scowl
    # shard legs, stepping
    lift = (0, 1, 0, 1)[step]
    for i, lx in enumerate((6, 11)):
        up = lift if i == step % 2 else 0
        for d in range(3 - up):
            f.px[bot + 1 + d][lx + (d if i else -d) // 2] = "g"
        f.px[bot + 1][lx + 1] = "G"
    f.outline("o")
    return f

# --- Plague Mote: a floating virus with crimson-knobbed spikes ----------------
def mote(k, w=20, h=20):
    f = Frame(w, h)
    cx, cy = 10, 9
    r = 5 + (k % 2) * 0.4
    for y in range(h):
        for x in range(w):
            d = math.hypot(x - cx, y - cy)
            if d <= r:
                f.px[y][x] = "j" if d > r - 1 and (x + y) % 2 else ("p" if x + y > cx + cy + 2 else "P")
    rot = k * math.pi / 16
    for i in range(8):
        a = rot + i * math.pi / 4
        for t in (r + 1, r + 2):
            f.px[round(cy + t * math.sin(a))][round(cx + t * math.cos(a))] = "p"
        kx, ky = round(cx + (r + 3) * math.cos(a)), round(cy + (r + 3) * math.sin(a))
        for dx, dy in ((0, 0), (1, 0), (0, 1), (1, 1)):
            if 0 <= kx + dx < w and 0 <= ky + dy < h:
                f.px[ky + dy][kx + dx] = "R"
    for x, y, c in ((8, 8, "Y"), (12, 8, "Y"), (8, 9, "n"), (12, 9, "n"),   # glaring eyes
                    (9, 12, "n"), (10, 11, "n"), (11, 12, "n"),               # frown
                    (7, 7, "j"), (8, 7, "j"), (12, 7, "j"), (13, 7, "j")):     # brows
        f.px[y][x] = c
    f.px[6][8] = "Y"  # sheen
    f.outline("o")
    return f

def grid_frames(grids, w, h):
    out = []
    for gr in grids:
        f = Frame(w, h)
        f.stamp(gr, (w - len(gr[0])) // 2, h - len(gr) - 1)
        f.outline("o")
        out.append(f)
    return out

def build():
    two_pi = 2 * math.pi
    return {
        # name: (cell w, h, [(anim, [Frame], fps, loop)])
        "serpent": (26, 10, [("slither", [serpent(two_pi * k / 4) for k in range(4)], 7, True)]),
        "drake": (24, 22, [("idle", grid_frames([drake()], 24, 22), 1, True),
                           ("warn", grid_frames([drake("warn1"), drake("warn2")], 24, 22), 10, True),
                           ("fire", grid_frames([drake("fire")], 24, 22), 1, False)]),
        "salamander": (24, 10, [("run", [salamander(0), salamander(1)], 8, True),
                                ("rear", [salamander(rear=True)], 1, False)]),
        "tumbler": (18, 22, [("walk", [tumbler(k) for k in range(4)], 6, True)]),
        "mote": (20, 20, [("float", [mote(k) for k in range(4)], 6, True)]),
        "fireball": (12, 7, [("fly", grid_frames([FIRE_A, FIRE_B], 12, 7), 12, True)]),
    }

if __name__ == "__main__":
    root = os.path.join(os.path.dirname(__file__), "..", "..")
    previews = []
    for name, (w, h, anims) in build().items():
        im = sheet([a[1] for a in anims], w, h, PAL)
        im.save(os.path.join(root, "assets", "sprites", f"{name}.png"))
        previews.append(preview(im, 6))
        print(name, im.size, [(a[0], len(a[1]), a[2]) for a in anims])
    if len(sys.argv) > 1:
        W = sum(p.width for p in previews) + 20 * len(previews)
        H = max(p.height for p in previews)
        out = Image.new("RGBA", (W, H), (59, 26, 31, 255)); x = 0
        for p in previews:
            out.alpha_composite(p, (x, 0)); x += p.width + 20
        out.save(sys.argv[1])
