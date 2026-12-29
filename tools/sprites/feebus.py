"""Feebus sprite sheet. Run: python3 tools/sprites/feebus.py
Writes assets/sprites/feebus.png (32x40 cells, one animation per row) and a
4x preview to the path given as argv[1] (optional).
Facing right; the game flips horizontally for left.
"""
import os, sys
sys.path.insert(0, os.path.dirname(__file__))
from pixelkit import parse, Frame, hexc, sheet, preview

PAL = {
    "o": hexc("1a1012"),
    "H": hexc("3f3129"), "h": hexc("6b5646"), "g": hexc("a39a90"),
    "S": hexc("dba17c"), "s": hexc("b27855"), "e": hexc("1a1012"),
    "B": hexc("3a2b23"), "b": hexc("5c4636"),
    # plumage: goldfinch gold (spooky-cute pass; was olive tan)
    "F": hexc("f0b42a"), "f": hexc("b8701c"), "L": hexc("ffe27a"),
    "C": hexc("fff2c8"), "c": hexc("f2c66a"),
    "N": hexc("3a2e44"), "n": hexc("221a2a"),  # wings: dark, with the light L as a gold bar
    "K": hexc("ff8a3a"), "k": hexc("c0541e"),
    "W": hexc("fff1d6"),  # impact flash
    # trophy cartridge in the title pose
    "q": hexc("4a4450"), "Q": hexc("6a6470"), "r": hexc("c0302a"), "y": hexc("ffd25a"),
}

HEAD = parse("""
...hh.hhh.hh....
..hhhhhhhhhhhh..
.hhhhhhhhgghhhh.
hhhhhhgggHhhhhh.
HhhhgggHhhhhhhh.
HHhggHhhsSSSShh.
HHhhhhhsSSSSSSh.
HHhhhhsSsHHSSHS.
.HHhhhsSSSeSSeS.
.HHhhssSSSSSSSSS
..HHhsBSSSSSsSSS
..HHBBBbSSbbbbS.
...BBBBbbbbbbbB.
...BBBBbBSSSbBB.
....BBBBbbbbBBB.
.....BBBBBBBBB..
......BBBBBBB...
.......BBBB.....
""")

# Hurt: eyes squeezed shut, mouth open.
HEAD_HURT = parse("""
...hh.hhh.hh....
..hhhhhhhhhhhh..
.hhhhhhhhgghhhh.
hhhhhhgggHhhhhh.
HhhhgggHhhhhhhh.
HHhggHhhsSSSShh.
HHhhhhhsSSSSSSh.
HHhhhhsSsSHSSSH.
.HHhhhsSSHSSSHS.
.HHhhssSSSSSSSSS
..HHhsBSSSSSsSSS
..HHBBBbSSbbbbS.
...BBBBbBeeebBB.
...BBBBbBeeebBB.
....BBBBbbbbBBB.
.....BBBBBBBBB..
......BBBBBBB...
.......BBBB.....
""")

BODY = parse("""
.......FFFF.......
.....FFFFFFFCC....
...fFFFFFFFCCCC...
..ffFFFFFFCCCCCC..
.fffFFFFFFCCCCCC..
ffffFFFFFFCCCCcC..
ffffFFFFFCCCCCcc..
.fffFFFFFCCCCccc..
..fffFFFFCCCcccc..
...fffFFFFccccc...
....ffffFFFccc....
......ffffff......
""")

TAIL = parse("""
..fffff
.ffFFf.
fffff..
ff.....
""")

WING_FOLD = parse("""
..LLLL...
.LLNNNN..
LNNNNNNN.
NnNNNNNNn
.nnNNNNnn
..nnNnNn.
...nnnnn.
.....nn..
""")

WING_UP = parse("""
.....LL.
....LNN.
...LNNn.
..LNNnn.
.LNNnnn.
LNNNnnn.
NNNnnnn.
.NNnnn..
..nnn...
""")

WING_GLIDE_FAR = parse("""
.......nn
....nnnN.
.nnnNNn..
nnnn.....
""")

WING_GLIDE = parse("""
LLLLLLLLL.....
NNNNNNNNNNLL..
.nnNnNnNNNNNNL
...nnnnnNNNNNN
.......nnnnnn.
""")

LEGS = {
    "stand": parse("""
..K...K...
..K...K...
.Kkk.Kkk..
"""),
    "run0": parse("""
....K..K..
...K....K.
.kKK....Kk
"""),
    "run1": parse("""
....K.K...
....K.K...
...kKkK...
"""),
    "run2": parse("""
...K...K..
..K.....K.
.kK....kK.
"""),
    "run3": parse("""
.....KK...
.....KK...
....kKkK..
"""),
    "tuck": parse("""
...KKKK...
...kk.kk..
"""),
    "dangle": parse("""
...K..K...
...K..K...
...K..K...
...k..k...
"""),
}

