"""Gothic dusk backdrop, painted procedurally as pixel art at native 640x360.
Run: python3 tools/sprites/backdrop.py [preview.png]

Layers (back to front): sky (static), far (cathedral + hills), mid (ruins),
near (graveyard, dead trees). far/mid/near tile horizontally: everything is
drawn with x wrap-around. Ground on each layer runs to the bottom edge so the
game can never show sky beneath a silhouette.
"""
import math, os, random, sys
from PIL import Image, ImageDraw

W, H = 640, 360
# The game's floor sits ~60% down the screen, so the art (drawn with its
# horizon near 75%) is lifted by this much and the ground repeated below.
LIFT = 55

def hx(s, a=255):
    s = s.lstrip("#"); return (int(s[0:2], 16), int(s[2:4], 16), int(s[4:6], 16), a)

BAYER = [[0, 8, 2, 10], [12, 4, 14, 6], [3, 11, 1, 9], [15, 7, 13, 5]]

# ---------------------------------------------------------------- helpers
class Layer:
    def __init__(self):
        self.im = Image.new("RGBA", (W, H), (0, 0, 0, 0))
        self.d = ImageDraw.Draw(self.im)

    def wrap(self, fn, *a, **k):
        """Call a drawing fn at x offset 0 and +/-W so shapes tile seamlessly."""
        for off in (-W, 0, W):
            fn(off, *a, **k)

    def rim(self, color, dx=1, dy=-1):
        """Sun rim light: opaque pixels whose (dx,dy) neighbour is empty."""
        src = self.im.copy(); p = src.load(); q = self.im.load()
        for y in range(H):
            for x in range(W):
                if p[x, y][3] == 0:
                    continue
                nx, ny = (x + dx) % W, y + dy
                if 0 <= ny < H and p[nx, ny][3] == 0:
                    q[x, y] = color

def dither_gradient(im, y0, y1, colors):
    """Vertical banded gradient with ordered dithering between bands."""
    p = im.load(); n = len(colors) - 1
    for y in range(y0, y1):
        t = (y - y0) / max(1, (y1 - y0 - 1)) * n
        i = min(int(t), n - 1); f = t - i
        for x in range(W):
            p[x, y] = colors[i + 1] if f * 16 > BAYER[y % 4][x % 4] else colors[i]

def ground_profile(base, amp, k1, k2, phase):
    return [int(base + amp * math.sin(2 * math.pi * k1 * x / W + phase)
                + amp * 0.5 * math.sin(2 * math.pi * k2 * x / W + phase * 1.7)) for x in range(W)]

def fill_ground(layer, prof, col):
    p = layer.im.load()
    for x in range(W):
        for y in range(prof[x], H):
            p[x, y] = col

# ---------------------------------------------------------------- sky
def sky():
    im = Image.new("RGBA", (W, H))
    cols = [hx(c) for c in ("2a1420", "3d1a26", "57222b", "77302f", "9a4235", "bd5e40", "d98a55")]
    dither_gradient(im, 0, 250, cols)
    dither_gradient(im, 250, H, [hx("d98a55"), hx("c56c48")])
    d = ImageDraw.Draw(im); p = im.load()
    rnd = random.Random(5)  # cloud streaks crossing the sun
    for _ in range(14):
        y = rnd.randrange(70, 210); x = rnd.randrange(0, W); L = rnd.randrange(40, 160)
        c = hx("5a2430") if y < 130 else hx("8c3a38")
        for i in range(L):
            if rnd.random() < 0.92:
                p[(x + i) % W, y] = c
            if 6 < i < L - 6 and rnd.random() < 0.6:
                p[(x + i + 3) % W, y + 1] = c
    return im

