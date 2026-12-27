"""Ornament of the peoples of Middle-earth, runes and parchment for the interface.
-> game/realm.png  one row per people: strip 32x6 (repeats), corner 16x16, stud 10x10
   game/runes.png  elder futhark letters, white, 7x10 each
   game/paper.png  a worn sheet, 256x144
The motifs are generic historical ones: knotwork, key patterns, leaf scrolls, battlements, scales, thorns."""
import math, os, random
from PIL import Image, ImageDraw
HERE = os.path.join(os.path.dirname(os.path.abspath(__file__)), 'game')
rgb = lambda c: tuple(int(c[i:i+2], 16) for i in (1, 3, 5))+(255,)
#            light      mid        dark       accent
TONE = {'men':   ('#ffe0a0', '#c98d33', '#6d4318', '#c8583a'), 'stone': ('#f6fbff', '#a9b9cc', '#4b5a70', '#7fd3e0'),
        'elf':   ('#e6ffe2', '#8fc9a0', '#3f6b57', '#f0e6a8'), 'dwarf': ('#ffdf8c', '#c58a37', '#2f5b86', '#74b8dc'),
        'shire': ('#e2f5a8', '#86b552', '#6a4226', '#f0c776'), 'iron':  ('#ff9a5a', '#8d5a4a', '#3a2622', '#e2452c'),
        'sun':   ('#ffe9a0', '#d9a03c', '#8a2f2a', '#f27b64')}
W = 32+16+10


def put(im, x, y, c):
    if 0 <= x < im.width and 0 <= y < im.height: im.putpixel((x, y), rgb(c))


def outline(im):
    o = im.copy()
    for y in range(im.height):
        for x in range(im.width):
            if not im.getpixel((x, y))[3] and any(0 <= x+a < im.width and 0 <= y+b < im.height and im.getpixel((x+a, y+b))[3] for a, b in ((1, 0), (-1, 0), (0, 1), (0, -1))):
                o.putpixel((x, y), (10, 8, 8, 255))
    return o


def art(rows, t):
    key = {'#': t[0], '+': t[1], '-': t[2], '*': t[3]}
    im = Image.new('RGBA', (len(rows[0]), len(rows)))
    for y, r in enumerate(rows):
        assert len(r) == len(rows[0]), (r, len(r))
        for x, c in enumerate(r):
            if c in key: put(im, x, y, key[c])
    return im


STRIP = {
 # two strands over and under
 'men': ['##........##....'.replace('.', '.'), '..#+....+-..#+..', '....##--......+-', '....--##......-+', '..+-....#+..+-..', '--........++....'],
 'stone': ['.++++......++++.', '.+..+..##..+..+.', '++..++#**#++..++', '------+##+------', '................', '################'],
 'elf': ['...+++..........', '..+...+...##....', '.+..##.+...##...', '+..##...+...#..+', '...#.....+...++.', '..........+++...'],
 'dwarf': ['################', '-......**......-', '-.####-**-####.-', '-.#..#-..-#..#.-', '-.#.*#-..-#*.#.-', '-.#....--....#.-'],
 'shire': ['..##......-.....', '.+##+....-......', '.-++-...-...**..', '...-...-...****.', '....---.....**..', '.....-....--....'],
 'iron': ['.......#........', '......#+-...#...', '......++-..#+-..', '.....#++--.++-..', '..-.#+++---++--.', '----------------'],
 'sun': ['......####......', '++...######...++', '-++.##****##.++-', '.-++.******.++-.', '..-++.****.++-..', '...-++++++++-...'],
}
STUD = {
 'men': ['...####...', '..#+..+#..', '.#..++..#.', '#+.+--+.+#', '#.+-**-+.#', '#.+-**-+.#', '+#.+--+.#+', '.+..++..+.', '..+#..#+..', '...++++...'],
 'stone': ['....##....', '....##....', '...#++#...', '#..#++#..#', '.##+**+##.', '.++*##*++.', '...+**+...', '..#+++++..', '..+-..-+..', '.+-....-+.'],
 'elf': ['....#.....', '...##+....', '..##++-...', '..#+*+-...', '.##***+-..', '.#+***+-..', '..#+*+-...', '..#++--...', '...#+-....', '....-.....'],
 'dwarf': ['....##....', '...#++#...', '..#+--+#..', '.#+-**-+#.', '#+-*##*-+#', '#+-****-+#', '.#+-**-+#.', '..#+--+#..', '...#++#...', '....##....'],
 'shire': ['....--....', '...-++-...', '..--++--..', '.--------.', '..######..', '..##+++#..', '..#++++#..', '..##+++#..', '...#++#...', '....##....'],
 'iron': ['....#.....', '#...#+...#', '.#..++..#.', '.+#+++-#+.', '..+*##*+..', '..+#**#-..', '..-*##*-..', '.+-+++--+.', '+...++...-', '....-.....'],
 'sun': ['....#.....', '.#..#..#..', '..#+++#...', '..+***+...', '###*#*###.', '..+***+...', '..#+++#...', '.#..#..#..', '....#.....', '..........'],
}


