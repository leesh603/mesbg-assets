from body import *
import sys
OUT=sys.argv[1]; ONLY=sys.argv[2:]
STEEL=rgb('#939da9');STEELD=rgb('#7a8591');IRON=rgb('#5c6066');GOLD=rgb('#d9a441');LEA=rgb('#6b4326');LEAD=rgb('#5b3a24');WOOD=rgb('#8a5f35');WOODD=rgb('#5d3d22');BONE=rgb('#d8cba8')
SK=rgb('#e0a37c');SK2=rgb('#eab993')
def bow(F_,n,h,c,c2,rec=.05):
    H=F_.J['H'+n]; G=F_.group(.0125); N=9; P=[]
    for i in range(N):
        t=i/(N-1); P.append(H+V(0,h*t,.02-.17*t*t+(rec*max(0,t-.72)/.28)))
    for s in (1,-1):
        for i in range(N-1):
            a,b=P[i].copy(),P[i+1].copy(); a[1]=H[1]+s*(a[1]-H[1]); b[1]=H[1]+s*(b[1]-H[1]); r=lambda t:.018-.008*t
            G.add(cone(a,b,r(i/(N-1)),r((i+1)/(N-1))),'hand'+n,c2 if i in(0,N-2) else c,.4,.01)
    tip=P[-1]-H; F_.meta['string']=[float(tip[1]*.985),float(tip[2]-.004)]
def quiver(F_,c,fl,side=-1):
    J=F_.J; y=J['sh']; a=V(side*-.03,y-.32,-.17); b=V(side*.12,y+.06,-.20); d=(b-a)/L(b-a); G=F_.group(.0165)
    G.add(cut(cone(a,b,.045,.056),(d,float(b@d))),'chest',c,.4); G.add(ring(b-d*.02,.058,.058,.014,.010,align(d)),'chest',GOLD*.8,.6)
    G2=F_.group(.0125)
    for i,(x,z) in enumerate(((.02,.02),(-.025,.0),(.01,-.028),(.035,-.012))):
        o=b+V(x,0,z); G2.add(cone(o,o+d*.12,.0085,.0085),'chest',WOOD,.1); G2.add(box(o+d*.10,(.017,.034,.006),.003,align(d)),'chest',fl,0.)
    J2=F_.group(.014); J2.add(cone((side*.17,y+.05,.06),(-side*.13,y-.36,.135),.017,.017),'chest',c*.8,.4)
def shield_round(F_,n,r,face,rim,boss,vox=.0165):
    H=F_.J['H'+n]; R=rot(90,0,0); c=H+V(0,0,.075); G=F_.group(vox)
    f,lo,hi=ell(c+V(0,0,-.55*r*2),(r*2.2,r*2.2,r*1.30)); D=disc(c,r,.05,.01,R)
    dish=lambda p:(p[:,2]-c[2])+((p[:,0]-c[0])**2+(p[:,1]-c[1])**2)*.42/r*.6
    def g(p): return np.maximum(np.sqrt((p[:,0]-c[0])**2+(p[:,1]-c[1])**2)-r,np.abs(dish(p))-.013)
    G.add((g,c-r-.02,c+r+.02),'hand'+n,lambda p:face((p-c)/r),.2)
    pts=24
    for i in range(pts):
        a0,a1=2*np.pi*i/pts,2*np.pi*(i+1)/pts; z=-.42*.6*r; G.add(cone(c+V(np.cos(a0)*r,np.sin(a0)*r,z),c+V(np.cos(a1)*r,np.sin(a1)*r,z),.017,.017),'hand'+n,rim,1. if rim[2]>rim[0]*.6 else .4)
    G.add(ell(c+V(0,0,.004),(r*.24,r*.24,r*.22)),'hand'+n,boss,1.); return c
def shield_kite(F_,n,w,h,face,rim,back):
    H=F_.J['H'+n]; c=H+V(0,-.03,.07); pts=[(-w,h*.42)]+[(-w+2*w*t,h*.42+.05*np.sin(np.pi*t)) for t in (.25,.5,.75)]+[(w,h*.42),(w*.98,h*.05),(w*.80,-h*.25),(w*.45,-h*.48),(0,-h*.62),(-w*.45,-h*.48),(-w*.80,-h*.25),(-w*.98,h*.05)]
    f,lo,hi=poly(pts,c,.2,.004); bend=lambda p:np.abs(p[:,2]-c[2]+(p[:,0]-c[0])**2*1.15)
    def g(p): return np.maximum(f(p),bend(p)-.014)
    def rm(p): return np.maximum(np.abs(f(p)+.012)-.015,bend(p)-.024)
    G=F_.group(.0165); G.add((g,lo,hi),'hand'+n,lambda p:np.where((p[:,2]-c[2]+(p[:,0]-c[0])**2*1.15>0)[:,None],face((p-c)/V(w,h,1)),back),.2); G.add((rm,lo,hi),'hand'+n,rim,1.); return c

def soldier():
    F_=human('soldier',label='창방패병'); J=F_.J; BL=rgb('#2f5f9e'); BLD=rgb('#234a80'); ML=mail(rgb('#8b939c'),rgb('#5f6770'))
    legs(F_,rgb('#6d5c48'),rgb('#7a4f30'),cuff=rgb('#7b5233')); torso(F_,ML,.7,chestc=BL)
    skirt(F_,.62,ML,.085,.008,mat=.7); skirt(F_,.54,BL,.095,.016,8,slit=True,trim=GOLD,trimh=.03); belt(F_,LEA,GOLD)
    arms(F_,ML,LEA,LEAD,mat=(.7,.4,.4),cuff=LEAD)
    c,h=face(F_,SK); G=F_.group(.0145)
    # beard + kettle helm
    G.add(cut(shell(ell(c+V(0,-.080,.022),(.106,.098,.115)),.016),((0,1,-.25),float(c[1]-.052-.25*c[2]))),'head',rgb('#7a4a26'),.1); G.add(box(c+V(0,-.072,.128),(.050,.012,.012),.009),'head',rgb('#7a4a26'),.1,.01)
    K=F_.group(.0135); K.add(cut(ell(c+V(0,.058,-.010),(.153,.145,.164)),((0,-1,0),-float(c[1]+.066))),'head',STEEL,1.)
    K.add(cut(ell(c+V(0,.080,-.012),(.196,.042,.205)),((0,-1,0),-float(c[1]+.060))),'head',STEEL*.95,1.,.02); K.add(ring(c+V(0,.088,-.006),.158,.170,.012,.010),'head',GOLD,1.); K.add(cone(c+V(0,.10,.155),c+V(0,.205,.0),.012,.012),'head',STEELD,1.,.01); K.add(ell(c+V(0,.205,-.008),(.020,.022,.020)),'head',GOLD,1.)
    M=F_.group(.017,.05); M.add(sheet(J['neck']+.055,J['sh']-.05,lambda s:.092+.09*s,lambda s:.092+.05*s,.013),lambda p:{'chest':np.clip((J['neck']+.05-p[:,1])/.08,0,1),'head':np.clip((p[:,1]-J['neck']+.03)/.08,0,1)},ML,.7)
    for s,n in ((1,'L'),(-1,'R')):
        P=F_.group(.0165); S=J['S'+n]; P.add(cut(shell(ell(S+V(s*.004,.018,0),(.108,.098,.108)),.010),((0,-1,0),-float(S[1]-.012))),lambda p,n=n:{'arm'+n:np.ones(len(p))*.55,'chest':np.ones(len(p))*.45},STEEL,1.)
    H=shaft(F_,'R',-.78,.98,.0165,WOOD); T=F_.group(.0115); T.add(poly([(0,1.24),(.045,1.08),(.018,.97),(-.018,.97),(-.045,1.08)],H,.012,.003,rot(0,-90,0)),'handR',STEEL,1.); T.add(cone(H+V(0,.92,0),H+V(0,1.0,0),.024,.019),'handR',GOLD,1.); T.add(cone(H+V(0,-.80,0),H+V(0,-.72,0),.012,.021),'handR',IRON,1.)
    def fc(q):
        o=np.repeat(BL[None],len(q),0); o[np.abs(q[:,0])<.11]=rgb('#e9dfc4'); o[np.abs(q[:,1]-.10)<.055]=rgb('#e9dfc4'); return o
    shield_kite(F_,'L',.215,.62,fc,GOLD,WOODD); return F_
