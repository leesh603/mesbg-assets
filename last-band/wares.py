# Icons for the newer relics, gear and supplies. Shapes are puffed up by their distance to the edge, lit from the
# upper left and grained. Some start from an older icon and are re-metalled. They land in icons/; dots.py then turns
# everything there, old and new, into pixel art of one kind.
# python3 wares.py [id ...]
import sys, math
import numpy as np, cv2
from PIL import Image
S=4; N=128; W=N*S
rng=np.random.default_rng(7)
yy,xx=np.mgrid[0:W,0:W].astype(np.float32)/S
def hexes(*c): return np.array([[int(h[i:i+2],16) for i in (0,2,4)] for h in c],np.float32)
STEEL=hexes('14161c','3a404c','707a88','aeb8c4','f2f6fa'); GOLD=hexes('2c1504','7a4410','c48426','ecc256','fff4c0')
IRON=hexes('0c0d11','24272e','474c56','7d8490','c6ccd4'); WOOD=hexes('1c0e06','4a2a14','7c4c26','a97644','d6ac74')
LEATHER=hexes('180b05','43220f','6e3d1f','99602f','c8925a'); BONE=hexes('3a2c1c','846c4c','c0a880','e8dab8','fffaea')
RED=hexes('220404','5e0c0c','9c1c18','d0483a','f8a890'); GREEN=hexes('06180a','1a4420','347a36','6cb258','c6eca0')
BLUE=hexes('060c22','142c5c','2a5a9e','62a0d8','d0f0ff'); STONE=hexes('16171a','3c3e42','66686a','97988f','d0d0c4')
BLACK=hexes('050506','121317','25272d','4c5059','a4aab6'); CLAY=hexes('240e06','64301a','9c5630','c98656','f0c49c')
PALE=hexes('2c3036','6c747a','a8b0b2','dce2e0','ffffff'); LEAF=hexes('0a1a08','24481a','46782c','7cae4a','cfe89a')
CLOTH=hexes('0a1226','1c3058','345488','6488b8','b8d4ec'); PARCH=hexes('3c2810','8a683a','c4a468','e8d49e','fff6d4')
FIRE=hexes('6c1404','d2480a','ff9a1e','ffdc5a','fffbe0'); GHOST=hexes('04201c','0c5a48','28a47c','7cf0b8','eafff4')
WINE=hexes('16040e','4a0c2a','802046','b85070','f0b0c0'); HIDE=hexes('1a120a','4a3620','7a5c38','a88a5c','dcc498')

def noise(sx,sy,oct=3):
    out=np.zeros((W,W),np.float32); amp=1.
    for o in range(oct):
        h,w=max(2,int(N/sy*2**o)),max(2,int(N/sx*2**o))
        out+=amp*cv2.resize(rng.standard_normal((h,w)).astype(np.float32),(W,W),interpolation=cv2.INTER_CUBIC); amp*=.6
    return out/1.5
TEX={'metal':lambda:noise(14,2.5),'wood':lambda:noise(26,1.6),'woodv':lambda:noise(1.6,26),'leather':lambda:noise(4,4),'stone':lambda:noise(9,9,4),'cloth':lambda:noise(3,12),'fur':lambda:noise(1.4,7),'none':lambda:np.zeros((W,W),np.float32)}
def blank(): return np.zeros((W,W),np.uint8)
def pt(p): return np.round(np.array(p,np.float32)*S*16).astype(np.int32)
def poly(p):
    m=blank(); cv2.fillPoly(m,[pt(p)],255,cv2.LINE_AA,4); return m
def curve(p,closed=False,n=14):
    q=[p[-1]]+list(p)+[p[0],p[1]] if closed else [p[0]]+list(p)+[p[-1]]
    o=[]
    for i in range(1,len(q)-2):
        a,b,c,d=[np.array(v,float) for v in q[i-1:i+3]]
        for k in range(n):
            t=k/n; o.append(tuple(.5*(2*b+(c-a)*t+(2*a-5*b+4*c-d)*t*t+(3*b-a-3*c+d)*t**3)))
    if not closed: o.append(tuple(p[-1]))
    return o
def blob(p): return poly(curve(p,True))
def ell(cx,cy,rx,ry=None,a=0):
    ry=rx if ry is None else ry; c,s=math.cos(math.radians(a)),math.sin(math.radians(a))
    return poly([(cx+rx*math.cos(t)*c-ry*math.sin(t)*s,cy+rx*math.cos(t)*s+ry*math.sin(t)*c) for t in np.linspace(0,math.tau,72,endpoint=False)])
