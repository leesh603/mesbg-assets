"""Offline synthesis for Last War Band. Run with numpy, scipy and ffmpeg."""
from pathlib import Path
import numpy as np
from scipy import signal
import subprocess
ROOT=Path(__file__).parent/'game'
rng=np.random.default_rng(171)
rate=32000
def time(length):
    return np.arange(round(length*rate))/rate
def noise(t,lo,hi):
    data=signal.sosfilt(signal.butter(2,[lo,hi],btype="band",fs=rate,output="sos"),rng.standard_normal(t.size))
    return data/np.std(data)
def output(name,a,level,loop=True):
    x=a/np.sqrt(np.mean(a*a))*level
    x=.87*np.tanh(x/.87)
    print(name,round(len(x)/rate,2),round(np.max(abs(x)),3),round(20*np.log10(np.sqrt(np.mean(x*x))),2))
    subprocess.run(['ffmpeg','-loglevel','error','-y','-f','f32le','-ar',str(rate),'-ac',str(x.shape[1]),'-i','-']+
                   (['-c:a','libvorbis','-q:a','4'] if loop else [])+[str(ROOT/(name+('.ogg' if loop else '.wav')))],input=x.astype('<f4').tobytes(),check=True)
def mix(a,at,y,pan):
    start=round(at*rate)%len(a)
    pcm=y[:,None]*np.sqrt([(1-pan)/2,(1+pan)/2])
    n=min(len(y),len(a)-start)
    a[start:start+n]+=pcm[:n]
    a[:len(y)-n]+=pcm[n:]
def tone(note,dur,kind):
    t=time(dur)
    hz=440*2**((note-69)/12)
    phase=2*np.pi*hz*t
    if kind=='strings':
        wave=np.zeros(len(t))
        for detune in [-.003,0,.004]:
            ph=phase*(1+detune)+.06*np.sin(31*t+rng.random()*6)
            for i in range(1,9):
                wave+=np.sin(i*ph+rng.random()*6)/i**1.6
        return wave*(1-np.exp(-4*t))*np.minimum(1,(dur-t)*1.8)
    if kind=='flute':
        ph=phase+.14*np.sin(t*29)
        return (.84*np.sin(ph)+.19*np.sin(2*ph)+.05*np.sin(3*ph)+.035*noise(t,900,3000))*(1-np.exp(-17*t))*np.minimum(1,(dur-t)*4)
    return (np.sin(phase)+.46*np.sin(phase*2.003)+.23*np.sin(phase*3.01)+.07*np.sin(phase*5.02))*(1-np.exp(-400*t))*np.exp(-5*t/dur)*np.minimum(1,(dur-t)*8)
def drum(length,hz):
    t=time(length)
    ph=2*np.pi*(hz*t-2.8*np.exp(-32*t))
    return (1-np.exp(-510*t))*(np.exp(-6*t)*(np.sin(ph)+.6*np.sin(ph*1.49))+.38*noise(t,200,2400)*np.exp(-28*t))*np.minimum(1,10*(length-t))
def render(battle):
    beat=60/(112 if battle else 76)
    score=np.zeros((round(4*16*beat*rate),2))
    chords=[(38,53,57,64),(34,53,60,62),(41,53,57,60),(36,52,55,62),
            (38,53,57,65),(43,55,58,62),(34,53,57,62),(33,52,55,61),
            (38,50,57,65),(36,52,55,60),(34,53,57,60),(41,53,57,64),
            (43,50,58,62),(34,53,60,65),(33,52,57,62),(33,52,55,61)]
    if battle: chords=chords[8:]+chords[:8]
    for j,ch in enumerate(chords):
        at=j*4
        for k,n in enumerate(ch):
            mix(score,at*beat-.09,.21*tone(n,4*beat+.62,'strings'),[-.04,.57,-.53,.18][k])
        for k in range(8):
            if k==5 and j%2: continue
            pitch=ch[[0,2,1,3,2,1,3,2][k]]+(0 if battle else 12)
            mix(score,(at+k*.5)*beat,.48*tone(pitch,beat*2.1,'harp'),-.38+.11*k)
        if battle:
            for offset,v in [(0,1.5),(.75,.4),(1.5,1),(2.5,.55),(3,1.25),(3.5,.42)]:
                mix(score,(at+offset)*beat,v*drum(.9,69 if v>1 else 109),rng.uniform(-.38,.38))
            for n in [0,1.5,2,3]:
                mix(score,(at+n)*beat,.84*tone(ch[0]+12,.46,'strings'),.14)
        elif j%2==0:
            mix(score,at*beat,.58*drum(1.4,58),-.12)
    melody=[(2,69,1.25),(3.5,72,.6),(4,74,2.3),(7,65,.75),(8,69,2.9),(11,67,.6),(12,64,2.2),
            (17,65,1.4),(18.5,69,1),(19.5,67,2),(22,62,1.6),(24,60,2.1),(26.5,62,.65),(27.25,65,.7),(28,64,2.5),
            (34,74,1.2),(35.5,76,.6),(36,79,1.9),(38,76,.7),(39,72,3),(43,69,2.4),(46,65,1.4),
            (48,67,1.8),(50,70,2.2),(53,69,.65),(54,65,1.8),(56,64,2.5),(59,62,1.5),(61,61,2)]
    for at,n,length in melody:
        if battle:
            chord=chords[int(at//4)]
            n=chord[1+int(at*2)%3]+12
        mix(score,at*beat,.50*tone(n,(length+.16)*beat,'flute'),.24)
    room=score.copy()
    for k in range(16):
        score+=np.roll(room[:,::-1],round(rate*(.082+.078*k)),axis=0)*.23*.88**k
    output('march' if battle else 'horizon',score,.14)
for b in [False,True]:render(b)
t=time(.32)
for n,body in [('boot',drum(.32,97)*.4+noise(t,400,1800)*.15),('hoof',drum(.32,164)+noise(t,800,3300)*.38)]:
    output(n,(body*np.exp(-21*t)*np.minimum(1,900*t))[:,None],.11,False)
t=time(7)
a=np.stack([noise(t,80,650)*.32+noise(t,1200,4800)*.25 for _ in range(2)],axis=1)
for j in range(230):
    v=time(.055)
    mix(a,rng.uniform(0,7),rng.uniform(.18,.95)*np.sin(v*rng.uniform(3300,12000))*np.exp(-114*v),rng.uniform(-1,1))
output('shower',a,.12)
