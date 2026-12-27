"""Voices of the interface: leather, iron, parchment and stone. Synthesised, no samples -> game/tap forge deny page gate coin .wav"""
from pathlib import Path
import numpy as np
from scipy import signal
from scipy.io import wavfile
ROOT = Path(__file__).parent/'game'; RATE = 32000; rng = np.random.default_rng(3019); tau = 2*np.pi
sec = lambda n: np.arange(round(n*RATE))/RATE


def noise(t, lo, hi):
    x = signal.sosfilt(signal.butter(2, [lo, hi], btype='band', fs=RATE, output='sos'), rng.normal(size=len(t))); return x/np.std(x)


def ring(t, parts):
    return sum(a*np.sin(tau*f*t+p)*np.exp(-t/d) for f, a, d, p in parts)


def put(buf, at, w):
    n = round(at*RATE); m = min(len(w), len(buf)-n); buf[n:n+m] += w[:m]


def out(name, x, peak):
    x = x-np.mean(x); x[:24] *= np.linspace(0, 1, 24); x[-600:] *= np.linspace(1, 0, 600); x *= peak/np.max(np.abs(x))
    wavfile.write(ROOT/(name+'.wav'), RATE, np.round(x*32767).astype('<i2')); print(name, round(len(x)/RATE, 2), round(float(20*np.log10(np.sqrt(np.mean(x*x)))), 1))


t = sec(.09); out('tap', np.sin(tau*(210*t+3*np.exp(-t*90)))*np.exp(-t*62)+.35*noise(t, 900, 3200)*np.exp(-t*130), .5)
t = sec(.62); out('forge', ring(t, [(523, .5, .16, 0), (1187, .5, .2, 1), (1741, .38, .17, 2), (2633, .3, .12, .4), (3907, .2, .07, 1.3), (5210, .12, .04, .7)])+.9*np.sin(tau*(120*t+4*np.exp(-t*60)))*np.exp(-t*30)+.5*noise(t, 2500, 9000)*np.exp(-t*170), .62)
t = sec(.2); x = np.zeros_like(t)
for at, g in ((0, 1), (.075, .7)):
    u = sec(.1); put(x, at, g*(np.sin(tau*(105*u+2*np.exp(-u*70)))*np.exp(-u*48)+.3*noise(u, 250, 900)*np.exp(-u*70)))
out('deny', x, .5)
t = sec(.4); env = sum(g*np.exp(-((t-c)/w)**2) for c, w, g in ((.05, .03, .8), (.13, .045, 1), (.24, .05, .55), (.3, .02, .3)))
out('page', noise(t, 1400, 8200)*env*(1+.5*noise(t, 18, 60)*.6)+.25*noise(t, 300, 900)*env, .42)
t = sec(.75); grind = noise(t, 60, 420)*(1+.6*np.sign(noise(t, 14, 40))*.5)*np.minimum(1, t*12)*np.exp(-np.maximum(0, t-.32)*14)
x = .5*grind; u = sec(.4); put(x, .33, 1.6*np.sin(tau*(58*u+3*np.exp(-u*30)))*np.exp(-u*11)+.5*noise(u, 90, 700)*np.exp(-u*26)); out('gate', x, .6)
t = sec(.5); x = np.zeros_like(t)
for at, f, g in ((0, 1, .9), (.07, 1.12, .7), (.15, .94, .5)):
    u = sec(.34); put(x, at, g*ring(u, [(2790*f, .5, .07, 0), (4470*f, .45, .06, 1), (6120*f, .3, .045, 2), (8330*f, .18, .03, .5)])+g*.25*noise(u, 3000, 9000)*np.exp(-u*200))
out('coin', x, .45)
