# Hangul for the short words of the game, drawn from strokes in the manner of a weathered Roman inscription:
# heavy stems, lighter bars, flared ends, chipped edges. Every shape is made here; no other font is used.
#   python3 letters.py          -> game/letters.ttf with every syllable the game's own texts use
#   python3 letters.py show "…" -> /tmp/letters.png
import sys,re,glob,math,random
import numpy as np, cv2
S=1                      # raster units per font unit
EM=1000; UP=900; PAD=120 # baseline at 0, letters from -90 to 850
INI="ㄱㄲㄴㄷㄸㄹㅁㅂㅃㅅㅆㅇㅈㅉㅊㅋㅌㅍㅎ"
VOW="ㅏㅐㅑㅒㅓㅔㅕㅖㅗㅘㅙㅚㅛㅜㅝㅞㅟㅠㅡㅢㅣ"
FIN=["","ㄱ","ㄲ","ㄱㅅ","ㄴ","ㄴㅈ","ㄴㅎ","ㄷ","ㄹ","ㄹㄱ","ㄹㅁ","ㄹㅂ","ㄹㅅ","ㄹㅌ","ㄹㅍ","ㄹㅎ","ㅁ","ㅂ","ㅂㅅ","ㅅ","ㅆ","ㅇ","ㅈ","ㅊ","ㅋ","ㅌ","ㅍ","ㅎ"]
class Pen:
    def __init__(self):
        self.m=np.zeros((EM+2*PAD,EM+2*PAD),np.uint8); self.v=128; self.h=84
    def poly(self,p,c=255):
        q=np.array([[(x+PAD)*16,(UP-y+PAD)*16] for x,y in p]).round().astype(np.int32)
        cv2.fillPoly(self.m,[q],c,cv2.LINE_AA,4)
    # A stem: waisted, its ends spread into serifs; the head leans out to the left as a brush sets it down.
    def stem(self,x,top,bot,w=None,head=1.0,foot=1.0):
        w=w or self.v; L=abs(top-bot); r=min(66,L*.3); s=w*.5
        a=[];b=[]
        for i in range(25):
            t=i/24; y=top+(bot-top)*t; k=s*(1-.10*math.sin(math.pi*t))
            u=max(0,1-(top-y)/r)**2.2*head; d=max(0,1-(y-bot)/r)**2.2*foot
            a.append((x-k-w*(.42*u+.30*d),y+w*.10*u*(1))); b.append((x+k+w*(.16*u+.30*d),y-w*.10*u))
        self.poly(a+b[::-1])
    # A bar: thin in the middle, both ends spread; the right end lifts.
    def bar(self,x0,x1,y,h=None,left=1.0,right=1.0):
        h=h or self.h; L=x1-x0; r=min(74,L*.34); s=h*.5
        a=[];b=[]
        for i in range(25):
            t=i/24; x=x0+L*t; k=s*(1-.10*math.sin(math.pi*t))
            u=max(0,1-(x-x0)/r)**2.0*left; d=max(0,1-(x1-x)/r)**2.0*right
            a.append((x+h*.12*u,y+k+h*(.34*u+.52*d))); b.append((x,y-k-h*(.36*u+.20*d)))
        self.poly(a+b[::-1])
    # A slanting stroke along a curve, w0 at the start, w1 at the end.
    def limb(self,p,w0,w1,flare=0.0,cut=0.0):
        n=30; P=[]
        for i in range(n+1):
            t=i/n; c=[(1-t)**2*p[0][k]+2*t*(1-t)*p[1][k]+t*t*p[2][k] for k in (0,1)]; P.append(c)
        a=[];b=[]
        for i in range(n+1):
            q0=P[max(0,i-1)];q1=P[min(n,i+1)]; dx,dy=q1[0]-q0[0],q1[1]-q0[1]; l=math.hypot(dx,dy) or 1; nx,ny=-dy/l,dx/l
            t=i/n; w=(w0+(w1-w0)*t)*.5; w+=flare*w1*.55*max(0,(t-.72)/.28)**2
            a.append((P[i][0]+nx*w,P[i][1]+ny*w)); b.append((P[i][0]-nx*w,P[i][1]-ny*w))
        self.poly(a+b[::-1])
    def ring(self,x0,y0,x1,y1):
        cx,cy=(x0+x1)/2,(y0+y1)/2; rx,ry=(x1-x0)/2,(y1-y0)/2
        o=[(cx+rx*math.cos(a),cy+ry*math.sin(a)) for a in np.linspace(0,math.tau,80)]
        ix,iy=max(rx*.30,rx-self.v*.86),max(ry*.30,ry-self.h*.80); k=math.radians(-13)
        i=[]
        for a in np.linspace(0,math.tau,80):
            u,v=ix*math.cos(a),iy*math.sin(a); i.append((cx+u*math.cos(k)-v*math.sin(k)*.8,cy+u*math.sin(k)*.8+v*math.cos(k)))
        self.poly(o); self.poly(i,0)
