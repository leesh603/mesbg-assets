# What fills a river bed and what leads across: game/water.png (four squares that repeat: water, lava, depth, ice)
# and game/bridge.png (wood, stone; 80x56 each). python3 water.py
import os,math,random
from PIL import Image
HERE=os.path.dirname(os.path.abspath(__file__)); N=64
def tone(s): return [tuple(int(h[i:i+2],16) for i in (0,2,4))+(255,) for h in s.split()]
SETS=[tone('12303e 1a4454 24596a 3a7f8c 9fd4d2'),tone('4a1208 8a2410 c8451a f08a2c ffe08a'),tone('07070c 0b0b12 101019 171722 24242f'),tone('3a5a78 4e7492 6a92ae 96bcd0 e6f4f8')]
def wave(k):
    im=Image.new('RGBA',(N,N)); rnd=random.Random(7+k); c=SETS[k]; T=2*math.pi/N
    for y in range(N):
        for x in range(N):
            v=math.sin((x+3*math.sin(y*T*2))*T*1+y*T*3)+.7*math.sin(x*T*3-y*T*4+1.3)+.5*math.sin(x*T*5+y*T*2+k)
            im.putpixel((x,y),c[0] if v<-1.0 else c[1] if v<.15 else c[2] if v<1.35 else c[3])
    for i in range(22 if k!=2 else 5): # glints run with the stream
        x,y,l=rnd.randrange(N),rnd.randrange(N),rnd.randrange(3,8)
        for j in range(l): im.putpixel(((x+(j%3==2))%N,(y+j)%N),c[4] if j in (1,2) else c[3])
    return im
out=Image.new('RGBA',(N*4,N))
for k in range(4): wave(k).save(os.path.join(HERE,'game','stream_%d.png'%k))
def bridge(c,stone):
    im=Image.new('RGBA',(80,56)); ink=(20,14,14,255)
    def box(a,b,x,y,f):
        for j in range(b,y):
            for i in range(a,x):
                if 0<=i<80 and 0<=j<56: im.putpixel((i,j),f)
    box(0,8,80,48,ink); box(0,10,80,44,c[1]); box(0,44,80,47,c[0])
    w=10 if stone else 8
    for n,x in enumerate(range(0,80,w)): # planks or slabs across the way
        shift=(5 if stone else 0)
        box(x,10,x+1,44,c[0]); box(x+1,10,x+2,44,c[2])
        r=random.Random(n*13+stone)
        for q in range(5): box(x+2+r.randrange(w-3),12+r.randrange(30),x+3+r.randrange(w-3),13+r.randrange(30),c[0] if q%2 else c[2])
        if stone: box(x,26,x+w,27,c[0])
    for y in (6,42): # rails
        box(0,y,80,y+5,ink); box(0,y+1,80,y+3,c[3]); box(0,y+3,80,y+4,c[1])
        for x in (4,38,72): box(x-1,y-5,x+6,y+6,ink); box(x,y-4,x+5,y+5,c[2]); box(x,y-4,x+5,y-2,c[3])
    return im
b=Image.new('RGBA',(160,56)); b.paste(bridge(tone('3c2414 6a4424 8c6034 c09050'),False),(0,0)); b.paste(bridge(tone('2c3038 4a505c 6c7480 a0a8b0'),True),(80,0))
b.save(os.path.join(HERE,'game','bridge.png'))
