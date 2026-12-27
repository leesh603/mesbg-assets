#!/usr/bin/env python3
"""Draw ramparts, gates and siege works for game/siege.gd: python3 last-band/walls.py
walls.png: 96x120 cells, tile centre at (48,92); rows are stone colours, columns
rampart, battlement (drawn over whoever stands there), gate, broken gate, rubble.
works.png: 72x72 cells cut from the shop drawings in game/market at their own pixel size."""
import numpy as np
from PIL import Image
from pathlib import Path
import sys
sys.path.insert(0, str(Path(__file__).parent))
from terrain import GREY, WARM, BLACK, WHITE, hexes, RIM
W, H, CX, CY, UP = 96, 120, 48, 92, 24
Y, X = np.mgrid[0:H, 0:W] + .5
GAME = Path(__file__).parent / 'game'
WOOD = hexes("24160f 3f2818 5e3d22 7e5530 a27343")
IRON = hexes("1b1e26 343a47 565f70 8791a3")
# one tile: pointy hexagon, 66 wide and 42 from row to row
HW, TIP, SIDE = 33.5, 28.0, 14.0


def hexagon(dy=0):
    x, y = abs(X - CX), Y - CY - dy
    return (x <= HW) & (abs(y) <= TIP - (TIP - SIDE) * x / HW)


def floor_edge(dy=0):
    """Height of the lower rim of the tile at each column."""
    return CY + dy + TIP - (TIP - SIDE) * abs(X - CX) / HW


class Cel:
    def __init__(self, seed):
        self.c = np.zeros((H, W, 3), np.uint8); self.a = np.zeros((H, W), bool)
        self.n = np.random.default_rng(seed).random((H, W))

    def put(self, m, tone, ramp):
        t = np.clip(np.round(tone), 0, len(ramp) - 1).astype(int)
        self.c[m] = np.array(ramp, np.uint8)[np.broadcast_to(t, (H, W))[m]]; self.a |= m

    def rim(self, m):
        p = np.pad(m, 1)
        e = (p[:-2, 1:-1] | p[2:, 1:-1] | p[1:-1, :-2] | p[1:-1, 2:]) & ~m
        self.c[e] = RIM; self.a |= e

    def masonry(self, m, base, ramp, lift=0.0, tall=8, wide=14):
        """Courses run along the rim given by base; the right face lies in shadow."""
        up = base - Y
        row = np.floor(up / tall); shift = X + (row % 2) * wide / 2
        block = np.floor(shift / wide)
        tone = 2.1 + np.sin(block * 12.9 + row * 78.2) * .65 - (X > CX) * .55 + lift + (self.n > .92) * .8
        tone = np.where((up % tall < 1) | (shift % wide < 1), .3, tone)
        self.rim(m); self.put(m, tone, ramp)

    def deck(self, ramp):
        m = hexagon(-UP)
        k = np.floor((X + np.floor((Y) / 7) % 2 * 8) / 16)
        tone = 2.7 + np.sin(k * 7.7 + np.floor(Y / 7) * 31.4) * .4 + (self.n > .93) * .5 - (self.n < .05) * .7
        tone = np.where((Y % 7 < 1) | ((X + np.floor(Y / 7) % 2 * 8) % 16 < 1), 1.6, tone)
        self.rim(m); self.put(m, tone, ramp)

    def merlon(self, x, base, ramp, w=9, h=13):
        m = (abs(X - x) < w / 2) & (Y <= base) & (Y > base - h)
        self.rim(m); self.put(m, 2.2 - (X > x + 1) * .6 + (self.n > .9) * .7, ramp)
        cap = m & (Y < base - h + 4); self.put(cap, 3.6, ramp)

    def image(self): return Image.fromarray(np.dstack([self.c, self.a * 255]).astype(np.uint8))


# The wall is seen from the front and a little above, like everything else on the field: a walk
# of half the depth of a tile and a tall face under it, never the whole hexagon from the sky.
BACK, LIP, FOOT_ = 17, 9, 25


def rampart(seed, ramp):
    c = Cel(seed)
    x0, x1 = CX - HW, CX + HW; back, lip, low = CY - UP - BACK, CY - UP + LIP, CY + FOOT_
    inside = (X > x0) & (X < x1)
    # the parapet behind the walk
    m = inside & (Y > back - 5) & (Y <= back + 3); c.rim(m); c.put(m, 2.3 - (Y > back) * .7, ramp)
    for x in (-25, -8.4, 8.4, 25): c.merlon(CX + x, back - 4, ramp, 10, 9)
    # flagstones
    m = inside & (Y > back + 3) & (Y <= lip)
    flag = np.floor((X + np.floor((Y - back) / 6) % 2 * 9) / 18)
    tone = 2.9 + np.sin(flag * 7.7 + np.floor((Y - back) / 6) * 31.4) * .4 + (c.n > .93) * .5
    tone = np.where((((Y - back) % 6) < 1) | (((X + np.floor((Y - back) / 6) % 2 * 9) % 18) < 1), 1.7, tone)
    tone = np.where(Y < back + 6, 1.2, tone)
    c.rim(m); c.put(m, tone, ramp)
    # the face
    m = inside & (Y > lip) & (Y <= low); base = np.full((H, W), float(low))
    c.masonry(m, base, ramp, .1, 7, 13)
    c.put(m & (Y <= lip + 3), 3.8 - (Y > lip + 2) * 2.4, ramp)
    c.put(m & (Y > low - 5), 1.5 + (c.n > .8) * .6, ramp)
    slit = (abs(X - CX) < 1.7) & (abs(Y - (lip + low) / 2) < 7); c.rim(slit); c.put(slit, 0, ramp)
    cross = (abs(X - CX) < 4) & (abs(Y - (lip + low) / 2) < 1.2); c.put(cross, 0, ramp)
    for x in (x0 + 5, x1 - 5): # corner stones
        q = (abs(X - x) < 5) & m & (Y > lip + 3); c.put(q, 2.9 - (X > CX) * .5 - (((low - Y) % 9) < 1) * 2 + (c.n > .9) * .6, ramp)
    return c