def nib(p,pts,k=1.0,close=False):
    # A round stroke written with a broad nib: heavy going down, light going across.
    P=[pts[0]]+list(pts)+[pts[-1]]; C=[]
    for i in range(1,len(P)-2):
        for t in np.linspace(0,1,14,endpoint=False):
            C.append([.5*(2*P[i][d]+(P[i+1][d]-P[i-1][d])*t+(2*P[i-1][d]-5*P[i][d]+4*P[i+1][d]-P[i+2][d])*t*t+(3*P[i][d]-P[i-1][d]-3*P[i+1][d]+P[i+2][d])*t**3) for d in (0,1)])
    C.append(list(pts[-1])); a=[];b=[]
    for i,c in enumerate(C):
        q0=C[max(0,i-1)];q1=C[min(len(C)-1,i+1)]; dx,dy=q1[0]-q0[0],q1[1]-q0[1]; l=math.hypot(dx,dy) or 1
        w=(p.h*.92+(p.v-p.h*.92)*abs(dy/l)**1.4)*.5*k; a.append((c[0]-dy/l*w,c[1]+dx/l*w)); b.append((c[0]+dy/l*w,c[1]-dx/l*w))
    for i in range(len(C)-1): p.poly([a[i],a[i+1],b[i+1],b[i]])
    for i,c in enumerate(C): p.poly([(c[0]+p.h*.40*math.cos(t),c[1]+p.h*.40*math.sin(t)) for t in np.linspace(0,math.tau,12)])
def digit(n):
    p=Pen(); p.v=106; W=520
    if n==0: p.ring(40,-20,480,730)
    if n==1: p.stem(230,725,-10,head=1.3,foot=1.1); W=430
    if n==2: nib(p,[(80,560),(130,665),(250,690),(385,620),(395,500),(290,320),(90,50)]); p.bar(48,470,38,left=.4,right=1.1)
    if n==3: nib(p,[(90,610),(230,690),(375,620),(370,480),(210,385)]); nib(p,[(210,385),(390,330),(415,170),(300,40),(170,10),(60,70)])
    if n==4: p.limb([(330,725),(190,440),(45,215)],70,78); p.bar(30,480,205,left=0); p.stem(345,725,-15,head=.2,foot=.9)
    if n==5: p.bar(120,440,672,left=0); p.limb([(150,690),(135,520),(118,400)],78,70); nib(p,[(118,400),(250,440),(395,370),(420,200),(310,40),(170,8),(60,60)])
    if n==6: nib(p,[(400,690),(230,600),(110,420),(85,230)]); p.ring(38,-20,478,440)
    if n==7: p.bar(50,475,672,right=0); p.limb([(435,700),(300,420),(190,-20)],80,112); W=490
    if n==8: p.ring(78,350,440,735); p.ring(38,-20,480,415)
    if n==9: p.ring(42,275,482,735); nib(p,[(435,490),(420,290),(300,110),(120,15)])
    return p,W
