from sculpt import *
def human(name,hip=.95,tl=1.04,shw=.232,hipw=.095,arm=(.295,.29),b=.98,hs=1.,scale=1.,base=.42,foot=.95,hk=.74,**meta):
    F_=Figure(name); J={}
    J.update(hip=hip,knee=.53*hip,ank=.085*foot,spine=hip+.13*tl,chest=hip+.30*tl,sh=hip+.535*tl,neck=hip+.60*tl,head=hip+.655*tl,shw=shw,hipw=hipw,b=b,hs=hs,tl=tl,foot=foot)
    B=F_.bone; B('root',None,(0,0,0)); B('hips','root',(0,hip,0)); B('spine','hips',(0,J['spine'],0)); B('chest','spine',(0,J['chest'],0)); B('neck','chest',(0,J['neck'],0)); B('head','neck',(0,J['head'],.005))
    a=np.radians(42)
    for s,n in ((1,'L'),(-1,'R')):
        S=V(s*shw,J['sh'],0); E=S+V(s*np.sin(a),-np.cos(a),0)*arm[0]; H=E+V(s*np.sin(a),-np.cos(a),0)*arm[1]
        J['S'+n],J['E'+n],J['H'+n]=S,E,H
        B('arm'+n,'chest',S); B('fore'+n,'arm'+n,E); B('hand'+n,'fore'+n,H)
        J['T'+n]=V(s*hipw,hip,0); J['K'+n]=V(s*(hipw+.012),J['knee'],.005); J['A'+n]=V(s*(hipw+.018),J['ank'],-.01)
        B('thigh'+n,'hips',J['T'+n]); B('shin'+n,'thigh'+n,J['K'+n]); B('foot'+n,'shin'+n,J['A'+n])
    B('cape1','chest',(0,J['sh'],-.13)); B('cape2','cape1',(0,J['sh']-.36*tl,-.17)); B('cape3','cape2',(0,J['sh']-.70*tl,-.20))
    F_.J=J; F_.meta=dict(scale=scale,base=base,kind='human',hk=hk,arm=arm,**meta); return F_
def legs(F_,pants,boots,sole=None,cuff=None,g=1.,boot_h=.62,mat=0.3,plate=None):
    J=F_.J; sole=boots*.6 if sole is None else sole; ft=J['foot']
    for s,n in ((1,'L'),(-1,'R')):
        T,K,A=J['T'+n],J['K'+n],J['A'+n]; G=F_.group(.018)
        G.add(cone(T,K,.088*g,.060*g),'thigh'+n,pants); G.add(cone(K,A+V(0,.05,0),.062*g,.046*g),'shin'+n,pants,0,.03)
        top=A+(K-A)*boot_h; B=F_.group(.0165)
        B.add(cone(top,A+V(0,.02,0),.071*g,.054*g),'shin'+n,boots,mat); B.add(ell(A+(K-A)*(boot_h*.72)+V(0,0,-.018),(.066*g,.10,.062*g)),'shin'+n,boots,mat,.03)
        c=lambda p,sole=sole,boots=boots:np.where((p[:,1]<.024*ft)[:,None],sole,boots)
        B.add(cut(cone(A+V(0,-.028*ft,-.015),A+V(s*.012,-.035*ft,.125*ft),.056*ft*g**.5,.050*ft*g**.5),((0,-1,0),0.)),'foot'+n,c,mat,.035)
        if cuff is not None: B.add(ring(top,.078*g,.078*g,.024,.013),'shin'+n,cuff,.4)
        if plate is not None:
            B.add(ell(K+V(0,.0,.035),(.055*g,.062,.045)),'shin'+n,plate,1.); B.add(cut(shell(cone(top,A+V(0,.07,0),.084*g,.064*g),.008),((0,0,-1),.0)),'shin'+n,plate,1.)
def torso(F_,col,mat=0.,belly=1.,chestc=None,k=.05):
    J=F_.J; b=J['b']; y=J['hip']; t=J['tl']; w=J['shw']/.225; G=F_.group(.018,.05); chestc=col if chestc is None else chestc
    G.add(ell((0,y+.03,0),(.150*b,.12,.120*b)),'hips',col,mat); G.add(ell((0,y+.18*t,.008*belly),(.150*b*belly,.17*t,.118*b*belly)),'spine',col,mat,k)
    G.add(ell((0,y+.40*t,.0),(.195*b*w,.185*t,.137*b)),'chest',chestc,mat,k)
    G.add(cone((-.15*w,y+.535*t,0),(.15*w,y+.535*t,0),.068*b,.068*b),'chest',chestc,mat,k); return G