def archer():
    F_=human('archer',hip=1.0,tl=1.0,shw=.210,b=.88,hk=.72,arm=(.30,.30),label='숲 궁수'); J=F_.J; GR=rgb('#5b8a56'); GRD=rgb('#456b48'); OC=rgb('#b98a4a')
    legs(F_,rgb('#8a7a5c'),rgb('#86603a'),cuff=OC*.8,boot_h=.78,g=.92); torso(F_,OC*.92,.2,chestc=rgb('#7d5a34')); skirt(F_,.64,GRD,.085,.016,10,slit=True,trim=OC); belt(F_,LEAD,GOLD)
    arms(F_,rgb('#d8cfb2'),rgb('#6d4a2a'),SK2,g=.90,mat=(0,.4,.5),cuff=OC)
    c,h=face(F_,SK2,eye=rgb('#2d5a48'),brow=rgb('#8c4a25'),nose=.8,jaw=.90,ears=1.)
    HR=rgb('#b5602c'); G=F_.group(.0145); G.add(cut(ell(c+V(0,.040,-.018),(.146,.156,.158)),ell(c+V(0,-.055,.13),(.108,.142,.12))[:1]+(0,)*0 if False else (ell(c+V(0,-.055,.135),(.106,.140,.125))[0],)),'head',HR,.2)
    for s in (1,-1): G.add(cone(c+V(s*.118,.03,.06),c+V(s*.128,-.19,.075),.027,.013),'head',HR*.92,.2,.02)
    HD=F_.group(.0165); hood=shell(ell(c+V(0,.040,-.030),(.176,.190,.192)),.012)
    HD.add(cut(hood,(ell(c+V(0,-.02,.17),(.122,.165,.16))[0],),((0,-1,0),-float(c[1]-.15))),'head',GR,0.); HD.add(cone(c+V(0,.15,-.12),c+V(0,.12,-.24),.075,.02),'head',GR,0.,.05)
    MT=F_.group(.0175,.05); MT.add(sheet(J['neck']+.075,J['sh']-.14,lambda s:.115+.155*np.minimum(1,s*1.6)**.8,lambda s:.118+.055*s,.013,folds=.008,nf=8),lambda p:{'chest':np.ones(len(p))},GR,0.)
    cape(F_,GR,.34,.27,out=.10,rag=.16,seed=2.); quiver(F_,LEA,rgb('#e7dcc0')); bow(F_,'L',.62,WOOD,OC); return F_
def dwarf():
    F_=human('dwarf',hip=.54,tl=.94,shw=.245,hipw=.115,arm=(.215,.225),b=1.28,hs=1.06,foot=1.10,hk=.90,label='드워프 도끼병'); J=F_.J; RD=rgb('#9c3b2a'); ML=mail(rgb('#9aa0a6'),rgb('#6a7078'))
    legs(F_,rgb('#4f4538'),rgb('#74492c'),cuff=IRON,g=1.22,boot_h=.8); torso(F_,ML,.7,belly=1.10,chestc=RD); skirt(F_,.25,ML,.075,.006,mat=.7); skirt(F_,.31,RD,.085,.014,8,slit=True,trim=GOLD,trimh=.028); belt(F_,LEAD,GOLD,g=1.10,h=.034)
    arms(F_,RD*.9,ML,LEA,g=1.20,mat=(0,.7,.4),cuff=GOLD)
    c,h=face(F_,rgb('#d9946c'),brow=rgb('#b4541f'),nose=1.45,jaw=1.1); BR=rgb('#c8641f'); G=F_.group(.0145,.05)
    G.add(ell(c+V(0,-.120,.055),(.125,.092,.100)),'head',BR,.15); G.add(cone(c+V(0,-.17,.105),c+V(0,-.42,.150),.092,.040),lambda p:{'head':np.clip((p[:,1]-c[1]+.42)/.3,0,1),'chest':np.clip((c[1]-.14-p[:,1])/.3,0,1)},lambda p:np.where((np.sin((p[:,0]*3+p[:,1])*70)>.55)[:,None],BR*.72,BR),.15,.05)
    for s in (1,-1): G.add(cone(c+V(s*.02,-.062,.150),c+V(s*.115,-.120,.120),.024,.013),'head',BR*1.12,.15,.012); G.add(cone(c+V(s*.075,-.15,.09),c+V(s*.105,-.37,.140),.038,.022),'head',BR*.92,.15,.02); G.add(ring(c+V(s*.103,-.345,.138),.028,.028,.013,.008),'head',GOLD,1.)
    G.add(ring(c+V(0,-.375,.143),.046,.046,.015,.010),'chest',GOLD,1.)
    K=F_.group(.0135); K.add(cut(ell(c+V(0,.050,-.008),(.160,.158,.170)),((0,-1,0),-float(c[1]+.046))),'head',STEELD,1.); K.add(ring(c+V(0,.062,-.006),.163,.173,.021,.011),'head',GOLD,1.); K.add(box(c+V(0,.01,.158),(.014,.055,.010),.005),'head',GOLD,1.); K.add(poly([(.17,.02),(.165,.16),(.08,.235),(-.06,.245),(-.17,.17),(-.18,.02)],c+V(0,.05,0),.014,.004,rot(0,-90,0)),'head',GOLD*.9,1.)
    for s in (1,-1): K.add(cut(shell(ell(c+V(s*.02,-.02,-.015),(.140,.125,.145)),.011),((0,1,0),float(c[1]+.045)),((0,0,1),float(c[2]+.055)),((0,-1,0),-float(c[1]-.10))),'head',STEELD*.95,1.)
    for s,n in ((1,'L'),(-1,'R')):
        P=F_.group(.0165); S=J['S'+n]; P.add(cut(shell(ell(S+V(s*.004,.02,0),(.130,.112,.128)),.011),((0,-1,0),-float(S[1]-.01))),lambda p,n=n:{'arm'+n:np.ones(len(p))*.55,'chest':np.ones(len(p))*.45},STEELD,1.); P.add(ring(S+V(s*.004,.012,0),.128,.126,.010,.009),lambda p,n=n:{'arm'+n:np.ones(len(p))*.55,'chest':np.ones(len(p))*.45},GOLD,1.)
    H=shaft(F_,'R',-.24,.60,.0185,WOODD); A=F_.group(.0125); 
    ax=[(.02,.44),(.09,.42),(.17,.33),(.215,.40),(.225,.50),(.205,.60),(.16,.655),(.09,.56),(.02,.54)]
    for s in (1,-1): A.add(poly([(s*x,y) for x,y in ax],H,.013,.003,rot(0,-90,0)),'handR',lambda p:np.where((np.abs(p[:,2]-H[2])>.165)[:,None],STEEL*1.2,STEELD),1.)
    A.add(box(H+V(0,.49,0),(.028,.066,.032),.008),'handR',GOLD,1.); A.add(cone(H+V(0,.60,0),H+V(0,.67,0),.020,.006),'handR',STEEL,1.); return F_
