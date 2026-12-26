"""Render the monster and weapon sound cues. No recordings or external samples."""
from pathlib import Path
import numpy as np
from scipy import signal
from scipy.io import wavfile

ROOT = Path(__file__).parent / "game"
RATE = 32000
rng = np.random.default_rng(472)
tau = 2*np.pi


def seconds(length):
    return np.arange(round(length*RATE))/RATE


def noise(t, lo, hi):
    band = signal.butter(2, [lo, hi], btype="band", fs=RATE, output="sos")
    x = signal.sosfilt(band, rng.normal(size=len(t)))
    return x/np.std(x)


def plop(t, hz):
    return np.sin(tau*hz*(t+.005*np.exp(-68*t))) * np.exp(-105*t) * np.minimum(1,t*1000)


def insert(buf, at, wave):
    n = round(at*RATE)
    stop = min(n+len(wave), len(buf))
    buf[n:stop] += wave[:stop-n]


def output(name, wave):
    wave[:32] *= np.linspace(0,1,32)
    wave[-960:] *= np.linspace(1,0,960)
    level = np.sqrt(np.mean(wave**2))
    x = .84*np.tanh(.145*wave/(.84*level))
    wavfile.write(ROOT/(name+".wav"), RATE, np.round(x*32767).astype("<i2"))
    print(name,len(x)/RATE, round(float(20*np.log10(np.sqrt(np.mean(x*x)))),2), "dB RMS")


def slam(t, hz):
    thud = np.sin(tau*(hz*t-2.6*np.exp(-44*t)))
    return (1-np.exp(-400*t))*(thud*np.exp(-11*t)+.43*noise(t,56,174)*np.exp(-15*t))


def breach():
    t = seconds(.94)
    out = 1.4*slam(t,65)
    # The central water column collapses before the spray reaches ground.
    for hz, at, gain in [(185,.008,1.1),(460,.041,.91),(1500,.072,.78),(3100,.114,.37)]:
        u = np.maximum(0,t-at)
        out += gain*noise(t,hz,hz*2.4)*(1-np.exp(-125*u))*np.exp(-7*u)
    for i in range(150):
        at = rng.triangular(.08,.25,.89)
        insert(out,at,plop(seconds(.068),rng.uniform(540,4100))*(1-at)*rng.uniform(.5,1.9))
    output("breach",out)


def wings():
    t = seconds(.57)
    air = noise(t,48,165)+.38*noise(t,200,850)
    leather = noise(t,460,1570)+.37*noise(t,1000,3120)
    out = air*np.exp(-((t-.172)/.113)**2) + .71*air*np.exp(-((t-.376)/.084)**2)
    out += leather*(.28*np.exp(-((t-.115)/.055)**2)+.13*np.exp(-((t-.31)/.038)**2))
    insert(out,.074,slam(seconds(.32),48))
    output("wingbeat",out)


def ground():
    t = seconds(.47)
    out = slam(t,51)+.39*noise(t,96,280)*np.exp(-18*t)
    for i in range(21):
        at = rng.triangular(.001,.014,.29)
        u = seconds(.076)
        insert(out,at,noise(u,730,2730)*np.exp(-105*u)*(.3-at))
    output("tread",out)


def flame():
    t = seconds(.68)
    throat = .75*noise(t,54,220)+.34*noise(t,280,1400)
    envelope = (1-np.exp(-33*t))*np.minimum(1,(.68-t)*2.3)
    out = throat*envelope
    for i in range(29):
        insert(out,rng.uniform(.04,.57),noise(seconds(.018),2400,6200)*np.exp(-242*seconds(.018))*.51)
    output("kindle",out)


breach()
wings()
ground()
flame()