def battlement(seed, ramp):
    c = Cel(seed); lip = CY - UP + LIP
    for x in (-25, -8.4, 8.4, 25): c.merlon(CX + x, lip + 2, ramp, 10, 10)
    return c


def gate(seed, ramp, open_):
    c = Cel(seed)
    for x0, x1 in ((CX - HW, CX - 20), (CX + 20, CX + HW)):
        m = (X > x0) & (X < x1) & (Y < CY + 17) & (Y > CY - 64)
        c.masonry(m, np.full((H, W), CY + 17.), ramp, .15, 8, 12)
        c.put(m & (Y < CY - 60), 3.6, ramp)
    arch = (abs(X - CX) < 20) & (Y < CY - 42 + 9 * (abs(X - CX) / 20) ** 2) & (Y > CY - 62)
    if not open_:
        door = (abs(X - CX) < 20) & (Y < CY + 17) & (Y > CY - 46)
        plank = np.floor((X - CX + 20) / 5)
        c.rim(door)
        c.put(door, 2 + np.sin(plank * 5.3) * .8 - ((X - CX + 20) % 5 < 1) * 1.6 + (c.n > .9) * .6, WOOD)
        for y in (CY - 32, CY - 14, CY + 4):
            band = door & (Y > y) & (Y < y + 5)
            c.put(band, 1.8 - (Y > y + 3) * 1.0, IRON)
            c.put(band & ((X - CX + 20) % 10 < 2) & (abs(Y - y - 2) < 1.2), 3, IRON)
        c.put(door & (abs(X - CX) < 1), 0, WOOD)
        c.masonry(arch, np.full((H, W), CY - 42.), ramp, .3, 9, 9)
    else:
        m = arch & (abs(X - CX) > 9)
        c.masonry(m, np.full((H, W), CY - 42.), ramp, .1, 9, 9)
        r = np.random.default_rng(seed)
        for _ in range(7):
            x, y = CX + r.uniform(-16, 16), CY + r.uniform(6, 16); s = r.uniform(3, 6)
            m = (abs(X - x) < s) & (abs(Y - y) < s * .5)
            c.rim(m); c.put(m, 2.4 - (X > x) * 1.0, WOOD)
    for x in (CX - 27, CX + 27):
        for k in (-5, 5):
            c.merlon(x + k, CY - 62, ramp, 6, 9)
    return c


def rubble(seed, ramp):
    c = Cel(seed); r = np.random.default_rng(seed)
    spots = sorted([(CY + r.uniform(-12, 18), CX + r.uniform(-25, 25), r.uniform(4, 9)) for _ in range(17)])
    for y, x, s in spots:
        m = ((X - x) / s) ** 2 + ((Y - y) / (s * .66)) ** 2 < 1 + .2 * np.sin(np.arctan2(Y - y, X - x) * 5)
        c.rim(m); c.put(m, 2.6 - (X - x) / s * .9 - (Y - y) / s * 1.4 + (c.n > .9) * .5, ramp)
    return c


def main():
    rows = [GREY, WARM, BLACK, WHITE]
    out = Image.new('RGBA', (W * 5, H * 4))
    for j, ramp in enumerate(rows):
        for i, cel in enumerate([rampart(j + 1, ramp), battlement(j + 9, ramp), gate(j + 20, ramp, False), gate(j + 20, ramp, True), rubble(j + 40, ramp)]):
            out.paste(cel.image(), (i * W, j * H))
    out.save(GAME / 'walls.png')
    names = ['barricade', 'spike', 'snare', 'oil', 'firepot', 'ballista', 'scorpion']
    src = {n: GAME / f'market/trap_{n}.png' for n in names}; props = Image.open(GAME / 'props.png')
    sheet_of = lambda n: props.crop(({'barricade': 5, 'spike': 6}[n] * 96, 0, {'barricade': 5, 'spike': 6}[n] * 96 + 96, 112)) if n in ('barricade', 'spike') else None  # props.py
    size = dict(barricade=70, spike=66, snare=40, oil=46, firepot=56, ballista=66, scorpion=66)
    sheet = Image.new('RGBA', (72 * len(names), 72))
    for i, n in enumerate(names):
        im = sheet_of(n) or Image.open(src[n]).convert('RGBA'); im = im.crop(im.getchannel('A').point(lambda v: 255 * (v > 90)).getbbox())
        k = size[n] / max(im.size); im = im.resize((round(im.width * k), round(im.height * k)), Image.BOX)
        a = np.array(im); a[..., 3] = 255 * (a[..., 3] > 110)
        p = np.pad(a[..., 3] > 0, 1); solid = p[1:-1, 1:-1]
        im = Image.fromarray(a)
        rim = Image.new('RGBA', (im.width + 2, im.height + 2))
        mask = Image.new('L', rim.size); mask.paste(im.getchannel('A'), (1, 1)); q = np.array(mask) > 0; q2 = np.pad(q, 1)
        e = (q2[:-2, 1:-1] | q2[2:, 1:-1] | q2[1:-1, :-2] | q2[1:-1, 2:]) & ~q
        b = np.zeros((*q.shape, 4), np.uint8); b[e] = (*RIM, 255); rim = Image.fromarray(b); rim.paste(im, (1, 1), im)
        sheet.paste(rim, (i * 72 + (72 - rim.width) // 2, 70 - rim.height), rim)
    sheet.save(GAME / 'works.png')


main()
