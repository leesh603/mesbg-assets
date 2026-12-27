#!/usr/bin/env python3
"""Preview the original procedural battlefield obstacles: python3 last-band/terrain.py
96x112 cells, foot of the object at (48,98), same pixel size and view as the fighters."""
import numpy as np
from PIL import Image
from pathlib import Path

W, H, FX, FY = 96, 112, 48, 98
Y, X = np.mgrid[0:H, 0:W] + 0.5
hexes = lambda s: [tuple(int(c[i:i+2], 16) for i in (0, 2, 4)) for c in s.split()]
RIM = (14, 13, 16)
GREY = hexes("2b2c33 474a52 686c72 8d9190 b5b7ae")
WARM = hexes("352f2a 565046 7b7361 a1977d c9bf9f")
BLACK = hexes("17161c 292831 3f3d48 5a5763 7d7884")
WHITE = hexes("4a4b57 74767f 9fa2a5 c8cac5 eeeee2")
MOSS = hexes("2f4021 4c6329 708636")
PINE = hexes("0f2420 18382c 24523a 3a7148 5f9455")
OAK = hexes("16281a 254223 3a612a 5a8234 86a544")
GILT = hexes("4b3413 7a571c ab8229 d4ad3f f0d673")
ASHEN = hexes("231f22 38323a 524955 6d6370 8b7f8c")
BARK = hexes("1f1611 38281d 543d2a 75573b")


class Cel:
    def __init__(self, seed):
        self.c = np.zeros((H, W, 3), np.uint8)
        self.a = np.zeros((H, W), bool)
        self.r = np.random.default_rng(seed)
        self.n = self.r.random((H, W))

    def put(self, m, tone, ramp):
        t = np.clip(tone, 0, len(ramp) - 1).astype(int)
        self.c[m] = np.array(ramp, np.uint8)[np.broadcast_to(t, (H, W))[m]]
        self.a |= m

    def rim(self, m):
        """One dark pixel around a freshly added shape keeps overlapping parts readable."""
        p = np.pad(m, 1)
        near = p[:-2, 1:-1] | p[2:, 1:-1] | p[1:-1, :-2] | p[1:-1, 2:]
        e = near & ~m
        self.c[e] = RIM
        self.a |= e

    def boulder(self, cx, cy, rx, ry, ramp, moss=0.0):
        r = self.r
        lump = 1 + .09 * np.sin(np.arctan2(Y - cy, X - cx) * 3 + r.uniform(0, 6)) + .06 * np.sin(np.arctan2(Y - cy, X - cx) * 7 + r.uniform(0, 6))
        nx, ny = (X - cx) / rx, (Y - cy) / ry
        m = (nx ** 2 + ny ** 2 < lump ** 2) & (Y < cy + ry * .72)
        k = 13
        sx, sy = r.uniform(-1, 1, k), r.uniform(-1, .8, k)
        d = (nx[..., None] - sx) ** 2 + (ny[..., None] - sy) ** 2
        near = d.argmin(2)
        order = np.sort(d, 2)
        face = np.array([-.75 * sx[i] - 1.15 * sy[i] + r.uniform(-.35, .35) for i in range(k)])
        light = 2.05 + face[near] * 1.35
        light = light + (order[..., 1] - order[..., 0] < .045) * -1.1 + (self.n > .93) * .8
        self.rim(m)
        self.put(m, np.round(light), ramp)
        if moss:
            g = m & (ny < -.15 + .35 * np.sin(X * .55 + sx[0] * 9)) & (self.n < moss)
            self.put(g, 1 + (nx < 0) + (self.n < .15), MOSS)

    def blob(self, cx, cy, rad, ramp, lift=0):
        d = np.hypot((X - cx), (Y - cy) * 1.12)
        m = d < rad + 1.6 * np.sin(np.arctan2(Y - cy, X - cx) * 6 + cx)
        light = 1.9 - (X - cx) / rad * .9 - (Y - cy) / rad * 1.5 + lift
        leaf = ((np.floor(X / 3) + np.floor(Y / 3)) % 2) * .55 + (self.n - .5) * 1.1
        self.rim(m)
        self.put(m, np.round(light + leaf - .3), ramp)

    def limb(self, x0, y0, x1, y1, w0, w1):
        t = np.clip(((X - x0) * (x1 - x0) + (Y - y0) * (y1 - y0)) / max((x1 - x0) ** 2 + (y1 - y0) ** 2, 1), 0, 1)
        d = np.hypot(X - x0 - t * (x1 - x0), Y - y0 - t * (y1 - y0))
        m = d < w0 + (w1 - w0) * t
        self.rim(m)
        side = ((X - x0 - t * (x1 - x0)) < -.3)
        self.put(m, 1 + side + (self.n > .8), BARK)

    def pine(self, cx, base, tall, wide):
        self.limb(cx, base, cx, base - 12, 2.6, 2.2)
        tiers = 4
        for k in range(tiers):
            bottom = base - 7 - k * tall * .20
            top = bottom - tall * (.42 - k * .035)
            half = wide * (1 - k * .21)
            v = np.clip((Y - top) / (bottom - top), 0, 1)
            edge = half * v + 1.7 * np.sin(Y * 1.9 + k) * v
            m = (Y >= top) & (Y <= bottom + 2.4 * np.sin(X * .9 + k * 2)) & (abs(X - cx) < edge)
            light = 2.3 - (X - cx) / max(half, 1) * 1.3 - v * 1.6 + (self.n - .5) * 1.5
            self.rim(m)
            self.put(m, np.round(light), PINE)

    def tuft(self, cx, base, count, tall, spread, ramp):
        """Undergrowth drawn in front of whoever stands in it."""
        r = self.r
        for _ in range(count):
            x = cx + r.uniform(-spread, spread)
            h, lean = r.uniform(.55, 1) * tall * (1 - .35 * abs(x - cx) / spread), r.uniform(-6, 6)
            y0 = base + r.uniform(-4, 3)
            tone = r.integers(1, 4)
            for s in np.linspace(0, 1, int(h * 1.6)):
                px, py = int(x + lean * s * s), int(y0 - h * s)
                w = 2 if s < .55 else 1
                if 0 <= px < W - 2 and 0 <= py < H:
                    self.c[py, px:px + w] = ramp[min(4, int(tone + s * 1.4))]
                    self.a[py, px:px + w] = True
        m = self.a.copy()
        self.rim(m)

    def wall(self, x0, x1, base, tops, ramp):
        """Broken masonry: lit top edge, staggered blocks, fallen stones."""
        top = np.interp(X[0], np.linspace(x0, x1, len(tops)), tops)
        step = np.round(top / 7) * 7
        ht = np.broadcast_to(step, (H, W))
        up = base - Y
        m = (X > x0) & (X < x1) & (up > 0) & (up < ht)
        row = np.floor(up / 7)
        col = (X + (row % 2) * 6) % 13
        seam = (up % 7 < 1) | (col < 1)
        block = np.floor((X + (row % 2) * 6) / 13)
        vary = np.sin(block * 12.9 + row * 78.2) * .7
        light = 2.2 + vary - (X - x0) / (x1 - x0) * .8 - (up < 5) * .7 + (self.n > .9)
        light = np.where(seam, .2, light)
        cap = m & (ht - up < 4)
        self.rim(m)
        self.put(m, np.round(light), ramp)
        self.put(cap, 3 + (self.n > .4) * 1.0, ramp)

    def image(self):
        return np.dstack([self.c, self.a * 255]).astype(np.uint8)


