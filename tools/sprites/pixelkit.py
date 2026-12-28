"""Tiny pixel-art toolkit: grids of palette characters -> composited frames.

Art is authored as text grids (one char per pixel, '.' = transparent), so it
diffs cleanly in git and can be edited by hand or by Claude.
"""
from PIL import Image

def parse(grid: str):
    rows = [r for r in grid.strip("\n").split("\n")]
    rows = [r.rstrip() for r in rows]
    w = max(len(r) for r in rows)
    return [r.ljust(w, ".") for r in rows]

def width(g):
    return len(g[0])

def height(g):
    return len(g)

def flip(g):
    return [r[::-1] for r in g]

class Frame:
    def __init__(self, w, h):
        self.w, self.h = w, h
        self.px = [["."] * w for _ in range(h)]

    def stamp(self, g, x, y):
        for j, row in enumerate(g):
            for i, c in enumerate(row):
                if c != "." and 0 <= x + i < self.w and 0 <= y + j < self.h:
                    self.px[y + j][x + i] = c

    def outline(self, c="o"):
        """1px outline around every opaque pixel (4-neighbour)."""
        add = []
        for y in range(self.h):
            for x in range(self.w):
                if self.px[y][x] != ".":
                    continue
                for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                    nx, ny = x + dx, y + dy
                    if 0 <= nx < self.w and 0 <= ny < self.h and self.px[ny][nx] not in (".", c):
                        add.append((x, y)); break
        for x, y in add:
            self.px[y][x] = c

    def image(self, palette):
        im = Image.new("RGBA", (self.w, self.h), (0, 0, 0, 0))
        p = im.load()
        for y in range(self.h):
            for x in range(self.w):
                c = self.px[y][x]
                if c != ".":
                    p[x, y] = palette[c]
        return im

def hexc(s, a=255):
    s = s.lstrip("#")
    return (int(s[0:2], 16), int(s[2:4], 16), int(s[4:6], 16), a)

def sheet(rows, cell_w, cell_h, palette):
    """rows: list of lists of Frame. Returns one RGBA sheet image."""
    cols = max(len(r) for r in rows)
    im = Image.new("RGBA", (cols * cell_w, len(rows) * cell_h), (0, 0, 0, 0))
    for j, r in enumerate(rows):
        for i, f in enumerate(r):
            im.paste(f.image(palette), (i * cell_w, j * cell_h))
    return im

def preview(im, scale, bg=(59, 26, 31, 255)):
    big = im.resize((im.width * scale, im.height * scale), Image.NEAREST)
    out = Image.new("RGBA", big.size, bg)
    out.alpha_composite(big)
    return out