def sun():
    """Separate sprite so the sky can tile on wide screens without two suns."""
    S = 100
    im = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    d = ImageDraw.Draw(im); p = im.load()
    sx, sy = S // 2, S // 2
    for r, c in ((46, hx("e09a62")), (34, hx("eab07a")), (24, hx("f2c890"))):  # halo rings, dithered
        for y in range(sy - r, sy + r + 1):
            for x in range(sx - r, sx + r + 1):
                if (x - sx) ** 2 + (y - sy) ** 2 <= r * r and (x + y) % 2 == 0:
                    p[x, y] = c
    d.ellipse((sx - 16, sy - 16, sx + 16, sy + 16), fill=hx("f8dfae"))
    d.ellipse((sx - 12, sy - 12, sx + 12, sy + 12), fill=hx("fdeec8"))
    return im

# ---------------------------------------------------------------- far: hills + cathedral
FAR = hx("8a4440"); FAR_D = hx("7a3a3a"); FAR_RIM = hx("c0705a"); WIN = hx("e8904a"); WIN_D = hx("a85a3a")

def lancet(d, x, y, w, h, col):
    d.rectangle((x, y + w // 2, x + w - 1, y + h), fill=col)
    d.pieslice((x, y, x + w - 1, y + w), 180, 360, fill=col)

def spire(d, cx, top, base, half, col):
    d.polygon([(cx - half, base), (cx + half, base), (cx, top)], fill=col)

def cathedral(off, L, x0, base):
    d = L.d; x0 += off
    # nave and side aisles
    d.rectangle((x0, base - 70, x0 + 150, base), fill=FAR)
    d.polygon([(x0 - 4, base - 70), (x0 + 154, base - 70), (x0 + 75, base - 98)], fill=FAR)
    # flying buttresses
    for bx in range(x0 + 8, x0 + 150, 28):
        d.polygon([(bx, base), (bx + 6, base), (bx + 6, base - 52), (bx + 14, base - 64), (bx + 10, base - 66), (bx, base - 50)], fill=FAR_D)
        spire(d, bx + 3, base - 62, base - 50, 3, FAR)
    # twin west towers + crossing spire
    for tx in (x0 - 26, x0 + 150):
        d.rectangle((tx, base - 120, tx + 26, base), fill=FAR)
        spire(d, tx + 13, base - 168, base - 120, 14, FAR)
        for px in (tx, tx + 22):
            spire(d, px + 2, base - 132, base - 118, 3, FAR)
        lancet(d, tx + 9, base - 108, 8, 22, WIN_D)
        lancet(d, tx + 10, base - 106, 6, 19, WIN)
    d.rectangle((x0 + 66, base - 120, x0 + 84, base - 90), fill=FAR)
    spire(d, x0 + 75, base - 178, base - 118, 10, FAR)
    # rose window
    rx, ry = x0 + 75, base - 56
    d.ellipse((rx - 13, ry - 13, rx + 13, ry + 13), fill=WIN_D)
    d.ellipse((rx - 11, ry - 11, rx + 11, ry + 11), fill=WIN)
    for a in range(0, 360, 45):
        ex = rx + round(11 * math.cos(math.radians(a))); ey = ry + round(11 * math.sin(math.radians(a)))
        d.line((rx, ry, ex, ey), fill=WIN_D)
    d.ellipse((rx - 3, ry - 3, rx + 3, ry + 3), fill=WIN_D)
    # nave lancets
    for wx in range(x0 + 14, x0 + 140, 18):
        if abs(wx - rx) > 16:
            lancet(d, wx, base - 44, 6, 18, WIN_D)

def far_layer():
    L = Layer()
    prof = ground_profile(232, 6, 2, 5, 0.6)
    fill_ground(L, prof, FAR_D)
    L.wrap(cathedral, L, 120, 236)
    # a lone bell tower on the other side of the loop
    def tower(off, x):
        d = L.d; x += off
        d.rectangle((x, 150, x + 18, 236), fill=FAR)
        spire(d, x + 9, 112, 150, 11, FAR)
        lancet(d, x + 6, 160, 6, 16, WIN_D)
    L.wrap(tower, 470)
    L.rim(FAR_RIM)
    return L.im

# ---------------------------------------------------------------- mid: ruins
MID = hx("4e2428"); MID_D = hx("3a1a1e"); MID_L = hx("62302f"); MID_RIM = hx("9a4a3c")

def ruin_wall(off, L, x, w, base, h, rnd, arches):
    d = L.d; x += off
    top = base - h
    # jagged broken top edge, stepped in brick heights
    pts = [(x, base), (x, top + rnd.randrange(0, 12))]
    cx = x
    while cx < x + w:
        step = rnd.choice((4, 6, 8))
        cx = min(cx + step, x + w)
        pts.append((cx, top + rnd.randrange(0, 22)))
    pts.append((x + w, base))
    d.polygon(pts, fill=MID)
    # arched openings
    aw = max(10, w // (arches * 2 + 1))
    for i in range(arches):
        ax = x + aw * (2 * i + 1)
        lancet(d, ax, base - h * 0.62, aw, int(h * 0.62), (0, 0, 0, 0))
        d.line((ax - 1, base - h * 0.62 + aw // 2, ax - 1, base), fill=MID_D)
    # brick courses
    p = L.im.load()
    for yy in range(int(top), base, 4):
        for xx in range(x, x + w):
            X = xx % W
            if 0 <= yy < H and p[X, yy][3] and p[X, yy] != (0, 0, 0, 0):
                if rnd.random() < 0.85:
                    p[X, yy] = MID_D
        stagger = 0 if (yy // 4) % 2 else 4
        for xx in range(x + stagger, x + w, 8):
            for k in range(1, 4):
                X = xx % W
                if 0 <= yy + k < H and p[X, yy + k][3]:
                    p[X, yy + k] = MID_D

def column(off, L, x, base, h):
    d = L.d; x += off
    d.rectangle((x, base - h, x + 9, base), fill=MID)
    d.rectangle((x - 2, base - h - 3, x + 11, base - h), fill=MID_L)   # broken capital
    d.rectangle((x - 2, base - 4, x + 11, base), fill=MID_L)           # plinth
    for fx in (x + 2, x + 5, x + 8):
        d.line((fx, base - h + 1, fx, base - 5), fill=MID_D)          # fluting

def mid_layer():
    L = Layer()
    prof = ground_profile(252, 5, 3, 7, 2.1)
    rnd = random.Random(11)
    walls = [(20, 90, 120, 2), (200, 60, 80, 1), (330, 110, 140, 2), (520, 70, 95, 1)]
    for x, w, h, arches in walls:
        base = max(prof[(x + i) % W] for i in range(w)) + 3
        L.wrap(ruin_wall, L, x, w, base, h, random.Random(x), arches)
    for x, h in ((165, 60), (295, 85), (470, 45), (610, 70)):
        L.wrap(column, L, x, prof[x % W] + 3, h)
    fill_ground(L, prof, MID_D)
    # rubble on the ground line
    p = L.im.load()
    for _ in range(90):
        x = rnd.randrange(W); y = prof[x] - 1
        p[x, y] = MID; p[(x + 1) % W, y] = MID_L
    L.rim(MID_RIM)
    return L.im

# ---------------------------------------------------------------- near: graveyard + dead trees
NEAR = hx("1e1013"); NEAR_L = hx("2e1a1c"); NEAR_RIM = hx("5a2a26")

def gnarled_branch(L, x, y, ang, length, width, depth, rnd):
    d = L.d
    segs = max(2, int(length / 6))
    px, py = x, y
    for s in range(segs):
        ang += rnd.uniform(-0.25, 0.25)
        nx = px + math.cos(ang) * length / segs; ny = py + math.sin(ang) * length / segs
        for off in (-W, 0, W):
            d.line((px + off, py, nx + off, ny), fill=NEAR, width=max(1, int(round(width))))
        px, py = nx, ny
        width *= 0.95
    if depth <= 0 or length < 5:
        return
    for _ in range(2 if rnd.random() < 0.75 else 3):
        gnarled_branch(L, px, py, ang + rnd.uniform(-0.9, 0.9), length * rnd.uniform(0.55, 0.78),
                       width * 0.7, depth - 1, rnd)

def tree(L, x, base, rnd, h):
    d = L.d
    for off in (-W, 0, W):  # flared roots
        d.polygon([(x - 13 + off, base + 2), (x - 5 + off, base - 14), (x + 5 + off, base - 14), (x + 14 + off, base + 2)], fill=NEAR)
    gnarled_branch(L, x, base - 6, -math.pi / 2 + rnd.uniform(-0.12, 0.12), h, 10, 6, rnd)

def grave(off, L, x, base, kind):
    d = L.d; x += off
    if kind == 0:   # rounded headstone
        d.rectangle((x, base - 12, x + 9, base), fill=NEAR_L)
        d.pieslice((x, base - 17, x + 9, base - 8), 180, 360, fill=NEAR_L)
        d.line((x + 3, base - 10, x + 6, base - 10), fill=NEAR)
    elif kind == 1:  # cross
        d.rectangle((x + 3, base - 18, x + 5, base), fill=NEAR_L)
        d.rectangle((x, base - 14, x + 8, base - 12), fill=NEAR_L)
    else:            # leaning slab
        d.polygon([(x, base), (x + 2, base - 14), (x + 10, base - 13), (x + 9, base)], fill=NEAR_L)

def fence(off, L, x, base, n):
    d = L.d; x += off
    d.line((x, base - 14, x + n * 5, base - 14), fill=NEAR)
    d.line((x, base - 6, x + n * 5, base - 6), fill=NEAR)
    for i in range(n + 1):
        bx = x + i * 5
        d.line((bx, base, bx, base - 18), fill=NEAR)
        d.polygon([(bx - 1, base - 18), (bx + 1, base - 18), (bx, base - 21)], fill=NEAR)

def near_layer():
    L = Layer()
    prof = ground_profile(268, 4, 2, 9, 4.0)
    rnd = random.Random(3)
    for x, h in ((60, 70), (250, 92), (420, 60), (560, 80)):
        tree(L, x, prof[x] + 2, random.Random(x * 7), h)
    for x, k in ((130, 0), (148, 1), (170, 2), (330, 1), (346, 0), (480, 2), (505, 0), (610, 1)):
        L.wrap(grave, L, x, prof[x % W] + 2, k)
    L.wrap(fence, L, 360, prof[360] + 2, 16)
    L.wrap(fence, L, 0, prof[0] + 2, 6)
    fill_ground(L, prof, NEAR)
    p = L.im.load()
    for _ in range(160):  # weeds on the ground line
        x = rnd.randrange(W); y = prof[x]
        for k in range(rnd.randrange(1, 4)):
            if y - 1 - k >= 0:
                p[(x + (k % 2)) % W, y - 1 - k] = NEAR
    L.rim(NEAR_RIM)
    return L.im

if __name__ == "__main__":
    out = os.path.join(os.path.dirname(__file__), "..", "..", "assets", "backdrop")
    layers = {"sky": sky(), "far": far_layer(), "mid": mid_layer(), "near": near_layer()}
    for n, im in list(layers.items()):
        lifted = Image.new("RGBA", (W, H), (0, 0, 0, 0))
        lifted.paste(im.crop((0, LIFT, W, H)), (0, 0))
        last = im.crop((0, H - 1, W, H))
        for y in range(H - LIFT, H):
            lifted.paste(last, (0, y))
        layers[n] = lifted
    layers["sun"] = sun()
    for n, im in layers.items():
        im.save(os.path.join(out, f"{n}.png"))
    if len(sys.argv) > 1:
        comp = layers["sky"].copy()
        comp.alpha_composite(layers["sun"], (470 - 50, 150 - LIFT - 50))
        for n in ("far", "mid", "near"):
            comp.alpha_composite(layers[n])
        comp.resize((W * 2, H * 2), Image.NEAREST).save(sys.argv[1])
    print("backdrop layers", list(layers))
