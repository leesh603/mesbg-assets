from sculpt import *
import sys
OUT=sys.argv[1]; rng=np.random.default_rng(7)
ST=rgb('#9a9a8e'); ST2=rgb('#7f8078'); MOSS=rgb('#6f8544'); WOOD=rgb('#6f4e30')
def new(n): f=Figure(n); f.bone('root',None,(0,0,0)); f.meta=dict(kind='prop',scale=1.6); return f
def stone(c0): return lambda p:np.clip(c0[None]*(.84+.30*noise(p,8.))[:,None],0,1)
def mossy(c0): return lambda p:np.where((noise(p,5.)*.6+sm(.2,1.7,p[:,1])*.45>.62)[:,None],MOSS*(.8+.4*noise(p,21.))[:,None],stone(c0)(p))
def wall(n,w,hf,arch=False,vox=.034):
    f=new(n); G=f.group(vox,.03); y=0; r=0
    while y<2.6:
        h=.27+.05*rng.random(); x=-w/2-(.18 if r%2 else 0)
        while x<w/2:
            l=.42+.22*rng.random(); xc=x+l/2
            if y+h*.6<hf(xc) and not (arch and abs(xc)<.52-.0*y and y<1.25-.0): G.add(box((xc,y+h/2,rng.normal(0,.012)),(l/2-.012,h/2-.010,.20+.02*rng.random()),.045,rot(0,rng.normal(0,1.6),rng.normal(0,1.2))),'root',mossy(ST*(.86+.24*rng.random())),0.,.012)
            x+=l
        y+=h; r+=1
    if arch:
        for i in range(7): a=np.pi*(i+.5)/7; G.add(box((np.cos(a)*.66,1.15+np.sin(a)*.60,0),(.135,.17,.25),.04,rot(0,0,np.degrees(a)-90)),'root',mossy(ST*(.95+.2*rng.random())),0.,.01)
    for i in range(int(w*4)): x=rng.uniform(-w/2-.2,w/2+.2); s=.07+.13*rng.random(); G.add(box((x,s*.5,rng.choice([-1,1])*(.30+.25*rng.random())),(s,s*.7,s*.8),s*.35,rot(*rng.uniform(-40,40,3))),'root',mossy(ST2),0.)
    return f
def pillar():
    f=new('pillar'); G=f.group(.032,.03); G.add(box((0,.12,0),(.42,.12,.42),.04),'root',mossy(ST),0.); 
    fl=lambda p:.022*np.maximum(0,np.cos(np.arctan2(p[:,0],p[:,2])*10))
    for i in range(4): f0=disc((rng.normal(0,.015),.42+.40*i,rng.normal(0,.015)),.31,.205 if i<3 else .16,.03,rot(rng.normal(0,1.5)+(7 if i==3 else 0),0,rng.normal(0,1.5))); G.add(((lambda p,g=f0[0]:g(p)+fl(p)),f0[1],f0[2]),'root',mossy(ST*(.95+.12*(i%2))),0.)
    G.add(box((.62,.17,.35),(.25,.17,.19),.06,rot(10,30,20)),'root',mossy(ST2),0.); return f
def rock(n,s,k):
    f=new(n); G=f.group(.036*max(1,s),.03)
    for i in range(k):
        c=V(rng.normal(0,.42),0,rng.normal(0,.34))*s*(i>0); r=s*(.52 if i==0 else .2+.2*rng.random()); e=box(c+V(0,r*.55,0),(r,r*.72,r*.8),r*.26,rot(*rng.uniform(-35,35,3))); G.add(bump(e,lambda p:noise(p,5.),.06*s),'root',mossy(rgb('#8b8b85')*(.85+.25*rng.random())),0.,.03)
    return f