def captain():
    F_=human('captain',hip=.98,tl=1.08,shw=.245,b=1.02,hero=True,label='대장'); J=F_.J; CR=rgb('#a3262b'); PL=rgb('#98a1ad'); ML=mail(rgb('#8b939c'),rgb('#5f6770'))
    legs(F_,rgb('#565b64'),rgb('#6b4630'),plate=PL,cuff=GOLD); G=torso(F_,PL,1.,k=.035); y=J['hip']; skirt(F_,.62,ML,.085,.008,mat=.7); skirt(F_,.50,CR,.095,.018,8,slit=True,trim=GOLD); belt(F_,LEAD,GOLD)
    D=F_.group(.0135); D.add(cone((0,y+.50,.135),(0,y+.22,.128),.010,.010),'chest',GOLD,1.); 
    for s in (1,-1): D.add(cone((0,y+.36,.145),(s*.13,y+.47,.098),.010,.008),'chest',GOLD,1.)
    arms(F_,ML,PL,LEAD,g=1.04,mat=(.7,1.,.4),cuff=GOLD)
    c,h=face(F_,SK,eye=rgb('#31465c'),brow=rgb('#2c1d14')); HR=rgb('#5a3a24'); H_=F_.group(.0145)
    H_.add(cut(ell(c+V(0,.045,-.022),(.152,.158,.164)),(ell(c+V(0,-.06,.145),(.112,.140,.120))[0],)),'head',HR,.2)
    for s in (1,-1): H_.add(cone(c+V(s*.125,.02,.02),c+V(s*.135,-.17,-.01),.036,.022),'head',HR,.2,.03); H_.add(cone(c+V(s*.02,.155,.09),c+V(s*.115,.07,.10),.034,.020),'head',HR*1.12,.2,.02)
    H_.add(ell(c+V(0,-.10,-.10),(.120,.11,.060)),'head',HR*.9,.2,.04); H_.add(cut(shell(ell(c+V(0,-.082,.022),(.097,.090,.106)),.007),((0,1,-.3),float(c[1]-.096-.3*c[2]))),'head',HR*1.1,.2)
    H_.add(ring(c+V(0,.066,-.012),.153,.164,.010,.009,rot(-6)),'head',GOLD,1.)
    for s,n in ((1,'L'),(-1,'R')):
        P=F_.group(.0155); S=J['S'+n]; bn=lambda p,n=n:{'arm'+n:np.ones(len(p))*.55,'chest':np.ones(len(p))*.45}
        for i,(q,yy) in enumerate(((.122,.024),(.114,-.022),(.104,-.062))): P.add(cut(shell(ell(S+V(s*(.004+.016*i),yy,0),(q,q*.86,q)),.010),((0,-1,0),-float(S[1]+yy-.026))),bn,PL*(1-.06*i),1.)
        P.add(ring(S+V(s*.004,-.002,0),.124,.124,.009,.008),bn,GOLD,1.)
    cape(F_,CR,.14,.36,out=.17,rag=.20,holes=.12,seed=3.); CL=F_.group(.0165); CL.add(ring((0,J['sh']+.050,-.012),.140,.120,.026,.020,rot(8)),'chest',rgb('#cfc4ae'),0.); 
    F_.g[-1].p[0]=(bump(CL.p[0][0],lambda p:noise(p,45),.02),)+CL.p[0][1:]
    blade(F_,'R',.10,.92,.030,STEEL*1.05,tip=.11,edge=STEEL*1.25); H=J['HR']; W=F_.group(.0115); W.add(cone(H+V(0,-.15,0),H+V(0,.075,0),.0165,.0165),'handR',LEAD,.3); W.add(box(H+V(0,.085,0),(.016,.014,.115),.008),'handR',GOLD,1.); W.add(ell(H+V(0,-.165,0),(.027,.027,.027)),'handR',GOLD,1.); return F_
