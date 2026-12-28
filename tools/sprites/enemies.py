"""Enemy + projectile sprite sheets. Run: python3 tools/sprites/enemies.py [preview.png]
All face right; the game flips them. Feet on the bottom pixel row.
Ash Serpent (patrol), Drake Whelp (fire-spitter), Ember Salamander (charger).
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
