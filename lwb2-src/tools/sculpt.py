"""SDF sculpting kit: primitives -> groups -> smooth-skinned, vertex-painted meshes.
Units are metres; y up, a figure faces +z, its left hand is +x. Every bone rests
with identity rotation, so a part is sculpted right where its bone sits."""
import numpy as np, struct, json, zlib
from skimage.measure import marching_cubes
F=np.float32
def V(*a): return np.array(a,F)
def rgb(h): h=h.lstrip('#'); return V(*[int(h[i:i+2],16)/255 for i in (0,2,4)])
def L(p): return np.sqrt((p*p).sum(-1))
def rot(rx=0,ry=0,rz=0):
    a,b,c=np.radians([rx,ry,rz]); ca,sa,cb,sb,cc,sc=np.cos(a),np.sin(a),np.cos(b),np.sin(b),np.cos(c),np.sin(c)
    return (np.array([[cc,-sc,0],[sc,cc,0],[0,0,1]])@np.array([[cb,0,sb],[0,1,0],[-sb,0,cb]])@np.array([[1,0,0],[0,ca,-sa],[0,sa,ca]])).astype(F)
def sm(a,b,x): t=np.clip((x-a)/(b-a),0,1); return t*t*(3-2*t)
def hash3(p,s=1.0):
    q=np.floor(p*s); n=np.sin(q@V(127.1,311.7,74.7))*43758.5453; return n-np.floor(n)
def noise(p,s=1.0):
    p=p*s; i=np.floor(p); f=p-i; f=f*f*(3-2*f); o=0
    for dx in (0,1):
        for dy in (0,1):
            for dz in (0,1):
                w=(f[:,0] if dx else 1-f[:,0])*(f[:,1] if dy else 1-f[:,1])*(f[:,2] if dz else 1-f[:,2])
                o=o+w*hash3(i+V(dx,dy,dz))
    return o
# ---- distance functions; each returns (f, lo, hi)
def ell(c,r,R=None):
    c=V(*c); r=V(*r); m=float(r.max())
    def f(p):
        q=p-c
        if R is not None: q=q@R
        k0=L(q/r); k1=L(q/(r*r)); return k0*(k0-1)/np.maximum(k1,1e-6)
    return f,c-m,c+m
def cone(a,b,ra,rb):
    a=V(*a); b=V(*b); ba=b-a; l2=float(ba@ba)
    def f(p):
        h=np.clip(((p-a)@ba)/l2,0,1); return L(p-a-h[:,None]*ba)-(ra+(rb-ra)*h)
    m=max(ra,rb); return f,np.minimum(a,b)-m,np.maximum(a,b)+m
def box(c,h,r=.005,R=None):
    c=V(*c); h=V(*h)-r; m=float(np.sqrt((h*h).sum()))+r
    def f(p):
        q=p-c
        if R is not None: q=q@R
        q=np.abs(q)-h; return L(np.maximum(q,0))+np.minimum(q.max(-1),0)-r
    return f,c-m,c+m
def ring(c,rx,rz,h,t,R=None):
    """elliptic band around y: half height h, half thickness t"""
    c=V(*c); m=max(rx,rz)+t; e=V(m,h+t,m); e=e if R is None else V(1,1,1)*float(np.sqrt((e*e).sum()))
    def f(p):
        q=p-c
        if R is not None: q=q@R
        k=np.sqrt((q[:,0]/rx)**2+(q[:,2]/rz)**2); rr=np.sqrt(q[:,0]**2+q[:,2]**2)
        d=rr*(1-1/np.maximum(k,1e-4)); a=np.stack([np.abs(d)-t*.4,np.abs(q[:,1])-h+t*.6],-1)
        return L(np.maximum(a,0))+np.minimum(a.max(-1),0)-t*.6
    return f,c-e,c+e
def disc(c,r,h,b=.006,R=None):
    c=V(*c); m=float(np.hypot(r,h))
    def f(p):
        q=p-c
        if R is not None: q=q@R
        a=np.stack([np.sqrt(q[:,0]**2+q[:,2]**2)-r+b,np.abs(q[:,1])-h+b],-1)
        return L(np.maximum(a,0))+np.minimum(a.max(-1),0)-b
    return f,c-m,c+m
def poly(pts,c,h,b=.003,R=None):
    """2D polygon in local xy, extruded +-h along z"""
    P=np.array(pts,F); c=V(*c); m=float(np.abs(P).max())*1.45+h
    def f(p):
        q=p-c
        if R is not None: q=q@R
        d=np.full(len(q),1e9,F); s=np.ones(len(q),F); n=len(P); j=n-1
        for i in range(n):
            e=P[j]-P[i]; w=q[:,:2]-P[i]; t=np.clip((w@e)/(e@e),0,1); u=w-t[:,None]*e; d=np.minimum(d,(u*u).sum(-1))
            c1=q[:,1]>=P[i,1]; c2=q[:,1]<P[j,1]; c3=e[0]*w[:,1]>e[1]*w[:,0]
            s=np.where((c1&c2&c3)|(~c1&~c2&~c3),-s,s); j=i
        a=np.stack([s*np.sqrt(d)+b,np.abs(q[:,2])-h+b],-1)
        return L(np.maximum(a,0))+np.minimum(a.max(-1),0)-b
    return f,c-m,c+m