def rider():
    F_=human('rider',hip=.90,tl=1.03,label='기병'); J=F_.J; GN=rgb('#3d7a4b'); ML=mail(rgb('#949b9f'),rgb('#666d72'))
    legs(F_,rgb('#7b6649'),rgb('#7a4f30'),cuff=LEA); torso(F_,ML,.7,chestc=GN); skirt(F_,.60,GN*.9,.10,.014,8,slit=True,trim=GOLD); belt(F_,LEA,GOLD); arms(F_,ML,LEA,LEAD,mat=(.7,.4,.4),cuff=GOLD)
    c,h=face(F_,SK2,brow=rgb('#a9803f')); HR=rgb('#cfa552'); G=F_.group(.0145)
    for s in (1,-1): G.add(cone(c+V(s*.120,.0,.03),c+V(s*.130,-.24,.03),.034,.016),'head',HR,.2,.02)
    G.add(ell(c+V(0,-.11,-.09),(.125,.14,.062)),'head',HR*.92,.2,.03)
    K=F_.group(.0135); K.add(cut(ell(c+V(0,.040,-.008),(.156,.176,.168)),((0,-1,0),-float(c[1]+.040))),'head',STEEL,1.); K.add(cone(c+V(0,.16,-.008),c+V(0,.265,-.02),.062,.014),'head',STEEL,1.,.05); K.add(ring(c+V(0,.052,-.006),.159,.170,.016,.010),'head',GOLD,1.); K.add(box(c+V(0,.012,.158),(.012,.045,.009),.005),'head',GOLD,1.)
    for s in (1,-1): K.add(cut(shell(ell(c+V(s*.012,-.02,-.005),(.140,.13,.150)),.010),((0,1,0),float(c[1]+.045)),((0,0,1),float(c[2]+.075)),((0,0,-1),-float(c[2]-.06)),((0,-1,0),-float(c[1]-.085))),'head',STEEL*.95,1.)
    PL=F_.group(.0145); 
    for i in range(7): a=i/6; PL.add(cone(c+V(0,.27-.02*a,-.03-.05*a),c+V(0,.27-.34*a+.05,-.12-.17*a**.6),.024,.012),'head',rgb('#efe6cf') if i%2 else rgb('#dccfae'),0.,.02)
    cape(F_,GN*.85,.52,.30,out=.16,rag=.16,seed=5.)
    H=shaft(F_,'R',-.70,1.12,.0175,WOOD); T=F_.group(.0115); T.add(poly([(0,1.40),(.038,1.22),(.016,1.10),(-.016,1.10),(-.038,1.22)],H,.012,.003,rot(0,-90,0)),'handR',STEEL,1.); T.add(cone(H+V(0,1.05,0),H+V(0,1.13,0),.024,.019),'handR',GOLD,1.)
    F_.group(.0145).add(cut(poly([(.0,1.0),(.0,.80),(.30,.87),(.22,.90),(.30,.96)],H,.008,.003,rot(0,90,0))),'handR',GN,0.)
    def fc(q): r=np.sqrt(q[:,0]**2+q[:,1]**2); a=np.arctan2(q[:,1],q[:,0]); o=np.where((np.sin(a*4)>0)[:,None],GN,rgb('#e9dfc4')); o[r<.36]=GOLD; return o
    shield_round(F_,'L',.255,fc,STEELD,STEEL); return F_
def orcface(F_,sk,eye=rgb('#f2c33a')):
    c,h=face(F_,sk,eye=rgb('#1a1206'),white=eye,brow=sk*.55,nose=1.25,jaw=1.2,ears=1.7,angry=.45,lip=sk*.35); G=F_.group(.0115)
    G.add(cone(c+V(-.095,.048,.108),c+V(.095,.048,.108),.026,.026),'head',sk*.9,.5); G.add(ell(c+V(0,-.10,.075),(.082,.040,.055)),'head',sk*.92,.5,.03)
    for s in (1,-1): G.add(cone(c+V(s*.042,-.095,.122),c+V(s*.047,-.045,.140),.013,.005),'head',BONE,.4)
    return c,h
def orc(name='orc',bowman=False,mounted=False):
    F_=human(name,hip=.82,tl=1.02,shw=.245,hipw=.105,arm=(.33,.33),b=1.06,hs=.98,foot=1.05,hk=.82,label={'orc':'오크 칼잡이','orcbow':'오크 궁수','wolfrider':'늑대 기수'}[name]); J=F_.J
    sk={'orc':rgb('#7d8f4e'),'orcbow':rgb('#8c8a52'),'wolfrider':rgb('#6f8658')}[name]; CL=rgb('#4b3a30'); RG=rgb('#7a3a26'); legs(F_,rgb('#4a4038'),rgb('#5c4431'),cuff=rgb('#75604a'),g=1.02)
    torso(F_,CL if not bowman else rgb('#5b4a34'),.3,chestc=IRON if not bowman else LEA); G=skirt(F_,.50,RG if not bowman else rgb('#5d5233'),.085,.020,7,slit=True); 
    f,b,cc,m,k=G.p[0]; G.p[0]=(cut(f,(lambda p:-(.0)+ (p[:,1]-(.40+.055+.05*np.sin(np.arctan2(p[:,0],p[:,2])*11))),)) ,b,cc,m,k) if False else (((lambda p,f0=f[0]:np.maximum(f0(p),(.50+.06+.07*np.sin(np.arctan2(p[:,0],p[:,2])*11))-p[:,1])),f[1],f[2]),b,cc,m,k)
    belt(F_,LEAD,IRON); arms(F_,sk,rgb('#5a3f2a'),sk*.92,g=1.06,mat=(.5,.3,.5),cuff=IRON); c,h=orcface(F_,sk); R=rgb('#7d6a58')
    if bowman:
        HD=F_.group(.0165); HD.add(cut(shell(ell(c+V(0,.030,-.030),(.172,.180,.188)),.012),(ell(c+V(0,-.03,.165),(.135,.150,.15))[0],),((0,-1,0),-float(c[1]-.15))),'head',rgb('#5d4a33'),0.); HD.add(sheet(J['neck']+.07,J['sh']-.10,lambda s:.125+.15*np.minimum(1,s*1.6)**.8,lambda s:.12+.05*s,.013,folds=.01,nf=7),'chest',rgb('#5d4a33'),0.)
        quiver(F_,LEAD,rgb('#8d2f24')); bow(F_,'L',.46,WOODD,BONE,.09)
    else:
        K=F_.group(.0135); K.add(cut(ell(c+V(0,.045,-.012),(.156,.152,.170)),((0,-1,.25),-float(c[1]+.055-.25*c[2]))),'head',IRON,1.); K.add(ring(c+V(0,.066,-.008),.160,.172,.017,.011,rot(-13)),'head',R,.8); K.add(cone(c+V(0,.18,-.02),c+V(.0,.30,-.05),.030,.004),'head',R,.8,.02)
        K.add(box(c+V(0,.028,.160),(.013,.05,.010),.004),'head',R,.8)
        S=J['SR']; P=F_.group(.0155); bn=lambda p:{'armR':np.ones(len(p))*.55,'chest':np.ones(len(p))*.45}; P.add(cut(shell(ell(S+V(-.006,.022,0),(.128,.112,.128)),.012),((0,-1,0),-float(S[1]-.012))),bn,IRON,1.)
        for a in (-35,5,45): d=V(-np.sin(np.radians(35)),np.cos(np.radians(35)),np.sin(np.radians(a))*.8); d/=L(d); P.add(cone(S+V(0,.02,0)+d*.10,S+V(0,.02,0)+d*.20,.022,.003),bn,BONE,.4)
        if mounted:
            H=shaft(F_,'R',-.62,.95,.0175,WOODD); T=F_.group(.0115); T.add(poly([(0,1.22),(.05,1.05),(.085,.93),(.02,.98),(-.02,.94),(-.055,1.02),(-.035,1.10)],H,.012,.003,rot(0,-90,0)),'handR',STEELD,1.); T.add(cone(H+V(0,.88,0),H+V(0,.96,0),.026,.022),'handR',R,.4)
        else:
            blade(F_,'R',.09,.78,.044,STEELD,tip=.16,curve=.12,edge=STEEL,notch=.012); H=J['HR']; W=F_.group(.0115); W.add(cone(H+V(0,-.11,0),H+V(0,.08,0),.0175,.0175),'handR',LEAD,.3); W.add(box(H+V(0,.085,.01),(.017,.013,.070),.007),'handR',R,.8)
        def fc(q): 
            o=np.where((np.sin(q[:,0]*13)>.93)[:,None],WOODD*.6,rgb('#6b4a2c')); r=np.sqrt(q[:,0]**2+q[:,1]**2); a=np.arctan2(q[:,1],q[:,0]); o[(r>.42)&(r<.60)&(np.sin(a*3)>-.75)]=rgb('#a8331f'); return o
        shield_round(F_,'L',.25 if not mounted else .215,fc,IRON*.9,R)
    return F_
