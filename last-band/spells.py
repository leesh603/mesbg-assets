#!/usr/bin/env python3
"""Draw the spell, item and boss effects used by game/glow.gd: python3 last-band/spells.py
Rows of eight 128px frames in the same hard pixels as strikes.png, plus the board vignette."""
import numpy as np
from PIL import Image
from pathlib import Path
import strikes as K
from strikes import S, N, X, Y, blank, put, paint, dots, hexes, clump, grain, spark

HOLY = hexes("ffffff fff3b8 ffcf5e c9842a 5e3414")
LIFE = hexes("f4ffe6 bdf59a 63d06b 2b8a55 123f33")
SHADE = hexes("e9c9ff a86be0 5f35a0 2f1a5c 120a26")
COLD = hexes("ffffff c9f1ff 74c8f5 3a7bd0 182f6c")
FLAME = hexes("fffbd6 ffe07a ff9a2e d9451b 551512")
VENOM = hexes("f3ffb8 bfe84e 6fae2a 356b22 142c14")
EARTH = hexes("ffe9b8 d3b27c 98774d 5d4630 241a14")
MIST = hexes("f3f7f8 d2dcdf a3b2b8 74858d 48565e")
R = lambda seed: np.random.default_rng(seed)
rad = lambda cx, cy, k=1.0: np.hypot(X - cx, (Y - cy) * k)


def shade(level, mask, depth, cuts=(.25, .5, .75)):
    """Bands from bright centre to dark edge; depth runs 0..1."""
    put(level, mask, 3)
    for tone, cut in zip((2, 1, 0), reversed(cuts)):
        put(level, mask & (depth < cut), tone)


def ring(level, t, cy=100, wide=56, k=2.6, tone=1, thick=9):
    d = rad(64, cy, k)
    q = 12 + (wide - 12) * (1 - (1 - t) ** 2)
    m = (abs(d - q) < thick * (1 - t) + .8) & (clump > t * .85)
    put(level, m, min(3, tone + 1))
    put(level, m & (abs(d - q) < thick * .45 * (1 - t)), tone)


def bless(f):
    t = f / 7
    v = blank()
    ring(v, t)
    r = R(5)
    for k in range(9):
        x = 64 + (k - 4) * 10 + r.uniform(-3, 3)
        h = 62 * np.sin(np.pi * min(1, t * 1.15 + r.uniform(0, .15))) * r.uniform(.6, 1)
        base = 102 - 46 * t * r.uniform(.5, 1.2) + abs(k - 4) * -2
        w = 3.2 * (1 - t * .7)
        m = (abs(X - x) < w) & (Y < base) & (Y > base - h)
        put(v, m, 2)
        put(v, m & (abs(X - x) < w * .55), 1)
        put(v, m & (abs(X - x) < w * .3) & (Y > base - h * .7), 0)
    dots(v, 64, 74, 16, 46, t, 0, 12, 3, squash=.8, gravity=-26)
    return paint(v, HOLY)


def heal(f):
    t = f / 7
    v = blank()
    ring(v, t, wide=44)
    r = R(8)
    for k in range(8):
        p = min(1, max(0, t * 1.5 - k * .07))
        if p <= 0 or p >= 1:
            continue
        x, y = 64 + r.uniform(-30, 30) + 4 * np.sin(p * 6 + k), 98 - 70 * p * r.uniform(.6, 1)
        q = 6.5 * np.sin(np.pi * p) + 1
        m = ((abs(X - x) < q) & (abs(Y - y) < q * .36)) | ((abs(Y - y) < q) & (abs(X - x) < q * .36))
        put(v, m, 2)
        put(v, m & (rad(x, y) < q * .8), 1)
        put(v, m & (rad(x, y) < q * .42), 0)
    dots(v, 64, 80, 12, 40, t, 1, 14, 2, gravity=-30)
    return paint(v, LIFE)


