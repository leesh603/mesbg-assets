#!/usr/bin/env python3
"""Hex tile stamps for game/floor.gd: fill, then outlines 1, 1.5, 2 and 3 px wide, drawn at four times board size."""
from math import cos, sin, pi, sqrt
from PIL import Image, ImageDraw
S, W, H, SS = 4, 74, 64, 4
out = Image.new('RGBA', (W * S * 5, H * S), (255, 255, 255, 0))
pts = [(66 / sqrt(3) * cos(pi / 6 + j * pi / 3), 28 * sin(pi / 6 + j * pi / 3)) for j in range(6)]
k = S * SS
p = [((x + W / 2) * k, (y + H / 2) * k) for x, y in pts]
for i, w in enumerate([0, 1, 1.5, 2, 3]):
    m = Image.new('L', (W * k, H * k), 0)
    d = ImageDraw.Draw(m)
    if w == 0:
        d.polygon(p, fill=255)
    else:
        d.line(p + p[:2], fill=255, width=int(w * k), joint='curve')
    m = m.resize((W * S, H * S), Image.BOX)
    white = Image.new('RGBA', m.size, (255, 255, 255, 255))
    white.putalpha(m)
    out.paste(white, (i * W * S, 0))
out.save('game/stamps.png')
