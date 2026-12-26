#!/usr/bin/env python3
"""Draw the weapon effects used by game/strikes.gd: python3 last-band/strikes.py
Each row is one effect, eight 128px frames, facing right, hard pixels at sprite scale."""
import numpy as np
from PIL import Image
from pathlib import Path

S, N = 128, 8
Y, X = np.mgrid[0:S, 0:S] + 0.5
hexes = lambda s: [tuple(int(c[i:i+2], 16) for i in (0, 2, 4)) for c in s.split()]
# light to dark, last one is the rim
STEEL = hexes("ffffff e4f3ff a9cbee 6489bd 2b3c66")
GOLD = hexes("fffff0 ffeeb0 ffcb5c d98a2b 6b3a18")
FIRE = hexes("fff6cf ffd05a ff8a2a d8401c 5a1512")
RUST = hexes("fff7dd ead7a0 c0a060 7f6838 3a2f1c")
BLOOD = hexes("fff0e6 ff9a86 e6432f a01a1c 440c14")
GREEN = hexes("ffffff d9f7dc 8fd6a0 4a9467 1d4436")
ICE = hexes("ffffff c8f4ff 75d4ff 3a86d8 1b2f74")
DUST = hexes("fff3d6 dfc79c b2956a 7b6347 3d3024")
rng = np.random.default_rng(7)
grain = rng.random((S, S))
streak = np.repeat(rng.random(S * 2), 2)[:S * 2]          # one value per radius: blade streaks
clump = rng.random((S // 4, S // 4)).repeat(4, 0).repeat(4, 1)


def blank():
    return np.full((S, S), -1)


def put(level, mask, tone):
    level[mask] = tone


def paint(level, ramp):
    out = np.zeros((S, S, 4), np.uint8)
    for i, c in enumerate(ramp):
        out[level == i] = (*c, 255)
    return out


def dots(level, cx, cy, count, spread, t, tone, seed, size=2, squash=1.0, gravity=0, start=0.0):
    r = np.random.default_rng(seed)
    for _ in range(count):
        a, d = r.uniform(0, 2 * np.pi), spread * r.uniform(.35, 1)
        k = 1 - (1 - t) ** 2
        x = cx + np.cos(a) * (start + d * k)
        y = cy + np.sin(a) * (start + d * k) * squash + gravity * t * t
        s = max(1, round(size * (1.2 - t)))
        if r.random() > t * .8:
            level[int(max(0, y)):int(max(0, y)) + s, int(max(0, x)):int(max(0, x)) + s] = tone + (r.random() < .4)


def crescent(f, ramp, r0=48, width=25, a0=-105, a1=62, cx=52, cy=64, squash=.86, rough=0.0):
    """The blade path: thick in the middle, brightest on the cutting edge, tail breaking into streaks."""
    head = [.34, .72, 1, 1, 1, 1, 1, 1][f]
    tail = [0, .02, .06, .20, .46, .68, .84, .95][f]
    burn = [0, 0, 0, .08, .30, .52, .72, .86][f]
    dx, dy = X - cx, (Y - cy) / squash
    rad, ang = np.hypot(dx, dy), np.degrees(np.arctan2(dy, dx))
    u = (ang - a0) / (a1 - a0)
    v = (u - tail) / max(head - tail, .01)
    inside = (v >= 0) & (v <= 1)
    thick = width * np.clip(np.sin(np.pi * np.clip(v, 0, 1) ** 1.35), 0, 1) ** .75 * (1 - .45 * burn)
    if rough:
        thick = thick * (1 - rough * (np.floor(u * 15) % 2))
    depth = (r0 - rad) / np.maximum(thick, .01)                  # 0 on the edge, 1 inside
    body = inside & (depth >= 0) & (depth <= 1) & (thick > .8)
    lines = streak[np.clip(rad.astype(int), 0, 2 * S - 1)]
    body &= ~((lines < burn + depth * .35) & (depth > .28)) & ~((clump < burn * .8) & (depth > .12))
    level = blank()
    rim = inside & (rad >= r0) & (rad < r0 + 1.6) & (thick > 3) & (f < 5)
    put(level, rim, 3)
    put(level, body, 3)
    put(level, body & (depth < .62), 2)
    put(level, body & (depth < .40), 1)
    put(level, body & (depth < .20 + .10 * (f < 4)), 0)
    if f >= 2:
        a = np.radians(a1 - 6)
        dots(level, cx + r0 * np.cos(a), cy + r0 * squash * np.sin(a), 9, 26, (f - 1) / 7, 1, 11, 3, gravity=8)
    return paint(level, ramp)


def rake(f, ramp):
    """Claws: three curved gashes that open one after another and close from the tail."""
    level = blank()
    for j in range(3):
        head = np.clip((f + 1.5 - j * .55) / 2.0, 0, 1)
        tail = np.clip((f - 3.0 - j * .35) / 3.6, 0, 1)
        if head <= tail:
            continue
        ox = -17 + j * 17
        s = np.linspace(tail, head, 160)
        px = 64 + ox + 25 - 50 * s - 9 * np.sin(np.pi * s)
        py = 64 - 36 + 72 * s + (1 - abs(j - 1)) * -4
        w = 6.6 * np.sin(np.pi * np.clip((s - tail) / (head - tail), 0, 1) ** .8) ** 1.25 * (1.15 if j == 1 else .85) * (head - tail) ** .7 - .6
        d = np.min(np.hypot(X[..., None] - px, Y[..., None] - py) - w, axis=2)
        d[(clump < (f - 3.4) * .2) & (d > -2)] = 9
        put(level, d < 1.4, 4)
        put(level, d < 0, 2)
        put(level, d < -1.5, 1)
        put(level, d < -2.8, 0)
    if f >= 2:
        dots(level, 56, 74, 14, 40, (f - 2) / 6, 2, 21, 3, gravity=16)
    return paint(level, ramp)


def bite(f, ramp):
    gap = [34, 20, 3, 3, 5, 9, 14, 20][f]
    level = blank()
    for sign in (-1, 1):
        for k in range(6):
            w, h = 7, 20 - abs(k - 2.5) * 3.2
            x0 = 64 + (k - 2.5) * 12 + (3 if sign > 0 else 0)
            root = 64 + sign * (gap + h - 2)
            y = (root - Y) * sign
            lim = w * (1 - y / h)
            m = (y >= 0) & (y <= h) & (abs(X - x0) <= lim)
            if f > 4:
                m &= clump > (f - 4) / 4
            put(level, m, 3)
            put(level, m & (abs(X - x0) <= lim - 2), 1)
            put(level, m & (X < x0) & (abs(X - x0) <= lim - 3), 0)
    if f >= 2:
        dots(level, 64, 64, 16, 44, (f - 2) / 6, 2, 31, 3, gravity=14)
    return paint(level, ramp)


def thrust(f, ramp):
    """Spear and lance: a needle that overshoots, then splits lengthwise."""
    tip = [52, 88, 116, 120, 122, 124, 125, 126][f]
    tail = [8, 14, 24, 44, 66, 84, 100, 114][f]
    v = (X - tail) / (tip - tail)
    w = np.where((v >= 0) & (v <= 1), 11 * np.sin(np.pi * np.clip(v, 0, 1) ** 2.4) ** .8, 0) * (1 - f * .07)
    d = abs(Y - 64) / np.maximum(w, .01)
    body = (w > .7) & (d <= 1)
    if f > 2:
        body &= ~((streak[(abs(Y - 64) * 2).astype(int)] < (f - 2) * .17) & (d > .2))
    level = blank()
    put(level, body, 3)
    put(level, body & (d < .7), 2)
    put(level, body & (d < .45), 1)
    put(level, body & (d < .24), 0)
    for sign in (-1, 1):                                   # pressure lines beside the point
        yy = 64 + sign * (13 + f * 2.2)
        m = (abs(Y - yy) < 1) & (X > tail + 18) & (X < tip - 16 - f * 2) & (f > 0) & (f < 6)
        put(level, m, 2)
    if 1 < f < 6:                                          # pierce ring
        ring = abs(np.hypot((X - 108) * 2.3, Y - 64) - (10 + f * 5)) < 2.2
        put(level, ring & (grain > (f - 2) * .22), 1)
    return paint(level, ramp)


def smash(f, ramp):
    """Clubs and hammers: star flash, flat ground ring, thrown rubble."""
    t = f / 7
    level = blank()
    gx, gy = 64, 92
    ring = 10 + 50 * (1 - (1 - t) ** 2.2)
    d = np.hypot(X - gx, (Y - gy) * 2.7)
    band = (d < ring) & (d > ring - 17 * (1 - t))
    put(level, band & (clump > t * .75), 2)
    put(level, band & (d > ring - 8 * (1 - t) - 1) & (clump > t), 1)
    if f < 5:
        a = np.arctan2(Y - 72, X - 64)
        r = np.hypot(X - 64, Y - 72)
        spike = (12 + 46 * abs(np.cos(a * 2.5 + .3)) ** 26 + 20 * abs(np.cos(a * 2.5 + .3 + np.pi / 2)) ** 22) * [.8, 1.15, 1.05, .6, .3][f]
        put(level, r < spike, 1)
        put(level, r < spike * .82, 0)
    r = np.random.default_rng(41)
    for _ in range(15):
        a = r.uniform(-np.pi, 0)
        x = gx + np.cos(a) * 58 * t * r.uniform(.4, 1.1)
        y = gy + np.sin(a) * 70 * r.uniform(.4, 1) * np.sin(np.pi * min(1, t * 1.05)) * .8
        s = r.integers(2, 6)
        if t < .95:
            level[int(y):int(y) + s, int(x):int(x) + s] = 4
            level[int(y):int(y) + s - 1, int(x):int(x) + s - 1] = 3
    return paint(level, ramp)


def spark(f, ramp, rays=11, seed=3, reach=50, core=1.0):
    """Contact burst: hard flash first, long uneven needles, then crumbs."""
    t = f / 7
    level = blank()
    dx, dy = X - 64, Y - 64
    r = np.random.default_rng(seed)
    for k in range(rays):
        a = 2 * np.pi * (k + r.uniform(-.3, .3)) / rays
        far = reach * r.uniform(.5, 1.05) * (1 - (1 - min(1, t * 1.5 + .25)) ** 2)
        near = far * np.clip(t * 1.5 - .15, 0, .95)
        along = dx * np.cos(a) + dy * np.sin(a)
        off = abs(-dx * np.sin(a) + dy * np.cos(a))
        v = (along - near) / max(far - near, .1)
        w = 3.6 * (1 - t) * np.sin(np.pi * np.clip(v, 0, 1) ** .6)
        m = (v > 0) & (v < 1) & (off < w)
        put(level, m, 2)
        put(level, m & (off < w * .62), 1)
        put(level, m & (off < w * .34), 0)
    if f < 4:                                              # four-point glare held during hit stop
        q = [1.0, .8, .5, .25][f] * core
        ax, ay = abs(dx * .94 + dy * .34), abs(-dx * .34 + dy * .94)
        glare = lambda k: (ax / (54 * q * k)) ** .4 + (ay / (40 * q * k)) ** .4 < 1
        put(level, glare(1), 2)
        put(level, glare(.82), 1)
        put(level, glare(.62), 0)
    dots(level, 64, 64, 12, reach * .9, t, 2, seed + 50, 3, gravity=18)
    return paint(level, ramp)


def clang(f, ramp):
    """Blocked: an arc of shield light with sparks thrown back at the attacker (left)."""
    t = f / 7
    level = blank()
    rad = np.hypot(X - 82, Y - 64)
    ang = np.degrees(np.arctan2(Y - 64, -(X - 82)))
    ring = 30 + 9 * t
    m = (abs(ang) < 74 - 14 * t) & (abs(rad - ring) < 5.5 * (1 - t) + .5) & (clump > t * .9)
    put(level, m, 3)
    put(level, m & (abs(rad - ring) < 3.4 * (1 - t)), 1)
    put(level, m & (abs(rad - ring) < 1.6 * (1 - t)), 0)
    r = np.random.default_rng(9)
    for _ in range(10):
        a = np.pi + r.uniform(-1.1, 1.1)
        far = 44 * r.uniform(.5, 1.1) * (1 - (1 - min(1, t + .2)) ** 2)
        for q in np.linspace(max(0, far - 11 * (1 - t)), far, 14):
            x, y = int(52 + np.cos(a) * q), int(64 + np.sin(a) * q + 20 * t * t)
            if 0 <= x < S - 1 and t < .9:
                level[y:y + 2, x:x + 2] = 1
    return paint(level, ramp)


def fall(f, ramp):
    """Body hits the ground: low dust rolls out on both sides."""
    t = f / 7
    level = blank()
    r = np.random.default_rng(77)
    for k in range(18):
        side = -1 if k % 2 else 1
        x = 64 + side * (6 + 46 * r.uniform(.3, 1) * (1 - (1 - t) ** 2))
        y = 100 - r.uniform(0, 11) * (.4 + t) * 1.6
        q = (4 + 7 * r.random()) * np.sin(np.pi * min(1, .25 + t * .75))
        d = np.hypot(X - x, (Y - y) * 1.35)
        m = (d < q) & (clump > t * .85 - .1)
        put(level, m, 3)
        put(level, m & (d < q * .72) & (Y < y + 1), 2)
        put(level, m & (d < q * .40) & (Y < y), 1)
    return paint(level, ramp)


def nova(f, ramp):
    t = f / 7
    level = blank()
    dx, dy = X - 64, Y - 64
    rad, a = np.hypot(dx, dy), np.arctan2(dy, dx)
    ring = 12 + 42 * (1 - (1 - t) ** 2)
    wob = ring + 4 * np.sin(a * 7 + f)
    m = (abs(rad - wob) < 7 * (1 - t) + .4) & (clump > t)
    put(level, m, 3)
    put(level, m & (abs(rad - wob) < 4 * (1 - t)), 2)
    put(level, m & (abs(rad - wob) < 2 * (1 - t)), 0)
    star = (abs(dx) * abs(dy) < 60 * (1 - t) ** 2) & (rad < 40 * (1 - t) + 4)
    put(level, star, 1)
    put(level, star & (abs(dx) * abs(dy) < 20 * (1 - t) ** 2), 0)
    dots(level, 64, 64, 14, 52, t, 1, 88, 3)
    return paint(level, ramp)


ROWS = [
    lambda f: crescent(f, STEEL), lambda f: crescent(f, GOLD, 52, 28), lambda f: crescent(f, FIRE, 50, 27),
    lambda f: crescent(f, RUST, 45, 21, rough=.3),
    lambda f: crescent(f, BLOOD, 57, 34, -122, 72, 50, 66), lambda f: rake(f, BLOOD), lambda f: bite(f, RUST),
    lambda f: thrust(f, STEEL), lambda f: thrust(f, GREEN), lambda f: smash(f, DUST),
    lambda f: spark(f, GOLD), lambda f: spark(f, BLOOD, 13, 5, 50, .7), lambda f: clang(f, ICE),
    lambda f: fall(f, DUST), lambda f: nova(f, ICE),
]
if __name__ == '__main__':
    sheet = np.zeros((S * len(ROWS), S * N, 4), np.uint8)
    for j, row in enumerate(ROWS):
        for f in range(N):
            sheet[j * S:(j + 1) * S, f * S:(f + 1) * S] = row(f)
    Image.fromarray(sheet).save(Path(__file__).parent / 'game' / 'strikes.png')
    print(sheet.shape)