def troll():
    F_=human('troll',hip=.98,tl=1.62,shw=.46,hipw=.24,arm=(.56,.56),b=2.25,hs=1.25,foot=2.0,scale=1.7,base=.78,hk=.86,label='동굴 트롤'); J=F_.J; sk=rgb('#7f8b82'); sd=rgb('#5f6a66'); y=J['hip']; t=J['tl']
    tone=lambda p:np.clip(sk[None]*(.86+.28*noise(p,9.))[:,None],0,1)
    for s,n in ((1,'L'),(-1,'R')):
        T,K,A=J['T'+n],J['K'+n],J['A'+n]; G=F_.group(.026,.05); G.add(cone(T+V(0,.0,0),K,.225,.150),'thigh'+n,tone,.5); G.add(cone(K,A,.150,.118),'shin'+n,tone,.5,.07); G.add(ell(K+V(0,-.16,-.03),(.145,.20,.150)),'shin'+n,tone,.5,.06)
        G.add(cut(cone(A+V(0,-.07,-.03),A+V(s*.03,-.085,.20),.125,.110),((0,-1,0),0.)),'foot'+n,tone,.5,.06)
        for i in (-1,0,1): G.add(cut(ell(A+V(s*.03+i*.075,-.105,.30),(.046,.055,.075)),((0,-1,0),0.)),'foot'+n,tone,.5,.02); G.add(ell(A+V(s*.03+i*.075,-.085,.355),(.026,.026,.030)),'foot'+n,sd*.6,.4)
        W=F_.group(.022); W.add(ring(K+V(0,-.20,-.01),.170,.170,.075,.022),'shin'+n,LEA,.4)
        for yy in (-.03,.03): W.add(ring(K+V(0,-.20+yy,-.01),.178,.178,.012,.020),'shin'+n,IRON,1.)
        S,E,H=J['S'+n],J['E'+n],J['H'+n]; d=(H-E)/L(H-E); X=F_.group(.026,.05); X.add(ell(S,(.215,.215,.215)),'arm'+n,tone,.5); X.add(cone(S,E,.170,.128),'arm'+n,tone,.5,.09); X.add(ell(S+(E-S)*.5+V(0,0,.04),(.145,.17,.14)),'arm'+n,tone,.5,.07); X.add(cone(E,H-d*.10,.140,.108),'fore'+n,tone,.5,.06); X.add(ell(E+d*.17,(.158,.19,.158)),'fore'+n,tone,.5,.06)
        hand(F_,n,H,sk*.92,.5,2.5); F_.g[-1].vox=.024
    G=F_.group(.030,.10); G.add(ell((0,y+.05,0),(.33,.24,.27)),'hips',tone,.5); G.add(ell((0,y+.30,.07),(.37,.33,.33)),'spine',lambda p:tone(p)*1.08,.5,.12); G.add(ell((0,y+.64,-.01),(.44,.32,.32)),'chest',tone,.5,.14); G.add(cone((-.32,y+.86,-.06),(.32,y+.86,-.06),.19,.19),'chest',tone,.5,.12); G.add(ell((0,y+.86,-.19),(.30,.20,.20)),'chest',lambda p:tone(p)*.85,.5,.10)
    for s in (1,-1): G.add(ell((s*.17,y+.70,.235),(.185,.125,.09)),'chest',tone,.5,.07)
    # head: low brow, small eyes, underbite
    c,h=face(F_,sk*1.02,eye=rgb('#1c130a'),white=rgb('#e9b545'),brow=sd*.8,nose=1.7,jaw=1.45,ears=.8,angry=.3,lip=sd*.45); Q=F_.group(.0155)
    Q.add(cone(c+V(-.12,.070,.135),c+V(.12,.070,.135),.040,.040),'head',sk*.93,.5); Q.add(ell(c+V(0,-.135,.085),(.140,.070,.095)),'head',sk*.97,.5,.04)
    for s in (1,-1): Q.add(cone(c+V(s*.075,-.125,.160),c+V(s*.085,-.040,.185),.021,.007),'head',BONE,.4)
    for i in range(6): a=i/5; Q.add(cone(c+V(0,.19-.05*a*a,.06-.20*a),c+V(0,.25-.05*a*a,.03-.28*a),.030,.008),'head',sd*.75,.3)
    s=-1; S=J['SR']; P=F_.group(.024); bn=lambda p:{'armR':np.ones(len(p))*.5,'chest':np.ones(len(p))*.5}
    for i,(q,yy) in enumerate(((.265,.05),(.245,-.05))): P.add(cut(shell(ell(S+V(-.01-.03*i,yy,0),(q,q*.86,q)),.018),((0,-1,0),-float(S[1]+yy-.04))),bn,IRON*(1.1-.12*i),1.)
    for a,e in ((-50,40),(0,30),(50,40)): d=V(-np.sin(np.radians(e)),np.cos(np.radians(e)),np.sin(np.radians(a))); d/=L(d); P.add(cone(S+V(0,.04,0)+d*.21,S+V(0,.04,0)+d*.38,.040,.005),bn,BONE,.4)
    LC=F_.group(.025); hh=y
    def bone(p): s_=np.clip((hh-p[:,1])/.5,0,1); a=np.clip(.5+p[:,0]/.3,0,1); return {'hips':1-s_*.6,'thighL':s_*.6*a,'thighR':s_*.6*(1-a)}
    pr=sheet(y+.13,.42,lambda s:.335+.07*s,lambda s:.285+.07*s,.018,folds=.022,nf=9); f0=pr[0]; LC.add(((lambda p:np.maximum.reduce([f0(p),.52+.09*np.sin(np.arctan2(p[:,0],p[:,2])*9)-p[:,1],.0*p[:,0]-1+0*p[:,1]])),pr[1],pr[2]),bone,lambda p:np.where((np.abs(p[:,0])<.15)[:,None],rgb('#7a3a26'),rgb('#5b4632')),0.)
    B_=F_.group(.020); B_.add(ring((0,y+.12,.01),.345,.295,.045,.024),'hips',LEAD,.4); B_.add(ell((0,y+.11,.315),(.075,.085,.05)),'hips',BONE,.4)
    for s in (1,-1): B_.add(ell((s*.027,y+.12,.360),(.018,.020,.012)),'hips',rgb('#201812'),0.)
    H=J['HR']; C=F_.group(.021); C.add(cone(H+V(0,-.22,0),H+V(0,.45,0),.040,.058),'handR',WOODD,.2); C.add(bump(cone(H+V(0,.42,0),H+V(0,.98,0),.085,.150),lambda p:noise(p,14.),.03),'handR',lambda p:WOOD*(.7+.35*noise(p*V(1,.15,1),40.))[:,None],.2,.05)
    for yy in (.52,.86): C.add(ring(H+V(0,yy,0),.118+.06*(yy-.52),.118+.06*(yy-.52),.030,.018),'handR',IRON,1.)
    for i in range(10): a=i*2.4; yy=.60+.034*i; d=V(np.cos(a),.15,np.sin(a)); C.add(cone(H+V(0,yy,0)+d*.10,H+V(0,yy,0)+d*.225,.030,.004),'handR',STEELD,1.)
    return F_
