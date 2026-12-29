"""Burning Nave palette, 'spooky-cute': the dusk backdrop and tiles
gradient-mapped layer by layer. Warm candy sky, cool hazy silhouettes
(lilac cathedral, teal ruins, indigo graveyard) so the warm characters and
pickups stand out, coral cobbles over plum earth. Run after backdrop.py and
tiles.py:
    python3 tools/sprites/nave_theme.py [preview.png]
Writes assets/backdrop/nave/ and assets/tiles/nave/ (the Nave loads these;
the plain folders stay the source for this and crypt_theme.py).
"""
import os, sys
from PIL import Image
from crypt_theme import hx, remap, ROOT

RAMPS = {
    "sky":  [(0, hx("3a1a5c")), (.35, hx("b83a8a")), (.65, hx("ff7a5a")), (.85, hx("ffc15a")), (1, hx("fff2b0"))],
    "far":  [(0, hx("5a4a9a")), (.5, hx("9a8ad0")), (1, hx("e6dcff"))],
    "mid":  [(0, hx("1f4a6a")), (.45, hx("2f7a8a")), (.8, hx("5ac0b0")), (1, hx("c0fff0"))],
    "near": [(0, hx("161838")), (.4, hx("253a6a")), (.75, hx("3a7aa0")), (1, hx("9ae8ff"))],
    "sun":  [(0, hx("ff9a5a")), (.6, hx("ffe08a")), (1, hx("fffbe8"))],
}
GAINS = {"sky": 1.0, "far": 1.1, "mid": 1.15, "near": 1.2, "sun": 1.0}
EARTH = [(0, hx("1e0c2a")), (.3, hx("3a1848")), (.6, hx("6a3070")), (1, hx("b06aa0"))]
STONE = [(0, hx("4a1a3a")), (.35, hx("c0506a")), (.7, hx("ff9a8a")), (1, hx("ffe8d0"))]
BRICK = [(0, hx("2a1a4a")), (.4, hx("5a4a9a")), (.75, hx("9a8ad0")), (1, hx("e6dcff"))]
TILES = {"earth": (EARTH, 2.2), "cobble_top": (STONE, 1.3), "slab": (STONE, 1.3),
         "brick": (BRICK, 1.4), "cracked_wall": (BRICK, 1.4)}

if __name__ == "__main__":
    bd = os.path.join(ROOT, "assets", "backdrop")
    out = {}
    for n in ("sky", "far", "mid", "near", "sun"):
        out[n] = remap(Image.open(os.path.join(bd, f"{n}.png")), RAMPS[n], GAINS[n], accents=n in ("far", "mid", "near"))
        out[n].save(os.path.join(bd, "nave", f"{n}.png"))
    td = os.path.join(ROOT, "assets", "tiles")
    tiles = {}
    for n, (stops, gain) in TILES.items():
        tiles[n] = remap(Image.open(os.path.join(td, f"{n}.png")), stops, gain)
        tiles[n].save(os.path.join(td, "nave", f"{n}.png"))
    if len(sys.argv) > 1:
        comp = out["sky"].copy()
        comp.alpha_composite(out["sun"], (420, 45))
        for n in ("far", "mid", "near"):
            comp.alpha_composite(out[n])
        for x in range(0, 640, 32):
            for y in (230, 262, 294, 326):
                comp.alpha_composite(tiles["earth"], (x, y))
            comp.alpha_composite(tiles["cobble_top"], (x, 229))
        for x in range(300, 400, 32):
            comp.alpha_composite(tiles["slab"], (x, 160))
        for y in range(180, 229, 16):
            comp.alpha_composite(tiles["brick"], (520, y))
        comp.alpha_composite(tiles["cracked_wall"], (560, 181))
        comp.resize((1280, 720), Image.NEAREST).save(sys.argv[1])
    print("nave theme done")
