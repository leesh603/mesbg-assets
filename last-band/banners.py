# The standards a band can march under and the seals of its vows: 24x28 cells, eight and eight, to game/banners.png.
# python3 banners.py
import os
from PIL import Image
HERE=os.path.dirname(os.path.abspath(__file__))
W,H=24,28
INK=(18,13,20,255); BONE=[(255,251,232,255),(196,178,144,255)]; GOLD=[(244,204,84,255),(168,100,28,255)]
def hexes(s): return [tuple(int(h[i:i+2],16) for i in (0,2,4))+(255,) for h in s.split()]
CLOTH=[hexes(x) for x in ('1c4a2c 327438 60a044','1e3a74 2e68b0 58a4dc','6e3a14 a8641c d8982c','0c2c30 146054 28a080','6a1420 a82428 dc4c38','343c4e 56627a 8492a6','40286c 7048a8 a884dc','541838 98305c d86c90')]
MARKS=[ # star, shield, horseshoe, bow, three blades, coins, key, crown
 '....#....|....#....|...###...|#########|.#######.|..#####..|..#####..|.##...##.|.#.....#.',
 '#########|####.####|####.####|#.......#|####.####|####.####|.###.###.|..##.##..|...###...',
 '.##...##.|.##...##.|##.....##|##.....##|##.....##|##.....##|.##...##.|..#####..|...###...',
 '..##.....|..#.#....|..#..#...|..#...#..|#########|..#...#..|..#..#...|..#.#....|..##.....',
 '....#....|#...#...#|#...#...#|#...#...#|#...#...#|#...#...#|##.###.##|#...#...#|#...#...#',
 '...####..|..#....#.|..#.##.#.|..#....#.|#######..|#....#...|#.##.#...|#....#...|.####....',
 '...###...|..#...#..|..#...#..|...###...|....#....|....#....|....###..|....#....|....###..',
 '.........|#...#...#|##.###.##|#########|#########|#########|.........|#########|.........']
SEALS=[ # host, iron, wrath, empty purse, doom, haste, last hope, dark star
 '.#..#..#.|###.#.###|.#.###.#.|.#..#..#.|###.#.###|#.#.#.#.#|...#.#...|...#.#...|.........',
 '..#####..|.#######.|.#######.|#.##.##.#|#########|###...###|.##.#.##.|.##.#.##.|..#...#..',
 '#.......#|##.....##|.#######.|.##.#.##.|.#######.|..#####..|..#.#.#..|..#####..|.........',
 '...###...|....#....|...###...|..#...#..|.#.....#.|.#.....#.|.#.....#.|..#...#..|...###...',
 '...#.....|..##...#.|..#...##.|.##...#..|.#...##..|.#...#...|##..##...|#...#....|....#....',
 '.....##..|....##...|...##....|..#####..|....##...|...##....|..##.....|.##......|.#.......',
 '....#....|...##....|...###...|..####...|..#.##...|..#..#...|...##....|.#######.|...###...',
 '....#....|....#....|..#.#.#..|...#.#...|###...###|...#.#...|..#.#.#..|....#....|....#....']
def stamp(im,rows,x,y,c):
    for j,r in enumerate(rows.split('|')):
        for i,k in enumerate(r):
            if k=='#':
                im.putpixel((x+i,y+j),c[0] if j<6 else c[1])
def ring(im):
    s=im.load(); on=[[s[x,y][3]>0 for x in range(W)] for y in range(H)]
    for y in range(H):
        for x in range(W):
            if not on[y][x] and any(0<=x+a<W and 0<=y+b<H and on[y+b][x+a] for a,b in ((0,1),(0,-1),(1,0),(-1,0))): s[x,y]=INK
def flag(k):
    im=Image.new('RGBA',(W,H)); c=CLOTH[k]
    for x in range(3,21): im.putpixel((x,3),(188,138,72,255))
    for x in (2,21): im.putpixel((x,3),GOLD[0]); im.putpixel((x,2),GOLD[1])
    im.putpixel((11,1),GOLD[0]); im.putpixel((12,1),GOLD[0]); im.putpixel((11,2),GOLD[1]); im.putpixel((12,2),GOLD[1])
    for x in range(4,20):
        end=25-abs(int(abs(x-11.5))-0)//2 if k%2 else 21+int(abs(x-11.5))//2
        for y in range(4,end):
            fold=(x*3+y//5)%11
            im.putpixel((x,y),c[2] if fold in (0,1) and y<18 else (c[0] if fold in (6,7) or y>=end-2 else c[1]))
        im.putpixel((x,5),GOLD[1]); im.putpixel((x,end-1),GOLD[1])
    m=MARKS[k].split('|')
    dark=Image.new('RGBA',(W,H)); stamp(dark,MARKS[k],8,9,[c[0]]*2); im.alpha_composite(dark)
    stamp(im,MARKS[k],7,8,BONE); ring(im); return im
def seal(k):
    im=Image.new('RGBA',(W,H)); c=hexes('6a1420 a82428 dc4c38')
    for x in range(W):
        for y in range(H):
            d=((x-11.5)**2+(y-13.5)**2)**.5; import math
            r=9.6+.7*math.sin(math.atan2(y-13.5,x-11.5)*5+k)
            if d<r: im.putpixel((x,y),c[2] if d>r-1.6 and y<12 else (c[0] if d>r-1.8 or 6.6<d<7.6 else c[1]))
    dark=Image.new('RGBA',(W,H)); stamp(dark,SEALS[k],8,10,[c[0]]*2); im.alpha_composite(dark)
    stamp(im,SEALS[k],7,9,BONE); ring(im); return im
out=Image.new('RGBA',(W*8,H*2))
for k in range(8): out.paste(flag(k),(W*k,0)); out.paste(seal(k),(W*k,H))
out.save(os.path.join(HERE,'game','banners.png'))