def sheet(y0,y1,rx,rz,t,zc=lambda s:9,cz=0,folds=0,nf=9,ph=0,cx=0):
    """draped cloth: elliptic shell between y0 (top) and y1; rx,rz,zc,cz functions of s 0..1 (top..hem)"""
    fn=lambda g:(g if callable(g) else (lambda s:g)); rx,rz,zc,czf=map(fn,(rx,rz,zc,cz))
    ss=np.linspace(0,1,9); mx=max(float(np.max(rx(s))) for s in ss)+t+folds; mz=max(float(np.max(rz(s)))+abs(float(np.max(czf(s)))) for s in ss)+t+folds
    def f(p):
        s=np.clip((y0-p[:,1])/(y0-y1),0,1); z=p[:,2]-czf(s); x=p[:,0]-cx; th=np.arctan2(x,z)
        a,b=rx(s),rz(s); k=np.sqrt((x/a)**2+(z/b)**2); rr=np.sqrt(x*x+z*z); d=rr*(1-1/np.maximum(k,1e-4))-folds*s*np.cos(nf*th+ph)
        d=np.abs(d)-t; return np.maximum.reduce([d*.85,p[:,1]-y0,y1-p[:,1],(p[:,2]-zc(s))*.9])
    return f,V(cx-mx,y1-.01,-mz),V(cx+mx,y0+.01,mz)
def shell(prim,t):
    f,lo,hi=prim; return (lambda p:np.abs(f(p)+t)-t),lo,hi
def cut(prim,*fs):
    """intersect with half-spaces (n,d): keep where dot(n,p)<d, or subtract prims"""
    f,lo,hi=prim
    def g(p):
        d=f(p)
        for c in fs:
            if len(c)==2: n=V(*c[0]); n=n/L(n); d=np.maximum(d,p@n-c[1])
            else: d=np.maximum(d,-c[0](p))
        return d
    return g,lo,hi
def bump(prim,fn,amp):
    f,lo,hi=prim; return (lambda p:f(p)-fn(p)*amp),lo-amp,hi+amp