# ---- mounts
def mount(name,hy,L2,**k):
    F_=Figure(name); B=F_.bone; B('root',None,(0,0,0)); B('body','root',(0,hy,-L2*.5)); B('front','body',(0,hy,L2*.15)); B('neck','front',k['neck']); B('head','neck',k['head']); B('tail1','body',k['tail']); B('tail2','tail1',V(*k['tail'])+V(*k['tail2'])); F_.meta=dict(kind='mount',scale=1.3,base=.72,seat=k['seat'],gait=k['gait'],stirrup=k['stirrup'])
    for f,z,kn in (('F',k['zf'],k['kf']),('B',k['zb'],k['kb'])):
        for s,n in ((1,'L'),(-1,'R')):
            x=s*k['x']; B('up'+f+n,'front' if f=='F' else 'body',(x,k['top'],z)); B('lo'+f+n,'up'+f+n,(x,kn[0],z+kn[1])); B('ft'+f+n,'lo'+f+n,(x,k['ank'],z+kn[2]))
    return F_
def horse():
    BR=rgb('#a4683f'); DK=rgb('#4a3529'); GN=rgb('#3d7a4b')
    F_=mount('horse',1.02,1.,neck=(0,1.20,.50),head=(0,1.68,.80),tail=(0,1.18,-.66),tail2=(0,-.30,-.14),seat=[0,1.30,-.06],gait='horse',stirrup=[.27,.62,.10],zf=.42,zb=-.50,x=.15,top=.92,ank=.10,kf=(.52,.02,.0),kb=(.54,-.08,-.04))
    coat=lambda p:np.where((p[:,1]<.34)[:,None],np.where((p[:,1]<.07)[:,None],rgb('#3a2d24'),DK),BR*(.92+.16*noise(p,7.))[:,None])
    G=F_.group(.025,.09); G.add(ell((0,1.05,.32),(.225,.27,.30)),'front',coat,.4); G.add(ell((0,1.02,-.05),(.225,.245,.42)),'body',coat,.4,.10); G.add(ell((0,1.07,-.48),(.230,.265,.28)),'body',coat,.4,.10)
    G.add(cone((0,1.18,.46),(0,1.62,.74),.175,.105),'neck',coat,.4,.10)
    Hd=F_.group(.0165,.05); Hd.add(ell((0,1.70,.80),(.092,.115,.125)),'head',coat,.4); Hd.add(cone((0,1.68,.86),(0,1.46,1.10),.080,.056),'head',lambda p:np.where(((np.abs(p[:,0])<.026)&(p[:,2]+p[:,1]*.6>2.0))[:,None],rgb('#eadfca'),np.where((p[:,2]>1.09)[:,None],DK*1.3,BR)),.4,.05)
    for s in (1,-1): Hd.add(cone((s*.052,1.79,.74),(s*.066,1.90,.75),.030,.008),'head',BR,.4,.01); Hd.add(ell((s*.079,1.70,.875),(.014,.020,.022)),'head',rgb('#120c08'),.9); Hd.add(ell((s*.036,1.475,1.140),(.012,.012,.012)),'head',rgb('#120c08'),.2)
    M=F_.group(.019,.05)
    for i in range(9): a=i/8; q=V(0,1.86-.56*a,.76-.44*a); M.add(cone(q,q+V(.02,-.05,-.13),.050,.022),'head' if i<2 else 'neck',DK,.2,.03); M.add(cone(q+V(.03,-.02,-.02),q+V(.13,-.17,-.05),.036,.014),'head' if i<2 else 'neck',DK*1.15,.2,.03)
    M.add(cone((0,1.86,.80),(0,1.74,.92),.030,.012),'head',DK,.2,.02)
    T=F_.group(.021,.06); T.add(cone((0,1.18,-.68),(0,.96,-.86),.050,.075),'tail1',DK,.2); T.add(cone((0,.96,-.86),(0,.48,-.90),.078,.028),'tail2',DK*1.1,.2,.05)
    for f,z,kn in (('F',.42,(.52,.02,.0)),('B',-.50,(.54,-.08,-.04))):
        for s,n in ((1,'L'),(-1,'R')):
            x=s*.15; G=F_.group(.019,.04); r=.120 if f=='F' else .150; G.add(cone((x,.95,z),(x,kn[0],z+kn[1]),r,.060),'up'+f+n,coat,.4); G.add(ell((x,kn[0],z+kn[1]),(.058,.068,.062)),'lo'+f+n,coat,.4,.03); G.add(cone((x,kn[0],z+kn[1]),(x,.15,z+kn[2]),.050,.040),'lo'+f+n,coat,.4,.03); G.add(ell((x,.14,z+kn[2]),(.050,.050,.052)),'ft'+f+n,coat,.4,.03); G.add(cut(cone((x,.10,z+kn[2]+.01),(x,.02,z+kn[2]+.03),.046,.064),((0,-1,0),0.)),'ft'+f+n,coat,.4,.02)
    # barding, saddle, tack
    C=F_.group(.021,.08); f0,lo,hi=ell((0,1.05,-.05),(.262,.290,.72)); cl=lambda p:np.where((p[:,1]<.80+.02*np.cos(p[:,2]*40)+.03)[:,None],GOLD,GN)
    C.add(((lambda p:np.maximum.reduce([np.abs(f0(p))-.012,.78+.03*np.cos(p[:,2]*26)-p[:,1],np.abs(p[:,2]+.42)-.26])),lo,hi),'body',cl,0.)
    C2=F_.group(.021,.08); f1,lo,hi=ell((0,1.07,.32),(.262,.300,.335)); C2.add(((lambda p:np.maximum.reduce([np.abs(f1(p))-.012,.82+.03*np.cos(np.arctan2(p[:,0],p[:,2]-.2)*9)-p[:,1],p[:,1]-1.20,.20-p[:,2]])),lo,hi),'front',lambda p:np.where((p[:,1]<.875)[:,None],GOLD,GN),0.)
    S=F_.group(.019); S.add(ell((0,1.275,-.07),(.165,.055,.21)),'body',LEA,.5); S.add(ell((0,1.33,.12),(.10,.06,.045)),'body',LEA*.9,.5,.04); S.add(ell((0,1.35,-.27),(.15,.075,.045)),'body',LEA*.9,.5,.04)
    K=F_.group(.0145); D=V(0,-.22,.24)/L(V(0,-.22,.24)); K.add(ring((0,1.535,1.02),.072,.080,.012,.010,align(D)),'head',LEAD,.4); K.add(ring((0,1.66,.89),.093,.100,.012,.010,align(D)),'head',LEAD,.4)
    for s in (1,-1): K.add(cone((s*.075,1.535,1.02),(s*.092,1.66,.89),.011,.011),'head',LEAD,.4); K.add(ell((s*.082,1.535,1.02),(.018,.018,.018)),'head',GOLD,1.); K.add(cone((s*.27,.66,.10),(s*.235,1.18,-.02),.012,.012),'body',LEAD,.4)
    return F_
