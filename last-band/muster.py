"""Original 64-second horn procession and close combat Foley."""
import numpy as np
from scipy.signal import butter,sosfilt
from scipy.io.wavfile import write
import subprocess
R=32000
rng=np.random.default_rng(74)
def time(d):return np.arange(round(R*d))/R
def wind(t,l,h):
    y=sosfilt(butter(2,[l,h],fs=R,btype='band',output='sos'),rng.normal(size=len(t)))
    return y/y.std()
def render(name,y,peak=.72):
    y=np.tanh(y/max(abs(y))*1.6)
    write(name,R,np.int16(y*peak*32767))
def horn(n,d):
    t=time(d)
    f=440*2**((n-69)/12)
    p=np.cumsum(f*(1-.046*np.exp(-t*25)+.003*np.sin(t*29)))*2*np.pi/R
    env=(1-np.exp(-t*14))*np.minimum(1,(d-t)*4)**2
    return env*(sum(np.sin(i*p+.1*i)*v*env**(.15*i) for i,v in enumerate([.65,1,.61,.43,.29,.17,.11,.08,.04],1))+.023*wind(t,300,2000))
def drum(f):
    t=time(.85)
    return np.exp(-7*t)*np.sin(6.283*(f*t-.85*np.exp(-36*t)))+.35*wind(t,100,2100)*np.exp(-42*t)
y=time(64)*0
def add(at,x):
    i=round(at*R)
    y[(i+np.arange(len(x)))%len(y)]+=x
for j,root in enumerate([38,34,41,36,38,43,34,36,41,36,43,34,38,34,36,38]):
    for n in [root,root+7,root+12]:
        add(j*4,.125*horn(n,4))
    for a in [0,1.5,2,3.75]:
        add(j*4+a,.56*drum(55 if a==0 else 85))
    if j%4!=3:
        for a,l,d in [[(0,12,1.4),(1.5,19,.45),(2,24,1.8)],[(0,19,2.4),(2.5,15,1.3)],[(0,24,.85),(1,19,.9),(2,12,1.9)]][j%3]:
            add(j*4+a,.34*horn(root+l,d))
for lag,level in [(.093,.21),(.217,.15),(.35,.13),(.49,.075),(.67,.05)]:
    y+=level*np.roll(y,int(lag*R))
subprocess.run(['ffmpeg','-loglevel','error','-y','-f','f32le','-ar',str(R),'-ac','1','-i','-','-b:a','112k','score/07-muster.mp3'],input=(y/max(abs(y))*.8).astype('f').tobytes(),check=True)
# The standalone signal has its own renderer. Preserve the old noise
# sequence for the independent impact files below.
from horns import render as field_signal
rng.normal(size=2*round(R*1.85))
field_signal("war")
for i,name in enumerate('sword_parry sword_armor sword_shield axe_hit arrow_impact sword_flesh critical_hit'.split()):
    t=time(.85)
    f=[957,624,339,182,475,142,733][i]
    metal=i in [0,1,6]
    z=drum(88+i*7)*(.36 if metal else .74)+wind(t,450,6500)*np.exp(-62*t)*.4
    for k in [1,1.52,2.37,3.88,5.1]:
        z+=np.sin(6.283*f*k*t)*np.exp(-t*(8 if metal else 36)*k**.55)*.32/k**.55
    render('game/'+name+'.wav',z)
for i,name in enumerate('sword_swing sword_swing_02 arrow_release spear_thrust'.split()):
    t=time(.36)
    render('game/'+name+'.wav',wind(t,180+i*110,1650+i*660)*np.exp(-((t-.12)/.06)**2)+(.45*np.sin(2600*t)*np.exp(-16*t) if i==2 else 0),.46)