def jamo(p,c,x0,y0,x1,y1,place):
    v,h=p.v,p.h; W,H=x1-x0,y1-y0; T=y1-h/2; B=y0+h/2; L=x0+v/2; R=x1-v/2
    if c in "ㄲㄸㅃㅆㅉ" or len(c)==2:
        two=c if len(c)==2 else {"ㄲ":"ㄱㄱ","ㄸ":"ㄷㄷ","ㅃ":"ㅂㅂ","ㅆ":"ㅅㅅ","ㅉ":"ㅈㅈ"}[c]
        k=(p.v,p.h); p.v*=.80; p.h*=.92; g=W*.05
        jamo(p,two[0],x0,y0,x0+W/2-g/2,y1,place); jamo(p,two[1],x0+W/2+g/2,y0,x1,y1,place); p.v,p.h=k; return
    lean = place=="v"
    if c in "ㄱㅋ":
        p.bar(x0,x1-v*.25,T,right=0)
        if lean: p.limb([(R,y1),(R-W*.02,y0+H*.42),(x0+W*.20,y0-H*.02)],v*1.08,v*.34)
        else: p.stem(R,y1,y0,head=.25,foot=.55)
        if c=="ㅋ": p.bar(x0+W*.04,R,y0+H*(.56 if lean else .50),h*.92,right=0)
    elif c=="ㄴ": p.stem(L,y1,y0,foot=0); p.bar(x0,x1,B,left=0)
    elif c in "ㄷㅌ":
        p.bar(x0,x1,T); p.stem(L+W*.02,y1-h*.4,y0,head=0,foot=0); p.bar(x0+W*.02,x1,B,left=0)
        if c=="ㅌ": p.bar(L,x1-W*.06,(T+B)/2,h*.90,left=0)
    elif c=="ㄹ":
        M=(T+B)/2; p.bar(x0,x1-v*.2,T,right=0); p.stem(R,y1,M-h*.3,v*.90,head=.2,foot=0); p.bar(x0+W*.03,R+v*.3,M,left=0,right=0)
        p.stem(L+W*.02,M+h*.3,y0,v*.90,head=0,foot=0); p.bar(x0+W*.03,x1,B,left=0)
    elif c=="ㅁ":
        p.stem(L,y1,y0,foot=.5); p.stem(R,y1,y0,head=.35,foot=.5); p.bar(x0+v*.3,x1-v*.3,T-h*.1,left=0,right=0); p.bar(x0+v*.3,x1-v*.3,B+h*.25,left=0,right=0)
    elif c=="ㅂ":
        p.stem(L,y1,y0,foot=.5); p.stem(R,y1,y0,foot=.5); p.bar(x0+v*.3,x1-v*.3,y0+H*.56,left=0,right=0); p.bar(x0+v*.3,x1-v*.3,B+h*.25,left=0,right=0)
    elif c in "ㅅㅈㅊ":
        top=y1
        if c=="ㅊ":
            p.stem((x0+x1)/2,y1+h*.25,y1-H*.17,v*.80,head=.6,foot=0); top=y1-H*.20
        if c!="ㅅ": p.bar(x0+W*.03,x1-W*.03,top-h/2); top-=h*.55
        C=(x0+x1)/2+(W*.02)
        a=(C-W*.02,top+(0 if c=="ㅅ" else 0))
        p.limb([(a[0],top),(C-W*.06,y0+(top-y0)*.42),(x0,y0-H*.01)],v*1.02,v*.34)
        p.limb([(C-W*.05,y0+(top-y0)*.60),(C+W*.14,y0+(top-y0)*.30),(x1-W*.04,y0+h*.25)],v*.42,v*1.0,flare=.35)
        if c=="ㅅ": p.poly([(a[0]-v*.95,y1+v*.10),(a[0]+v*.62,y1-v*.02),(a[0]+v*.46,y1-v*.50),(a[0]-v*.40,y1-v*.55)])
    elif c=="ㅇ":
        k=min(1.0,(1.12 if place!='f' else 1.5)*H/W) ; m=W*(1-k)/2; p.ring(x0+m,y0,x1-m,y1)
    elif c=="ㅍ":
        p.bar(x0,x1,T); p.stem(x0+W*.30,y1-h*.5,y0+h*.4,v*.88,head=0,foot=0); p.stem(x0+W*.70,y1-h*.5,y0+h*.4,v*.88,head=0,foot=0); p.bar(x0,x1,B)
    elif c=="ㅎ":
        p.stem((x0+x1)/2,y1+h*.3,y1-H*.15,v*.80,head=.6,foot=0); p.bar(x0,x1,y1-H*.22)
        q=y1-H*.22-h*.62; ww=min(W*.86,(q-y0)*1.45); c0=(x0+x1)/2; p.ring(c0-ww/2,y0,c0+ww/2,q)