def rect(x,y,w,h,r=0):
    m=blank()
    if r<=0: return poly([(x,y),(x+w,y),(x+w,y+h),(x,y+h)])
    return poly([(x+w-r+r*math.cos(t),y+h-r+r*math.sin(t)) for t in np.linspace(0,math.pi/2,9)]+[(x+r+r*math.cos(t),y+h-r+r*math.sin(t)) for t in np.linspace(math.pi/2,math.pi,9)]+[(x+r+r*math.cos(t),y+r+r*math.sin(t)) for t in np.linspace(math.pi,1.5*math.pi,9)]+[(x+w-r+r*math.cos(t),y+r+r*math.sin(t)) for t in np.linspace(1.5*math.pi,math.tau,9)])
def line(p,w,w2=None,smooth=True):
    q=curve(p) if smooth and len(p)>2 else p; w2=w if w2 is None else w2; m=blank()
    if len(q)==2: q=[tuple(np.array(q[0])*(1-t)+np.array(q[1])*t) for t in np.linspace(0,1,24)]
    for i in range(len(q)-1):
        r=w+(w2-w)*i/max(1,len(q)-2); r2=w+(w2-w)*(i+1)/max(1,len(q)-2)
        a,b=np.array(q[i]),np.array(q[i+1]); d=b-a; l=np.hypot(*d) or 1; nrm=np.array([-d[1],d[0]])/l/2
        m=cv2.max(m,poly([a+nrm*r,b+nrm*r2,b-nrm*r2,a-nrm*r])); m=cv2.max(m,ell(*a,r/2))
    return cv2.max(m,ell(*q[-1],w2/2))
def cut(a,*b):
    for m in b: a=cv2.min(a,255-m)
    return a
def both(a,b): return cv2.min(a,b)
def join(*a):
    o=a[0]
    for m in a[1:]: o=cv2.max(o,m)
    return o
def spin(m,a,cx=64,cy=64,k=1.,dx=0,dy=0):
    M=cv2.getRotationMatrix2D((cx*S,cy*S),-a,k); M[0,2]+=dx*S; M[1,2]+=dy*S
    return cv2.warpAffine(m,M,(W,W),flags=cv2.INTER_AREA)

