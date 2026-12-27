#!/usr/bin/env python3
"""Floor tiles of game/floor.gd -> game/tiles.png. 80x88 cells, tile centre at (40,44).
Row 0 pits, row 1 the rock face under high ground (earth, stone, dark, ice); row 2 four frames of burning ground."""
import numpy as np
from PIL import Image
from pathlib import Path
W, H = 80, 88
Y, X = np.mgrid[0:H, 0:W] + 0.5
x, y = X - 40, Y - 44
hexes = lambda s: [tuple(int(c[i:i + 2], 16) for i in (0, 2, 4)) for c in s.split()]
RAMPS = [hexes('1c1510 3a2b1e 5d4731 836748 a98a62'), hexes('17181d 34373f 545963 7a7f88 a6a99f'),
         hexes('0d0c11 201e28 37343f 544f5c 7b7482'), hexes('1b2733 3d5265 6a8398 9bb3c2 d6e4ea')]
FLAME = hexes('8e2a12 cf4a1a f08a2b ffc85a fff2c4')
low = lambda: 28 - np.abs(x) / 33 * 14
inside = lambda k: (np.abs(x) < 33 * k) & (np.abs(y) < (28 - np.abs(x) / 33 * 14) * k)
rng = np.random.default_rng(4)
noise = rng.random((H, W))
rough = np.repeat(np.repeat(rng.random((H // 4, W // 4)), 4, 0), 4, 1)


def paint(m, tone, ramp, img):
    t = np.clip(np.round(tone), 0, len(ramp) - 1).astype(int)
    img[m] = np.concatenate([np.array(ramp, np.uint8)[t], np.full((H, W, 1), 255, np.uint8)], 2)[m]


def pit(ramp):
    img = np.zeros((H, W, 4), np.uint8)
    wob = 1.6 * np.sin(X * .55) + 1.3 * np.sin(Y * .8 + X * .2)
    edge = (np.abs(x) < 31 + wob * .6) & (np.abs(y) < 27 - np.abs(x) / 33 * 14 + wob)
    core = (np.abs(x) < 27 + wob * .6) & (np.abs(y) < 23 - np.abs(x) / 33 * 13 + wob)
    paint(edge, 2.6 - y / 20 + rough * 1.2 + (noise > .85), ramp, img)
    depth = y + 23 - np.abs(x) / 33 * 13 # distance below the far edge
    paint(core, np.where(depth < 17, 2.3 - depth / 7 + (np.floor(depth / 4) % 2) * .5 + rough - .4, 0), ramp, img)
    black = core & (depth >= 15)
    img[black] = (7, 6, 10, 255)
    img[core & (depth >= 15) & (depth < 20) & (noise > .6)] = (*ramp[0], 255)
    return img


def face(ramp):
    img = np.zeros((H, W, 4), np.uint8)
    m = (np.abs(x) < 33) & (y < low()) & (y >= low() - 13)
    d = y - (low() - 13)
    crack = ((X + np.floor(d / 5) * 7) % 13 < 1) | (np.floor(d) % 5 == 4)
    paint(m, 2.7 - d / 7 - (x > 0) * .7 + rough * 1.3 - crack * 1.2, ramp, img)
    img[m & (d < 1.5)] = (*ramp[4], 255)
    img[m & (d > 11.6)] = (10, 9, 11, 255)
    return img


def fire(k):
    img = np.zeros((H, W, 4), np.uint8)
    ash = inside(.86 + .06 * np.sin(X * .5))
    img[ash] = (24, 15, 13, 205)
    glow = inside(.7) & (noise > .72)
    img[glow] = (*FLAME[1], 255)
    r = np.random.default_rng(9)
    tongues = sorted([(r.uniform(-22, 22), r.uniform(-13, 17), r.uniform(13, 26), r.uniform(4, 7.5), r.uniform(0, 6)) for _ in range(13)], key=lambda t: t[1])
    for cx, by, tall, wide, ph in tongues:
        t = tall * (.72 + .28 * np.sin(ph + k * np.pi / 2))
        up = (by - y) / t
        sway = 3.2 * up * np.sin(up * 3 + ph + k * np.pi / 2)
        half = wide * np.clip(1 - up, 0, 1) ** .8 * (.65 + .5 * np.sin(np.clip(up, 0, 1) * np.pi))
        d = np.abs(x - cx - sway)
        m = (up > -.08) & (up < 1) & (d < half)
        paint(m, 4.2 - d / np.maximum(half, .5) * 2.3 - up * 2.2, FLAME, img)
    return img


rows = [[pit(r) for r in RAMPS], [face(r) for r in RAMPS], [fire(k) for k in range(4)]]
Image.fromarray(np.concatenate([np.concatenate(r, 1) for r in rows], 0)).save(Path(__file__).parent / 'game' / 'tiles.png')
