#!/usr/bin/env python3
"""Things that stand on the field, seen from the front and a little above like the fighters: python3 last-band/props.py
props.png: 96x112 cells, tile centre at (48,86): beacon, orc camp, cage, scout post, cart, barricade, stakes."""
import math
import numpy as np
from PIL import Image
from pathlib import Path
W, H, CX, CY = 96, 112, 48, 86
Y, X = np.mgrid[0:H, 0:W] + .5
GAME = Path(__file__).parent / 'game'
RIM = (13, 12, 16)
def hexes(s): return [tuple(int(c[i:i + 2], 16) for i in (0, 2, 4)) for c in s.split()]
WOOD = hexes("1f130d 38231a 553622 76502f 9b6f41 c0935a dcb679")
DARK = hexes("150f0d 261a15 39281e 50392a 6b4e38 87664a a3825f")
IRON = hexes("15171d 272b35 3d4452 596274 7c879b a3aebf d2d9e2")
STONE = hexes("1c1f22 32373a 4a5152 666e6b 858c84 a5aa9d c6c8b8")
HIDE = hexes("20130f 3a231a 573627 764c33 946544 b28259 cda578")
RED = hexes("260a0c 4a1114 721a1b 9c2923 c44632 e27350 f2a37c")
BONE = hexes("3a3027 63543f 8f7c5c b5a27c d3c4a0 ebe0c4 fbf6e6")
SACK = hexes("2c2114 4a3820 6d5530 917444 b3955d d0b680 e6d3a6")
MOSS = hexes("141c10 24321a 384c24 527032 739244 9ab35c c0cf80")
BLUE = hexes("0c1622 162a3e 22435e 336485 4f8aa8 7db3c8 b5dbe2")
FIRE = hexes("5a1206 a82a08 e05a10 f98f1c ffc03c ffe67a fffbd0")
NIGHT = hexes("08070a 0f0d11 17141a 201c22 2a252b 353036 423c42")
ROPE = hexes("3b2a16 5e4523 86683a ad8b55 cfae76 e8d09c f6e8c4")