import ctypes
_mo=ctypes.CDLL('/home/claude/vendor/libmeshopt.so'); _mo.meshopt_simplifyWithAttributes.restype=ctypes.c_size_t
def simplify(v,n,c,T,sc,frac=.30,err=.005):
    P=lambda a:a.ctypes.data_as(ctypes.c_void_p); ix=np.ascontiguousarray(T,np.uint32).ravel(); out=np.zeros_like(ix); at=np.ascontiguousarray(np.concatenate([n,c[:,:3]],1),F); wt=np.array([.012]*3+[.10]*3,F)*sc; v=np.ascontiguousarray(v,F); e=ctypes.c_float()
    k=_mo.meshopt_simplifyWithAttributes(P(out),P(ix),ctypes.c_size_t(ix.size),P(v),ctypes.c_size_t(len(v)),ctypes.c_size_t(12),P(at),ctypes.c_size_t(24),P(wt),ctypes.c_size_t(6),None,ctypes.c_size_t(int(ix.size*frac)//3*3),ctypes.c_float(err*sc),ctypes.c_uint(4),ctypes.byref(e))
    print('  err',round(e.value,4),end=' '); return out[:k].reshape(-1,3).astype(int)
class Group:
    def __init__(s,vox=.017,sig=.028): s.p=[]; s.vox=vox; s.sig=sig
    def add(s,prim,bone,col,mat=0.,k=0.):
        """bone: name, or function p->{bone:weight}; col: colour or function; mat 0 cloth .5 skin/leather 1 metal"""
        s.p.append((prim,bone,col,mat,k)); return s
    def dist(s,P):
        d=None
        for (f,lo,hi),b,c,m,k in s.p:
            e=np.full(len(P),9,F); pad=.3; q=((P>lo-pad)&(P<hi+pad)).all(-1)
            if q.any(): e[q]=f(P[q])
            if d is None: d=e
            elif k>0:
                h=np.maximum(k-np.abs(d-e),0)/k; d=np.minimum(d,e)-h*h*k*.25
            else: d=np.minimum(d,e)
        return d
class Figure:
    def __init__(s,name): s.name=name; s.bones=[]; s.idx={}; s.g=[]; s.meta={}
    def bone(s,n,parent,pos): s.idx[n]=len(s.bones); s.bones.append((n,s.idx.get(parent,-1),[float(x) for x in pos]))
    def group(s,vox=.017,sig=.028): g=Group(vox,sig); s.g.append(g); return g
    def pos(s,n): return V(*s.bones[s.idx[n]][2])
    def shrink_heads(s):
        k=s.meta.pop('hk',1.)
        if k==1.: return
        o=s.pos('head')
        def fs(f): return lambda p:f((p-o)/k+o)*k
        def fc(c): return (lambda p:c((p-o)/k+o)) if callable(c) else c
        for g in s.g:
            hit=0
            for i,((f,lo,hi),b,c,m,q) in enumerate(g.p):
                if b=='head': g.p[i]=((fs(f),(lo-o)*k+o,(hi-o)*k+o),b,fc(c),fc(m),q*k); hit+=1
            if hit==len(g.p): g.vox*=.5+.5*k
    def build(s,out,ao=True):
        s.shrink_heads()
        VR=[];VV=[];NN=[];CC=[];BB=[];WW=[];II=[];base=0
        for g in s.g:
            lo=np.min([p[0][1] for p in g.p],0)-g.vox*3; hi=np.max([p[0][2] for p in g.p],0)+g.vox*3
            n=np.ceil((hi-lo)/g.vox).astype(int)+1; ax=[lo[i]+np.arange(n[i])*g.vox for i in range(3)]
            G=np.stack(np.meshgrid(*ax,indexing='ij'),-1).reshape(-1,3).astype(F); D=g.dist(G).reshape(n)
            if D.min()>0: print('empty group',s.name); continue
            v,f,_,_=marching_cubes(D,0); v=(lo+v*g.vox).astype(F)
            e=g.vox*.5; nr=np.stack([g.dist(v+V(*(e*(i==j) for j in range(3))))-g.dist(v-V(*(e*(i==j) for j in range(3)))) for i in range(3)],-1); nr/=np.maximum(L(nr),1e-6)[:,None]
            v=v-nr*g.dist(v)[:,None]*.8
            C=np.zeros((len(v),4),F); W=np.zeros((len(v),len(s.bones)),F); tot=np.zeros(len(v),F); best=np.full(len(v),9,F)
            for (fn,_,_),b,c,m,k in g.p:
                d=fn(v); w=np.exp(-np.clip(d,-.02,1)/g.sig)
                if callable(b):
                    for nm,x in b(v).items(): W[:,s.idx[nm]]+=w*x
                else: W[:,s.idx[b]]+=w
                q=d<best-1e-5; best[q]=d[q]
                if q.any(): C[q,:3]=(c(v[q]) if callable(c) else c); C[q,3]=(m(v[q]) if callable(m) else m)
            o=np.argsort(-W,1)[:,:4]; w4=np.take_along_axis(W,o,1); w4/=np.maximum(w4.sum(1,keepdims=True),1e-9)
            if o.shape[1]<4: o=np.pad(o,((0,0),(0,4-o.shape[1]))); w4=np.pad(w4,((0,0),(0,4-w4.shape[1])))
            VV.append(v);NN.append(nr);CC.append(C);BB.append(o);WW.append(w4);II.append(f[:,::-1]+base); VR.append((base,base+len(v))); base+=len(v)
        v,n,c,b,w,i=map(np.concatenate,(VV,NN,CC,BB,WW,II))
        if ao:
            def all_d(P): return np.min([g.dist(P) for g in s.g],0)
            occ=np.zeros(len(v),F); S=s.meta.get('scale',1)
            for h,wt in ((.03,.45),(.08,.35),(.17,.2)): occ+=wt*np.clip(all_d(v+n*h*S)/(h*S),0,1)
            inn=np.clip(-all_d(v-n*.03*S)/(.03*S),0,1)
            sh=.42+.58*sm(.06,.90,occ); hl=1+.16*(1-sm(.35,.95,inn))*sm(.6,1,occ)
            tint=V(.80,.86,1.0); k=(sh*hl)[:,None]; c[:,:3]=np.clip(c[:,:3]*(k+(1-np.minimum(k,1))*.22*tint),0,1)
        # drop triangles buried inside other parts, then simplify while keeping painted detail
        deep=np.zeros(len(v),bool); o=0
        for gi,g in enumerate(s.g):
            q=np.zeros(len(v),bool); a0,a1=VR[gi]; pv=v[a0:a1]; d=np.min([h.dist(pv) for hi,h in enumerate(s.g) if hi!=gi]+[np.full(len(pv),9.)],0); deep[a0:a1]=d<-.022*s.meta.get('scale',1)
        T=i.reshape(-1,3); T=T[~deep[T].all(1)]; T=simplify(v,n,c,T,s.meta.get('scale',1))
        u,inv=np.unique(T,return_inverse=True); T=inv.reshape(-1,3); v,n,c,b,w=v[u],n[u],c[u],b[u],w[u]; i=T
        wq=np.round(w*255).astype(int); wq[:,0]+=255-wq.sum(1); assert len(v)<65536
        hd=dict(name=s.name,bones=s.bones,nv=len(v),ni=int(i.size),meta=s.meta); hj=json.dumps(hd).encode()
        raw=np.round(v*8192).astype('<i2').tobytes()+np.round(n*127).astype('i1').tobytes()+(np.clip(c,0,1)*255).astype('u1').tobytes()+b.astype('u1').tobytes()+wq.astype('u1').tobytes()+i.astype('<u2').tobytes()
        open(f'{out}/{s.name}.bin','wb').write(struct.pack('<I',len(hj))+hj+struct.pack('<I',len(raw))+zlib.compress(raw,9))
        print(f'{s.name}: {len(v)} verts {i.size//3} tris'); return v,n,c,i