def dread(f):
    t = f / 7
    v = blank()
    r = R(17)
    for k in range(15):
        a = r.uniform(0, 2 * np.pi)
        d = 34 * r.uniform(.3, 1) * (.35 + t)
        x, y = 64 + np.cos(a) * d, 78 + np.sin(a) * d * .7 - 26 * t
        q = 15 * np.sin(np.pi * min(1, .2 + t * .85)) * r.uniform(.5, 1)
        m = (rad(x, y) < q) & (clump > t * .9 - .12)
        put(v, m, 4)
        put(v, m & (rad(x - 1, y - 2) < q * .72), 3)
        put(v, m & (rad(x - 2, y - 3) < q * .42), 2)
    if 1 <= f <= 5:  # two cold eyes and a mouth in the smoke
        o = f * 2.2
        for sx in (-1, 1):
            e = (abs(X - 64 - sx * 11) < 5) & (abs(Y - 66 + o - sx * (X - 64 - sx * 11) * .35) < 3)
            put(v, e, 1)
            put(v, e & (abs(X - 64 - sx * 11) < 2), 0)
        for k in range(5):
            put(v, (abs(X - 54 - k * 5) < 1.6) & (Y > 80 - o) & (Y < 88 - o + (k % 2) * 4), 1)
    return paint(v, SHADE)


def ward(f):
    t = f / 7
    v = blank()
    grow = min(1, .55 + t * 1.6)
    d = np.maximum(abs(X - 64) * .92, abs(X - 64) * .46 + abs(Y - 72) * .8)
    q = 42 * grow
    fade = clump > max(0, t * 1.5 - .55)
    put(v, (d < q) & (d > q - 6) & fade, 2)
    put(v, (d < q - 1.5) & (d > q - 4) & fade, 0)
    cell = ((np.floor((X + (np.floor(Y / 9) % 2) * 6) / 12) + np.floor(Y / 9)) % 3 == f % 3)
    put(v, (d < q - 9) & cell & (grain > .45 + t * .5), 3)
    sweep = abs((X + Y) - (60 + 150 * t)) < 7
    put(v, (d < q - 5) & sweep, 1)
    return paint(v, COLD)


def blast(f):
    t = f / 7
    v = blank()
    ring(v, min(1, t * 1.1), 104, 60, 2.7, 2, 12)
    r = R(23)
    for k in range(20):
        a = r.uniform(np.pi, 2 * np.pi) if k > 5 else r.uniform(0, 2 * np.pi)
        d = 38 * r.uniform(.1, 1) * (1 - (1 - t) ** 2)
        x, y = 64 + np.cos(a) * d * 1.05, 88 + np.sin(a) * d * 1.45 - 10 * t
        q = 19 * np.sin(np.pi * min(1, .26 + t * .8)) * r.uniform(.55, 1)
        m = (rad(x, y) < q) & (clump > t * 1.05 - .22)
        heat = min(4, int(t * 4.2 + r.uniform(0, .8)))
        put(v, m, min(4, 3 + (t > .6)))
        put(v, m & (rad(x, y + 1) < q * .78), min(4, max(2, heat)))
        put(v, m & (rad(x, y + 2) < q * .5), min(4, max(1, heat - 1)))
        put(v, m & (rad(x, y + 3) < q * .26), min(3, max(0, heat - 2)))
    dots(v, 64, 84, 18, 58, t, 1, 26, 3, gravity=30)
    return paint(v, FLAME)


def bolt(f):
    t = f / 7
    v = blank()
    if f < 5:
        r = R(31 + f)
        for w, tone, seed in ((5.5, 3, 0), (3.2, 1, 0), (1.5, 0, 0)):
            r = R(31 + f)
            x = 64 + r.uniform(-12, 12)
            for y in range(0, 100, 11):
                nx = 64 + (r.uniform(-15, 15) if y < 88 else 0)
                s = np.clip((Y - y) / 11, 0, 1)
                m = (Y >= y) & (Y < y + 11.5) & (abs(X - (x + (nx - x) * s)) < w * (1 - t * .55))
                put(v, m, tone)
                x = nx
    ring(v, t, 102, 48, 2.6, 0, 11)
    if f < 4:
        q = [15, 13, 9, 4][f]
        put(v, rad(64, 100, 1.6) < q, 1)
        put(v, rad(64, 100, 1.6) < q * .6, 0)
    dots(v, 64, 98, 16, 48, t, 0, 37, 3, squash=.8, gravity=6)
    return paint(v, COLD)