def arms(F_,sleeve,fore,glove,g=1.,mat=(0,.4,.4),cuff=None):
    J=F_.J
    for s,n in ((1,'L'),(-1,'R')):
        S,E,H=J['S'+n],J['E'+n],J['H'+n]; d=(H-E)/L(H-E); W=H-d*.055; G=F_.group(.0165)
        G.add(ell(S+V(-s*.012,.0,0),(.082*g,.082*g,.082*g)),'arm'+n,sleeve,mat[0]); G.add(cone(S,E,.068*g,.055*g),'arm'+n,sleeve,mat[0],.04)
        G.add(cone(E,W,.056*g,.043*g),'fore'+n,sleeve if fore is None else fore,mat[1],.02)
        if cuff is not None:
            R=align(d); G.add(ring(W-d*.012,.052*g,.052*g,.016,.011,R),'fore'+n,cuff,.5); G.add(ring(E+d*.05,.062*g,.062*g,.014,.010,R),'fore'+n,cuff,.5)
        hand(F_,n,H,glove,mat[2],g)
def align(d):
    d=d/L(d); u=np.cross(d,V(0,0,1)); u/=L(u); return np.stack([u,d,np.cross(u,d)],1).astype(F)
def hand(F_,n,H,c,m,g=1.):
    g=g*.90
    s=1 if n=='L' else -1; G=F_.group(.0135)
    G.add(box(H+V(0,0,-.004),V(.040,.050,.044)*g,.026*g),'hand'+n,c,m)
    for i in range(4): G.add(cone(H+V(-s*.028,.036-.024*i,.030)*g,H+V(s*.018,.036-.024*i,.044)*g,.0165*g,.0155*g),'hand'+n,c,m,.012)
    G.add(cone(H+V(-s*.030,.030,-.01)*g,H+V(-s*.034,.056,.034)*g,.018*g,.015*g),'hand'+n,c,m,.012)
def skirt(F_,y1,col,flare=.10,folds=.014,nf=9,slit=False,mat=0.,trim=None,y0=None,t=.011,trimh=.035):
    J=F_.J; b=J['b']; h=J['hip']; y0=h+.12 if y0 is None else y0
    def bone(p):
        s=np.clip((h-p[:,1])/(h-J['knee']),0,1); a=np.clip(.5+p[:,0]/.12,0,1); return {'hips':(1-s*.72),'thighL':s*.72*a,'thighR':s*.72*(1-a)}
    c=col if trim is None else (lambda p:np.where((p[:,1]<y1+trimh)[:,None],trim,col(p) if callable(col) else col))
    pr=sheet(y0,y1,lambda s:(.142+flare*s)*b,lambda s:(.117+flare*.95*s)*b,t,folds=folds,nf=nf)
    if slit: pr=cut(pr,box((0,y1,.2),(.028,(y0-y1)*.62,.3)))
    return F_.group(.0175).add(pr,bone,c,mat)
def belt(F_,col,buckle=None,y=None,g=1.,h=.026):
    J=F_.J; b=J['b']; y=J['hip']+.115 if y is None else y; G=F_.group(.0145).add(ring((0,y,.004),.150*b*g,.124*b*g,h,.013),{'x':0} and (lambda p:{'hips':.6*np.ones(len(p)),'spine':.4*np.ones(len(p))}),col,.5)
    if buckle is not None: G.add(box((0,y,.136*b*g),(.030,.030,.010),.006),'hips',buckle,1.)
    return G
def tear(pr,y1,depth,n=9.,seed=0.,holes=.0,x0=0.,z0=0.):
    f,lo,hi=pr
    def g(p):
        a=np.arctan2(p[:,0]-x0,p[:,2]-z0)*n+seed; h=y1+depth*(.5+.5*np.sin(a))*(.55+.45*np.sin(a*.37+1.3*seed))+depth*.30*np.abs(np.sin(a*2.7+seed))
        d=np.maximum(f(p),(h-p[:,1])*.45)
        if holes>0:
            q=noise(np.stack([a*1.1,p[:,1]*7.+seed,0*a],-1),1.); low=1-sm(y1+depth*.6,y1+depth*2.6,p[:,1]); d=np.maximum(d,(q-(1.02-holes*low))*.09)
        return d
    return g,lo,hi
def cape(F_,col,y1=.22,w=.30,lin=None,top=None,trim=None,out=.10,folds=.013,mat=0.,rag=0.,holes=0.,seed=1.):
    J=F_.J; y0=J['sh']+.055*J['tl'] if top is None else top; sw=J['shw']; b=J['b']; c1,c2,c3=[F_.pos('cape%d'%i)[1] for i in (1,2,3)]
    def bone(p):
        y=p[:,1]; a=sm(c1,c1-.16,y) if False else np.clip((c1+.02-y)/.18,0,1); d=np.clip((c2+.07-y)/.16,0,1); e=np.clip((c3+.07-y)/.16,0,1)
        return {'chest':1-a,'cape1':a*(1-d),'cape2':a*d*(1-e),'cape3':a*d*e}
    def cc(p):
        o=np.repeat(col[None],len(p),0)
        if trim is not None: o[p[:,1]<y1+.045]=trim
        return o
    pr=sheet(y0,y1,lambda s:(sw*.62+(w-sw*.62+.02)*np.minimum(1,s*2.4)**.7),lambda s:(.115+.05*np.minimum(1,s*3)+out*s)*b**.5,.0145,zc=lambda s:.05-.10*np.minimum(1,s*3),folds=folds,nf=11)
    if rag>0: pr=tear(pr,y1,rag,8.,seed,holes)
    return F_.group(.0175).add(pr,bone,cc,mat)