CELL_W, CELL_H = 32, 40
BODY_X, BODY_Y = 6, 25
HEAD_X, HEAD_Y = 11, 9
FEET_Y = 37

def frame(legs="stand", head=HEAD, head_dx=0, head_dy=0, body_dy=0, wing="fold",
          wing_dy=0, flash=False, lean=0):
    f = Frame(CELL_W, CELL_H)
    by = BODY_Y + body_dy
    f.stamp(TAIL, BODY_X - 4 + lean, by + 5)
    if wing == "up":
        f.stamp(WING_UP, BODY_X + 1, by - 8 + wing_dy)
    elif wing == "glide":
        f.stamp(WING_GLIDE_FAR, BODY_X - 3, by - 3 - wing_dy)
    lg = LEGS[legs]
    ly = FEET_Y if legs not in ("tuck", "dangle") else by + 11
    if legs == "tuck":
        ly = by + 11
    f.stamp(lg, BODY_X + 4, ly)
    f.stamp(BODY, BODY_X + lean, by)
    if wing == "fold":
        f.stamp(WING_FOLD, BODY_X + 3 + lean, by + 2 + wing_dy)
    elif wing == "glide":
        f.stamp(WING_GLIDE, BODY_X - 6, by + 1 + wing_dy)
    f.stamp(head, HEAD_X + head_dx + lean, HEAD_Y + body_dy + head_dy)
    f.outline("o")
    if flash:
        for (x, y) in ((29, 17), (30, 18), (29, 19), (31, 16), (31, 20), (28, 18)):
            f.px[y][x] = "W"
    return f

# --- Title pose: wide stance, far wing raised holding a cartridge aloft ------
WING_RAISE = parse("""
qqqqqqq.......
qQQQQQq.......
qryyyrq.......
qrrrrrq.......
qqqqqqq.......
.qq.qq........
..LN..........
..LNN.........
..LNN.........
..LNNn........
...LNn........
...LNNn.......
...LNNn.......
....LNNn......
....LNNn......
.....LNNn.....
.....LNNnn....
......LNNnn...
......LNNnnn..
.......LNNnnn.
........NNnnn.
.........Nnnn.
""")
LEGS_WIDE = parse("""
.K.......K..
.K.......K..
.K.......K..
Kkk.....Kkk.
""")
POSE_W, POSE_H = 40, 48

def pose_frame(k):
    f = Frame(POSE_W, POSE_H)
    ox, oy = 4, 8
    by = BODY_Y + oy - (1 if k else 0)
    f.stamp(TAIL, BODY_X - 4 + ox, by + 5)
    f.stamp(WING_RAISE, BODY_X - 3 + ox, by - 21)
    f.stamp(LEGS_WIDE, BODY_X + 2 + ox, FEET_Y + oy - 1)
    f.stamp(BODY, BODY_X + ox, by)
    f.stamp(WING_FOLD, BODY_X + 3 + ox, by + 2)
    f.stamp(HEAD, HEAD_X + ox + 1, HEAD_Y + oy - 1 - (1 if k else 0))
    f.outline("o")
    if k:  # glint on the cartridge
        for x, y in ((BODY_X - 3 + ox + 6, by - 22), (BODY_X - 3 + ox + 7, by - 23), (BODY_X - 3 + ox + 8, by - 22), (BODY_X - 3 + ox + 7, by - 21)):
            if 0 <= y < POSE_H:
                f.px[y][x] = "W"
    return f

ANIMS = [  # name, frames, fps, loop  (row order = sheet row order)
    ("idle", [frame(), frame(head_dy=1, wing_dy=1)], 3, True),
    ("run", [frame("run0", head_dy=0), frame("run1", head_dy=-1, body_dy=-1),
             frame("run2", head_dy=0), frame("run3", head_dy=-1, body_dy=-1)], 10, True),
    ("jump", [frame("tuck", wing="up", body_dy=-1)], 1, False),
    ("fall", [frame("dangle", wing="fold", wing_dy=-1)], 1, False),
    ("glide", [frame("tuck", wing="glide"), frame("tuck", wing="glide", wing_dy=1)], 6, True),
    # Drumstick: wind-up (stick raised back over the shoulder), then the
    # strike (stick snapped forward at chest height, bright tip). Built
    # after the drumstick helper below.
    ("attack", None, 14, False),
    ("hurt", [frame("dangle", head=HEAD_HURT, head_dx=-2, wing="up")], 1, False),
    # Lasso: wing raised to swing the loop overhead, then the throw.
    ("lasso", [frame(wing="up", head_dy=0), frame(wing="up", wing_dy=1, lean=1)], 10, True),
    # Concert Stage finale: a strutting dance, wing up on the off-beats.
    ("dance", [frame("run0", wing="up", lean=-1), frame(head_dy=1, body_dy=1),
               frame("run2", wing="up", lean=1, head_dx=1), frame(head_dy=1, body_dy=1)], 8, True),
]

