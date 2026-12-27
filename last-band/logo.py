"""Bake the title "Last War Band" from the Ringbearer letters as chiselled gold -> game/logo.png (drawn at twice its size).
The font file itself is used unchanged; its archive with the author's terms lies in fonts/ringbearer.zip."""
import os
from PIL import Image, ImageDraw, ImageFont, ImageFilter, ImageChops
H = os.path.dirname(os.path.abspath(__file__))
W, T, K = 236, 112, 6
ramp = [(255, 250, 220), (255, 236, 176), (247, 210, 128), (229, 174, 84), (196, 130, 52), (158, 94, 38)]
out = Image.new('RGBA', (W, T))
move = lambda im, x, y: ImageChops.offset(im, x, y)
for word, size, left, top in [('Last', 34, 58, 2), ('War Band', 0, 0, 30)]:
    face = lambda n: ImageFont.truetype(os.path.join(H, 'game/ringbearer.ttf'), int(n*K))
    mask = Image.new('L', (W*K, T*K)); d = ImageDraw.Draw(mask)
    if not size:
        size = 80
        while d.textbbox((0, 0), word, font=face(size))[2] > (W-8)*K: size -= .5
    b = d.textbbox((0, 0), word, font=face(size)); d.text((left*K-b[0]+4*K, top*K-b[1]), word, font=face(size), fill=255)
    m = mask.resize((W, T), Image.BOX); solid = m.point(lambda v: 255 if v > 96 else 0); box = solid.getbbox(); print(word, size, box)
    a = solid.load(); rim = solid.filter(ImageFilter.MaxFilter(3)); drop = move(rim, 0, 2).load(); rim = rim.load(); p = out.load()
    for y in range(T):
        k = max(0, min(.999, (y-box[1])/(box[3]-box[1])))*5; i = int(k)
        base = tuple(int(ramp[i][j]+(ramp[i+1][j]-ramp[i][j])*(k-i)) for j in range(3))
        for x in range(W):
            if a[x, y]:
                c = base
                if y == 0 or x == 0 or not a[x, y-1] or not a[x-1, y]: c = tuple(min(255, v+34) for v in c)
                elif y == T-1 or not a[x, y+1]: c = tuple(int(v*.62) for v in c)
                p[x, y] = c+(255,)
            elif rim[x, y]: p[x, y] = (26, 15, 10, 255)
            elif drop[x, y] and not p[x, y][3]: p[x, y] = (10, 7, 9, 190)
out.save(os.path.join(H, 'game/logo.png'))
