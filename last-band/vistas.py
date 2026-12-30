# The places along the road, painted dot by dot: python3 vistas.py [name ...]  ->  game/vistas/<name>.png, 640x288, shown 2.5 times as large.
import os,sys,math
import numpy as np
from PIL import Image,ImageDraw
W,H=640,288
OUT=os.path.join(os.path.dirname(os.path.abspath(__file__)),'game','vistas')
BAYER=np.array([[0,8,2,10],[12,4,14,6],[3,11,1,9],[15,7,13,5]])/16.0+1/32
DITHER=np.tile(BAYER,(H//4,W//4))
YY,XX=np.mgrid[0:H,0:W]
def C(s): return [np.array([int(h[i:i+2],16) for i in (0,2,4)],float) for h in s.split()]
class Art:
    def __init__(s,seed): s.r=np.random.default_rng(seed); s.p=np.zeros((H,W,3)); s.flat=H
    def n1(s,n,oct=5,rough=.5,first=4):
        out=np.zeros(n); a=1.0; f=first
        for _ in range(oct):
            k=s.r.random(f+2); x=np.linspace(0,f,n,endpoint=False); i=x.astype(int); t=x-i; t=t*t*(3-2*t); out+=a*(k[i]*(1-t)+k[i+1]*t-.5); a*=rough; f*=2
        return out
    def n2(s,fx,fy,oct=4):
        out=np.zeros((H,W)); a=1.0; tot=0
        for _ in range(oct):
            k=s.r.random((fy+2,fx+2)); x=XX/W*fx; y=YY/H*fy; i=x.astype(int); j=y.astype(int); u=x-i; v=y-j; u=u*u*(3-2*u); v=v*v*(3-2*v)
            out+=a*((k[j,i]*(1-u)+k[j,i+1]*u)*(1-v)+(k[j+1,i]*(1-u)+k[j+1,i+1]*u)*v); tot+=a; a*=.5; fx*=2; fy*=2
        return out/tot
    def ramp(s,mask,val,cols): # val 0..1 over the colours, broken up by an ordered pattern
        k=np.clip(val,0,.999)*(len(cols)-1); i=k.astype(int); up=(k-i)>DITHER; i=np.clip(i+up,0,len(cols)-1); s.p[mask]=np.array(cols)[i][mask]
    def sky(s,cols,to): s.ramp(YY<=H,np.clip(YY/float(to),0,1),C(cols)) # down to the foot, so that no gap shows at the horizon
    def stars(s,n,to,col='cfd8f0'):
        for _ in range(n):
            x,y=s.r.integers(0,W),int(s.r.random()**1.5*to); k=s.r.random(); s.p[y,x]=C(col)[0]*(.45+.55*k)
            if k>.94:
                for a,b in ((1,0),(-1,0),(0,1),(0,-1)):
                    if 0<=y+b<H and 0<=x+a<W: s.p[y+b,x+a]=C(col)[0]*.5
    def disc(s,x,y,r,cols,halo=0,glow=None):
        d=np.hypot(XX-x,YY-y)
        if halo:
            g=C(glow)[0]
            for k in range(3,0,-1):
                m=(d<r+halo*k/3)&(DITHER<.34); s.p[m]=s.p[m]*.72+g*.28
        c=C(cols); s.p[d<=r]=c[0]
        if len(c)>1: s.p[(d<=r)&(np.hypot(XX-x+r*.35,YY-y+r*.3)>r*.95)]=c[1]
    def clouds(s,cols,y0,y1,cut=.56,fx=5,fy=9):
        n=s.n2(fx,fy); band=np.clip(np.minimum((YY-y0)/18.0,(y1-YY)/18.0),0,1); v=n*(.6+.4*band); m=(v>cut)&(YY>=y0)&(YY<=y1)&(band>0)
        up=np.roll(v,3,0); c=C(cols); lit=(v-up); idx=np.clip(((lit*22)+.55+(v-cut)*-2)*len(c),0,len(c)-.01)
        s.p[m]=np.array(c)[np.clip((idx+DITHER*.6).astype(int),0,len(c)-1)][m]
    def peaks(s,base,tops,cols,snow=None,lit=-1): # each: x, top, half width
        c=C(cols)
        for (px,py,wd) in tops:
            h=base-py; edge=np.cumsum(s.r.normal(0,1.1,h+1)); edge-=np.linspace(0,edge[-1],h+1)*.6
            le=np.cumsum(np.abs(s.r.normal(wd/h,1.0,h+1))); re=np.cumsum(np.abs(s.r.normal(wd/h,1.0,h+1))); le*=wd/le[-1]; re*=wd/re[-1]
            fold=s.n1(W*2,6,.7,16)
            for k in range(h+1):
                y=py+k
                if not 0<=y<H: continue
                x0,x1=int(px-le[k]),int(px+re[k]); mid=px+edge[k]*1.6
                for x in range(max(0,x0),min(W,x1+1)):
                    t=(x-mid)*lit; f=fold[int(x*1.0+k*(.9 if x<mid else -.9))%len(fold)]
                    b=(2 if t>0 else 0)+(1 if f>.12 else 0)
                    col=c[min(b,len(c)-1)]
                    if snow is not None and k<h*.42+f*26: col=C(snow)[0 if t>0 and f>-.25 else 1]
                    s.p[y,x]=col
    def hills(s,y,amp,cols,first=3,rough=.45,tex=.5,to=H,edge=None):
        c=C(cols); h=(y+s.n1(W,5,rough,first)*amp).astype(int); m=(YY>=h[None,:])&(YY<to); n=s.n2(40,40,3); v=np.clip((YY-h[None,:])/float(max(1,to-y)),0,1)
        s.ramp(m,np.clip(1-v*1.15+(n-.5)*tex,0,1),c)
        if edge:
            for x in range(W):
                if 0<=h[x]<H: s.p[h[x],x]=C(edge)[0]
        return h
    def pine(s,x,y,h,cols,lit=-1):
        c=C(cols); w=h*.30
        for k in range(h):
            yy=int(y-h+k); t=k/float(h); lay=(t*h/6.0)%1.0; half=max(0,w*t*(.55+.45*lay)+s.r.normal(0,.5))
            if t>.93: half=max(1,h*.03)
            if 0<=yy<H:
                a,b=max(0,int(x-half)),min(W,int(x+half)+1)
                for q in range(a,b):
                    d=(q-x)*lit/max(1,half); s.p[yy,q]=c[0 if d<.05 else (2 if d>.55 and lay>.35 and len(c)>2 else 1)]
    def forest(s,y,n,hmin,hmax,cols,amp=4,x0=0,x1=W,skip=None):
        line=s.n1(W,3,.5,4)*amp
        for x in sorted(s.r.integers(x0,x1,n),key=lambda q:s.r.random()):
            if skip and skip[0]<x<skip[1]: continue
            s.pine(int(x),int(y+line[min(W-1,int(x))]),int(s.r.integers(hmin,hmax+1)),cols)
        for x in range(x0,x1):
            if skip and skip[0]<x<skip[1]: continue
            s.p[int(y+line[x])-2:int(y+line[x])+4,x]=C(cols)[0]
    def fog(s,y,thick,col,k=.5,wave=8):
        n=s.n1(W,4,.5,5)*wave; d=np.abs(YY-(y+n[None,:]))/float(thick); a=np.clip(1-d,0,1)*k*1.6; m=a>DITHER; s.p[m]=s.p[m]*.45+C(col)[0]*.55
    def tufts(s,n,y0,y1,cols,h=(3,8),x0=0,x1=W):
        c=C(cols)
        for y in sorted(s.r.integers(y0,y1,n)):
            x=int(s.r.integers(x0,x1))
            for b in range(s.r.integers(3,7)):
                ln=int(s.r.integers(h[0],h[1]+1)*(0.6+.7*(y-y0)/max(1,y1-y0))); lean=s.r.normal(0,.35)
                for k in range(ln):
                    q=int(x+b*1.6-4+lean*k); w=y-k
                    if 0<=q<W and 0<=w<H: s.p[w,q]=c[min(len(c)-1,int(k/float(ln)*len(c)))]
    def stones(s,n,y0,y1,cols,r=(2,6),x0=0,x1=W):
        c=C(cols)
        for y in sorted(s.r.integers(y0,y1,n)):
            x=int(s.r.integers(x0,x1)); a=int(s.r.integers(r[0],r[1]+1)); b=max(1,int(a*.6)); m=((XX-x)/float(a))**2+((YY-y)/float(b))**2<=1; top=m&((XX-x)/float(a)+(YY-y)/float(b)*1.6<-.35)
            s.p[m]=c[1]; s.p[top]=c[2]; s.p[m&(YY-y>b*.45)]=c[0]
    def poly(s,pts,col):
        i=Image.new('1',(W,H)); ImageDraw.Draw(i).polygon([tuple(p) for p in pts],1); m=np.array(i); s.p[m]=C(col)[0] if isinstance(col,str) else col; return m
    def rect(s,x,y,w,h,col): s.p[max(0,y):max(0,y+h),max(0,x):max(0,x+w)]=C(col)[0]
    def line(s,pts,col,w=1):
        i=Image.new('1',(W,H)); ImageDraw.Draw(i).line([tuple(p) for p in pts],1,w); s.p[np.array(i)]=C(col)[0]
    def rough(s,m,cols,fx=60,fy=60,light=None): # stone or cloth inside a mask
        n=s.n2(fx,fy,3); v=(n-.25)*1.6
        if light is not None: v=v+light
        s.ramp(m,np.clip(v,0,1),C(cols))
    def masonry(s,x,y,w,h,cols,bw=9,bh=5,lit=1):
        c=C(cols); 
        for k,yy in enumerate(range(y,y+h,bh)):
            off=(k%2)*(bw//2)
            for xx in range(x-off,x+w,bw):
                t=s.r.random(); a,b=max(x,xx),min(x+w,xx+bw); sh=.5*(1-(a-x)/max(1,w)) if lit>0 else .5*(a-x)/max(1,w)
                i=min(len(c)-1,1+int((t*.6+sh)*(len(c)-1)))
                s.p[max(0,yy):min(y+h,yy+bh,H),max(0,a):max(0,b)]=c[i]; s.p[max(0,min(H-1,yy+bh-1)),max(0,a):max(0,b)]=c[0]
                if b-1<W and b>0: s.p[max(0,yy):min(y+h,yy+bh,H),b-1]=c[0]
    def glow(s,x,y,r,col,k=.5,squash=1.0):
        d=np.hypot(XX-x,(YY-y)*squash)/r; a=np.clip(1-d,0,1)*k*1.5; m=a>DITHER; s.p[m]=np.minimum(255,s.p[m]+C(col)[0]*.42)
        m=a*.6>DITHER; s.p[m]=np.minimum(255,s.p[m]+C(col)[0]*.22)
    def shade(s,k=.35): # corners fall away
        d=np.hypot((XX-W/2)/(W*.62),(YY-H*.45)/(H*.8)); v=np.clip((d-.6)*8,0,5); s.p*=(1-np.floor(v+DITHER)/5*k*.9)[...,None]
    def save(s,name,colours=72):
        i=Image.fromarray(np.clip(s.p,0,255).astype('uint8')).quantize(colours,Image.MEDIANCUT,dither=Image.NONE); os.makedirs(OUT,exist_ok=True); i.save(os.path.join(OUT,name+'.png'),optimize=True)

def tent(a,x,y,w,h,cols,lit=False):
    c=cols.split(); a.poly([(x-w,y),(x-w*.12,y-h),(x+w*.12,y-h),(x+w,y)],c[1]); a.poly([(x-w,y),(x-w*.12,y-h),(x-w*.1,y)],c[2]); a.poly([(x+w*.12,y-h),(x+w,y),(x+w*.5,y)],c[0])
    a.poly([(x,y-h*.78),(x-w*.20,y),(x+w*.24,y)],'f0a848' if lit else '14121c')
    if lit: a.poly([(x+w*.02,y-h*.5),(x-w*.08,y),(x+w*.14,y)],'ffe090')
    a.line([(x,y-h-5),(x,y-h)],c[0]); a.line([(x-w,y),(x-w-7,y+3)],c[0]); a.line([(x+w,y),(x+w+7,y+3)],c[0]); a.line([(x-w*.12,y-h),(x-w,y)],c[3])
def banner(a,x,y,h,cols,dirn=1,torn=True):
    c=cols.split(); a.line([(x,y),(x+2,y-h)],'2a1c18',2); a.line([(x,y),(x+2,y-h)],'6a4a34'); a.poly([(x+1,y-h),(x+4,y-h),(x+2,y-h-7)],'a8a8b0')
    w=int(h*.5)
    pts=[(x+2,y-h+3)]+[(x+2+dirn*w*k/8.0,y-h+3+math.sin(k*.9)*2.2+k*.5) for k in range(9)]; low=[(x+2+dirn*w*k/8.0,y-h+3+h*.30+math.sin(k*.9+.5)*2.2+k*.3-(4 if torn and k%2 and k>3 else 0)) for k in range(8,-1,-1)]
    a.poly(pts+low,c[1]); a.poly([(p[0],p[1]) for p in pts]+[(p[0],p[1]+3) for p in pts[::-1]],c[2]); a.poly([(p[0],p[1]-3) for p in low]+[(p[0],p[1]) for p in low[::-1]],c[0])
def spear(a,x,y,h,lean): a.line([(x,y),(x+lean,y-h)],'1c1418',2); a.line([(x,y),(x+lean,y-h)],'6a5040'); a.poly([(x+lean-2,y-h),(x+lean+2,y-h),(x+lean*1.15,y-h-8)],'9aa0a8')
def broad(a,x,y,h,w,bark,leaf,seed_off=0): # an old broad tree
    c=C(bark)
    for k in range(h):
        t=k/float(h); half=w*(.42+.5*(t**4)*1.6+.12*abs(math.sin(k*.11))); cx=x+math.sin(k*.05+seed_off)*w*.35; yy=y-h+k
        if 0<=yy<H:
            for q in range(max(0,int(cx-half)),min(W,int(cx+half)+1)):
                d=(q-cx)/half; n=math.sin(q*1.3+math.sin(k*.13)*2.2)+math.sin(k*.21+q*.5)*.5; i=1+(d<-.25)+(d<-.6)-(d>.45); a.p[yy,q]=c[max(0,min(len(c)-1,int(i+(n>.9)-(n<-1.0))))]
    for (dx,dy,ln) in ((-1,-.5,h*.45),(1,-.62,h*.42),(-1,-.9,h*.3),(1,-.25,h*.3)):
        px,py=x,y-h*.72
        for k in range(int(ln)):
            px+=dx*.9; py+=dy+math.sin(k*.3)*.4; ww=max(1,int(w*.28*(1-k/ln)))
            a.rect(int(px),int(py),ww+1,ww+1,bark.split()[1]); a.rect(int(px),int(py),ww+1,1,bark.split()[2])
    if leaf:
        lc=C(leaf)
        for _ in range(int(h*1.5)):
            q=a.r.normal(0,1)*h*.42+x; e=y-h*.95+a.r.normal(0,1)*h*.17; r=a.r.integers(4,11); m=((XX-q)/r)**2+((YY-e)/(r*.55))**2<=1+.5*(DITHER-.5); a.p[m]=lc[0 if e>y-h*.88 else 1]; a.p[m&((YY-e)<-r*.2)]=lc[2 if e<y-h*.9 else 1]

def camp():
    a=Art(11); a.sky('0a0c22 121738 1c2650 2c3a68 46507c',190); a.stars(230,150); a.disc(486,48,15,'f4ecd0 c8bc9c',40,'6a78b0')
    a.clouds('18204a 24305e 34427a',70,130,.60,4,10)
    a.peaks(196,[(70,96,110),(210,120,90),(330,84,130),(470,112,100),(590,90,120)],'161c40 1c2550 2a3668 3a4880','7886b8 4c5a94',1)
    a.fog(186,16,'5a6898',.45); a.forest(200,90,18,34,'0a1228 101c38 18284a')
    a.hills(198,8,'060a14 0c1220 141c2c 1e2834',4); a.forest(214,26,44,78,'050914 0a1222 122036',4,0,150); a.forest(212,24,40,74,'050914 0a1222 122036',4,500,640)
    tent(a,168,226,44,42,'2a2430 4a3c44 6a5450 8a705c',True); tent(a,446,222,38,36,'22242e 3a3e4c 525868 707684'); tent(a,540,232,46,44,'2a2430 4a3c44 6a5450 8a705c',True)
    banner(a,238,226,56,'142a44 24486a 3c6c94'); 
    a.stones(26,232,284,'0e1018 262834 3a3c4a',(2,5)); a.tufts(150,222,287,'0c1a1c 16302c 28503c'); a.glow(320,250,140,'a04c18',.36,1.9); a.glow(168,214,46,'c07020',.4); a.glow(540,220,46,'c07020',.4)
    for k in range(3): a.line([(296+k*3,254+k),(344-k*4,250+k)],'3a2418',3); a.line([(298+k*14,250),(312+k*6,257)],'5a3820',2)
    a.stones(14,254,260,'141218 3a3438 5c5450',(3,5),288,352); a.shade(.4); a.save('camp')
def road():
    a=Art(23); a.sky('2a2a5c 5a3c74 a04c70 e07858 f8b060 fcd890',176); a.disc(420,140,20,'fff0c0 ffe0a0',70,'ffb060'); a.clouds('8c4068 c85c64 f0905c fcc880',26,120,.55,4,9)
    a.peaks(180,[(60,112,120),(180,126,90),(560,104,130),(300,140,90)],'5a3c6c 6c4876 8a5a80 a87088','e8b0a0 a06c8c',1); a.fog(172,16,'f0a878',.5)
    a.hills(178,16,'3a3040 4c4048 6a5848 8c7850',4,.45,.4); a.forest(190,40,12,24,'2a2438 382e40 584848',5); a.hills(204,12,'20281c 303c24 48582c 6c7c38 90984c',3,.4,.6)
    for y in range(200,H): # the road itself
        t=(y-200)/88.0; cx=300-60*t+math.sin(t*3)*40; half=8+t*120; m=np.zeros((H,W),bool); m[y]=np.abs(XX[y]-cx)<half; a.rough(m,'5a4030 7a5a3c 9c7a50 b89464',50,70)
        for q in (-.45,.4):
            x=int(cx+half*q); a.p[y,max(0,x):x+int(2+t*6)]=C('4a3428')[0]
    # the trader's wagon, shafts down, awning out
    x,y=386,262
    a.poly([(x-62,y-30),(x+58,y-30),(x+52,y-6),(x-56,y-6)],'5a3820'); a.rect(x-60,y-30,116,4,'8c5c30'); a.rect(x-58,y-19,112,2,'3c2414')
    a.poly([(x-66,y-32),(x-56,y-66),(x-30,y-76),(x+26,y-76),(x+52,y-66),(x+62,y-32)],'c8a468'); a.poly([(x-66,y-32),(x-56,y-66),(x-30,y-76),(x-24,y-76),(x-40,y-32)],'e8cc90')
    for k in range(-44,60,26): a.line([(x+k,y-32),(x+k*.8,y-74)],'8c6c40')
    a.poly([(x+34,y-70),(x+52,y-66),(x+62,y-32),(x+40,y-32)],'9c7c4c'); a.poly([(x-22,y-34),(x-16,y-62),(x+16,y-62),(x+22,y-34)],'2c1c18')
    for wx in (x-40,x+36):
        for r,c in ((17,'2a1a10'),(15,'7a5028'),(12,'2a1a10')): 
            d=np.hypot(XX-wx,YY-y+2); m=(d<=r); a.p[m]=C(c)[0] if r!=12 else a.p[m]*.35
        for k in range(8): a.line([(wx,y-2),(wx+13*math.cos(k*math.pi/4),y-2+13*math.sin(k*math.pi/4))],'8c5c30',1)
        a.disc(wx,y-2,3,'c89048')
    a.line([(x+62,y-48),(x+76,y-52)],'3c2414',2); a.rect(x+72,y-51,7,9,'ffd070'); a.rect(x+73,y-53,5,2,'3c2414'); a.glow(x+76,y-46,40,'ff9830',.5)
    for (bx,by,w,h) in ((300,262,20,16),(318,266,16,13),(462,264,22,18)): a.rect(bx,by-h,w,h,'6a4424'); a.rect(bx,by-h,w,2,'a47440'); a.rect(bx,by-h//2,w,1,'3c2414'); a.rect(bx+w//2,by-h,1,h,'3c2414')
    a.tufts(170,214,287,'26341c 4c6428 94a044',(3,8),0,200); a.tufts(150,226,287,'26341c 4c6428 94a044',(3,8),460,640); a.tufts(26,270,287,'26341c 4c6428 94a044',(3,6),330,460); a.pine(28,250,150,'141c20 20302c 3a5038'); a.pine(80,238,110,'141c20 20302c 3a5038'); a.shade(.35); a.save('road')
def wood():
    a=Art(31); a.sky('0c1c20 143028 1e4834 34683c 5c8c48',230)
    for k,(cols,n,w) in enumerate((('2c5c3c 386c40 48804a',26,5),('1c4430 265238 326440',20,9),('10302a 184032 22523a',13,14))):
        for x in np.linspace(-10,W+10,n)+a.r.normal(0,9,n): 
            c=C(cols); lean=a.r.normal(0,.05)
            for y in range(0,212+k*10):
                cx=x+lean*(y-100)+math.sin(y*.04+x)*2; half=w*(.5+.35*max(0,(y-150-k*10)/60.0)**2)
                for q in range(max(0,int(cx-half)),min(W,int(cx+half)+1)): a.p[y,q]=c[2 if q<cx-half*.3 and (y+q*3)%7 else (0 if q>cx+half*.4 else 1)]
        a.fog(176+k*12,26,'6c9c58',.36-.08*k)
    for (x,w) in ((250,46),(400,60),(330,26)): # shafts of light
        m=(np.abs(XX-(x+(YY*.42)))<w*(.35+YY/420.0))&(YY<232)&(DITHER<.30); a.p[m]=np.minimum(255,a.p[m]+C('58643c')[0])
    a.hills(216,10,'0a1a14 12281c 1c3c22 2e5428 4c7030',5,.45,.6); a.stones(24,226,284,'0c1a16 2c4438 4c6c4c',(3,9))
    broad(a,70,262,250,30,'0c1412 1a2620 2c3c2e 46583c',None); broad(a,600,268,262,34,'0c1412 1a2620 2c3c2e 46583c',None,2); broad(a,500,240,232,17,'0e1a16 1c2c24 2e4232 4a603e',None,1)
    a.clouds('0a1c18 12301f 1e4828 326434',-20,52,.40,9,8); a.tufts(230,222,287,'0e2418 205028 58843a',(3,9))
    for _ in range(26): x,y=a.r.integers(0,W),a.r.integers(230,284); a.rect(int(x),int(y),2,1,'d8d8a8'); a.rect(int(x),int(y)+1,1,2,'58843a')
    a.shade(.45); a.save('wood')
def stones():
    a=Art(47); a.sky('1c2838 2c3c4c 44586a 68808c 98a8a4',190); a.clouds('34444f 4a5c68 6a7e88 90a2a4',0,150,.47,4,7); a.disc(150,86,13,'e0e8dc c0ccc4',50,'a0b8b8')
    a.hills(176,34,'34484c 40565a 526a68',3,.4,.3); a.fog(178,18,'a0b4ac',.5); a.hills(198,38,'243830 304a38 446044 607c50',2,.35,.4); a.fog(204,16,'90a8a0',.45)
    a.hills(216,14,'16241c 22382a 345036 506c40 748c50',3,.4,.6)
    a.poly([(400,232),(430,196),(486,180),(548,190),(596,232)],'2c4430'); m=a.poly([(404,232),(434,199),(486,184),(544,194),(590,232)],'3c5c3a'); a.rough(m,'2c4430 3c5c3a 547644 74904e',40,60,-.05)
    a.masonry(466,204,46,30,'20262a 4a5254 687270 8a948c',11,7); a.poly([(476,234),(476,214),(489,207),(502,214),(502,234)],'06080c'); a.rect(462,200,54,5,'8a948c'); a.rect(462,205,54,1,'20262a')
    for (x,y,w,h,l) in ((228,226,15,66,3),(276,220,12,50,-2),(182,234,17,78,-4),(330,224,13,58,2),(130,228,12,44,5),(376,230,14,40,-3)):
        m=a.poly([(x-w,y),(x-w+l+2,y-h+6),(x+l-1,y-h),(x+w+l-3,y-h+9),(x+w,y)],'4a5254'); a.rough(m,'2c3438 4a5456 6c7874 98a298',90,50,(x-XX)/float(w)*.32); a.poly([(x+w-4,y),(x+w+l-6,y-h+10),(x+w+l-3,y-h+9),(x+w,y)],'22282c')
        for k in range(3): a.rect(x-5+k*3,y-int(h*.62)+k*5,2,6,'2c3438')
        a.rect(x-w,y-3,w*2,3,'2c4430')
    a.fog(232,12,'a8bcb0',.42,10); a.stones(26,236,284,'1c2422 48524c 78847a',(3,7)); a.tufts(230,226,287,'1a2c20 3a5834 84985a',(3,9)); a.shade(.4); a.save('stones')
def ruin():
    a=Art(53); a.sky('120e26 241a40 42285c 6c3c6c a05c70',196); a.stars(110,90); a.disc(300,58,22,'f0dcc0 c8a898',60,'a070a0'); a.clouds('20183a 3a2654 60386a',30,150,.55,4,9)
    a.peaks(200,[(90,132,120),(300,146,120),(540,126,130)],'22183c 2c2048 3c2c58 503a68',None,1); a.fog(190,18,'805070',.45); a.forest(204,60,12,26,'140e24 1c1630 2a2040')
    a.hills(206,12,'0e0c16 181420 26202c 3a3038 544848',3,.4,.6)
    c='14101e 34303e 4c4654 6c6470 948a8c'
    top=70+(a.n1(W,4,.6,40)*26).astype(int); was=a.p.copy(); a.masonry(440,40,70,198,c,12,7); gone=(YY<top[None,:])&(XX>=436)&(XX<520); a.p[gone]=was[gone] # broken off
    a.rect(462,104,14,26,'0c0914'); a.disc(469,104,7,'0c0914'); a.rect(462,164,14,28,'0c0914'); a.disc(469,164,7,'0c0914')
    was=a.p.copy(); a.masonry(510,170,90,68,c,12,7); low=(172+(np.arange(W)-510)*.36+a.n1(W,4,.6,40)*12).astype(int); gone=(YY<low[None,:])&(XX>=510)&(XX<602); a.p[gone]=was[gone]
    a.masonry(92,120,20,118,c,10,7); a.masonry(196,132,20,106,c,10,7)
    d=np.hypot((XX-154)/62.0,(YY-134)/50.0); arch=(d<1)&(d>.70)&(YY<136)&(XX<198); a.rough(arch,c,60,60,.05)
    for k in range(9):
        t=math.pi+k*math.pi/9; a.line([(154+44*math.cos(t),134+35*math.sin(t)),(154+62*math.cos(t),134+50*math.sin(t))],'14101e')
    a.masonry(28,196,66,42,c,12,7); a.stones(40,232,284,'14101e 3c3644 6c6470',(3,10)); 
    for (x,y) in ((100,150),(204,160),(446,110),(506,140)): 
        for k in range(26): a.rect(int(x+math.sin(k*.5)*3),y+k,2,1,'2c4830' if k%3 else '4c7040')
    a.tufts(180,226,287,'14181c 283428 5a6044',(3,8)); a.shade(.4); a.save('ruin')
def peak():
    a=Art(61); a.sky('24405c 3c6484 6490ac 98bccc ccdce0',200); a.clouds('88a8bc b4ccd8 e0ecf0 ffffff',20,140,.55,4,8)
    a.peaks(210,[(120,50,150),(330,78,120),(540,36,170),(230,104,90),(440,96,90)],'3c5068 4a6078 64809a 84a0b4','f4fafc a4c0d8',-1); a.fog(196,22,'dce8ec',.5)
    a.peaks(236,[(30,120,130),(620,110,120)],'24303e 303e4e 465868 5e7282','e8f2f8 8cacc8',-1); a.forest(222,44,14,32,'1c3038 283e44 e0ecf0',6,120,540)
    a.hills(222,16,'7c9cb8 a0bcd0 c8dce8 ecf4f8 ffffff',3,.4,.35); a.forest(238,12,56,96,'14242c 20343a d8e8f0',5,0,110); a.forest(240,12,50,92,'14242c 20343a d8e8f0',5,540,640)
    a.stones(20,236,284,'24303e 4c6070 e8f2f8',(4,11)); 
    # a door in the rock
    a.poly([(438,234),(444,168),(470,146),(520,142),(548,168),(560,234)],'303e4e'); m=a.poly([(442,234),(448,170),(472,150),(518,146),(544,170),(556,234)],'465868'); a.rough(m,'303e4e 465868 5e7282 84a0b4',40,40); a.poly([(442,186),(448,168),(472,148),(520,144),(546,170),(540,176),(516,154),(476,158)],'f4fafc')
    a.poly([(478,236),(478,190),(499,174),(520,190),(520,236)],'141c26'); a.line([(476,236),(476,189),(499,172),(522,189),(522,236)],'9ab0bc',2); a.rect(498,184,2,50,'2c3844')
    for (x,y) in ((486,196),(508,196),(497,206),(486,216),(508,216)): a.rect(x,y,3,3,'70d8e8')
    a.glow(499,204,34,'3090b0',.4); a.tufts(50,232,284,'5c7484 9cb4c4 e8f2f8',(2,5)); a.shade(.25); a.save('peak')
def hall():
    a=Art(71); a.p[:]=C('07080e')[0]; n=a.n2(30,16,3); a.ramp(YY<H,np.clip((n-.35)*.7+(YY/float(H))*.18,0,1),C('06070c 0c0e16 141824 1e2432'))
    for k,(y0,w,sp,cols) in enumerate(((70,16,64,'0c0e18 161c2a 202a3a 2c3a4a'),(30,26,106,'0e101a 1e2534 30394a 465466'),(-10,44,190,'10121c 2a303e 444c5a 687280'))):
        for x in np.arange(W/2-sp*5.5,W,sp): 
            x=int(x); h=206+k*14
            a.masonry(x-w//2,0,w,h,cols,w//2,9+k*3,1 if x<W/2 else -1); a.rect(x-w//2-3,h-8,w+6,8,cols.split()[2]); a.rect(x-w//2-3,h-8,w+6,1,cols.split()[3]); a.rect(x-w//2-4-k,30+k*6,w+8+2*k,4+k,cols.split()[3]); a.rect(x-w//2-4-k,34+k*7,w+8+2*k,2,cols.split()[0])
            for q in range(4): a.poly([(x,60+k*8+q*26),(x+4+k,66+k*8+q*26),(x,72+k*8+q*26),(x-4-k,66+k*8+q*26)],cols.split()[3])
        a.fog(192+k*8,24,'28384a',.35)
    m=YY>=214; t=(YY-214)/74.0; a.rough(m,'0a0c14 161a24 242a36 3a424e',30,60,-.12)
    for k in range(9): y=int(214+74*(k/9.0)**1.6); a.rect(0,y,W,1,'07080e')
    for x in range(-900,1600,70): a.line([(320+(x-320)*.32,214),(x,H)],'07080e')
    for x in (106,534): a.rect(x-2,176,4,46,'3a2c20'); a.poly([(x-10,168),(x+10,168),(x+6,178),(x-6,178)],'6a5030'); a.poly([(x-7,168),(x,148),(x+7,168)],'f08830'); a.poly([(x-4,168),(x,156),(x+4,168)],'ffe080'); a.glow(x,164,86,'c05c18',.6); a.glow(x,222,60,'803c10',.45,2.4)
    a.poly([(286,222),(292,204),(348,204),(354,222)],'4a5464'); a.rect(284,222,72,16,'343c4a'); a.rect(284,222,72,2,'7c8898'); a.rect(290,202,60,3,'8c98a8'); 
    for k in range(6): a.rect(296+k*9,227,4,6,'70c8d8' if k%2 else '9ae0e8')
    m=(np.abs(XX-(330-(YY*.10)))<22+YY*.06)&(YY<206)&(DITHER<.26); a.p[m]=np.minimum(255,a.p[m]+C('485868')[0]); a.stones(30,232,284,'0c0e16 2c343e 566070',(3,8)); a.shade(.35); a.save('hall')
def shore():
    a=Art(83); a.sky('30405c 586884 8c98a8 c0bcb8 e4d4bc',160); a.disc(210,128,14,'fff4d8 f8e4b8',60,'f0d0a0'); a.clouds('687890 98a4b0 c8c8c4 ece4d4',10,120,.52,4,8); a.peaks(166,[(520,96,110),(610,80,90),(440,130,60)],'485870 546880 6c8094 8c9ca8',None,-1); a.fog(158,14,'d8d0c4',.5)
    m=(YY>=164)&(YY<240); n=a.n2(14,90,3); a.ramp(m,np.clip((n-.32)*1.7+(1-(YY-164)/80.0)*.25,0,1),C('28384c 3c5068 5c7488 94a4a8 d8ccb8'))
    for _ in range(90): y=int(a.r.integers(166,236)); x=int(210+a.r.normal(0,8+(y-164)*.5)); a.rect(x,y,int(a.r.integers(3,12)),1,'fff0d0')
    # pale quays and a white ship
    for (x,h,w) in ((548,70,16),(586,96,20),(620,60,22)): a.masonry(x,176-h,w,h,'5c6c80 94a4b0 b8c0c4 dcdcd4',8,6,-1); a.poly([(x-2,176-h),(x+w/2,176-h-22),(x+w+2,176-h)],'485870'); a.rect(x+w//2-1,176-h+12,3,9,'38485c')
    a.masonry(520,172,120,14,'5c6c80 94a4b0 b8c0c4 dcdcd4',14,7,-1); a.rect(520,171,120,2,'ecece0')
    x,y=390,204; a.poly([(x-58,y-16),(x-40,y),(x+34,y),(x+62,y-22),(x+44,y-10),(x-44,y-10)],'d8d8d0'); a.poly([(x-50,y-7),(x-40,y),(x+34,y),(x+46,y-10)],'98a4ac'); a.poly([(x+62,y-22),(x+70,y-36),(x+60,y-40),(x+56,y-20)],'f0ece0'); a.line([(x,y-10),(x,y-86)],'5c4838',2)
    a.poly([(x+2,y-82),(x+34,y-54),(x+38,y-22),(x+2,y-18)],'e8e4d8'); a.poly([(x+2,y-82),(x+16,y-54),(x+16,y-20),(x+2,y-18)],'fffcf0'); a.rect(x-40,y+1,80,1,'c8ccc8'); a.rect(x-28,y+4,54,1,'7c90a0')
    a.hills(236,10,'2c2c34 484448 6c6458 948870 b8a888',4,.4,.5); a.stones(46,238,284,'2c3038 5c6068 989890',(3,9))
    for x in range(20,220,26): a.rect(x,214,4,40,'382c28'); a.rect(x,214,1,40,'7c6450')
    a.rect(0,226,216,5,'6c5440'); a.rect(0,226,216,1,'a48864'); a.rect(0,231,216,2,'2c2420'); a.tufts(110,244,287,'3c4038 6c6c4c b0a470',(3,8)); a.fog(214,12,'d0ccc4',.35); a.shade(.3); a.save('shore')
def plain():
    a=Art(97); a.sky('2c5c94 4c84b4 80b0cc b8d0cc f0e0b0',180); a.clouds('88a8c0 b8ccd0 e8e4d0 fffaec',12,130,.53,4,8); a.peaks(182,[(80,96,120),(230,116,100),(380,100,110),(560,90,130)],'5c7898 6c88a4 88a4b4 a8bcc0','f4f4ec b0c8d8',1); a.fog(174,14,'e8dcb8',.45)
    a.hills(180,12,'6c7c44 88944c acac54 ccc068',3,.4,.3); a.hills(196,18,'56682c 748034 9c9c40 c8b850 e4d068',3,.4,.5)
    x,y=470,196; a.poly([(330,214),(380,188),(430,174),(520,172),(580,190),(630,214)],'6c6a34'); m=a.poly([(336,214),(384,190),(432,177),(518,175),(576,192),(622,214)],'847c3a'); a.rough(m,'5c6430 7c7c38 a49c44 c8b850',40,40)
    a.rect(x-40,y-36,84,16,'6c4828'); a.poly([(x-52,y-32),(x-36,y-62),(x+40,y-62),(x+56,y-32)],'e0a830'); a.poly([(x-52,y-32),(x-36,y-62),(x-30,y-62),(x-42,y-32)],'fce078'); 
    for k in range(-40,50,9): a.line([(x+k,y-33),(x+k*.78,y-61)],'b07c20')
    a.rect(x-38,y-62,80,2,'ffe890'); a.rect(x-54,y-33,112,2,'8c5c20'); a.line([(x-36,y-62),(x-44,y-72)],'8c5c20',2); a.line([(x+40,y-62),(x+48,y-72)],'8c5c20',2)
    for k in range(-34,44,13): a.rect(x+k,y-31,3,12,'c08838')
    a.rect(x-4,y-30,10,11,'2c1c18')
    for (hx,hy,w) in ((372,200,15),(400,208,18),(566,204,17),(598,212,16),(540,212,14)): a.rect(hx-w+3,hy-9,w*2-6,11,'6c4828'); a.poly([(hx-w,hy-8),(hx-w*.5,hy-20),(hx+w*.5,hy-20),(hx+w,hy-8)],'a88838'); a.poly([(hx-w,hy-8),(hx-w*.5,hy-20),(hx-w*.2,hy-20),(hx-w*.5,hy-8)],'d0b050'); a.rect(hx-2,hy-6,4,8,'2c1c18')
    a.hills(222,12,'4c5c24 6c7828 98943a c4b048 e8d468',3,.4,.6); a.stones(14,232,284,'4c4c3c 848470 bcb898',(3,7)); a.tufts(420,220,287,'56682c a09838 f0dc78',(4,11)); banner(a,56,252,86,'1c4c2c 2c6c3c 54944c'); banner(a,612,250,78,'1c4c2c 2c6c3c 54944c',-1); a.shade(.22); a.save('plain')
def field():
    a=Art(101); a.sky('1c1624 3c2030 6c2c34 a84c38 d88448',196); a.disc(250,150,18,'ffd890 f8b870',60,'e87840'); a.clouds('241a28 40242e 6c3434 a04c3c',0,150,.46,4,8); a.peaks(200,[(90,134,130),(430,126,140),(600,142,100)],'2c1c2a 382230 4c2c38 683c40',None,-1); a.fog(188,16,'c06c48',.4)
    for (x,w,h) in ((150,18,120),(486,26,140),(410,12,96)): # smoke
        for k in range(h):
            y=196-k; cx=x+math.sin(k*.05)*9+k*.35; half=2+w*(k/float(h))**.8; m=(np.abs(XX[y]-cx)<half*(.8+.4*DITHER[y]))&(DITHER[y]<.72-.5*k/h); a.p[y][m]=a.p[y][m]*.35+C('30222c')[0]*.65
    a.hills(202,14,'140e14 241820 3a2428 58382e 7c5038',3,.4,.6)
    for (x,y,h,l) in ((60,236,60,9),(96,244,52,-7),(212,230,46,12),(420,232,50,-10),(444,238,60,6),(566,240,58,-12),(598,250,66,8),(300,226,38,5),(352,228,34,-6)): spear(a,x,y,h,l)
    banner(a,140,246,92,'5c1418 8c2420 b83c30'); banner(a,520,242,84,'142a44 24486a 3c6c94',-1); banner(a,30,232,56,'2c2c2c 4c4844 6c665c')
    for (x,y,c) in ((180,250,'8c2420'),(250,240,'24486a'),(474,252,'6c665c'),(388,244,'8c2420'),(548,262,'5c5850')): 
        m=((XX-x)/13.0)**2+((YY-y)/6.0)**2<=1; a.p[m]=C('1c1418')[0]; m=((XX-x)/11.5)**2+((YY-y)/4.8)**2<=1; a.p[m]=C(c)[0]; a.p[m&(YY-y<-2)]=np.minimum(255,C(c)[0]*1.35); a.rect(x-2,y-2,4,3,'b0a898')
    for (x,y) in ((224,70),(246,58),(270,76),(360,48),(384,60),(330,84),(196,92)): a.line([(x-6,y-3),(x,y),(x+6,y-4)],'140e14',1); a.rect(x-1,y,3,2,'140e14')
    a.stones(20,238,284,'140e14 3a2c2c 685048',(3,8)); a.tufts(190,220,287,'1c1416 4c3424 a0704c',(3,8)); a.shade(.35); a.save('field')
def tower(): # the ring of the white hand: a black tower over forges
    a=Art(113); a.sky('10161c 1c2a2c 34443c 5c6444 947c48',200); a.disc(420,70,16,'e8e0b8 c0b48c',50,'808860'); a.clouds('141c20 24302e 3c4a40 58604a',0,150,.45,4,8)
    a.peaks(206,[(80,70,150),(220,110,110),(560,84,150),(430,130,90)],'141c22 1c282c 2a383a 3c4c4a','8c9c94 4c5c58',1); a.fog(196,16,'6c7050',.45)
    a.hills(206,8,'0e1012 1a1c1a 2c2a22 443c2c 5c4c34',3,.4,.6)
    # four horns on a shaft
    c='0a0c10 181c22 262c34 3a424c'
    was=a.p.copy(); a.masonry(446,52,52,176,c,13,11); a.poly([(438,228),(446,176),(498,176),(506,228)],'181c22'); a.poly([(438,228),(446,176),(456,176),(452,228)],'262c34')
    for (x,l) in ((446,-6),(460,-2),(474,2),(488,6)): a.poly([(x,58),(x+l,14),(x+10,58)],'181c22'); a.poly([(x,58),(x+l,14),(x+3,58)],'3a424c')
    for y in range(70,200,22): a.rect(470,y,4,9,'f0b040' if y%3 else '504028')
    a.rect(462,206,20,22,'06070a'); a.disc(472,206,10,'06070a'); a.glow(472,120,60,'605020',.25)
    for (x,w) in ((60,30),(150,40),(262,36),(352,26),(560,40),(616,24)): # pits
        y=238+int(x*7%23); m=((XX-x)/float(w))**2+((YY-y)/(w*.24))**2<=1; a.p[m]=C('ff9030')[0]; m2=((XX-x)/(w*.8))**2+((YY-y-1)/(w*.17))**2<=1; a.p[m2]=C('ffd870')[0]; m3=m&(YY<y-w*.06); a.p[m3]=C('3a1a10')[0]; a.glow(x,y,w*2.4,'803410',.42,1.8)
        for k in range(110):
            yy=y-10-k; cx=x+math.sin(k*.06+x)*8+k*.25; half=3+k*.13
            if yy>0: q=(np.abs(XX[yy]-cx)<half)&(DITHER[yy]<.5-.42*k/110); a.p[yy][q]=a.p[yy][q]*.4+C('241e1c')[0]*.6
    for (x,y,h) in ((108,232,46),(210,226,40),(306,232,50),(530,236,44)): a.line([(x-14,y),(x,y-h),(x+14,y)],'4a3420',2); a.line([(x-9,y-h//2),(x+9,y-h//2)],'6a4a2c',2); a.line([(x,y-h),(x+20,y-h+6)],'6a4a2c',2); a.line([(x+20,y-h+6),(x+20,y-14)],'2c2018')
    for x in (24,86,186,238,330,600): a.rect(x,250+x%9,9,7,'2c2018'); a.rect(x+1,249+x%9,7,2,'8c6c40')
    a.stones(30,238,286,'0e1012 2c2a24 504838',(3,8)); a.shade(.4); a.save('tower')
def gate():
    a=Art(127); a.sky('180c10 34141a 601c1c 9c3420 dc6c28',200); a.clouds('140c10 281418 48201c 74301c',0,170,.42,4,8)
    a.peaks(212,[(326,86,120)],'1c1014 2a161a 3c2020 542c24',None,1); 
    m=a.poly([(300,90),(326,80),(352,92),(344,98),(326,92),(308,98)],'ffb040'); a.glow(326,84,150,'78280c',.42); 
    for (x,s) in ((326,1),(318,-1),(334,2)):
        px=x
        for k in range(100):
            px+=s*.35+math.sin(k*.35+x)*.9; a.rect(int(px),92+k,2,1,'ff9038' if k<60 else 'c04c1c')
    a.peaks(218,[(70,92,150),(590,78,160),(190,140,90),(470,136,90)],'120a0e 1e1216 2e1c1e 462a26',None,-1); a.fog(204,18,'6c3024',.35)
    c='0c080c 1c1418 30242a 4c3c3e'
    a.masonry(116,172,412,54,c,16,8); 
    for x in range(116,528,12): a.rect(x,166,7,8,'1c1418'); a.rect(x,166,7,1,'4c3c3e')
    for x in (96,506): a.masonry(x,112,44,116,c,13,9); 
    for x in (96,506):
        for q in range(-2,46,12): a.poly([(x+q,114),(x+q+4,96),(x+q+9,114)],'1c1418')
        for y in (134,160): a.rect(x+20,y,4,9,'ff9030')
        a.glow(x+22,142,34,'a03810',.35)
    a.rect(262,150,120,78,'0c080c'); a.rect(266,156,55,72,'30242a'); a.rect(323,156,55,72,'281c22')
    for y in range(162,226,13): a.rect(266,y,112,3,'0c080c'); 
    for x in range(272,378,14):
        for y in range(163,226,13): a.rect(x,y,2,1,'8c7068')
    a.poly([(256,152),(322,130),(388,152)],'1c1418'); a.line([(256,152),(322,130),(388,152)],'4c3c3e')
    for (x,h) in ((140,40),(184,34),(222,38),(420,38),(462,34),(492,40)): spear(a,x,168,h//2,2)
    a.hills(226,8,'0e080a 1c1214 2e1e1c 48302a 644238',3,.4,.6); 
    for (x,y,h) in ((40,250,70),(600,254,80),(564,246,50)): a.line([(x,y),(x+3,y-h)],'1c1418',3); a.line([(x-9,y-h+10),(x+13,y-h+8)],'1c1418',2)
    a.stones(46,232,286,'0e080a 32221f 604438',(3,10)); a.tufts(60,236,287,'140a0a 34201a 5c3c28',(2,5)); a.shade(.4); a.save('gate')
def fire(): # three peaks over the iron hells
    a=Art(131); a.sky('0c0812 1e0e1c 401424 78202a c04428',210); a.clouds('0a0610 1a0e18 341422 5c1c24',0,190,.40,4,7)
    a.peaks(226,[(320,6,150),(170,44,150),(480,38,160)],'0a080e 14101a 221a26 382a34',None,1); a.peaks(230,[(40,120,110),(610,110,120)],'08060a 120c14 1e1620 302430',None,-1)
    for (x,y,r) in ((320,14,70),(170,50,56),(480,44,58)): a.glow(x,y,r*1.7,'702410',.40); a.poly([(x-7,y+2),(x,y-7),(x+8,y+3),(x,y+8)],'ffc050')
    for (x,y,s,n) in ((320,18,-1,190),(326,20,1,190),(170,54,1,150),(166,56,-1,150),(480,48,-1,160),(486,48,1,150)):
        px=float(x)
        for k in range(n): 
            px+=s*.42+math.sin(k*.27+x)*1.0; a.rect(int(px),y+k,1+int(k%37<9)+int(k>100),1,'ffb040' if k<n*.5 else 'e0541c')
    a.fog(214,20,'5c2018',.45); a.poly([(270,236),(276,190),(320,164),(364,190),(370,236)],'08060a'); a.poly([(286,236),(290,198),(320,178),(350,198),(354,236)],'c83c14'); a.poly([(296,236),(299,204),(320,190),(341,204),(344,236)],'ffa840'); 
    for x in (302,314,326,338): a.rect(x,184,3,52,'08060a')
    a.rect(290,206,60,3,'08060a'); a.glow(320,222,190,'7c2c10',.42,1.6)
    a.hills(230,8,'0a0608 180e10 2a1816 442420 663428',3,.4,.6)
    for k in range(5): # cracks full of fire
        x=float(a.r.integers(30,610)); y=236.0
        while y<288: a.rect(int(x),int(y),3,1,'ff9030'); a.rect(int(x)-1,int(y),1,1,'a03414'); x+=a.r.normal(0,1.6)+(x-320)*.006; y+=.6
    for x in (30,92,150,420,520,600): a.poly([(x-7,262),(x+a.r.integers(-5,5),200+x%31),(x+8,264)],'0a0810'); a.poly([(x+2,262),(x,210+x%31),(x+8,264)],'2a1a20')
    a.stones(40,238,286,'0a0608 2a1a1a 583430',(3,9)); a.shade(.4); a.save('fire')
def hoard():
    a=Art(71); hall_=a; a.p[:]=C('07080e')[0]; n=a.n2(30,16,3); a.ramp(YY<H,np.clip((n-.35)*.7+(YY/float(H))*.22,0,1),C('080a0c 101814 1c2a22 2c4030'))
    for k,(y0,w,sp,cols) in enumerate(((0,18,74,'0a100e 14201a 20322a 304a3a'),(0,34,150,'0c1210 1c2c24 304a3c 4a6c54'))):
        for x in np.arange(W/2-sp*4.5,W,sp):
            x=int(x); a.masonry(x-w//2,0,w,226,cols,w//2,10+k*3,1 if x<W/2 else -1); a.rect(x-w//2-4,26+k*8,w+8,4,cols.split()[3]); a.rect(x-w//2-4,30+k*8,w+8,2,cols.split()[0])
        a.fog(190+k*8,24,'6c6030',.3)
    y=(204+a.n1(W,5,.5,4)*34-24*np.exp(-((np.arange(W)-450)/110.0)**2)).astype(int); m=YY>=y[None,:]; n=a.n2(60,60,3); a.ramp(m,np.clip(1.0-(YY-y[None,:])/110.0+(n-.5)*1.1,0,1),C('3c240c 6c4414 a8741c dca82c f8d858 fff4a8'))
    for _ in range(1500):
        x=int(a.r.integers(0,W)); q=int(a.r.integers(min(286,y[x]+2),288)); a.rect(x,q,2,1,['fff4a8','f8d858','6c4414','3c240c'][a.r.integers(0,4)])
    for _ in range(26):
        x=int(a.r.integers(10,W-10)); q=int(a.r.integers(min(280,y[x]+8),284)); col=['d83838','38b0d8','48c868','e8ecf4'][a.r.integers(0,4)]; a.poly([(x-3,q),(x,q-3),(x+3,q),(x,q+3)],col); a.rect(x-1,q-1,1,1,'ffffff')
    for (x,h) in ((96,34),(214,26),(356,30),(566,36)): 
        q=int(y[x])+14; a.poly([(x-10,q-h),(x+10,q-h),(x+6,q-h//2),(x+2,q-h//2+3),(x+2,q-3),(x+8,q),(x-8,q),(x-2,q-3),(x-2,q-h//2+3),(x-6,q-h//2)],'dca82c'); a.rect(x-8,q-h,3,h//3,'fff4a8'); a.rect(x-10,q-h,20,2,'fff4a8')
    for (x,l) in ((150,10),(300,-8),(610,-10)): q=int(y[x])+18; a.line([(x,q),(x+l,q-44)],'8c98a8',3); a.line([(x,q),(x+l,q-44)],'e8ecf4'); a.line([(x+l*.72-7,q-31),(x+l*.72+7,q-33)],'dca82c',2)
    a.glow(450,190,150,'a06c14',.4,1.4); d=(np.abs(XX-(230+(YY*.32)))<16+YY*.07)&(YY<230)&(DITHER<.24); a.p[d]=np.minimum(255,a.p[d]+C('50583c')[0]); a.shade(.4); a.save('hoard')
def dawn(): # the way home
    a=Art(149); a.sky('3c5c94 6c84b4 b094b0 f0a890 fcd098 fff0c0',186); a.disc(214,150,24,'fffce0 ffecb0',40,'ffe8b0'); a.clouds('a088ac d8a0a4 f8c8a8 fff0d0',20,128,.53,4,9); a.peaks(186,[(70,120,120),(470,96,140),(600,120,110),(330,130,90)],'6c70a0 7c80ac 98a0c0 b8bcd0','fff0e4 b0b4d4',-1); a.fog(178,16,'ffe0b8',.55)
    a.hills(182,14,'4c6c50 6c8c54 98ac5c d0cc78',4,.4,.35); a.forest(192,36,10,20,'34503c 446444 6c8850',5); 
    x=np.arange(W); 
    for y in range(184,214): cx=250+math.sin((y-184)*.16)*46-(y-184)*1.2; half=1+(y-184)*.34; a.p[y][np.abs(XX[y]-cx)<half]=C('fff0c8' if (y*3)%5 else 'f8c890')[0]
    a.hills(206,16,'3c5c34 5c8038 8ca444 c4c860 ecdc80',3,.4,.5)
    for y in range(214,H):
        t=(y-214)/74.0; cx=352-t*90+math.sin(t*3)*30; half=9+t*110; m=np.zeros((H,W),bool); m[y]=np.abs(XX[y]-cx)<half; a.rough(m,'8c6c44 b08c58 d0ac70 ecd098',50,70)
    # a white tree on the hill, and roofs under it
    for (hx,hy,w) in ((470,206,16),(506,212,19),(438,214,14),(546,208,15)): a.rect(hx-w+3,hy-11,w*2-6,13,'e0d0b0'); a.rect(hx-w+3,hy-11,5,13,'fff4dc'); a.poly([(hx-w,hy-10),(hx-w*.5,hy-23),(hx+w*.5,hy-23),(hx+w,hy-10)],'a04c38'); a.poly([(hx-w,hy-10),(hx-w*.5,hy-23),(hx-w*.1,hy-23),(hx-w*.4,hy-10)],'d07850'); a.rect(hx-2,hy-7,4,9,'5c3c2c'); a.line([(hx+w*.4,hy-23),(hx+w*.4,hy-29)],'8c5c48',3)
    broad(a,580,246,104,11,'8c8c98 b4b4bc dcdce0 fffcf4','c8d0dc f0f0f0 ffffff',1.0)
    a.tufts(420,222,287,'3c5c30 7c9c3c e0d870',(4,10),0,230); a.tufts(320,222,287,'3c5c30 7c9c3c e0d870',(4,10),430,640)
    for _ in range(70):
        q=int(a.r.choice([a.r.integers(0,210),a.r.integers(450,640)])); yy=int(a.r.integers(230,284)); c=['ffffff','f8e070','f09cb0'][a.r.integers(0,3)]; a.rect(q,yy,2,2,c)
    banner(a,40,254,78,'142a54 2c5490 5c88c0'); a.shade(.18); a.save('dawn')
ALL=dict(camp=camp,road=road,wood=wood,stones=stones,ruin=ruin,peak=peak,hall=hall,shore=shore,plain=plain,field=field,tower=tower,gate=gate,fire=fire,hoard=hoard,dawn=dawn)
for k in sys.argv[1:] or ALL: ALL[k]()
