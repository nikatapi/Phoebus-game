"""Drowned Crypt palette (spooky-cute: deep blue into aqua): moonlit, waterlogged versions of the Burning Nave
backdrop and tiles. Run after backdrop.py and tiles.py:
    python3 tools/sprites/crypt_theme.py [preview.png]
Each pixel keeps its brightness and is mapped onto a cold ramp (gradient
map), so every shape, dither and rim light carries over in the new palette.
"""
import os, sys
from PIL import Image

ROOT = os.path.join(os.path.dirname(__file__), "..", "..")

def hx(s):
    s = s.lstrip("#"); return (int(s[0:2], 16), int(s[2:4], 16), int(s[4:6], 16))

# dark -> light stops (position 0..1, colour)
# Spooky-cute pass: deep blue sky into aqua, periwinkle cathedral, teal
# graveyard; turquoise stone over navy earth.
SKY_RAMP = [(0.0, hx("0a1440")), (0.3, hx("1a3a8a")), (0.6, hx("2a8ac0")), (0.85, hx("8ae8f0")), (1.0, hx("f0fffc"))]
FAR_RAMP = [(0.0, hx("2a3a8a")), (0.5, hx("5a7ad0")), (1.0, hx("d8e8ff"))]
MID_RAMP = [(0.0, hx("123a5a")), (0.5, hx("1a7a8a")), (1.0, hx("8afff0"))]
NEAR_RAMP = [(0.0, hx("0a1430")), (0.45, hx("1a4a6a")), (1.0, hx("5affe0"))]
STONE_RAMP = [(0.0, hx("1a2a4a")), (0.35, hx("2a6a7a")), (0.65, hx("3ab0a8")), (0.85, hx("9affe0")), (1.0, hx("f0fff8"))]
EARTH_RAMP = [(0.0, hx("1c3e44")), (0.35, hx("32705e")), (0.7, hx("56a084")), (1.0, hx("a6e0c0"))]   # mossy teal: lighter and greener than the blue water

def lum(r, g, b):
    return (0.299 * r + 0.587 * g + 0.114 * b) / 255.0

def ramp(t, stops):
    t = max(0.0, min(1.0, t))
    for (p0, c0), (p1, c1) in zip(stops, stops[1:]):
        if t <= p1:
            f = (t - p0) / (p1 - p0)
            return tuple(round(a + (b - a) * f) for a, b in zip(c0, c1))
    return stops[-1][1]

def remap(im, stops, gain=1.0, moss=False, accents=False):
    """Gradient-map each pixel by brightness onto `stops`. With accents, bright
    saturated pixels (lit windows, pennants, glowing things) keep their own
    hue, lifted a little, so the recolor doesn't flatten them."""
    im = im.convert("RGBA"); p = im.load()
    for y in range(im.height):
        for x in range(im.width):
            r, g, b, a = p[x, y]
            if a == 0:
                continue
            t = lum(r, g, b) * gain
            c = ramp(t, stops)
            if accents:
                mx, mn = max(r, g, b), min(r, g, b)
                if mx > 140 and (mx - mn) / mx > 0.42:
                    c = tuple(min(255, round(v * 1.12)) for v in (r, g, b))
            if moss and (x * 7 + y * 13) % 11 == 0 and 0.15 < t < 0.5:
                c = (max(0, c[0] - 6), min(255, c[1] + 18), max(0, c[2] - 4))   # flecks of moss
            p[x, y] = (*c, a)
    return im

def moon(sun):
    """The sun becomes a pale moon with a cool halo."""
    return remap(sun, [(0.0, hx("1f4060")), (0.6, hx("8fb8c8")), (1.0, hx("f2fbff"))], 1.0)

if __name__ == "__main__":
    bd = os.path.join(ROOT, "assets", "backdrop")
    out = {}
    for n, stops, gain in (("sky", SKY_RAMP, 1.0), ("far", FAR_RAMP, 1.3), ("mid", MID_RAMP, 1.3), ("near", NEAR_RAMP, 1.4)):
        out[n] = remap(Image.open(os.path.join(bd, f"{n}.png")), stops, gain)
        out[n].save(os.path.join(bd, "crypt", f"{n}.png"))
    out["sun"] = moon(Image.open(os.path.join(bd, "sun.png")))
    out["sun"].save(os.path.join(bd, "crypt", "sun.png"))
    td = os.path.join(ROOT, "assets", "tiles")
    for n in ("earth", "cobble_top", "slab", "brick", "cracked_wall"):
        stops, gain = (EARTH_RAMP, 2.0) if n == "earth" else (STONE_RAMP, 1.3)
        remap(Image.open(os.path.join(td, f"{n}.png")), stops, gain, moss=True).save(os.path.join(td, "crypt", f"{n}.png"))
    if len(sys.argv) > 1:
        comp = out["sky"].copy()
        comp.alpha_composite(out["sun"], (420, 45))
        for n in ("far", "mid", "near"):
            comp.alpha_composite(out[n])
        ground = Image.open(os.path.join(td, "crypt", "earth.png")); lip = Image.open(os.path.join(td, "crypt", "cobble_top.png"))
        for x in range(0, 640, 32):
            for y in (230, 262, 294, 326):
                comp.alpha_composite(ground, (x, y))
            comp.alpha_composite(lip, (x, 229))
        comp.resize((1280, 720), Image.NEAREST).save(sys.argv[1])
    print("crypt theme done")