# --- Drummer: Feebus seated behind the kit (legs hidden by the bass drum). ---
# Frames: 0 near stick down / far up, 1 near up / far down, 2 both up, 3 crash.
DRUM_W, DRUM_H = 40, 40
STICK, TIP = "C", "W"

def _stick(f, x, y, dx, dy, n):
    """A drumstick: light wood with a dark edge below, bright tip."""
    pts = [(x + round(dx * i), y + round(dy * i)) for i in range(n)]
    for xx, yy in pts:
        for ex, ey in ((0, 1), (1, 1)):
            if 0 <= xx + ex < f.w and 0 <= yy + ey < f.h and f.px[yy + ey][xx + ex] == ".":
                f.px[yy + ey][xx + ex] = "o"
    for i, (xx, yy) in enumerate(pts):
        if 0 <= xx < f.w and 0 <= yy < f.h:
            f.px[yy][xx] = TIP if i >= n - 2 else STICK

def drum_frame(k):
    f = Frame(DRUM_W, DRUM_H)
    ox, oy = 4, 1
    bob = 1 if k in (0, 3) else 0
    by = BODY_Y + oy + bob
    near_up = k in (1, 2)
    far_up = k in (0, 2)
    hx_, hy_ = HEAD_X + ox + 1, HEAD_Y + oy + bob - (1 if k == 2 else 0)
    if far_up:
        f.stamp(WING_UP, BODY_X + ox + 1, by - 9)
    f.stamp(BODY, BODY_X + ox, by)
    f.stamp(HEAD, hx_, hy_)
    if near_up:
        f.stamp(WING_UP, hx_ + 13, by - 8)       # raised in front of the chest
    else:
        f.stamp(WING_FOLD, BODY_X + ox + 8, by + 3)
    f.outline("o")
    # sticks over the outline
    if far_up:
        _stick(f, BODY_X + ox + 6, by - 9, 0.5, -1, 7)
    else:
        _stick(f, BODY_X + ox + 8, by + 7, 1, 0.4, 8)
    if near_up:
        _stick(f, hx_ + 18, by - 8, 0.4, -1, 7)
    elif k == 3:
        _stick(f, BODY_X + ox + 16, by + 4, 1, -0.7, 10)  # swung out to the crash
    else:
        _stick(f, BODY_X + ox + 16, by + 8, 1, 0.5, 9)
    return f

def swing_frames():
    windup = frame(wing="up", lean=-1, head_dx=-1)
    _stick(windup, BODY_X + 2, BODY_Y - 6, -0.6, -1, 7)
    _stick(windup, BODY_X + 3, BODY_Y - 6, -0.6, -1, 7)    # two pixels thick
    strike = frame(lean=1, head_dx=1)
    _stick(strike, BODY_X + 16, BODY_Y + 3, 1, -0.3, 10)
    _stick(strike, BODY_X + 16, BODY_Y + 4, 1, -0.3, 10)
    for x, y in ((31, 21), (30, 20), (31, 25)):   # speed glints past the tip
        strike.px[y][x] = "W"
    return [windup, strike]

ANIMS = [(n, swing_frames() if n == "attack" else f, fps, loop) for n, f, fps, loop in ANIMS]

if __name__ == "__main__":
    root = os.path.join(os.path.dirname(__file__), "..", "..")
    im = sheet([a[1] for a in ANIMS], CELL_W, CELL_H, PAL)
    im.save(os.path.join(root, "assets", "sprites", "feebus.png"))
    pose = sheet([[pose_frame(0), pose_frame(1)]], POSE_W, POSE_H, PAL)
    pose.save(os.path.join(root, "assets", "sprites", "feebus_pose.png"))
    drums = sheet([[drum_frame(k) for k in range(4)]], DRUM_W, DRUM_H, PAL)
    drums.save(os.path.join(root, "assets", "sprites", "feebus_drums.png"))
    if len(sys.argv) > 1:
        preview(im, 6).save(sys.argv[1])
    print("sheet", im.size, "anims", [(a[0], len(a[1])) for a in ANIMS])
