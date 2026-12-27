# Two relics that bring the fallen home, drawn in the manner of the others: a green stone in silver, a flask of cordial.
import math
import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageChops
S=6; N=128
def lay(): return Image.new('L',(N*S,N*S),0)
def P(pts): return [(x*S,y*S) for x,y in pts]
def mask(f):
    m=lay(); f(ImageDraw.Draw(m)); return m
yy,xx=np.mgrid[0:N*S,0:N*S]/S
def ramp(t,cols):
    t=np.clip(t,0,1)*(len(cols)-1); i=np.minimum(t.astype(int),len(cols)-2); f=(t-i)[...,None]
    c=np.array(cols,float); return c[i]*(1-f)+c[i+1]*f
def paint(img,m,t,cols):
    a=np.asarray(m)[...,None]/255.; img[...,:3]=img[...,:3]*(1-a)+ramp(t,cols)*a; img[...,3]=np.maximum(img[...,3],np.asarray(m))
def dome(m,r): # soft height map, lit from the upper left
    h=np.asarray(m.filter(ImageFilter.GaussianBlur(r*S)),float)/255
    gy,gx=np.gradient(h); return np.clip(.5+(gx+gy)*S*r*1.5,0,1)
SILVER=[(30,34,46),(74,84,102),(132,144,162),(196,206,216),(248,250,252)]
GREEN=[(4,34,24),(8,82,50),(22,140,82),(84,206,128),(214,255,222)]
GOLD=[(74,38,8),(150,84,16),(214,146,34),(246,206,92),(255,246,196)]
GLASS=[(28,44,58),(70,100,116),(128,164,176),(196,222,226),(250,255,255)]
WOOD=[(38,20,12),(84,48,26),(132,84,44),(176,122,70),(212,164,106)]
def out(img,name):
    rgb=Image.fromarray(np.clip(img,0,255).astype('uint8'),'RGBA').resize((N,N),Image.BOX)
    a=np.asarray(rgb.getchannel('A'))>120
    q=Image.fromarray(np.asarray(rgb)[...,:3].copy()).quantize(40,dither=Image.Dither.NONE).convert('RGB')
    px=np.zeros((N,N,4),'uint8'); px[...,:3]=np.asarray(q); px[...,3]=a*255
    ring=np.zeros_like(a)
    for dx,dy in ((1,0),(-1,0),(0,1),(0,-1)): ring|=np.roll(a,(dy,dx),(0,1))
    ring&=~a; px[ring]=(14,14,20,255)
    Image.fromarray(px,'RGBA').resize((256,256),Image.NEAREST).save('game/relics/relic_%s.png'%name)

# the stone
img=np.zeros((N*S,N*S,4))
def leaf(cx,cy,ang,l,w):
    pts=[]
    for i in range(41):
        t=i/40; pts.append((t*l,w*math.sin(math.pi*t)**.8))
    pts+= [(x,-y) for x,y in reversed(pts)]
    c,s=math.cos(ang),math.sin(ang); return [(cx+x*c-y*s,cy+x*s+y*c) for x,y in pts]
for k,(a,l,w) in enumerate([(-90,58,11),(90,58,11),(-128,50,10),(-52,50,10),(128,50,10),(52,50,10),(-162,46,10),(-18,46,10),(162,46,10),(18,46,10)]):
    m=mask(lambda d:d.polygon(P(leaf(64,64,math.radians(a),l,w)),fill=255))
    paint(img,m,dome(m,2.6)*.9+.05,SILVER)
    v=mask(lambda d:d.line(P([(64+20*math.cos(math.radians(a)),64+20*math.sin(math.radians(a))),(64+(l-5)*math.cos(math.radians(a)),64+(l-5)*math.sin(math.radians(a)))]),fill=170,width=S))
    paint(img,v,np.full((N*S,N*S),.18),SILVER)
m=mask(lambda d:d.ellipse(P([(33,27),(95,101)])[0]+P([(33,27),(95,101)])[1],fill=255)); paint(img,m,dome(m,4)*.9+.08,SILVER)
for i in range(26):
    a=i/26*math.tau; x,y=64+28*math.cos(a),64+34*math.sin(a)
    b=mask(lambda d:d.ellipse((x*S-2*S,y*S-2*S,x*S+2*S,y*S+2*S),fill=255)); paint(img,b,.72-((xx-x)+(yy-y))/7,SILVER)
