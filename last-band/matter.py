"""What the interface is made of. -> game/matter/N.png: one 128x128 seamless tile per people in the order of PEOPLES (drawn 1:1, pixels are 2x2), 7 = hammer marks;
game/chart.png: ink stamps for the campaign map, 40x32 each."""
import math, os, random
from PIL import Image, ImageDraw
HERE = os.path.join(os.path.dirname(os.path.abspath(__file__)), 'game')
N = 64
rgb = lambda c: tuple(int(c[i:i+2], 16) for i in (1, 3, 5))
mix = lambda a, b, k: tuple(a[i]+(b[i]-a[i])*k for i in range(3))
BAY = [[0, 8, 2, 10], [12, 4, 14, 6], [3, 11, 1, 9], [15, 7, 13, 5]]


class Field:
    """Seamless value noise."""
    def __init__(s, seed): r = random.Random(seed); s.g = [[r.random() for _ in range(64)] for _ in range(64)]
    def at(s, x, y, nx, ny):
        x = x/N*nx; y = y/N*ny; i, j = int(math.floor(x)), int(math.floor(y)); f, h = x-i, y-j; f = f*f*(3-2*f); h = h*h*(3-2*h)
        a, b, c, d = s.g[j % ny][i % nx], s.g[j % ny][(i+1) % nx], s.g[(j+1) % ny][i % nx], s.g[(j+1) % ny][(i+1) % nx]
        return (a*(1-f)+b*f)*(1-h)+(c*(1-f)+d*f)*h


def tile(ramp, value):
    """value(x, y) -> 0..1 on the ramp, or a colour."""
    ramp = [rgb(c) for c in ramp]; im = Image.new('RGB', (N, N))
    for y in range(N):
        for x in range(N):
            v = value(x, y)
            if isinstance(v, tuple): im.putpixel((x, y), tuple(int(c) for c in v)); continue
            k = max(0, min(len(ramp)-1, v*(len(ramp)-1)+BAY[y % 4][x % 4]/16-.5)); im.putpixel((x, y), ramp[int(round(k))])
    return im


a, b, c = Field(1), Field(2), Field(3)


def oak(x, y):
    row = y//16; yy = y % 16; seam = (row*37+11) % 64
    if yy == 0: return .0
    if yy == 1: return .92
    if (x-seam) % 64 == 0: return .02
    if (x-seam) % 64 == 1: return .8
    grain = a.at(x+row*13, y*1.0, 4, 32)*.55+b.at(x+row*29, y, 8, 64)*.35
    knot = math.hypot(((x-seam-30-row*7) % 64-20)/2.2, yy-8)
    v = .18+grain*.72
    if knot < 5: v = .3+.35*math.sin(knot*2.1)
    if (x-seam) % 64 in (4, 60) and yy in (4, 11): return .98 if yy == 4 else .0
    return v-.12*(yy > 13)