def corner(name, t):
    """Upper left; the others are flips."""
    im = Image.new('RGBA', (16, 16)); d = ImageDraw.Draw(im); L, M, D, A = map(rgb, t)
    if name == 'men':
        d.line([(1, 15), (1, 4), (4, 1), (15, 1)], fill=M); d.line([(3, 15), (3, 5), (5, 3), (15, 3)], fill=D)
        d.arc([3, 3, 11, 11], 0, 360, fill=L); d.arc([0, 5, 8, 13], 0, 360, fill=M); d.arc([5, 0, 13, 8], 0, 360, fill=M)
        for p in ((8, 4), (4, 8), (3, 6), (6, 3)): d.point(p, fill=L)
        d.rectangle([5, 5, 6, 6], fill=A)
    elif name == 'stone':
        d.rectangle([1, 1, 15, 2], fill=M); d.rectangle([1, 1, 2, 15], fill=M); d.line([(1, 1), (15, 1)], fill=L); d.line([(1, 1), (1, 15)], fill=L)
        for k in (5, 10): d.rectangle([k, 3, k+2, 4], fill=D); d.rectangle([3, k, 4, k+2], fill=D)
        d.polygon([(8, 4), (9, 7), (12, 8), (9, 9), (8, 12), (7, 9), (4, 8), (7, 7)], fill=L); d.point((8, 8), fill=A)
    elif name == 'elf':
        d.arc([1, 1, 25, 25], 180, 270, fill=M); d.arc([2, 2, 24, 24], 180, 270, fill=D)
        d.polygon([(2, 2), (8, 3), (10, 9), (4, 8)], fill=M); d.line([(2, 2), (9, 8)], fill=L); d.line([(3, 2), (8, 3)], fill=L)
        d.arc([9, 3, 15, 9], 90, 330, fill=L); d.arc([3, 9, 9, 15], 180, 60, fill=L); d.point([(12, 6), (6, 12)], fill=A)
    elif name == 'dwarf':
        d.line([(1, 15), (1, 1), (15, 1)], fill=L); d.line([(2, 15), (2, 2), (15, 2)], fill=M)
        d.line([(4, 13), (4, 4), (13, 4), (13, 7), (7, 7), (7, 13), (4, 13)], fill=M); d.line([(4, 13), (4, 4), (13, 4)], fill=L)
        d.rectangle([5, 5, 6, 6], fill=A); d.rectangle([9, 5, 11, 6], fill=D); d.rectangle([5, 9, 6, 11], fill=D)
    elif name == 'shire':
        d.line([(1, 15), (1, 6), (6, 1), (15, 1)], fill=D); d.line([(2, 14), (3, 7), (7, 3), (14, 2)], fill=D)
        for c in ((6, 6), (11, 3), (3, 11)):
            d.ellipse([c[0]-2, c[1]-2, c[0]+1, c[1]+2], fill=M); d.line([(c[0]-2, c[1]-1), (c[0], c[1]-2)], fill=L)
        d.ellipse([7, 7, 10, 10], fill=A); d.point((8, 8), fill=L)
    elif name == 'iron':
        d.polygon([(1, 1), (15, 1), (9, 3), (12, 7), (5, 5), (7, 12), (3, 9), (1, 15)], fill=M)
        d.line([(1, 1), (15, 1)], fill=D); d.line([(1, 1), (1, 15)], fill=D); d.line([(3, 3), (11, 7)], fill=L); d.line([(3, 3), (7, 11)], fill=L); d.rectangle([3, 3, 4, 4], fill=A)
    else:
        d.pieslice([-9, -9, 10, 10], 0, 90, fill=M); d.pieslice([-6, -6, 7, 7], 0, 90, fill=D); d.pieslice([-4, -4, 5, 5], 0, 90, fill=A)
        for a in (8, 30, 52, 74): d.line([(1+11*math.cos(math.radians(a)), 1+11*math.sin(math.radians(a))), (1+15*math.cos(math.radians(a)), 1+15*math.sin(math.radians(a)))], fill=L)
        d.arc([-9, -9, 10, 10], 0, 90, fill=L)
    return outline(im)