def face(F_,skin,eye=rgb('#2b1d16'),brow=rgb('#3a2417'),nose=1.,jaw=1.,ears=0.,white=rgb('#efe6d6'),angry=0.,lip=None,yy=0.):
    """five-heads head: chin at head bone height, crown .34 above"""
    J=F_.J; h=J['hs']; c=F_.pos('head')+V(0,.165*h,0); G=F_.group(.0115,.02); lip=skin*V(.72,.55,.52) if lip is None else lip
    def col(p):
        q=(p-c)/h; o=np.repeat(skin[None],len(p),0); f=q[:,2]>.05; ax=np.abs(q[:,0]); y=q[:,1]+yy
        ck=np.exp(-(((ax-.075)/.035)**2+((y+.055)/.03)**2)); o=o*(1-ck[:,None]*.22*V(0,1,1))
        e=((ax-.052)/.031)**2+((y-.004+ (ax-.052)*angry)/.0185)**2; o[f&(e<1)]=white; e2=((ax-.050)/.017)**2+((y-.004)/.0195)**2; o[f&(e2<1)]=eye
        br=(np.abs(y-.040-(.0-(ax-.05)*(-.15-angry)))<.0115)&(ax>.018)&(ax<.092); o[f&br]=brow
        o[f&(np.abs(y+.088)<.0075)&(ax<.036)]=lip; return o
    G.add(ell(c+V(0,.022,-.012)*h,V(.132,.150,.146)*h),'head',col,.5); G.add(ell(c+V(0,-.075,.022)*h,V(.092*jaw,.088,.100)*h),'head',col,.5,.05*h)
    G.add(cone(c+V(0,.012,.126)*h,c+V(0,-.030,.142*(.5+.5*nose)+.006)*h,.013*h,.021*nose*h),'head',skin*1.04,.5,.018*h)
    for s in (1,-1):
        if ears: G.add(cone(c+V(s*.126,-.012,-.005)*h,c+V(s*(.15+.05*ears),.035+.05*ears,-.05)*h,.026*h,.007*h),'head',skin*.96,.5,.015*h)
        else: G.add(ell(c+V(s*.133,-.015,-.005)*h,V(.017,.034,.026)*h),'head',skin*.95,.5,.01)
    F_.group(.0165,.04).add(cone((0,J['neck']-.05,-.005),c+V(0,-.08*h,-.02),.060*J['b']**.5,.050*h),lambda p:{'neck':np.ones(len(p))*.6,'head':np.ones(len(p))*.4},skin*.92,.5)
    return c,h
def mail(a,b,s=46.):
    def f(p):
        k=(np.sin(p[:,1]*s*4.)*np.sin((np.arctan2(p[:,0],p[:,2])*.16)*s*4.)>0)[:,None]; return np.where(k,a,b)
    return f
# ---- hand gear (sculpted along local y through the fist at H)
def shaft(F_,n,y0,y1,r,c,m=.2):
    H=F_.J['H'+n]; F_.group(.0125).add(cone(H+V(0,y0,0),H+V(0,y1,0),r,r),'hand'+n,c,m); return H
def blade(F_,n,y0,y1,w,c,tip=.10,t=.013,curve=0.,edge=None,vox=.0115,notch=0.):
    H=F_.J['H'+n]; N=9; ys=np.linspace(y0,y1-tip,N); cx=lambda y:curve*((y-y0)/(y1-y0))**2
    a=[(w*(1+.0*i)+cx(y)+(notch if i%2 else 0),y) for i,y in enumerate(ys)]; bb=[(-w*(.95)+cx(y),y) for y in ys]
    pts=a+[(cx(y1)+(w*.6 if curve else 0),y1)]+bb[::-1]; f,lo,hi=poly([(z,y) for z,y in pts],H,t,.002,rot(0,-90,0))
    def g(p): q=p-H; return np.maximum(f(p),np.abs(q[:,0])-(t+.004)+np.abs(q[:,2]-cx(q[:,1]))*(t*.72/w))
    cc=c if edge is None else (lambda p:np.where((np.abs(p[:,2]-H[2]-cx(p[:,1]-H[1]))>w*.55)[:,None],edge,c))
    F_.group(vox).add((g,lo,hi),'hand'+n,cc,1.); return H