def syllable(ch):
    n=ord(ch)-0xAC00; i,v,f=INI[n//588],VOW[n%588//28],FIN[n%28]
    p=Pen(); T,B=838,-62
    dense=len(f)+(i in "ㄲㄸㅃㅆㅉㄹㅌㅎㅊ")*.5+(v in "ㅘㅙㅚㅝㅞㅟㅢㅐㅔㅒㅖ")*.5
    k=1.0-.07*min(3,dense); p.v*=k; p.h*=max(.84,k)
    fy=B; fh=298 if f in ("ㄹ","ㅌ","ㅎ","ㅊ","ㅍ") or len(f)==2 else 268
    if f: jamo(p,f,205 if v not in "ㅗㅛㅜㅠㅡ" else 160,fy,868 if v not in "ㅗㅛㅜㅠㅡ" else 850,fy+fh,"f")
    low=fy+fh+42 if f else B
    if v in "ㅏㅐㅑㅒㅓㅔㅕㅖㅣ":
        two=v in "ㅐㅒㅔㅖ"; X=735 if v in "ㅏㅑ" else (838 if v in "ㅓㅕㅣ" else 868)
        right={"ㅏ":545,"ㅑ":545,"ㅣ":640,"ㅓ":520,"ㅕ":520,"ㅐ":470,"ㅒ":465,"ㅔ":440,"ㅖ":440}[v]
        it=T-22; ib=low+10 if f else 150
        jamo(p,i,62,ib,right,it,"v")
        bot=low-8 if f else B; mid=(T+bot)/2+(10 if not f else 0); sp=(T-bot)*.13
        if v in "ㅏㅑ":
            p.stem(X,T+18,bot)
            for y in ([mid] if v=="ㅏ" else [mid+sp,mid-sp]): p.bar(X,960,y,left=0)
        elif v in "ㅓㅕ":
            p.stem(X,T+18,bot)
            for y in ([mid] if v=="ㅓ" else [mid+sp,mid-sp]): p.bar(right+18 if i not in "ㄱㅋㄲ" else right+30,X,y,right=0,left=.7)
        elif v=="ㅣ": p.stem(X,T+18,bot)
        elif v in "ㅐㅒ":
            p.stem(630,T-8,bot+24,p.v*.86); p.stem(X,T+18,bot,p.v*.95)
            for y in ([mid] if v=="ㅐ" else [mid+sp,mid-sp]): p.bar(630,X,y,left=0,right=0)
        else:
            p.stem(690,T-8,bot+24,p.v*.86); p.stem(X,T+18,bot,p.v*.95)
            for y in ([mid] if v=="ㅔ" else [mid+sp,mid-sp]): p.bar(right+22,690,y,right=0,left=.7)
    elif v in "ㅗㅛㅜㅠㅡ":
        space=T-low; up=v in "ㅗㅛ"; down=v in "ㅜㅠ"
        vy=low+(p.h*.6 if not down else space*(.34 if f else .40)); 
        if v=="ㅡ": vy=low+p.h*.6+(0 if f else 70)
        ib=vy+p.h*.5+(space*(.17 if f else .20) if up else (58 if v=="ㅡ" else 34))
        jamo(p,i,190,ib,812,T,"h")
        p.bar(42,958,vy)
        tk=p.v*.88
        for x in {"ㅗ":[500],"ㅛ":[352,648],"ㅜ":[512],"ㅠ":[352,648],"ㅡ":[]}[v]:
            if up: p.stem(x,ib-16,vy,tk,head=.5,foot=0)
            else: p.stem(x,vy,low-(6 if f else 0),tk,head=0,foot=.6)
    else:
        a,b={"ㅘ":"ㅗㅏ","ㅙ":"ㅗㅐ","ㅚ":"ㅗㅣ","ㅝ":"ㅜㅓ","ㅞ":"ㅜㅔ","ㅟ":"ㅜㅣ","ㅢ":"ㅡㅣ"}[v]
        p.v*=.95; space=T-low; X=775 if b=="ㅏ" else (862 if b!="ㅐ" else 880); two=b in "ㅐㅔ"
        r=600 if not two else 520
        if a=="ㅗ": vy=low+space*(.10 if f else .16); ib=vy+p.h*.5+space*.15
        elif a=="ㅜ": vy=low+space*(.36 if f else .42); ib=vy+p.h*.5+28
        else: vy=low+space*(.09 if f else .14); ib=vy+p.h*.5+165 # clear of the bar, or 의 reads as 이 when small
        jamo(p,i,78,ib,r-60,T-14,"h"); p.bar(34,r+(40 if b!="ㅓ" else 20)+(70 if a=="ㅡ" else 0),vy,p.h*(.95 if a!="ㅡ" else 1.1),right=.5)
        cx=(78+r-60)/2+4
        if a=="ㅗ": p.stem(cx,ib-14,vy,p.v*.82,head=.5,foot=0)
        if a=="ㅜ": p.stem(cx,vy,low+space*.02,p.v*.82,head=0,foot=.4)
        bot=low-8 if f else B; mid=(T+bot)/2
        if two: p.stem(X-168,T-8,bot+24,p.v*.84)
        p.stem(X,T+18,bot)
        if b=="ㅏ": p.bar(X,968,mid,left=0)
        if b=="ㅐ": p.bar(X-168,X,mid,left=0,right=0)
        if b=="ㅓ": p.bar(X-150,X,low+space*.20,right=0,left=.6)
        if b=="ㅔ": p.bar(X-168-86,X-168,low+space*.20,right=0,left=.6)
    return p,1000
def sign(ch):
    if ch.isdigit(): return digit(int(ch))
    p=Pen()
    if ch=="p": p.ring(110,-10,470,450); p.stem(112,470,-190,p.v*.9,head=1,foot=.9); return p,510
    if ch=="t": p.stem(170,660,0,p.v*.9,head=.6,foot=0); p.bar(20,350,430,p.h*.85); p.bar(125,360,36,p.h*.9,left=0); return p,390
    if ch=="+": p.bar(90,470,330); p.stem(280,520,140,p.v*.72,head=.3,foot=.3); return p,560
    if ch in "-−–": p.bar(80,400,320); return p,480
    if ch=="·": p.poly([(130,320),(200,400),(270,320),(200,240)]); return p,400
    if ch=="×":
        for a,b in (((90,500),(450,150)),((450,500),(90,150))): p.limb([a,((a[0]+b[0])/2,(a[1]+b[1])/2),b],p.v*.6,p.v*.6)
        return p,540
    if ch=="/": p.limb([(330,860),(230,400),(90,-60)],p.v*.62,p.v*.5); return p,420
    if ch=="%":
        p.v*=.62;p.h*=.8; p.ring(50,470,350,840); p.ring(480,-20,780,350); p.limb([(640,860),(420,400),(190,-40)],p.v,p.v*.8); return p,840
    if ch in "()":
        s=1 if ch=="(" else -1; c=190; p.limb([(c+90*s,880),(c-130*s,390),(c+90*s,-100)],p.v*.45,p.v*.45); return p,380
    if ch=="→": p.bar(60,560,330,right=0); p.poly([(520,520),(780,330),(520,140),(590,330)]); return p,840
    if ch=="?": return None,0
    return None,0
def weather(m,seed):
    r=np.random.default_rng(seed); f=cv2.GaussianBlur(m,(0,0),5.5).astype(np.float32)/255
    n=cv2.GaussianBlur(r.standard_normal(m.shape).astype(np.float32),(0,0),15); n/=n.std()
    s=cv2.GaussianBlur(r.standard_normal(m.shape).astype(np.float32),(0,0),5); s/=s.std()
    out=(f>.5+.10*n+.05*s).astype(np.uint8)*255
    # chips struck out of the edge
    cs,_=cv2.findContours(out,cv2.RETR_CCOMP,cv2.CHAIN_APPROX_NONE)
    for c in cs:
        for _ in range(int(len(c)/900)+int(r.random()<.5)):
            i=int(r.integers(len(c))); a=c[i][0]; b=c[(i+int(r.integers(8,20)))%len(c)][0]; t=(b-a).astype(float); l=np.hypot(*t) or 1; nn=np.array([-t[1],t[0]])/l
            q=(a+b)/2+nn*12
            if out[int(np.clip(q[1],0,out.shape[0]-1)),int(np.clip(q[0],0,out.shape[1]-1))]==0: nn=-nn
            tip=(a+b)/2+nn*r.uniform(14,30)+t*r.uniform(-.4,.4)
            cv2.fillPoly(out,[np.array([a-nn*6,tip,b-nn*6]).round().astype(np.int32)],0)
    return out
def outline(ch):
    p,w=syllable(ch) if 0xAC00<=ord(ch)<=0xD7A3 else sign(ch)
    if not p: return None,0
    m=weather(p.m,ord(ch)); cs,hi=cv2.findContours(m,cv2.RETR_CCOMP,cv2.CHAIN_APPROX_NONE); out=[]
    for c,h in zip(cs,hi[0]):
        if cv2.contourArea(c)<700: continue
        q=cv2.approxPolyDP(c,2.6,True)[:,0,:]
        out.append([(int(x)-PAD,UP-int(y)+PAD) for x,y in q])
    return out,w
def build(chars,path):
    from fontTools.fontBuilder import FontBuilder
    from fontTools.pens.ttGlyphPen import TTGlyphPen
    names=['.notdef','space'];cmap={32:'space'};gl={n:TTGlyphPen(None).glyph() for n in names};adv={'.notdef':(500,0),'space':(330,0)}
    for ch in chars:
        cs,w=outline(ch)
        if cs is None: continue
        n='u%04X'%ord(ch); pen=TTGlyphPen(None)
        for c in cs:
            pen.moveTo(c[0]); [pen.lineTo(q) for q in c[1:]]; pen.closePath()
        g=pen.glyph(); g.recalcBounds(None); names.append(n);cmap[ord(ch)]=n;gl[n]=g;adv[n]=(w,g.xMin if g.numberOfContours else 0)
    fb=FontBuilder(EM,isTTF=True); fb.setupGlyphOrder(names); fb.setupCharacterMap(cmap); fb.setupGlyf(gl); fb.setupHorizontalMetrics(adv)
    fb.setupHorizontalHeader(ascent=900,descent=-150); fb.setupNameTable({'familyName':'Last War Band Letters','styleName':'Regular'}); fb.setupOS2(sTypoAscender=900,sTypoDescender=-150,usWinAscent=900,usWinDescent=150); fb.setupPost(keepGlyphNames=False); fb.save(path); return len(names)
def used():
    t=''.join(open(f,encoding='utf8').read() for f in glob.glob('game/*.gd')+glob.glob('game/*.json')); return sorted(set(re.findall('[가-힣]',t)))
if __name__=="__main__":
    if sys.argv[1:2]==["show"]:
        from PIL import Image,ImageDraw,ImageFont
        t=sys.argv[2]; build(sorted(set(t.replace("\n","").replace(" ",""))),'/tmp/letters.ttf'); F=ImageFont.truetype('/tmp/letters.ttf',int(sys.argv[3]) if len(sys.argv)>3 else 96)
        L=t.split("\n"); h=int(F.size*1.25); im=Image.new('RGB',(1500,h*len(L)+30),(20,24,30)); d=ImageDraw.Draw(im)
        for k,l in enumerate(L): d.text((20,10+k*h),l,font=F,fill=(240,220,170))
        im.save('/tmp/letters.png')
    else:
        print(build(used()+list("0123456789+-−·×/%()→pt"),'game/letters.ttf'),'glyphs')
