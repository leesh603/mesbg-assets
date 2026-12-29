# Every relic, piece of gear and supply as pixel art of one kind: one grid, one palette, one outline.
# The drawings lie in icons/, the finished icons go to game/. python3 dots.py [relics/relic_narya ...]
import sys, glob, os
import numpy as np, cv2
from PIL import Image
G=48; FIT=46; UP=5
RAMPS={
 'steel':'1b1e2a 343c4e 56627a 8492a6 b6c4d0 e8f0f4','iron':'16161c 2a2b34 444854 666c78 92989e','gold':'3a1c10 6e3a14 a8641c d8982c f4cc54 fff2a8',
 'wood':'24130e 442414 6a3c1e 92602e bc8a48 dcb878','hide':'2a1a16 503022 7a4c30 a4744a','bone':'5c4c40 94806a c4b290 e8dcba fffbe8',
 'red':'300c14 6a1420 a82428 dc4c38 f89070','fire':'8c2410 e05a14 fc9c24 ffdc60','green':'10241c 1c4a2c 327438 60a044 a4cc5c','teal':'0c2c30 146054 28a080 78e0b0 d8ffe4',
 'blue':'10183c 1e3a74 2e68b0 58a4dc a8dcf4','violet':'1e1238 40286c 7048a8 a884dc e0c8f8','rose':'541838 98305c d86c90','stone':'22211f 403e3a 666258 928c7c c0baa4'}
PAL=np.array([[int(h[i:i+2],16) for i in (0,2,4)] for r in RAMPS.values() for h in r.split()],np.uint8)
INK=(18,13,20)
# Drawings whose colour falls between two ramps: the ramps they may not use.
SHUN={'relic_vilya':'violet rose','relic_cloak':'steel iron stone bone teal','elven_cloak_eq':'stone bone teal iron wood hide gold fire'}
OF=[k for k,v in RAMPS.items() for _ in v.split()]
def lab(a): return cv2.cvtColor(np.asarray(a,np.float32).reshape(1,-1,3)/255,cv2.COLOR_RGB2LAB)[0]
PLAB=lab(PAL)
def near(rgb,pal=None):
    pal=np.arange(len(PAL)) if pal is None else pal
    q=lab(rgb); d=((q[:,None]-PLAB[pal][None])**2*np.array([1.,1.25,1.25])).sum(2); return pal[d.argmin(1)],d.min(1)
def dots(im,colours=16,fit=FIT,shun=''):
    a=np.asarray(im.convert('RGBA')).astype(np.float32); A=a[...,3]/255
    ys,xs=np.where(A>.5); a=a[ys.min():ys.max()+1,xs.min():xs.max()+1]; A=a[...,3:]/255
    h,w=a.shape[:2]; k=fit/max(h,w); tw,th=max(1,round(w*k)),max(1,round(h*k))
    # Darkest outline pixels of the drawing would muddy the cells: they count half.
    lum=a[...,:3]@np.array([.3,.59,.11],np.float32); wt=A*np.where(lum<34,.45,1)[...,None]
    c=cv2.resize(a[...,:3]*wt,(tw,th),interpolation=cv2.INTER_AREA); s=cv2.resize(wt[...,0],(tw,th),interpolation=cv2.INTER_AREA)[...,None]
    al=cv2.resize(A[...,0],(tw,th),interpolation=cv2.INTER_AREA); c=c/np.maximum(s,.01); on=al>.42
    # Punch: spread the light, then lift edges so that shapes read at this size.
    m=c[on]; L=m@np.array([.3,.59,.11]); lo,hi=np.percentile(L,4),np.percentile(L,97)
    f=np.clip((c@np.array([.3,.59,.11])-lo)/max(hi-lo,40),0,1.1); want=(26+f*204)*.45+(c@np.array([.3,.59,.11]))*.55*1.12
    c=c*(.45+.55*want/np.maximum(c@np.array([.3,.59,.11]),6))[...,None]
    b=cv2.GaussianBlur(c,(0,0),1.1); c=np.clip(c+.55*(c-b),0,255)
    px=c[on]; may=np.array([j for j in range(len(PAL)) if OF[j] not in shun.split()]); i,_=near(px,may); n=np.bincount(i,minlength=len(PAL)); keep=np.argsort(-n)[:colours]; keep=keep[n[keep]>0]
    i,_=near(px,keep); g=np.full((th,tw),-1); g[on]=i
    # Lone dots go with their neighbours unless they are a spark of light.
    for _ in range(3):
        o=g.copy()
        for y in range(th):
            for x in range(tw):
                if g[y,x]<0: continue
                q=[g[v,u] for v in range(max(0,y-1),min(th,y+2)) for u in range(max(0,x-1),min(tw,x+2)) if (u,v)!=(x,y) and g[v,u]>=0]
                if len(q)>4 and q.count(g[y,x])<2:
                    e=max(set(q),key=q.count)
                    if q.count(e)>=3 and e!=g[y,x] and abs(PLAB[g[y,x]][0]-PLAB[e][0])<(20 if q.count(g[y,x]) else 30): o[y,x]=e
        g=o
    out=np.zeros((G,G,4),np.uint8); oy,ox=(G-th)//2,(G-tw)//2; cell=np.zeros((th,tw,4),np.uint8); cell[on]=np.c_[PAL[g[on]],np.full(on.sum(),255)]
    out[oy:oy+th,ox:ox+tw]=cell; s=out[...,3]>0; ring=np.zeros_like(s)
    for dy,dx in ((0,1),(0,-1),(1,0),(-1,0)): ring|=np.roll(s,(dy,dx),(0,1))
    out[ring&~s]=(*INK,255); return Image.fromarray(out)
if __name__=='__main__':
    names=sys.argv[1:] or [f[6:-4] for k in ('relics','gear','items') for f in sorted(glob.glob('icons/%s/*.png'%k))]
    for n in names:
        if n not in ('sites','realms'): dots(Image.open('icons/%s.png'%n),shun=SHUN.get(n.split('/')[-1],'')).resize((G*UP,G*UP),Image.NEAREST).save('game/%s.png'%n)
    # What stands on the field is one strip, two screen dots to a cell.
    for kind in ('sites','realms'):
        if sys.argv[1:] and kind not in sys.argv[1:]: continue
        fs=sorted(glob.glob('icons/%s/*.png'%kind)); strip=Image.new('RGBA',(G*2*len(fs),G*2))
        for i,f in enumerate(fs):
            im=dots(Image.open(f),fit=40); a=np.asarray(im)[...,3]>0; low=np.where(a.any(1))[0].max(); strip.paste(im.resize((G*2,G*2),Image.NEAREST),(i*G*2,(G-1-low)*2))
        strip.save('game/%s.png'%kind)