def venom(f):
    t = f / 7
    v = blank()
    r = R(41)
    put(v, (rad(64, 104, 2.8) < 50 * min(1, .3 + t)) & (clump > t * .9) & (grain > .25), 3)
    for k in range(16):
        p = min(1, max(0, t * 1.5 - (k % 5) * .09))
        if p <= 0 or p >= 1:
            continue
        x, y = 64 + r.uniform(-42, 42), 104 - 48 * p * r.uniform(.4, 1) + r.uniform(-5, 5)
        q = (4 + 7 * r.random()) * np.sin(np.pi * p)
        m = rad(x, y) < q
        put(v, m, 2)
        put(v, m & (rad(x, y) < q - 2), 3)
        put(v, rad(x - q * .35, y - q * .35) < q * .28, 0)
    return paint(v, VENOM)


def quake(f):
    t = f / 7
    v = blank()
    r = R(47)
    for k in range(9):
        a = 2 * np.pi * k / 9 + r.uniform(-.2, .2)
        x, y, far = 64.0, 100.0, 0
        length = 56 * min(1, t * 2.4 + .2) * r.uniform(.65, 1)
        while far < length:
            a += r.uniform(-.5, .5)
            nx, ny = x + np.cos(a) * 7, y + np.sin(a) * 2.7
            s = np.clip(((X - x) * (nx - x) + (Y - y) * (ny - y)) / max((nx - x) ** 2 + (ny - y) ** 2, .1), 0, 1)
            d = np.hypot(X - x - s * (nx - x), Y - y - s * (ny - y))
            w = 3.4 * (1 - far / 62)
            put(v, d < w + 1, 4)
            if t < .7:
                put(v, d < w * .45, 1)
            x, y, far = nx, ny, far + 7
    for k in range(15):
        a = r.uniform(np.pi * 1.08, np.pi * 1.92)
        far = 66 * r.uniform(.4, 1)
        x = 64 + np.cos(a) * far * t
        y = 100 + np.sin(a) * far * np.sin(np.pi * min(1, t * 1.02)) * 1.05
        q = r.integers(4, 10)
        if t < .97:
            m = (abs(X - x) + abs(Y - y) < q)
            put(v, m, 3)
            put(v, m & (X + Y < x + y), 2)
            put(v, m & (X + Y < x + y - q * .6), 1)
    return paint(v, EARTH)


def finish(f):
    """Killing blow of a hero: two crossing cuts."""
    v = blank()
    for j, (sx, late) in enumerate(((1, 0), (-1, 1.3))):
        head = np.clip((f + 1.2 - late) / 1.6, 0, 1)
        tail = np.clip((f - 2.6 - late) / 3.6, 0, 1)
        if head <= tail:
            continue
        along = ((X - 64) * sx * .78 + (Y - 64) * .62) / 122 + .5
        off = abs(-(X - 64) * sx * .62 + (Y - 64) * .78)
        p = (along - tail) / (head - tail)
        w = np.where((p > 0) & (p < 1), 8.5 * np.sin(np.pi * np.clip(p, 0, 1)) ** .7 * (1 - tail * .6), 0)
        put(v, off < w, 3)
        put(v, off < w * .72, 2)
        put(v, off < w * .48, 1)
        put(v, off < w * .28, 0)
    dots(v, 64, 64, 18, 58, f / 7, 1, 53, 3, gravity=12)
    return paint(v, HOLY)


def smoke(f):
    t = f / 7
    v = blank()
    r = R(59)
    for k in range(20):
        a = r.uniform(0, 2 * np.pi)
        d = 48 * r.uniform(.2, 1) * (1 - (1 - t) ** 2)
        x, y = 64 + np.cos(a) * d, 86 + np.sin(a) * d * .5 - 12 * t
        q = 17 * np.sin(np.pi * min(1, .3 + t * .7)) * r.uniform(.5, 1)
        m = (rad(x, y, 1.15) < q) & (clump > t * 1.1 - .3)
        put(v, m, 3)
        put(v, m & (rad(x - 1, y - 2) < q * .76), 2)
        put(v, m & (rad(x - 2, y - 4) < q * .45), 1)
    return paint(v, MIST)