def rock(seed, ramp, moss):
    c = Cel(seed)
    c.boulder(38, 84, 21, 20, ramp, moss)
    c.boulder(63, 88, 15, 14, ramp, moss * .7)
    c.boulder(30, 93, 9, 8, ramp)
    c.boulder(52, 95, 10, 8, ramp, moss * .5)
    return c.image()


def ruin(seed, ramp):
    c = Cel(seed)
    c.wall(20, 60, 96, [34, 42, 28, 30, 21, 14], ramp)
    c.wall(56, 77, 99, [12, 24, 27, 18], ramp)
    c.boulder(27, 98, 7, 5, ramp)
    c.boulder(66, 101, 7, 5, ramp)
    c.boulder(47, 100, 6, 5, ramp)
    return c.image()


def grove(seed, kind):
    c = Cel(seed)
    if kind == 'pine':
        c.pine(23, 88, 52, 14)
        c.pine(74, 93, 44, 12)
    elif kind == 'dead':
        for x, b, s in ((22, 91, .85), (75, 95, -.7)):
            k = abs(s)
            c.limb(x, b, x + 3 * s, b - 30 * k, 4, 2.6)
            c.limb(x + 3 * s, b - 28 * k, x - 11 * s, b - 52 * k, 2.6, 1)
            c.limb(x + 3 * s, b - 26 * k, x + 14 * s, b - 47 * k, 2.4, 1)
            c.limb(x + 2 * s, b - 16 * k, x - 12 * s, b - 28 * k, 1.8, .8)
            c.limb(x + 11 * s, b - 40 * k, x + 8 * s, b - 58 * k, 1.4, .7)
    else:
        ramp = GILT if kind == 'gilt' else OAK
        for x, b, k in ((22, 89, .84), (75, 94, .72)):
            c.limb(x, b, x, b - 24 * k, 4, 3)
            c.blob(x - 9 * k, b - 27 * k, 12 * k, ramp, -.4)
            c.blob(x + 10 * k, b - 28 * k, 12 * k, ramp, -.7)
            c.blob(x, b - 41 * k, 14 * k, ramp, .2)
    return c.image()


def brush(seed, ramp):
    c = Cel(seed)
    c.tuft(48, 103, 44, 19, 30, ramp)
    return c.image()


CELLS = [
    rock(3, GREY, .55), rock(8, GREY, 0), rock(5, BLACK, 0), rock(12, WARM, .3),
    ruin(4, GREY), ruin(9, WHITE), ruin(6, BLACK), ruin(2, WARM),
    grove(1, 'pine'), grove(2, 'oak'), grove(3, 'gilt'), grove(4, 'dead'),
    brush(5, OAK), brush(6, PINE), brush(7, GILT), brush(8, ASHEN),
]
sheet = np.concatenate([np.concatenate(CELLS[i:i + 4], 1) for i in range(0, 16, 4)], 0)
Image.fromarray(sheet).save(Path(__file__).parent / 'art' / 'terrain-legacy.png')
