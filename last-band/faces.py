#!/usr/bin/env python3
"""Find the head of every resting sprite and write game/faces.json: roster id -> [x, y, size] inside the 160x120 cell.
Input: a sheet of all idle cells (17 per row) and its index, both written to /tmp by dump-idle.gd."""
import json, sys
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

# Banners and axes held right above the head, corrected by eye.
BY_EYE = {
    'sangarunya': (68, 29, 36),
    'corsair_bosun': (68, 37, 36),
    'variag_horseman': (68, 13, 36),
    'khandish_chariot': (48, 20, 32),
    'khandish_chieftain': (68, 14, 36),
    'khandish_horseman': (65, 19, 37),
    'dragon_knight': (62, 12, 38),
    'easterling_mounted_archer': (63, 13, 39),
    'variag_warrior': (68, 34, 36),
    'amdur': (63, 24, 36),
    'easterling_warlord': (68, 14, 36),
    'easterling_kataphrakt': (63, 13, 39),
    'camel_rider': (71, 28, 36),
    'mahud_raider': (73, 37, 33),
    'far_harad_chieftain': (68, 35, 38),
    'mahud_blowpipe': (48, 34, 37),
    'abrakhan_guard': (68, 32, 36),
    'mahud_camel_raider': (51, 16, 39),
    'watcher_karna': (83, 38, 31),
    'mahud_beastmaster': (70, 25, 40),
    'golden_king': (82, 28, 35),
    'hasharin': (72, 35, 32),
    'knight_of_umbar': (69, 29, 33),
    'mahud_chieftain': (79, 31, 35),
    'half_troll': (74, 17, 46),
    'corsair_umbra': (73, 36, 32),
    'suladan': (72, 31, 32),
    'harad_chieftain': (66, 27, 35),
    'mumakil': (62, 29, 62),
    'haradrim_priest': (62, 31, 34),
    'haradrim_bow': (68, 40, 32),
    'haradrim_spear': (69, 38, 33),
    'haradrim_spearman': (69, 36, 32),
    'haradrim_raider': (60, 17, 38),
    'fimbul': (64, 35, 36),
    'yazneg': (67, 34, 36),
    'stone_giant': (70, 8, 57),
    'hunter_orc': (72, 40, 36),
    'gundabad_warg_rider': (62, 26, 37),
    'bolg_mounted': (68, 17, 36),
    'bolg': (70, 25, 36),
    'azog_warg_rider': (65, 15, 36),
    'azog': (63, 19, 35),
    'arvedui_mounted': (64, 12, 40),
    'elendil_mounted': (64, 6, 40),
    'arnor_knight': (66, 11, 39),
    'arathorn_mounted': (65, 13, 40),
    'arnor_archer': (71, 34, 36),
    'arvedui': (70, 20, 39),
    'malbeth': (69, 26, 36),
    'arathorn': (74, 32, 36),
    'rohan_banner': (70, 36, 36), 'guthlaf': (68, 37, 36), 'guthlaf_mounted': (62, 36, 36), 'gamling': (68, 36, 38), 'gamling_mounted': (63, 33, 36),
    'orc_twohanded': (62, 39, 36), 'shagrat': (70, 34, 36), 'gothmog': (72, 40, 36), 'sauron': (72, 16, 46), 'kardush': (70, 40, 36),
    'golfimbul': (66, 30, 40), 'cave_drake': (78, 58, 46), 'thuringwethil': (68, 32, 42), 'dwarf_banner': (59, 45, 36), 'gulavhar': (75, 44, 40),
    'halbarad': (89, 38, 36), 'halbarad_mounted': (70, 29, 38), 'beorn': (70, 28, 40), 'thrydan_mounted': (64, 22, 46), 'azog_foot': (65, 31, 36),
    'rhosgobel_rabbit': (48, 50, 60),
}

def main(sheet, index, out):
    im = np.array(Image.open(sheet))
    res = {}
    for i, (uid, tall, kit, mounted, heavy, first) in enumerate(json.load(open(index))):
        if i < first:
            continue
        y, x = i // 17 * 120, i % 17 * 160
        res[uid] = BY_EYE.get(uid) or head(im[y:y + 120, x:x + 160], tall, kit, mounted, heavy)
    json.dump(res, open(out, 'w'), separators=(',', ':'))
    print(len(res), 'faces')

if __name__ == '__main__':
    main(*sys.argv[1:4])
