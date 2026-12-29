# The devices that belong to a shape of the ground, added to game/sites.png behind the eight old things. 48x48, doubled.
# python3 engines.py
import os,random
from PIL import Image,ImageDraw
P=os.path.join(os.path.dirname(os.path.abspath(__file__)),'game','sites.png')
def T(s): return [tuple(int(h[i:i+2],16) for i in (0,2,4))+(255,) for h in s.split()]
INK=(18,13,20,255); WOOD=T('3c2414 6a4424 8c6034 c09050'); ROCK=T('2c3038 4a505c 6c7480 a0a8b0'); MOSS=T('1c4a2c 327438 60a044'); ROPE=T('7a6440 b89c64 e0cc94'); RED=T('6a1420 a82428 dc4c38'); GLOW=T('1c6a7a 48b8c8 a8f0f0 ffffff')
def new(): i=Image.new('RGBA',(48,48)); return i,ImageDraw.Draw(i)
def ring(i):
    s=i.load(); on=[[s[x,y][3]>0 for x in range(48)] for y in range(48)]
    for y in range(48):
        for x in range(48):
            if not on[y][x] and any(0<=x+a<48 and 0<=y+b<48 and on[y+b][x+a] for a,b in ((0,1),(0,-1),(1,0),(-1,0))): s[x,y]=INK
    return i
def boulder(d,x,y,r,seed):
    d.ellipse((x-r,y-r,x+r,y+r),ROCK[1]); d.ellipse((x-r+1,y-r,x+r-3,y+r-4),ROCK[2]); d.ellipse((x-r+2,y-r+1,x+r//4,y),ROCK[3])
    rnd=random.Random(seed)
    for _ in range(r): 
        a,b=x+rnd.randint(-r//2,r//2),y+rnd.randint(-r//2,r//2); d.point((a,b),ROCK[0])
def winch():
    i,d=new()
    d.rectangle((6,38,41,42),WOOD[1]); d.rectangle((6,38,41,39),WOOD[3])
    for x in (9,34): d.rectangle((x,14,x+4,40),WOOD[1]); d.rectangle((x,14,x+1,40),WOOD[2]); d.rectangle((x-1,12,x+5,14),WOOD[3])
    d.rectangle((14,20,33,31),ROPE[1])
    for x in range(14,34,3): d.line((x,20,x+1,31),ROPE[0]); d.point((x+1,21),ROPE[2])
    d.rectangle((14,20,33,20),ROPE[2]); d.rectangle((38,18,43,20),ROCK[2]); d.rectangle((41,20,43,30),ROCK[1]); d.rectangle((40,30,45,32),WOOD[3])
    d.line((23,31,20,40),ROPE[1],2); return ring(i)
def rocks():
    i,d=new(); boulder(d,15,31,10,1); boulder(d,32,32,9,2); boulder(d,24,18,10,3); boulder(d,38,22,5,4)
    d.polygon([(4,42),(10,24),(13,25),(8,42)],WOOD[2]); d.line((10,24,5,41),WOOD[3]); d.rectangle((3,41,44,43),WOOD[1]); d.rectangle((3,41,44,41),WOOD[2])
    for x in (18,30): d.rectangle((x,27,x+3,30),MOSS[1])
    return ring(i)
def wall():
    i,d=new(); d.polygon([(12,42),(8,8),(18,4),(26,9),(33,6),(36,42)],ROCK[1])
    for y in range(8,42,6):
        d.line((9,y,35,y),ROCK[0])
        for x in range(12+(y//6%2)*4,34,8): d.line((x,y,x,y+5),ROCK[0]); d.line((x+1,y+1,x+5,y+1),ROCK[3]); d.rectangle((x+1,y+2,x+6,y+4),ROCK[2])
    d.line([(24,6),(20,15),(26,22),(19,31),(24,41)],INK,2); d.line([(25,7),(21,15),(27,22),(20,31)],ROCK[3])
    d.polygon([(33,16),(36,15),(45,42),(41,42)],WOOD[2]); d.line((34,16,42,41),WOOD[3])
    d.rectangle((6,40,43,43),ROCK[1]); d.rectangle((8,40,14,41),MOSS[2]); d.rectangle((28,40,34,41),MOSS[1]); return ring(i)
def cairn():
    i,d=new(); d.rectangle((22,3,24,34),WOOD[2]); d.rectangle((22,3,22,34),WOOD[3])
    d.polygon([(25,5),(43,6),(38,12),(43,19),(25,18)],RED[1]); d.polygon([(25,5),(43,6),(40,9),(25,8)],RED[2]); d.line((25,18,42,19),RED[0])
    boulder(d,14,37,7,5); boulder(d,33,37,7,6); boulder(d,23,34,8,7); boulder(d,24,41,6,8); return ring(i)
def wisps():
    i,d=new(); d.ellipse((4,34,43,45),T('12303e')[0]); d.ellipse((8,35,39,42),T('24596a')[0]); d.line((14,38,24,38),T('9fd4d2')[0])
    for x,h in ((6,16),(10,22),(38,18),(42,24)): d.line((x,40,x,h),MOSS[1]); d.rectangle((x-1,h-4,x+1,h),WOOD[2])
    ring(i)
    for x,y,r in ((17,22,6),(31,16,7),(25,30,4)):
        d.polygon([(x,y-r*2),(x+r,y),(x,y+r),(x-r,y)],GLOW[0]); d.polygon([(x,y-r*2+3),(x+r-2,y),(x,y+r-2),(x-r+2,y)],GLOW[1]); d.polygon([(x,y-r+2),(x+2,y+1),(x,y+3),(x-2,y+1)],GLOW[3])
    return i
old=Image.open(P).convert('RGBA').crop((0,0,768,96)); out=Image.new('RGBA',(768+96*5,96)); out.paste(old,(0,0))
for k,f in enumerate((winch,rocks,wall,cairn,wisps)): out.paste(f().resize((96,96),0),(768+96*k,0))
out.save(P)