def wolf():
    GY=rgb('#6d6a68'); DK=rgb('#3d3b3d'); LT=rgb('#a39a8c')
    F_=mount('wolf',.80,1.,neck=(0,.95,.46),head=(0,1.10,.78),tail=(0,.90,-.62),tail2=(0,-.10,-.26),seat=[0,1.04,-.04],gait='wolf',stirrup=[.27,.46,.08],zf=.42,zb=-.46,x=.16,top=.74,ank=.09,kf=(.42,-.03,.0),kb=(.40,.05,-.08))
    fur=lambda p:noise(p*V(1,1,.45),24.); coat=lambda p:(LT+(GY-LT)*sm(.55,.85,p[:,1])[:,None]+(DK-GY)*sm(.92,1.08,p[:,1])[:,None])*(.78+.4*fur(p))[:,None]
    G=F_.group(.023,.08); G.add(bump(ell((0,.80,.34),(.225,.265,.30)),fur,.035),'front',coat,.1); G.add(bump(ell((0,.80,-.06),(.185,.205,.42)),fur,.03),'body',coat,.1,.10); G.add(bump(ell((0,.80,-.44),(.190,.215,.25)),fur,.03),'body',coat,.1,.10); G.add(bump(cone((0,.92,.42),(0,1.06,.72),.215,.150),fur,.05),'neck',coat,.1,.08)
    for i in range(7): a=i/6; G.add(cone((0,1.03+.10*np.sin(a*3.1),.66-.55*a),(0,1.14+.10*np.sin(a*3.1),.50-.58*a),.060,.012),'neck' if i<3 else 'front',DK,.1,.03)
    Hd=F_.group(.0155,.04); hc=lambda p:np.where((p[:,1]<1.075)[:,None],LT,GY)*(.85+.3*fur(p))[:,None]
    Hd.add(ell((0,1.13,.84),(.125,.120,.135)),'head',hc,.1); Hd.add(cone((0,1.09,.92),(0,1.045,1.13),.072,.046),'head',hc,.1,.04); Hd.add(cone((0,1.00,.90),(0,.985,1.07),.048,.028),'head',LT*.9,.1,.012); Hd.add(ell((0,1.07,1.175),(.028,.024,.022)),'head',rgb('#17120f'),.8)
    for s in (1,-1): Hd.add(cone((s*.080,1.21,.80),(s*.105,1.35,.76),.045,.008),'head',DK,.1,.02); Hd.add(ell((s*.062,1.145,.945),(.021,.014,.018)),'head',rgb('#f0b02e'),.9); Hd.add(cone((s*.10,1.06,.82),(s*.155,.98,.72),.060,.012),'head',LT,.1,.03); Hd.add(cone((s*.030,1.035,1.115),(s*.030,.985,1.120),.010,.003),'head',rgb('#efe6d2'),.5); Hd.add(cone((s*.030,1.17,.955),(s*.09,1.185,.93),.014,.012),'head',DK,.1)
    T=F_.group(.021,.06); T.add(bump(cone((0,.90,-.62),(0,.82,-.86),.065,.100),fur,.04),'tail1',coat,.1); T.add(bump(cone((0,.82,-.86),(0,.72,-1.16),.100,.025),fur,.04),'tail2',coat,.1,.06)
    for f,z,kn in (('F',.42,(.42,-.03,.0)),('B',-.46,(.40,.05,-.08))):
        for s,n in ((1,'L'),(-1,'R')):
            x=s*.16; G=F_.group(.018,.04); G.add(bump(cone((x,.76,z),(x,kn[0],z+kn[1]),.115 if f=='F' else .135,.060),fur,.02),'up'+f+n,coat,.1); G.add(cone((x,kn[0],z+kn[1]),(x,.10,z+kn[2]),.058,.045),'lo'+f+n,coat,.1,.03); G.add(cut(ell((x,.05,z+kn[2]+.05),(.066,.055,.095)),((0,-1,0),0.)),'ft'+f+n,coat,.1,.03)
            for i in (-1,0,1): G.add(cone((x+i*.035,.035,z+kn[2]+.13),(x+i*.037,.012,z+kn[2]+.165),.012,.004),'ft'+f+n,rgb('#2a2320'),.5)
    S=F_.group(.019); S.add(ell((0,1.00,-.05),(.165,.050,.20)),'body',LEAD,.5); f0,lo,hi=ell((0,.80,-.05),(.225,.245,.46)); S.add(((lambda p:np.maximum(np.abs(f0(p))-.012,np.abs(p[:,2]+.05)-.035)),lo,hi),'body',LEAD,.5)
    f1,lo,hi=ell((0,.80,-.05),(.232,.250,.46)); S.add(((lambda p:np.maximum.reduce([np.abs(f1(p))-.012,np.abs(p[:,2]+.05)-.17-.03*np.sin(p[:,1]*50),.74+.04*np.sin(p[:,2]*45)-p[:,1]])),lo,hi),'body',rgb('#7a3a26'),0.)
    C=F_.group(.0155); D=V(0,.12,.3); C.add(ring((0,1.0,.60),.205,.200,.026,.016,align(D)),'neck',LEAD,.5)
    for i in range(9): a=-2.2+i*.55; R=align(D); o=V(0,1.0,.60)+R@V(np.sin(a)*.215,0,np.cos(a)*.21); d=R@V(np.sin(a),0,np.cos(a)); C.add(cone(o,o+d*.07,.018,.003),'neck',IRON,1.)
    return F_