def tree():
    f=new('tree'); G=f.group(.034,.04); G.add(cone((0,0,0),(.05,1.25,.02),.17,.11),'root',stone(WOOD),0.); G.add(cone((.04,1.0,0),(.38,1.7,.1),.07,.05),'root',stone(WOOD),0.,.05)
    for a in range(5): G.add(cone((0,.12,0),(np.cos(a*1.26)*.34,-.03,np.sin(a*1.26)*.34),.10,.05),'root',stone(WOOD),0.,.06)
    LV=f.group(.045,.05); lf=lambda p:rgb('#6d8445')[None]*(.62+.42*sm(1.2,2.9,p[:,1])+.35*noise(p,13.))[:,None]
    for i in range(15): t=i/14; a=i*2.4; r=.80*np.sqrt(1-(t*1.5-.55)**2*.62); LV.add(bump(ell((np.cos(a)*r*.75,1.55+1.25*t,np.sin(a)*r*.75),(.50-.10*t,.42,.50-.10*t)),lambda p:noise(p,11.),.13),'root',lf,0.,.05)
    return f
def bush():
    f=new('bush'); G=f.group(.034,.05); lf=lambda p:rgb('#6d8a3e')[None]*(.62+.35*sm(0,.6,p[:,1])+.4*noise(p,16.))[:,None]
    for i in range(6): G.add(bump(ell((rng.normal(0,.26),.20+.1*rng.random(),rng.normal(0,.2)),(.27,.25,.27)),lambda p:noise(p,14.),.10),'root',lf,0.,.04)
    return f
def tuft():
    f=new('tuft'); G=f.group(.012,.01)
    for i in range(7): a=i*.9; h=.13+.12*rng.random(); q=V(np.cos(a)*.05,0,np.sin(a)*.05); G.add(cone(q,q*2.6+V(0,h,0),.016,.004),'root',lambda p:rgb('#98ab58')[None]*(.85+1.6*np.clip(p[:,1],0,.25))[:,None],0.)
    return f
def banner(n,c,c2):
    f=new(n); G=f.group(.02,.02); G.add(cone((0,0,0),(0,2.6,0),.035,.028),'root',WOOD,.2); G.add(cone((-.42,2.42,0),(.42,2.42,0),.024,.024),'root',WOOD,.2); G.add(ell((0,2.66,0),(.05,.07,.05)),'root',rgb('#c9943c'),1.)
    def cl(p): o=np.repeat(c[None],len(p),0); u=np.abs(p[:,0]); o[(np.abs(u+np.abs(p[:,1]-1.85)*.8-.20)<.045)]=c2; o[u>.32]=c2; return o
    def sh(p): return np.maximum.reduce([np.abs(p[:,2]-.05-.035*np.sin(p[:,0]*9+p[:,1]*3)*(2.42-p[:,1]))-.014,np.abs(p[:,0])-.37,p[:,1]-2.42,1.15+.22*np.abs(np.abs(p[:,0])/.37*1.-.0)*-1+.20-p[:,1]])
    f.group(.022).add((sh,V(-.4,.9,-.2),V(.4,2.45,.3)),'root',cl,0.); G.add(ell((0,.0,0),(.17,.10,.17)),'root',stone(ST2),0.); return f
import sculpt
for f,fr in ((wall('wall',3.0,lambda x:1.35+.55*np.sin(x*1.9+.8)+.25*np.sin(x*7)),.12),(wall('arch',2.7,lambda x:2.15-.55*max(0,x)+.15*np.sin(x*9),True),.12),(wall('low',1.9,lambda x:.75+.25*np.sin(x*5)),.14),(pillar(),.12),(rock('rock1',1.1,5),.14),(rock('rock2',.62,4),.2),(tree(),.12),(bush(),.12),(tuft(),.2),(banner('flag_g',rgb('#2f5f9e'),rgb('#e3c06a')),.2),(banner('flag_e',rgb('#8e2f26'),rgb('#241a17')),.2)):
    sculpt.simplify.__defaults__=(fr,.02); f.build(OUT)