rim=[(64+25*math.cos(i/12*math.tau+.26),64+31*math.sin(i/12*math.tau+.26)) for i in range(12)]
tab=[(64+13*math.cos(i/12*math.tau+.26),63+17*math.sin(i/12*math.tau+.26)) for i in range(12)]
m=mask(lambda d:d.ellipse((38*S,32*S,90*S,96*S),fill=255)); paint(img,m,np.full((N*S,N*S),.05),GREEN)
for i in range(12):
    j=(i+1)%12; mid=(i+.5)/12*math.tau+.26
    for tri,off in (([rim[i],rim[j],tab[i]],0),([rim[j],tab[j],tab[i]],.1)):
        f=mask(lambda d:d.polygon(P(tri),fill=255)); paint(img,f,np.full((N*S,N*S),.42-.34*math.cos(mid-math.radians(48))+off),GREEN)
f=mask(lambda d:d.polygon(P(tab),fill=255)); paint(img,f,.78-(yy-46)/46-(xx-64)/70,GREEN)
f=mask(lambda d:d.polygon(P([(56,50),(66,48),(58,66),(53,62)]),fill=235)); paint(img,f,np.full((N*S,N*S),1.),GREEN)
f=mask(lambda d:d.polygon(P([(68,76),(74,70),(72,78)]),fill=200)); paint(img,f,np.full((N*S,N*S),.86),GREEN)
out(img,'elessar')

# the flask, leaning a little
img=np.zeros((N*S,N*S,4))
def rot(pts,a=math.radians(12)):
    c,s=math.cos(a),math.sin(a); return [(64+(x-64)*c-(y-64)*s,64+(x-64)*s+(y-64)*c) for x,y in pts]
def curve(prof): return rot([(64+w,y) for w,y in prof]+[(64-w,y) for w,y in reversed(prof)])
body=[]
for i in range(61):
    y=40+i*1.2; t=(y-40)/72
    body.append((8+27*math.sin(math.pi*min(1,t*1.02)**1.15)**.72 if t<.93 else 15,y))
m=mask(lambda d:d.polygon(P(curve(body)),fill=255)); paint(img,m,dome(m,7)*.75+.12,GLASS)
inner=[(max(0,w-4.5),y) for w,y in body if 62<y<107]
f=mask(lambda d:d.polygon(P(curve(inner)),fill=255)); paint(img,f,.92-((xx-64)*.9+(yy-60)*.75)/62,GOLD)
top=mask(lambda d:d.line(P(rot([(64-inner[0][0],62.6),(64+inner[0][0],62.6)])),fill=255,width=2*S)); paint(img,top,np.full((N*S,N*S),.95),GOLD)
hi=mask(lambda d:d.line(P(rot([(44,60),(40,74),(41,88),(46,98)])),fill=220,width=3*S,joint='curve')); paint(img,hi,np.full((N*S,N*S),1.),GLASS)
neck=[(7.5,24),(7,30),(7.5,42)]
m=mask(lambda d:d.polygon(P(curve(neck)),fill=255)); paint(img,m,dome(m,4)*.8+.12,GLASS)
for y,w in ((42,11),(24,10)):
    m=mask(lambda d:d.polygon(P(curve([(w,y-2.6),(w+1,y),(w,y+2.6)])),fill=255)); paint(img,m,.8-(xx-54)/26,SILVER)
m=mask(lambda d:d.polygon(P(curve([(7,10),(8,13),(6,22)])),fill=255)); paint(img,m,.85-(xx-60)/24,WOOD)
# silver leaves holding the belly
for a in (-152,-118,-90,-62,-28):
    m=mask(lambda d:d.polygon(P(rot(leaf(64,114,math.radians(a),30 if a!=-90 else 34,4.6))),fill=255)); paint(img,m,dome(m,2.4)*.9+.06,SILVER)
m=mask(lambda d:d.polygon(P(curve([(17,108),(20,113),(18,117)])),fill=255)); paint(img,m,.85-(xx-40)/50,SILVER)
cord=[(74,43),(88,40),(98,48),(101,62),(96,74),(104,86)]
def bez(p,n=12):
    o=[]
    q=[p[0]]+p+[p[-1]]
    for i in range(1,len(q)-2):
        for k in range(n):
            t=k/n; o.append(tuple(.5*(2*q[i][d]+(q[i+1][d]-q[i-1][d])*t+(2*q[i-1][d]-5*q[i][d]+4*q[i+1][d]-q[i+2][d])*t*t+(3*q[i][d]-q[i-1][d]-3*q[i+1][d]+q[i+2][d])*t**3) for d in (0,1)))
    return o
m=mask(lambda d:d.line(P(bez(cord)),fill=255,width=int(3.4*S),joint='curve')); paint(img,m,.5+.35*np.sin((xx-yy)*1.6),WOOD)
out(img,'miruvor')