def ashlar(x, y):
    row = y//16; yy = y % 16; w = 32; xx = (x+(16 if row % 2 else 0)) % w
    if yy == 0 or xx == 0: return .0
    if yy == 1 or xx == 1: return .95
    if yy == 15 or xx == 31: return .16
    block = ((x+(16 if row % 2 else 0))//w+row*3) % 5
    v = .36+.07*block/4+.36*(a.at(x, y, 16, 16)-.5)+.3*(b.at(x, y, 32, 32)-.5)
    return v-(.35 if a.at(x+9, y+5, 8, 8) > .82 else 0)


def tracery(x, y):
    # Pointed arches crossing one another, engraved in dark green stone.
    v = .34+.22*(a.at(x, y, 8, 8)-.5)+.14*(b.at(x, y, 32, 32)-.5)
    for ox, oy in ((0, 0), (32, 32)):
        u, w = (x-ox) % 64, (y-oy) % 64
        for cx in (0, 64):
            r = math.hypot(u-cx, (w-52)*.92)
            if w <= 52 and abs(r-44) < .8: v = .86
            elif w <= 52 and abs(r-42.6) < .7: v = .1
        # a leaf at the point
        q = abs(u-32)+abs((w-21)*.55)
        if q < 2.4: v = .98
        elif q < 3.4: v = .08
        if abs(u-32) < .6 and 24 < w < 44: v = .7
    return v


def hewn(x, y):
    # Cut slabs with a stepped inlay of gold.
    u, w = x % 32, y % 32
    d = max(abs(u-15.5), abs(w-15.5)); e = abs(u-15.5)+abs(w-15.5)
    v = .4+.22*(a.at(x, y, 16, 16)-.5)+.2*(b.at(x, y, 32, 32)-.5)+(.12 if u+w < 31 else -.06)
    if d > 15: return .02
    if d > 14: return .8 if u < 16 and w < 31 or w < 2 else .15
    if abs(e-15) < .6 or (d < 4.6 and d > 3.4): return tuple(v*.0+c0 for c0 in mix(rgb('#6a4a1e'), rgb('#a97a30'), .35+.5*c.at(x, y, 16, 16)))
    if abs(e-13.6) < .6: return .06
    return v


def boards(x, y):
    col = x//11 if x < 55 else 5; xx = x-col*11
    if xx == 0: return .02
    if xx == 1: return .86
    v = .2+a.at(x*1.0+col*5, y+col*17, 64, 5)*.45+b.at(x, y+col*9, 64, 12)*.3
    if y in (6, 38) and xx in (4, 5): return .97 if xx == 4 else .1
    if c.at(x, y, 10, 10) > .86: return tuple(mix(rgb('#33421f'), rgb('#4d6330'), c.at(x, y, 32, 32)))
    return v


def plates(x, y):
    row = y//32; yy = y % 32; xx = (x+(32 if row else 0)) % 64
    v = .3+.4*(a.at(x, y, 10, 10)-.5)+.34*(b.at(x, y, 32, 32)-.5)
    if yy == 0 or xx == 0: return .0
    if yy == 1 or xx == 1: return .82
    if yy == 31 or xx == 63: return .06
    for px, py in ((5, 5), (58, 5), (5, 26), (58, 26)):
        r = math.hypot(xx-px, yy-py)
        if r < 1.5: return .98
        if r < 2.6: return .02
    crack = abs(a.at(x+3, y+7, 7, 7)-.5)
    if crack < .018 and c.at(x, y, 5, 5) > .52: return tuple(mix(rgb('#7a2411'), rgb('#e0672a'), max(0, 1-crack/.012)))
    if crack < .035 and c.at(x, y, 5, 5) > .52: return tuple(rgb('#3a1710'))
    return v


def scales(x, y):
    row = y//8; xx = (x+(8 if row % 2 else 0)) % 16; yy = y % 8
    r = math.hypot(xx-7.5, (yy+1)*1.15)
    v = .34+.16*(a.at(x, y, 16, 16)-.5)+.16*(1-yy/8)
    if abs(r-8.2) < .75: return .05
    if abs(r-7) < .6 and xx < 9: return .82
    if r < 1.4: return tuple(mix(rgb('#7a5420'), rgb('#b98936'), .5))
    return v


def hammer(x, y):
    v = .5
    rnd = random.Random(7)
    for _ in range(46):
        px, py, r = rnd.random()*N, rnd.random()*N, 3+rnd.random()*4
        dx = (x-px+N/2) % N-N/2; dy = (y-py+N/2) % N-N/2; d = math.hypot(dx, dy)
        if d < r: v = .5+.30*(-dx-dy)/r/1.4
        elif d < r+.8: v += .1
    return v


TILES = [
    tile(['#120b07', '#23150c', '#321e10', '#432915', '#54351b', '#6b4725', '#8a6034'], oak),
    tile(['#0b0f16', '#1a212c', '#28313e', '#354050', '#455163', '#5b6879', '#8593a4'], ashlar),
    tile(['#07120f', '#0f211c', '#173029', '#204037', '#2c5246', '#487a66', '#8fbf9f'], tracery),
    tile(['#0b0d13', '#171b26', '#232937', '#30384a', '#3e475b', '#525d73', '#7d8aa2'], hewn),
    tile(['#100b06', '#24190d', '#352614', '#47341c', '#5a4425', '#735932', '#957a48'], boards),
    tile(['#050506', '#101013', '#1b191c', '#272325', '#352d2d', '#4b3f3c', '#75655d'], plates),
    tile(['#140707', '#2a0f0d', '#3d1713', '#51201a', '#672c22', '#83402f', '#b3714a'], scales),
    tile(['#303030', '#606060', '#808080', '#a0a0a0', '#d8d8d8'], hammer)]
os.makedirs(os.path.join(HERE, 'matter'), exist_ok=True)
for i, t in enumerate(TILES[:-1]): t.resize((128, 128), Image.NEAREST).quantize(48).save(os.path.join(HERE, 'matter', '%d.png' % i))
# The hammer marks lie over any metal: light and shade only.
dent = Image.new('RGBA', (N, N))
for y in range(N):
    for x in range(N):
        v = TILES[-1].getpixel((x, y))[0]-128; dent.putpixel((x, y), (255, 248, 220, min(90, v)) if v > 0 else (40, 18, 4, min(90, -v)))
dent.resize((128, 128), Image.NEAREST).save(os.path.join(HERE, 'matter', '7.png'))

# ---- ink stamps
INK, MID, WASH = (62, 34, 16, 255), (110, 70, 36, 255), (150, 104, 56, 110)
S = {}
def stamp(name, draw):
    im = Image.new('RGBA', (40, 32)); draw(ImageDraw.Draw(im)); S[name] = im


def peak(d, x, y, w, h, snow=False):
    pts = [(x-w, y), (x-w*.55, y-h*.52), (x-w*.35, y-h*.5), (x, y-h), (x+w*.3, y-h*.62), (x+w*.52, y-h*.58), (x+w, y)]
    d.polygon(pts, fill=(222, 188, 132, 255)); d.polygon([(x, y-h), (x+w*.3, y-h*.62), (x+w*.52, y-h*.58), (x+w, y), (x+w*.2, y), (x+w*.12, y-h*.5)], fill=WASH[:3]+(255,))
    d.line(pts, fill=INK)
    for k in range(3): d.line([(x+2+k*w*.22, y-h*(.72-k*.2)), (x+1+k*w*.27, y-h*(.42-k*.16))], fill=MID)


stamp('range', lambda d: (peak(d, 28, 28, 11, 17), peak(d, 14, 29, 13, 25)))
stamp('peak', lambda d: peak(d, 20, 28, 12, 21))
stamp('hills', lambda d: [(d.pieslice([x, y, x+16, y+14], 180, 360, fill=(218, 183, 126, 255), outline=INK), d.line([(x+10, y+3), (x+13, y+6)], fill=MID)) for x, y in ((3, 18), (20, 17), (11, 21))])


def leaf(d, x, y, r):
    d.line([(x, y), (x, y+4)], fill=INK); d.ellipse([x-r, y-r*2+1, x+r, y+1], fill=(176, 146, 78, 255), outline=INK); d.arc([x-r+2, y-r*2+3, x+r-1, y], 20, 120, fill=MID)


stamp('wood', lambda d: [leaf(d, x, y, 4) for x, y in ((8, 14), (18, 12), (28, 14), (13, 20), (23, 20), (33, 21), (7, 25), (18, 27), (28, 27))])


def fir(d, x, y, h):
    d.line([(x, y), (x, y+2)], fill=INK)
    for k in range(3): w = 2+k*1.6; t = y-h+k*h/3.4; d.polygon([(x, t), (x+w, t+h/2.6), (x-w, t+h/2.6)], fill=(150, 126, 66, 255), outline=INK)


stamp('firs', lambda d: [fir(d, x, y, 12) for x, y in ((9, 17), (20, 14), (31, 17), (14, 25), (26, 25), (35, 28))])
stamp('tower', lambda d: (d.rectangle([15, 9, 23, 28], fill=(214, 180, 124, 255), outline=INK), d.rectangle([13, 5, 25, 10], fill=(214, 180, 124, 255), outline=INK), [d.rectangle([x, 3, x+2, 5], fill=INK) for x in (13, 18, 23)], d.rectangle([18, 20, 20, 28], fill=INK), d.line([(21, 11), (21, 27)], fill=MID), d.line([(5, 29), (35, 29)], fill=MID)))
stamp('ruin', lambda d: (d.line([(6, 28), (34, 28)], fill=MID), d.rectangle([8, 14, 11, 28], fill=(214, 180, 124, 255), outline=INK), d.rectangle([28, 18, 31, 28], fill=(214, 180, 124, 255), outline=INK), d.arc([11, 8, 28, 26], 180, 285, fill=INK), d.arc([13, 10, 26, 24], 180, 280, fill=INK)))
stamp('fire', lambda d: (peak(d, 20, 29, 16, 18), d.polygon([(15, 13), (25, 13), (23, 10), (17, 10)], fill=INK), [d.arc([12+k*3, 1-k, 22+k*3, 11-k], 120, 300, fill=MID) for k in range(3)]))
stamp('marsh', lambda d: [(d.line([(x, y), (x+7, y)], fill=MID), d.line([(x+2, y), (x+1, y-4)], fill=INK), d.line([(x+3, y), (x+3, y-5)], fill=INK), d.line([(x+4, y), (x+6, y-4)], fill=INK)) for x, y in ((3, 12), (16, 9), (28, 13), (9, 21), (23, 22), (15, 29), (31, 28))])


def rose(d):
    c = (20, 16)
    for k in range(8):
        a = k*math.pi/4; r = 14 if k % 2 == 0 else 8; p = (c[0]+math.sin(a)*r, c[1]-math.cos(a)*r)
        for s, col in ((1, INK), (-1, (214, 180, 124, 255))): q = (c[0]+math.sin(a+s*.42)*3.6, c[1]-math.cos(a+s*.42)*3.6); d.polygon([c, q, p], fill=col, outline=INK)


stamp('rose', rose)
sheet = Image.new('RGBA', (40*len(S), 32))
for i, im in enumerate(S.values()): sheet.paste(im, (i*40, 0))
sheet.save(os.path.join(HERE, 'chart.png')); print('chart', *S)