class Cel:
    def __init__(self, seed=1):
        self.c = np.zeros((H, W, 3), np.uint8); self.a = np.zeros((H, W), bool)
        r = np.random.default_rng(seed); self.r = r
        self.n = r.random((H, W)); g = r.random((H // 4 + 2, W // 4 + 2)); self.soft = np.kron(g, np.ones((4, 4)))[:H, :W]
    def put(self, m, tone, ramp, rim=True):
        if rim: self.rim(m)
        t = np.clip(np.round(np.broadcast_to(tone, (H, W)) + (self.n - .5) * .55 + (self.soft - .5) * .5), 0, len(ramp) - 1).astype(int)
        self.c[m] = np.array(ramp, np.uint8)[t[m]]; self.a |= m
    def rim(self, m, colour=RIM):
        p = np.pad(m, 1); e = (p[:-2, 1:-1] | p[2:, 1:-1] | p[1:-1, :-2] | p[1:-1, 2:]) & ~m
        self.c[e] = colour; self.a |= e
    def shade(self, m, by):
        self.c[m & self.a] = (self.c[m & self.a] * by).astype(np.uint8)
    # a round beam from p to q; w at each end; lit from the upper left
    def beam(self, p, q, w0, w1, ramp, base=3.2, tip=0, rim=True, ends=True):
        (x0, y0), (x1, y1) = p, q; dx, dy = x1 - x0, y1 - y0; L = math.hypot(dx, dy); ux, uy = dx / L, dy / L
        t = (X - x0) * ux + (Y - y0) * uy; s = -(X - x0) * uy + (Y - y0) * ux
        w = (w0 + (w1 - w0) * np.clip(t / L, 0, 1)) / 2
        if tip: w = np.where(t > L - tip, w * np.clip((L - t) / tip, 0, 1), w)
        m = (t >= 0) & (t <= L) & (abs(s) <= w)
        k = np.clip(s / np.maximum(w, .5), -1, 1); side = -uy * .5 + ux * -.75 # which flank faces the light
        lit = k * (1 if (-uy * -.55 + ux * -.8) > 0 else -1)
        grain = np.sin(s * 2.6 + np.floor(t / 9) * 1.7) * .35
        self.put(m, base + lit * 1.5 - (abs(k) > .8) * .3 + grain, ramp, rim)
        if tip: self.put(m & (t > L - tip) , base + 1.5 + lit * 1.2, ramp, False)
        return m
    def poly(self, pts):
        m = np.zeros((H, W), bool); n = len(pts); j = n - 1
        for i in range(n):
            (xi, yi), (xj, yj) = pts[i], pts[j]
            if yi != yj: m ^= ((yi > Y) != (yj > Y)) & (X < (xj - xi) * (Y - yi) / (yj - yi) + xi)
            j = i
        return m
    def disc(self, x, y, rx, ry=None): return ((X - x) / rx) ** 2 + ((Y - y) / (ry or rx)) ** 2 <= 1
    def ball(self, x, y, rx, ry, ramp, base=3.0, k=2.0, rim=True):
        m = self.disc(x, y, rx, ry); self.put(m, base - (X - x) / rx * k * .55 - (Y - y) / ry * k * .75, ramp, rim); return m
    def rock(self, x, y, rx, ry, ramp=STONE, base=3.0):
        a = np.arctan2((Y - y) / ry, (X - x) / rx); q = self.r.uniform(0, 6)
        m = ((X - x) / rx) ** 2 + ((Y - y) / ry) ** 2 < 1 + .16 * np.sin(a * 5 + q)
        face = np.floor((a + q) * 1.4) % 2
        self.put(m, base - (X - x) / rx * 1.1 - (Y - y) / ry * 1.6 + face * .8 - .3, ramp)
    def tuft(self, x, y, n=5, h=7, ramp=MOSS):
        for i in range(n):
            u = (i - (n - 1) / 2); self.beam((x + u * 1.6, y), (x + u * 2.7 + self.r.uniform(-1, 1), y - h * self.r.uniform(.6, 1)), 2.2, .9, ramp, 3.4 + self.r.uniform(-.8, .8), rim=False)
    def flame(self, x, y, w, h, seed=0):
        for k, (sw, sh, lift, tone) in enumerate([(1, 1, 0, 1.4), (.78, .80, -1, 2.7), (.54, .58, -2, 4.1), (.30, .36, -2, 5.6)]):
            m = np.zeros((H, W), bool)
            for dx, hh, ww in ((-.30, .66, .42), (0, 1, .55), (.30, .74, .40), (.12, .5, .5)):
                t = np.clip((y + lift - Y) / (h * sh * hh), 0, 1); wob = np.sin(t * 5 + seed + dx * 9) * w * .07 * t
                half = w * sw * ww * .5 * np.sqrt(np.clip(1 - t, 0, 1)) * (1 + .5 * np.sin(np.pi * t))
                m |= (abs(X - x - dx * w * sw - wob) < half) & (Y <= y + lift) & (t < 1)
            self.put(m, tone, FIRE, k == 0)
    def image(self): return Image.fromarray(np.dstack([self.c, self.a * 255]).astype(np.uint8))

def ground(c, rx, ry=8, y=None): # trodden earth and grass under a thing
    pass

def stake(c, x, y, top, lean=0, w=5.5, ramp=WOOD, base=3.1): c.beam((x, y), (x + lean, top), w, w * .85, ramp, base, tip=9)

def beacon():
    c = Cel(3)
    # stepped plinth, front faces with a lit top edge
    for x0, x1, y0, y1 in ((22, 74, 92, 104), (28, 68, 79, 92), (34, 62, 68, 79)):
        top = (X > x0 + 2) & (X < x1 - 2) & (Y > y0 - 5) & (Y <= y0); c.put(top, 4.9, STONE)
        m = (X > x0) & (X < x1) & (Y > y0) & (Y < y1); c.rim(m)
        row = np.floor((Y - y0) / 6); br = np.floor((X + row % 2 * 6) / 12)
        tone = 3.3 + np.sin(br * 12.9 + row * 7.7 + y0) * .6 - (X - 48) / (x1 - x0) * 1.6
        c.put(m, np.where((((Y - y0) % 6) < 1) | (((X + row % 2 * 6) % 12) < 1), .9, tone), STONE, False)
    for x in (38, 58): c.beam((x, 68), (x + (3 if x < 48 else -3), 54), 4, 4, IRON, 2.6)
    # iron bowl
    bowl = c.poly([(28, 45), (68, 45), (62, 58), (54, 63), (42, 63), (34, 58)])
    c.flame(48, 50, 36, 42, 1)
    c.put(bowl, 2.9 - (X - 48) / 20 * 1.5 - (Y - 52) / 9 * .9, IRON)
    c.put((X > 26) & (X < 70) & (Y > 43) & (Y < 48), 4.2 - (X - 48) / 22 * 1.3, IRON)
    for x in (32, 40, 48, 56, 64): c.put((abs(X - x) < 1.2) & (Y > 44) & (Y < 47), 6, IRON, False)
    for x, y, r in ((20, 104, 5), (77, 103, 4.5), (70, 107, 3.5)): c.rock(x, y, r + 1, r * .8)
    c.tuft(27, 107, 5, 6); c.tuft(63, 107, 4, 5)
    return c

def camp():
    c = Cel(5)
    for x, y, t, l in ((9, 96, 72, -3), (17, 100, 74, -1), (87, 96, 72, 3), (79, 100, 75, 2)): stake(c, x, y, t, l, 5, DARK, 3)
    for dx in (-13, -5, 6, 14): c.beam((48 + dx * -.2, 40), (48 + dx, 14 + abs(dx) * .35), 3.6, 2.6, DARK, 3.4)
    tent = c.poly([(44, 29), (52, 29), (60, 48), (71, 76), (80, 101), (64, 104), (48, 105), (32, 104), (16, 101), (25, 76), (36, 48)])
    a = (X - 48) / np.maximum(Y - 20, 4); seam = np.floor((a + .5) * 9)
    fold = np.sin((a + .5) * 9 * math.tau) * .7
    c.put(tent, 3.1 - a * 3.0 + fold * .6 + np.sin(seam * 9.1) * .5 - (Y > 95) * .8, HIDE)
    line = tent & (abs((((a + .5) * 9) % 1) - .02) < .06); c.put(line, .8, HIDE, False)
    for x, y, w, h, s in ((32, 78, 9, 8, .7), (63, 62, 8, 7, -1.0), (68, 90, 9, 7, -.9), (39, 55, 6, 6, 1)):
        m = (abs(X - x) < w / 2) & (abs(Y - y) < h / 2) & tent; c.rim(m & tent, (40, 24, 18)); c.put(m, 3.3 + s, HIDE, False)
        for k in range(-3, 4, 2): c.put((abs(X - x - k) < .6) & (abs(Y - y + h / 2) < 1.6), 5.4, ROPE, False)
    # the mouth, and flaps drawn back
    c.put(c.poly([(48, 57), (62, 104), (34, 104)]), .8 + (Y - 57) / 60, NIGHT)
    c.put(c.poly([(48, 56), (42, 84), (31, 104), (38, 82)]), 4.4, HIDE); c.put(c.poly([(48, 56), (54, 84), (66, 104), (58, 82)]), 2.2, HIDE)
    c.put(c.disc(43, 88, 1.5, 1.1), 4.6, FIRE, False); c.put(c.disc(48, 88, 1.5, 1.1), 4.6, FIRE, False) # something looks out
    # horned skull over it
    for s in (-1, 1):
        c.beam((48 + s * 5, 47), (48 + s * 13, 44), 4, 3, BONE, 3.6); c.beam((48 + s * 13, 45), (48 + s * 16, 37), 3, 1.4, BONE, 4)
    c.ball(48, 48, 7, 6, BONE, 4.2); c.put(c.poly([(43, 51), (53, 51), (51, 59), (45, 59)]), 4 - (X - 48) * .15, BONE)
    for x in (45, 51): c.put(c.disc(x, 49, 1.9, 1.7), 0, NIGHT, False)
    c.put(c.disc(48, 53, 1, 1.4), 0, NIGHT, False)
    # daubed claw mark and stakes in front
    for k in range(3): c.beam((26 + k * 4, 84 + k), (22 + k * 4, 94 + k), 1.8, 1.0, RED, 3.6, rim=False)
    for x, y, t, l in ((12, 108, 88, -2), (24, 110, 92, -1), (72, 110, 92, 1), (84, 108, 88, 2)): stake(c, x, y, t, l, 5, WOOD, 3)
    c.ball(65, 107, 4, 3.4, BONE, 4); c.put(c.disc(66, 107, 1, 1), 0, NIGHT, False); c.beam((52, 109), (60, 107), 2, 2, BONE, 4)
    return c

def cage():
    c = Cel(7)
    # inside: gloom, straw and somebody who waits
    c.put((X > 18) & (X < 78) & (Y > 36) & (Y < 102), 1.3 + (Y - 36) / 60, NIGHT)
    c.put((X > 19) & (X < 77) & (Y > 93) & (Y < 102), 2.6 + np.sin(X * 2.1 + Y * 3) * .9, SACK, False)
    c.put(c.poly([(35, 97), (37, 76), (43, 64), (53, 64), (60, 76), (63, 97)]), 2.8 - (X - 48) / 9, BLUE)
    c.ball(48, 62, 8, 9, BLUE, 3.0); c.put(c.disc(50, 64, 4.4, 5), 3.6 - (X - 50) / 3, HIDE, False); c.put(c.disc(50, 58, 5.4, 3), 1.2, BLUE, False)
    c.beam((40, 84), (53, 88), 5, 4, HIDE, 3.6); c.beam((57, 80), (49, 88), 5, 4, BLUE, 2.6)
    # roof seen a little from above, floor beam, corner posts, bars
    top = c.poly([(20, 28), (76, 28), (82, 38), (14, 38)]); plank = np.floor((X - 14) / 8)
    c.put(top, 4.3 + np.sin(plank * 5.1) * .5 - (((X - 14) % 8) < 1) * 2, DARK)
    for x in (27, 34.5, 42, 54, 61.5, 69): c.beam((x, 46), (x, 98), 3.6, 3.6, IRON, 3.0)
    c.put((X > 17) & (X < 79) & (Y > 67) & (Y < 71), 3.2 - (Y > 69) * 1.3, IRON)
    for x in (14, 82): c.beam((x, 36), (x, 104), 7.5, 7.5, WOOD, 3.1)
    for y, h in ((38, 9), (97, 9)):
        m = (X > 11) & (X < 85) & (Y > y) & (Y < y + h); c.put(m, 3.6 - (Y - y) / h * 1.8 + np.sin(X * .7 + y) * .35, WOOD)
    for x in (16, 80):
        for y in (42, 101): c.put((abs(X - x) < 5) & (abs(Y - y) < 3.6), 3.4 - (Y > y) * .8, IRON); c.put(c.disc(x, y, 1.2), 6, IRON, False)
    c.put((X > 43) & (X < 53) & (Y > 72) & (Y < 83), 3.8 - (X - 48) / 6, IRON); c.put(c.disc(48, 76, 1.7), 0, NIGHT, False); c.put((abs(X - 48) < .9) & (Y > 76) & (Y < 80), 0, NIGHT, False)
    c.tuft(10, 107, 5, 7); c.tuft(86, 107, 5, 6); c.rock(76, 107, 5, 3.6)
    return c

def post():
    c = Cel(9)
    c.beam((44, 104), (44, 12), 5.5, 4.4, WOOD, 3.1); c.ball(44, 11, 3.6, 3.6, IRON, 4)
    # a long pennant in the wind
    wave = np.sin((X - 46) / 7.5) * 2.4; fly = (X > 46) & (X < 86) & (Y > 17 + wave + (X - 46) * .06) & (Y < 37 + wave - (X - 46) * .06) & ~((X > 74) & (abs(Y - 27 - wave) < (X - 74) * .42))
    c.put(fly, 3.4 + np.cos((X - 46) / 7.5) * 1.3 - (Y - 27) / 14, RED); c.put(fly & (abs(Y - 27 - wave) < 1.8), 5.0, BONE, False)
    # arm with a lantern
    c.beam((44, 48), (20, 44), 4, 3.4, WOOD, 3.2); c.beam((42, 58), (30, 47), 3, 2.6, WOOD, 2.8); c.beam((22, 45), (22, 52), 1.6, 1.6, IRON, 3)
    c.put((X > 16) & (X < 28) & (Y > 53) & (Y < 69), 5.2 - abs(X - 22) / 3.2 - abs(Y - 61) / 7, FIRE); 
    for x in (16.5, 22, 27.5): c.put((abs(X - x) < 1) & (Y > 52) & (Y < 70), 2.4, IRON, False)
    c.put(c.poly([(14, 54), (30, 54), (25, 49), (19, 49)]), 3.4 - (X - 22) / 7, IRON); c.put((X > 14) & (X < 30) & (Y > 68) & (Y < 72), 2.8, IRON)
    # way boards
    for y, x0, x1, s in ((62, 34, 74, 1), (75, 26, 62, -1)):
        tipx = (x1 + 6, y) if s > 0 else (x0 - 6, y); b = [(x0, y - 5), (x1, y - 5), tipx, (x1, y + 5), (x0, y + 5)] if s > 0 else [(x1, y - 5), (x0, y - 5), tipx, (x0, y + 5), (x1, y + 5)]
        c.put(c.poly(b), 4.2 - (Y - y) * .18 + np.sin(X * .5 + y) * .4, WOOD)
        for k in range(4): c.beam((x0 + 8 + k * 6, y - 2.5), (x0 + 7 + k * 6 + (k % 2) * 3, y + 2.5), 1.3, 1.3, WOOD, .6, rim=False)
    for x, y, r in ((33, 104, 7), (55, 104, 8), (44, 107, 7), (64, 107, 5), (25, 107, 4.5)): c.rock(x, y, r, r * .72)
    c.tuft(72, 108, 5, 7); c.tuft(18, 108, 4, 6)
    return c

def wheel(c, x, y, r, back=False):
    b = -1.2 if back else 0
    ring = c.disc(x, y, r) & ~c.disc(x, y, r - 4.6); c.put(ring, 3.4 + b - (X - x) / r * .9 - (Y - y) / r * 1.1, WOOD)
    c.rim(c.disc(x, y, r - 4.6) & ~c.disc(x, y, r - 6), RIM) if False else None
    tyre = c.disc(x, y, r) & ~c.disc(x, y, r - 1.7); c.put(tyre, 3.8 + b - (X - x) / r - (Y - y) / r, IRON, False)
    for k in range(8):
        a = k * math.pi / 4 + .2; c.beam((x + 3 * math.cos(a), y + 3 * math.sin(a)), (x + (r - 4) * math.cos(a), y + (r - 4) * math.sin(a)), 2.8, 2.4, WOOD, 3.2 + b, rim=True)
    c.ball(x, y, 4, 4, IRON, 3.4 + b)

def cart():
    c = Cel(11)
    wheel(c, 63, 88, 15, True)
    c.beam((66, 84), (94, 92), 4.2, 3.4, WOOD, 3.4); c.beam((66, 80), (93, 85), 3.6, 3, WOOD, 2.4)
    # the load: sacks, a barrel, a rolled tent
    c.put((X > 48) & (X < 66) & (Y > 40) & (Y < 66), 3.6 - abs(X - 55) / 5, WOOD)
    for y in (45, 58): c.put((X > 47.5) & (X < 66.5) & (Y > y) & (Y < y + 3), 3.6 - abs(X - 55) / 5, IRON, False)
    c.put(c.disc(57, 40, 9, 3), 4.6, WOOD)
    c.ball(22, 56, 12, 11, SACK, 3.4); c.ball(40, 53, 11, 12, SACK, 3.6); c.ball(31, 46, 10, 9, SACK, 3.9)
    for x, y in ((31, 37), (40, 41)): c.beam((x, y + 2), (x + 1, y - 3), 4, 6, SACK, 4.4); c.put((abs(X - x) < 3.4) & (abs(Y - y - 2) < 1.2), 1.4, ROPE, False)
    c.beam((10, 64), (68, 60), 9, 9, MOSS, 3.4)
    for x in (24, 50): c.put((abs(X - x) < 1.5) & (abs(Y - 62.5 + (X - 39) * .07) < 5), 4.6, ROPE, False)
    # bed
    bed = c.poly([(6, 64), (74, 64), (70, 84), (11, 84)]); pl = np.floor((Y - 64) / 6.6)
    c.put(bed, 3.5 + np.sin(pl * 4 + 1) * .5 - (((Y - 64) % 6.6) < 1) * 2.4 - (X - 40) / 60, WOOD)
    for x in (12, 40, 67): c.beam((x, 61), (x + (40 - x) * .03, 86), 5, 5, WOOD, 3.6)
    c.put((X > 5) & (X < 75) & (Y > 62) & (Y < 65.5), 4.8, WOOD)
    wheel(c, 27, 90, 17)
    c.tuft(48, 109, 5, 6); c.tuft(82, 107, 4, 6); c.rock(68, 108, 4, 3)
    return c

def lash(c, x, y, r=4):
    m = c.disc(x, y, r, r * .9); c.put(m, 3.2 + np.sin((X + Y) * 1.9) * 1.4 - (X - x) / r * .6, ROPE)

def barricade():
    c = Cel(13)
    for x in (16, 48, 80): c.beam((x + 11, 104), (x - 9, 60), 6.4, 5.4, DARK, 2.8, tip=10)
    c.beam((4, 84), (92, 80), 8.5, 8, WOOD, 3.2)
    for x in (16, 48, 80): c.beam((x - 11, 106), (x + 9, 57), 7, 6, WOOD, 3.4, tip=11); lash(c, x, 82, 5.5)
    for x in (32, 64): c.beam((x, 106), (x + (2 if x < 48 else -2), 66), 6, 5, WOOD, 2.9, tip=10); lash(c, x + .5, 83, 4.4)
    c.tuft(8, 108, 5, 7); c.tuft(40, 109, 4, 5); c.tuft(88, 108, 5, 6); c.rock(24, 108, 5, 3.4); c.rock(72, 108, 4.4, 3.2)
    return c

def stakes():
    c = Cel(15)
    for x, y, t, l in ((22, 92, 66, 5), (38, 91, 63, 5), (54, 91, 64, 5), (70, 92, 67, 5)): stake(c, x, y, t, l, 5.5, DARK, 2.8)
    for x, y, t, l in ((14, 104, 74, 7), (31, 105, 71, 7), (48, 105, 70, 7), (65, 105, 72, 7), (80, 104, 76, 6)): stake(c, x, y, t, l, 6.4, WOOD, 3.3)
    for x in (14, 31, 48, 65, 80): c.ball(x, 106, 6, 3, DARK, 3.4)
    c.tuft(24, 108, 4, 5); c.tuft(57, 108, 4, 5); c.tuft(88, 107, 4, 6)
    return c

def main():
    all_ = [beacon(), camp(), cage(), post(), cart(), barricade(), stakes()]
    out = Image.new('RGBA', (W * len(all_), H))
    for i, c in enumerate(all_): out.paste(c.image(), (i * W, 0))
    out.save(GAME / 'props.png'); return out

if __name__ == '__main__':
    out = main(); b = Image.new('RGBA', out.size, (52, 66, 48, 255)); t = Image.open(GAME / 'terrain.png').convert('RGBA').crop((0, 112, 384, 336)); b.alpha_composite(out)
    s = Image.new('RGB', (out.width * 2, out.height * 2 + 450), (52, 66, 48)); s.paste(b.convert('RGB').resize((out.width * 2, out.height * 2), 0), (0, 0)); q = t.resize((768, 448), 0); s.paste(q, (0, out.height * 2), q); s.save('/tmp/props.png')