ORDER = list(TONE)
sheet = Image.new('RGBA', (W, 16*len(ORDER)))
for i, n in enumerate(ORDER):
    s = art(STRIP[n], TONE[n])
    sheet.paste(s, (0, i*16)); sheet.paste(s, (16, i*16)); sheet.paste(corner(n, TONE[n]), (32, i*16)); sheet.paste(outline(art(STUD[n], TONE[n])), (48, i*16+3))
sheet.save(os.path.join(HERE, 'realm.png')); print('realm', *ORDER)

RUNE = {
 'F': '#...#/#..#./#.#.#/##.#./#.#../##.../#..../#....', 'U': '#..../##.../#.#../#..#./#..#./#..#./#..#./#..#.', 'Þ': '#..../##.../#.#../#..#./#..#./#.#../##.../#....',
 'A': '#..../##.../#.#../##..#/#.#../#..#./#..../#....', 'R': '###../#..#./#..#./#.#../##.../#.#../#..#./#..#.', 'K': '...#./..#../.#.../#..../#..../.#.../..#../...#.',
 'G': '#...#/#...#/.#.#./..#../..#../.#.#./#...#/#...#', 'W': '###../#..#./#..#./#.#../##.../#..../#..../#....', 'H': '#...#/#...#/##..#/#.#.#/#..##/#...#/#...#/#...#',
 'N': '..#../..#../#.#../.##../..##./..#.#/..#../..#..', 'I': '..#../..#../..#../..#../..#../..#../..#../..#..', 'P': '##.##/#.#.#/#...#/#..../#..../#...#/#.#.#/##.##',
 'S': '...#./..#../.#.../..#../...#./..#../.#.../#....', 'T': '..#../.###./#.#.#/..#../..#../..#../..#../..#..', 'B': '##.../#.#../#..#./##.../#.#../#..#./#.#../##...',
 'E': '#...#/##.##/#.#.#/#...#/#...#/#...#/#...#/#...#', 'M': '#...#/##.##/#.#.#/##.##/#.#.#/#...#/#...#/#...#', 'L': '#..../##.../#.#../#..#./#..../#..../#..../#....',
 'D': '#...#/##.##/#.#.#/#.#.#/#.#.#/#.#.#/##.##/#...#', 'O': '..#../.#.#./#...#/#...#/.#.#./..#../.#.#./#...#', '·': '...../...../...../..#../..#../...../...../.....'}
im = Image.new('RGBA', (7*len(RUNE), 10))
for i, r in enumerate(RUNE.values()):
    rows = r.split('/'); assert len(rows) == 8 and all(len(q) == 5 for q in rows), (list(RUNE)[i], rows)
    for y, q in enumerate(rows):
        for x, c in enumerate(q):
            if c == '#': im.putpixel((i*7+1+x, 1+y), (255, 255, 255, 255))
im.save(os.path.join(HERE, 'runes.png')); print('runes', ''.join(RUNE))

# ---- parchment
random.seed(3018); PW, PH = 256, 144
grid = [[[random.random() for _ in range(40)] for _ in range(24)] for _ in range(3)]


def noise(k, x, y, size):
    x /= size; y /= size; i, j = int(x), int(y); f, g = x-i, y-j; f = f*f*(3-2*f); g = g*g*(3-2*g); G = grid[k]
    a = G[j % 24][i % 40]; b = G[j % 24][(i+1) % 40]; c = G[(j+1) % 24][i % 40]; d = G[(j+1) % 24][(i+1) % 40]
    return (a*(1-f)+b*f)*(1-g)+(c*(1-f)+d*f)*g


RAMP = [rgb(c) for c in ('#3c2413', '#6d4522', '#a4763f', '#c39a5f', '#d2ae74', '#dcbc85', '#e4c894', '#ead2a2')]
BAY = [[0, 8, 2, 10], [12, 4, 14, 6], [3, 11, 1, 9], [15, 7, 13, 5]]
im = Image.new('RGBA', (PW, PH))
for y in range(PH):
    for x in range(PW):
        edge = min(x, PW-1-x, y, PH-1-y)-2.2*noise(0, x, y, 7)
        if edge < -.6: continue
        v = 6.2-1.5*noise(1, x, y, 34)-.9*noise(2, x, y, 11)-.35*random.random()
        v -= max(0, 9-edge)*.27+max(0, 2-edge)*1.3
        if noise(2, x+90, y+40, 26) > .8: v -= .8
        k = int(max(0, min(7, v+BAY[y % 4][x % 4]/16-.5)))
        im.putpixel((x, y), RAMP[k])
im.quantize(16, method=Image.Quantize.FASTOCTREE).save(os.path.join(HERE, 'paper.png'))