class Pic:
    def __init__(s): s.c=np.zeros((W,W,3),np.float32); s.a=np.zeros((W,W),np.float32)
    # R: how far in from the edge the surface still curves. add: extra height.
    def put(s,m,ramp,R=6,tex='metal',amt=.07,gloss=.35,base=.0,shade=.5,add=None,edge=.35,cast=3.):
        d=cv2.distanceTransform((m>127).astype(np.uint8),cv2.DIST_L2,5)/S
        t=np.clip(d/R,0,1); h=np.sqrt(1-(1-t)**2)*R
        if add is not None: h=h+add
        h=cv2.GaussianBlur(h.astype(np.float32),(0,0),S*.7)
        gx=cv2.Sobel(h,cv2.CV_32F,1,0,ksize=3)/8*S; gy=cv2.Sobel(h,cv2.CV_32F,0,1,ksize=3)/8*S
        nz=1/np.sqrt(1+gx*gx+gy*gy); nx,ny=-gx*nz,-gy*nz
        lit=nx*-.52+ny*-.62+nz*.58
        half=np.clip(nx*-.36+ny*-.42+nz*.83,0,1)**26
        v=.10+shade*np.clip(lit,-.2,1)+base+.10*(1-(xx+yy)/128)+amt*TEX[tex]()+gloss*half
        v-=edge*np.clip(1-d/1.6,0,1)*.6
        x=np.clip(v,0,1)*(len(ramp)-1); i=np.minimum(x.astype(int),len(ramp)-2); f=(x-i)[...,None]
        col=ramp[i]*(1-f)+ramp[i+1]*f
        k=m.astype(np.float32)/255
        if cast:
            sh=cv2.GaussianBlur(np.roll(k,(int(1.6*S),int(1.2*S)),(0,1)),(0,0),cast*S*.45)*.62*(1-k)
            s.c*=(1-sh[...,None])
        s.c=s.c*(1-k[...,None])+col*k[...,None]; s.a=np.maximum(s.a,k); return s
    def flat(s,m,c,a=1.,clip=False):
        k=m.astype(np.float32)/255*a
        if clip: k=k*s.a
        s.c=s.c*(1-k[...,None])+np.array(c,np.float32)*k[...,None]; s.a=np.maximum(s.a,k); return s
    def glow(s,cx,cy,r,c,a=1.,clip=True):
        k=np.exp(-((xx-cx)**2+(yy-cy)**2)/(r*r))*a
        if clip: k=k*s.a
        s.c=np.clip(s.c+np.array(c,np.float32)*k[...,None],0,255); return s
    def gem(s,cx,cy,rx,ry,ramp,a=0):
        s.put(ell(cx,cy,rx+1.4,ry+1.4,a),GOLD,2,gloss=.5)
        s.put(ell(cx,cy,rx,ry,a),ramp,max(rx,ry),'none',0,.8,.06,.55)
        s.flat(ell(cx-rx*.32,cy-ry*.36,rx*.24,ry*.2,a-30),(255,255,255),.85); s.glow(cx+rx*.3,cy+ry*.4,rx*.7,ramp[3]*.35); return s
    def old(s,path,flip=False,f=None):
        im=Image.open('icons/'+path).convert('RGBA').resize((W,W),Image.LANCZOS)
        if flip: im=im.transpose(Image.FLIP_LEFT_RIGHT)
        px=np.asarray(im).astype(np.float32); s.c=px[...,:3].copy(); s.a=(px[...,3]/255).copy(); return s
    # Re-metal the parts of an older icon that sel(hue, sat, val, x, y) picks.
    def remap(s,ramp,sel=lambda h,q,v,x,y:np.ones_like(v,bool),gain=1.,lift=0.):
        hsv=cv2.cvtColor(np.clip(s.c,0,255).astype(np.uint8),cv2.COLOR_RGB2HSV).astype(np.float32)
        k=cv2.GaussianBlur(sel(hsv[...,0]*2,hsv[...,1]/255,hsv[...,2]/255,xx,yy).astype(np.float32),(0,0),1.2)[...,None]
        g=np.clip((s.c@np.array([.3,.59,.11],np.float32))/255*gain+lift,0,1)*(len(ramp)-1)
        i=np.minimum(g.astype(int),len(ramp)-2); f=(g-i)[...,None]
        s.c=s.c*(1-k)+(ramp[i]*(1-f)+ramp[i+1]*f)*k; return s
    def save(s,path):
        img=np.dstack([np.clip(s.c,0,255),s.a*255]); pre=img.copy(); pre[...,:3]*=s.a[...,None]
        sm=cv2.resize(pre,(N,N),interpolation=cv2.INTER_AREA); al=sm[...,3:]/255
        rgb=np.where(al>.02,sm[...,:3]/np.maximum(al,.02),0); a=al[...,0]>.5
        bl=cv2.GaussianBlur(rgb,(0,0),.8); rgb=np.clip(rgb+.55*(rgb-bl),0,255)
        q=np.asarray(Image.fromarray(rgb.astype(np.uint8)).quantize(72,dither=Image.Dither.NONE).convert('RGB'))
        out=np.zeros((N,N,4),np.uint8); out[...,:3]=q; out[...,3]=a*255
        ring=np.zeros_like(a)
        for dx,dy in ((1,0),(-1,0),(0,1),(0,-1)): ring|=np.roll(a,(dy,dx),(0,1))
        out[ring&~a]=(14,14,20,255)
        Image.fromarray(out).resize((256,256),Image.NEAREST).save('icons/'+path)

ICONS={}
def icon(path):
    def keep(f): ICONS[path.split('/')[-1][:-4].replace('relic_','')]=(path,f); return f
    return keep
def leaf(p,cx,cy,a,l,w,ramp=LEAF):
    m=spin(poly([(cx+t*l,cy+w*math.sin(math.pi*t)**.8) for t in np.linspace(0,1,24)]+[(cx+t*l,cy-w*math.sin(math.pi*t)**.8) for t in np.linspace(1,0,24)]),a,cx,cy)
    p.put(m,ramp,w,'cloth',.08,.15); e=(cx+l*.9*math.cos(math.radians(a)),cy+l*.9*math.sin(math.radians(a)))
    p.flat(line([(cx,cy),e],1.),ramp[1],.7,True); return p
def coin(p,cx,cy,r,ry,a=0):
    p.put(ell(cx,cy+2,r,ry,a),GOLD,1.5,base=-.22,gloss=.1); p.put(ell(cx,cy,r,ry,a),GOLD,2.,gloss=.5,base=.04)
    p.put(ell(cx,cy,r*.62,ry*.62,a),GOLD,1.5,base=-.05,gloss=.2,cast=0); return p

exec(open('wares_set.py').read())
if __name__=='__main__':
    for k in (sys.argv[1:] or ICONS):
        p=Pic(); ICONS[k][1](p); p.save(ICONS[k][0])