def revenant():
    """original boss: an antlered grave knight in rusted plate and burial rags, with a cold-lit glaive"""
    F_=human('revenant',hip=1.08,tl=1.14,shw=.285,b=1.12,hipw=.11,arm=(.34,.34),foot=1.12,hk=.80,scale=1.15,base=.58,hero=True,wind=1.,label='묘지 기사'); J=F_.J; y=J['hip']
    RU=rgb('#94714f'); PL=rgb('#8b8f96'); PD=rgb('#6c7078'); CL=rgb('#566358'); CD=rgb('#454f50'); BN=rgb('#b9ab8c'); GL=rgb('#8ff2dc')
    rust=lambda c:(lambda p:np.where((noise(p,17.)*.65+noise(p,41.)*.35>.60)[:,None],RU,c))
    legs(F_,CD,PD,cuff=RU,plate=rust(PL),g=1.06,boot_h=.9,mat=1.); torso(F_,rust(PL),1.,k=.035); belt(F_,rgb('#4b3a2c'),RU,h=.036)
    for i,(yy,q) in enumerate(((.30,.150),(.20,.146))): F_.group(.0155).add(ring((0,y+yy,.004),q*1.13*1.05,q*.93*1.05,.030,.014),'spine',rust(PL),1.)
    for sd,n,h,fl in ((1.,8.,.36,.13),(2.6,7.,.22,.17)):
        g=skirt(F_,h,CL if fl<.15 else CD,fl,.022,9); f,b_,c,m,k=g.p[0]; g.p[0]=(tear(f,h,.34,n,sd,.10),b_,c,m,k)
    arms(F_,CD,rust(PL),PD,g=1.10,mat=(0,1.,1.),cuff=RU)
    c=F_.pos('head')+V(0,.165,0); K=F_.group(.0135)
    K.add(ell(c+V(0,.03,-.01),(.150,.175,.165)),'head',rust(PL),1.); K.add(cone(c+V(0,-.02,.02),c+V(0,-.16,.055),.140,.085),'head',rust(PL),1.,.03)
    f,lo,hi=K.p[0][0]
    slit=(box(c+V(0,.018,.18),(.105,.013,.09),.003)[0],); vs=(box(c+V(0,-.07,.18),(.011,.085,.09),.003)[0],)
    for i in range(2): pr,b_,cc,m,k=K.p[i]; K.p[i]=(cut(pr,slit,vs),b_,cc,m,k)
    K.add(ell(c+V(0,-.01,.02),(.118,.135,.118)),'head',rgb('#0b0d0d'),0.)
    for s in (1,-1): K.add(ell(c+V(s*.050,.018,.128),(.020,.011,.014)),'head',GL,.9)
    K.add(cone(c+V(0,.20,-.01),c+V(0,-.10,.160),.012,.010),'head',RU,1.)
    A=F_.group(.0145)
    for s in (1,-1):
        P=[V(s*.115,.13,-.02),V(s*.24,.24,-.05),V(s*.30,.40,-.04),V(s*.26,.56,.01)]
        for i in range(3): A.add(cone(c+P[i],c+P[i+1],.026-.005*i,.021-.006*i),'head',BN,.4,.01)
        for a,b_ in ((P[1],V(s*.38,.27,.02)),(P[1]*.5+P[2]*.5,V(s*.19,.40,.05)),(P[2],V(s*.42,.47,-.02))): A.add(cone(c+a,c+b_,.016,.004),'head',BN,.4,.01)
    HD=F_.group(.0165); HD.add(sheet(J['neck']+.10,J['sh']-.16,lambda s:.105+.21*np.minimum(1,s*1.6)**.8,lambda s:.115+.075*s,.015,folds=.014,nf=8),'chest',CL,0.); f,b_,cc,m,k=HD.p[0]; HD.p[0]=(tear(f,J['sh']-.16,.09,7.,1.),b_,cc,m,k)
    for s,n in ((1,'L'),(-1,'R')):
        P=F_.group(.0165); S=J['S'+n]; bn=lambda p,n=n:{'arm'+n:np.ones(len(p))*.55,'chest':np.ones(len(p))*.45}
        for i,(q,yy) in enumerate(((.158,.045),(.146,-.022),(.130,-.085))): P.add(cut(shell(ell(S+V(s*(.012+.02*i),yy,0),(q,q*.84,q)),.011),((0,-1,0),-float(S[1]+yy-.03))),bn,rust(PL*(1-.08*i)),1.)
        P.add(cone(S+V(s*.06,.14,0),S+V(s*.13,.26,-.02),.026,.004),bn,BN,.4)
    cape(F_,CL,.06,.44,out=.26,folds=.022,rag=.42,holes=.20,seed=4.); cape(F_,CD,.24,.40,out=.16,folds=.018,rag=.40,holes=.16,seed=7.3,top=J['sh']+.02)
    H=shaft(F_,'R',-.62,.88,.019,rgb('#3a2f28')); G=F_.group(.0125)
    G.add(poly([(-.02,.84),(.055,.88),(.115,1.02),(.135,1.22),(.095,1.42),(.02,1.60),(-.015,1.42),(-.035,1.20),(-.085,1.12),(-.035,1.04)],H,.014,.003,rot(0,-90,0)),'handR',lambda p:np.where((p[:,2]-H[2]>.045+.05*np.clip(1-np.abs(p[:,1]-H[1]-1.2)*2.6,0,1))[:,None],GL,PL),lambda p:np.where(p[:,2]-H[2]>.045+.05*np.clip(1-np.abs(p[:,1]-H[1]-1.2)*2.6,0,1),.9,1.))
    G.add(cone(H+V(0,.80,0),H+V(0,.90,0),.030,.024),'handR',RU,1.); G.add(cone(H+V(0,-.72,0),H+V(0,-.60,0),.005,.024),'handR',RU,1.); return F_
FIGS=dict(revenant=revenant,soldier=soldier,archer=archer,dwarf=dwarf,captain=captain,rider=rider,orc=orc,orcbow=lambda:orc('orcbow',True),wolfrider=lambda:orc('wolfrider',mounted=True),troll=troll,horse=horse,wolf=wolf)
if __name__=='__main__':
    for n,f in FIGS.items():
        if not ONLY or n in ONLY: f().build(OUT)
