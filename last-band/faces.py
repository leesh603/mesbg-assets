#!/usr/bin/env python3
"""The portraits of the turn strip, the unit card and the report. game/faces.json holds the head of every resting
sprite, roster id -> [x, y, size] inside the 160x120 cell; game/heads.png is the atlas cut from it.
Input: a sheet of all idle cells (17 per row) and its index, both written to /tmp by dump-idle.gd.
    python3 faces.py /tmp/idle.png /tmp/idle.json game/faces.json game/heads.png [id] [id=x,y,size]"""
import json, os, sys
import numpy as np
from PIL import Image

def opened(m, w, h):
    # Erosion then dilation: spears, bows and banner poles fall away, heads and bodies stay.
    s = np.pad(m.astype(int), ((1, 0), (1, 0))).cumsum(0).cumsum(1)
    H, W = m.shape
    full = np.zeros_like(m)
    ok = (s[h:, w:] - s[:-h, w:] - s[h:, :-w] + s[:-h, :-w]) >= w * h * .92
    for y, x in zip(*np.nonzero(ok)):
        full[y:y + h, x:x + w] = True
    return full & m

def head(cell, tall, kit, mounted, heavy):
    m = cell[..., 3] > 120
    beast = kit in ('eagle', 'wyvern', 'spider', 'wolf')
    o = opened(m, 9, 9)
    if o.sum() < 60:
        o = opened(m, 5, 5)
    if o.sum() < 30:
        o = m
    ys, xs = np.nonzero(o)
    if beast or (heavy and tall > 85 and not mounted):
        # A creature is its whole body.
        x0, x1, y0, y1 = xs.min(), xs.max(), ys.min(), ys.max()
        size = int(min(110, max(x1 - x0, y1 - y0) * .86))
        return int((x0 + x1) / 2 - size / 2), int(y0 - 2), size
    # A head is a solid lump about fifteen pixels wide with shoulders under it.
    # Raised weapons, banners and lance tips have nothing but a pole or an arm below.
    size = 46 if mounted else (int(tall * .62) if heavy else (30 if tall < 62 else 36))
    r = 6 if size < 34 else 7
    fill = np.pad(m.astype(int), ((1, 0), (1, 0))).cumsum(0).cumsum(1)
    def share(x0, y0, x1, y1):
        x0, y0, x1, y1 = max(0, x0), max(0, y0), min(160, x1), min(120, y1)
        return (fill[y1, x1] - fill[y0, x1] - fill[y1, x0] + fill[y0, x0]) / max(1, (x1 - x0) * (y1 - y0))
    best = None
    for y in range(4, 92):
        for x in range(44, 117):
            if share(x - r, y, x + r, y + 2 * r) < .93:
                continue
            chest = share(x - 11, y + 17, x + 11, y + 32)
            wide = share(x - 16, y + 18, x + 16, y + 28)
            if chest < .84 or wide < .62:
                continue
            score = y + abs(x - 80) * .28 - 6 * share(x - r, y, x + r, y + 2 * r)
            if best is None or score < best[0]:
                best = (score, x, y)
        if best and y > best[2] + 9:
            break
    if best is None:
        ys, xs = np.nonzero(o)
        y0 = ys.min()
        best = (0, int(np.median(xs[ys < y0 + 13])), y0 + 4)
    _, cx, y0 = best
    while y0 > 1 and share(cx - 4, y0 - 1, cx + 4, y0) > .5:
        y0 -= 1
    return int(round(cx - size / 2)), int(y0 - 3), size

def tight(x, y, size):
    # Head and collar only: the turn strip and the unit card are small.
    return [round(x + size / 2) - 15, y + 2, 30]

CELL = 60

def bake(im, index, res, out):
    """One small atlas in the pack, so a portrait never waits for a sheet and never shows an older one.
    Cut from the double-size drawings where they exist."""
    rows = [(i, e[0]) for i, e in enumerate(index) if i >= e[5]]
    atlas = Image.new('RGBA', (CELL * 26, CELL * -(-len(rows) // 26)))
    for k, (i, uid) in enumerate(rows):
        x, y, s = res[uid]
        fine = os.path.join(os.path.dirname(out), 'details', uid + '.png')
        if os.path.exists(fine):
            cell, z = Image.open(fine).convert('RGBA').crop((0, 0, 320, 240)), 2
        else:
            cell, z = im.crop((i % 17 * 160, i // 17 * 120, i % 17 * 160 + 160, i // 17 * 120 + 120)), 1
        part = Image.new('RGBA', (s * z, s * z))
        part.paste(cell, (-x * z, -y * z))
        if s * z != CELL:
            part = part.resize((CELL, CELL), Image.NEAREST if CELL % (s * z) == 0 else Image.LANCZOS)
            solid = part.getchannel('A').point(lambda a: 255 * (a > 120))
            part = part.convert('RGB').quantize(40, dither=Image.Dither.NONE).convert('RGBA')
            part.putalpha(solid)
        atlas.paste(part, (k % 26 * CELL, k // 26 * CELL))
    atlas.save(out)

def main(sheet, index, faces, out, *ids):
    """No ids: only the atlas is made again from faces.json (enough after a redraw that kept the pose).
    id        finds the head of this one again
    id=x,y,n  sets it by eye: middle of the head and size of the square, in cell pixels"""
    im = Image.open(sheet).convert('RGBA')
    index = json.load(open(index))
    res = json.load(open(faces))
    at = {e[0]: i for i, e in enumerate(index)}
    new = [e[0] for i, e in enumerate(index) if i >= e[5] and e[0] not in res]
    for word in list(ids) + new:
        uid, _, spot = word.partition('=')
        if spot:
            x, y, n = map(int, spot.split(','))
            res[uid] = [round(x - n / 2), round(y - n / 2), n]
            continue
        i = at[uid]
        cell = np.array(im.crop((i % 17 * 160, i // 17 * 120, i % 17 * 160 + 160, i // 17 * 120 + 120)))
        res[uid] = tight(*head(cell, *index[i][1:5]))
    json.dump(res, open(faces, 'w'), separators=(',', ':'))
    bake(im, index, res, out)
    print(len(res), 'faces')

if __name__ == '__main__':
    main(*sys.argv[1:])