def snare(f):
    t = f / 7
    v = blank()
    close = max(.32, 1 - t * 1.9)
    for k in range(3):
        cy = 72 + k * 13
        d = rad(64, cy, 2.6)
        q = 24 + 34 * close - k * 2
        rope = (abs(d - q) < 3.1) & (clump > max(0, t * 2.2 - 1.3))
        put(v, rope, 3)
        put(v, rope & ((X.astype(int) + Y.astype(int) * 2) % 7 < 3), 1)
        put(v, rope & (abs(d - q) > 2.2), 4)
    if f == 3 or f == 4:
        dots(v, 64, 84, 14, 34, .5, 0, 61, 3)
    return paint(v, HOLY)


def rush(f):
    """Hooves tearing up ground; trail runs to the left."""
    t = f / 7
    v = blank()
    r = R(67)
    for k in range(22):
        x = 96 - 84 * r.random() * (.35 + t * .7)
        y = 106 - r.uniform(0, 22) * (.3 + t) * (1.1 - (96 - x) / 120)
        q = (4 + 8 * r.random()) * np.sin(np.pi * min(1, .3 + t * .7))
        m = (rad(x, y, 1.2) < q) & (clump > t * 1.05 - .2)
        put(v, m, 3)
        put(v, m & (rad(x - 1, y - 2) < q * .7), 2)
        put(v, m & (rad(x - 1, y - 3) < q * .4), 1)
    return paint(v, EARTH)


def might(f):
    """Looping fire around a fighter who spends Might."""
    v = blank()
    for k in range(13):
        x0 = 64 + (k - 6) * 7.6
        p = (f / 8 + (k * 5 % 8) / 8) % 1
        base = 108 - abs(k - 6) * 1.4
        h = (24 + (k * 7 % 5) * 6) * (1 - abs(k - 6) / 12)
        y = base - Y
        sway = 3.4 * np.sin(y * .22 + p * 6.28 + k)
        w = 6.4 * np.clip(1 - y / (h * (.65 + .5 * np.sin(np.pi * p))), 0, 1)
        m = (y > 0) & (abs(X - x0 - sway) < w)
        put(v, m, 3)
        put(v, m & (abs(X - x0 - sway) < w * .66), 2)
        put(v, m & (abs(X - x0 - sway) < w * .36) & (y < h * .7), 1)
    r = R(71)
    for k in range(10):
        p = (f / 8 + r.random()) % 1
        x, y = 64 + r.uniform(-42, 42), 104 - 78 * p
        put(v, (abs(X - x) < 1.6) & (abs(Y - y) < 1.6), 1)
    return paint(v, FLAME)


def flare(f):
    return spark(f, HOLY, 15, 9, 58, .8)


ROWS = [bless, heal, dread, ward, blast, bolt, venom, quake, finish, smoke, snare, rush, might, flare]
if __name__ == '__main__':
    sheet = np.zeros((S * len(ROWS), S * N, 4), np.uint8)
    for j, row in enumerate(ROWS):
        for f in range(N):
            sheet[j * S:(j + 1) * S, f * S:(f + 1) * S] = row(f)
    here = Path(__file__).parent / 'game'
    Image.fromarray(sheet).save(here / 'spells.png')
    # Ordered dither keeps the dark corners in pixels instead of a smooth photo blur.
    w, h = 320, 180
    yy, xx = np.mgrid[0:h, 0:w]
    d = np.clip(np.hypot((xx - w / 2) / (w * .62), (yy - h / 2) / (h * .66)) - .62, 0, 1) / .62
    bayer = np.array([[0, 8, 2, 10], [12, 4, 14, 6], [3, 11, 1, 9], [15, 7, 13, 5]]) / 16
    a = np.floor(np.clip(d, 0, 1) ** 1.15 * 8 + bayer[yy % 4, xx % 4]) / 8
    im = np.zeros((h, w, 4), np.uint8)
    im[..., 3] = np.clip(a * 175, 0, 175)
    Image.fromarray(im).save(here / 'vignette.png')
    print(sheet.shape)
