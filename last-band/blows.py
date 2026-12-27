"""Blows, falls, horns and the beds under a battle. Synthesised, no samples.
-> game/fx/*.wav (blows in three takes each so that no two sound alike) and game/fx/*.ogg (seamless beds, needs ffmpeg)"""
from pathlib import Path
import subprocess
import numpy as np
from scipy import signal
from scipy.io import wavfile
ROOT = Path(__file__).parent/'game/fx'; ROOT.mkdir(exist_ok=True)
RATE = 32000; rng = np.random.default_rng(1954); tau = 2*np.pi
sec = lambda n: np.arange(round(n*RATE))/RATE
var = lambda x, w=.06: x*(1+rng.uniform(-w, w))


def noise(t, lo, hi, order=2):
    x = signal.sosfilt(signal.butter(order, [lo, min(hi, RATE*.49)], btype='band', fs=RATE, output='sos'), rng.normal(size=len(t))); return x/np.std(x)


def ring(t, base, parts):
    return sum(a*np.sin(tau*var(base*m, .012)*t+rng.uniform(0, tau))*np.exp(-t/var(d)) for m, a, d in parts)


def thud(t, hz, fall, drop=2.6):  # a skin-drum body: the pitch sinks into the blow
    return np.sin(tau*(hz*t-drop*np.exp(-45*t)))*np.exp(-t*fall)*(1-np.exp(-900*t))


def put(buf, at, w):
    n = round(at*RATE); m = min(len(w), len(buf)-n)
    if m > 0: buf[n:n+m] += w[:m]


def out(name, x, peak=.8, drive=1.6):
    x = np.tanh(drive*x/np.max(np.abs(x)))/np.tanh(drive); x = x-np.mean(x)
    x[:16] *= np.linspace(0, 1, 16); tail = min(1200, len(x)//4); x[-tail:] *= np.linspace(1, 0, tail); x *= peak/np.max(np.abs(x))
    wavfile.write(ROOT/(name+'.wav'), RATE, np.round(x*32767).astype('<i2'))
    f = np.abs(np.fft.rfft(x)); hz = np.fft.rfftfreq(len(x), 1/RATE)
    print(f'{name:12s} {len(x)/RATE:5.2f}s rms {20*np.log10(np.sqrt(np.mean(x*x))):6.1f} centre {np.sum(f*hz)/np.sum(f):6.0f} Hz')


# No blow may sing. A held pitch between 200 and 1500 Hz turns a cut into a chime, so bodies are made of filtered noise,
# lows die within a few hundredths of a second, and metal is a crowd of short partials without a leader.
def sub(t, hz, fall): return np.sin(tau*(hz*t-.5*np.exp(-60*t)))*np.exp(-t*fall)*(1-np.exp(-700*t))+.6*noise(t, 30, 110)*np.exp(-t*fall)*.7


def steel(t, lo, hi, n, d):
    f = np.exp(rng.uniform(np.log(lo), np.log(hi), n)); return sum(np.sin(tau*x*t+rng.uniform(0, tau))*np.exp(-t/(d*rng.uniform(.4, 1.3)*(lo/x)**.4)) for x in f)/np.sqrt(n)


def cut(t, hi, lo, fast):  # an edge through something: the hiss sinks as the blade slows
    out_ = np.zeros_like(t); n = 7
    for k in range(n):
        c = hi*(lo/hi)**(k/(n-1)); out_ += noise(t, c*.7, c*1.4)*np.exp(-((t-.012-k*fast)/(fast*1.1))**2)*(1-.07*k)
    return out_


def flesh(): t = sec(.3); return 1.15*sub(t, 58, 34)+.85*cut(t, var(6200), 900, .009)+.75*noise(t, 180, 1100)*np.exp(-((t-.045)/.03)**2)*(1+.6*noise(t, 40, 120))+.25*noise(t, 400, 2600)*np.exp(-t*30)
def plate(): t = sec(.32); return 1.0*sub(t, 62, 36)+.55*noise(t, 1400, 8000)*np.exp(-t*75)+.8*steel(t, 1700, 9500, 60, .030)+.6*noise(t, 220, 1200)*np.exp(-t*48)+.35*cut(t, 7000, 2200, .008)
def board(): t = sec(.34); return 1.5*sub(t, 56, 26)+1.25*noise(t, 130, 620)*np.exp(-t*36)+.55*noise(t, 700, 3000)*np.exp(-t*85)+.22*steel(t, 2200, 8000, 40, .02)
def parry(): t = sec(.4); return .3*sub(t, 70, 50)+1.0*steel(t, 2300, 11000, 90, var(.062))+.5*noise(t, 3000, 12000)*np.exp(-t*95)+.35*cut(t, 9500, 4500, .012)
def crush(): t = sec(.62); x = 2.1*sub(t, 44, 15)+1.1*noise(t, 90, 480)*np.exp(-t*20)+.8*noise(t, 500, 3200)*np.exp(-t*46); [put(x, rng.uniform(.06, .4), rng.uniform(.08, .3)*noise(sec(.05), 500, 3800)*np.exp(-sec(.05)*100)) for j in range(12)]; return x
def shaft(): t = sec(.22); return .9*sub(t, 66, 48)+.9*noise(t, 260, 1500)*np.exp(-t*70)+.7*noise(t, 2200, 8000)*np.exp(-t*140)
def crack(): t = sec(.36); x = 1.6*sub(t, 50, 24)+.9*noise(t, 250, 1600)*np.exp(-t*38); [put(x, .008+k*var(.017, .4), (1-.1*k)*noise(sec(.03), 1200, 7000)*np.exp(-sec(.03)*190)) for k in range(6)]; return x


for k in (1, 2, 3):
    out(f'flesh_{k}', flesh(), .85); out(f'plate_{k}', plate(), .8); out(f'board_{k}', board(), .88); out(f'parry_{k}', parry(), .55, 1.1); out(f'crush_{k}', crush(), .95, 2.2)
for k in (1, 2):
    out(f'shaft_{k}', shaft(), .75)
    # a man goes down: knees, then the rest; in mail he rattles
    t = sec(.6); x = np.zeros_like(t); y = np.zeros_like(t)
    for at, hz, g in ((0, 60, .6), (var(.13, .2), 50, 1.2), (var(.27, .2), 58, .45)):
        u = sec(.26); w = g*(sub(u, hz, 28)+.7*noise(u, 110, 900)*np.exp(-u*34)); put(x, at, w); put(y, at, w+g*.5*steel(u, 1800, 8500, 40, .035)+g*.3*noise(u, 1500, 7000)*np.exp(-u*50))
    for j in range(12): put(y, rng.uniform(.1, .45), rng.uniform(.05, .16)*steel(sec(.08), 2600, 9000, 14, .014))
    out(f'drop_{k}', x+.12*noise(t, 900, 4000)*np.exp(-((t-.2)/.12)**2), .74); out(f'dropmail_{k}', y, .76)
t = sec(1.1); x = np.zeros_like(t)
for at, hz, g in ((0, 48, .7), (.2, 36, 1.6), (.48, 42, .5)):
    u = sec(.55); put(x, at, g*(sub(u, hz, 13)+.8*noise(u, 50, 380)*np.exp(-u*15)))
for j in range(26): put(x, rng.uniform(.22, .9), rng.uniform(.04, .16)*noise(sec(.06), 300, 2600)*np.exp(-sec(.06)*70))
out('dropgiant', x, .95, 2.2)
# the names the rest of the game calls, in the same voices
ROOT = ROOT.parent
for name, make, peak in (('sword_flesh', flesh, .8), ('sword_armor', plate, .76), ('sword_shield', board, .84), ('sword_parry', parry, .52), ('axe_hit', crush, .9), ('critical_hit', crack, .9), ('arrow_impact', shaft, .7), ('monster_hit', crush, .92)): out(name, make(), peak)
t = sec(.34); out('push', 1.4*sub(t, 52, 22)+1.0*noise(t, 160, 900)*np.exp(-((t-.05)/.045)**2)+.3*noise(t, 900, 3500)*np.exp(-((t-.05)/.05)**2), .85)
t = sec(.42); x = np.zeros_like(t) # bone dice on a board
for at, g in ((0, .8), (.05, .5), (.085, .9), (.15, .55), (.2, .7), (.265, .35), (.31, .2)):
    u = sec(.05); put(x, at, g*(noise(u, 900, 5200)*np.exp(-u*210)+.6*noise(u, 200, 800)*np.exp(-u*120)))
out('dice_roll', x, .5, 1.1)
ROOT = ROOT/'fx'
# air moved by a blade and by a tree trunk
for name, n, lo, hi, w, p in (('whip', .24, 900, 5200, .035, .4), ('heave', .46, 160, 1500, .075, .62)):
    t = sec(n); c = n*.5; sweep = np.exp(-((t-c)/w)**2)
    x = noise(t, lo, hi*.55)*sweep+.7*noise(t, lo*1.7, hi)*np.exp(-((t-c*1.12)/(w*.7))**2); out(name, x, p, 1.0)
t = sec(.5); creak = signal.sawtooth(tau*np.cumsum(38+70*t/.5)/RATE)*np.minimum(1, t*9)*np.exp(-np.maximum(0, t-.4)*40)
out('draw', signal.sosfilt(signal.butter(2, [260, 1700], btype='band', fs=RATE, output='sos'), creak)*(1+.6*noise(t, 20, 60)), .4, 1)


def horn(notes, bright, breath, rough=0.0, body=1.0):
    """A blown horn: harmonics open with the breath, the pitch scoops into every note."""
    total = sum(n[1] for n in notes)+.9; t = sec(total); x = np.zeros_like(t); at = 0.0
    for hz, dur, gap in notes:
        u = sec(dur+.35); env = np.minimum(1, u/.09)*np.where(u < dur, 1, np.exp(-(u-dur)*11))*(1+.05*np.sin(tau*5.1*u)*np.minimum(1, u))
        f = hz*(1-.07*np.exp(-u*18))*(1+.0045*np.sin(tau*5.1*u)*np.minimum(1, u*1.4)); ph = tau*np.cumsum(f)/RATE; w = np.zeros_like(u)
        for h in range(1, 15):
            if hz*h < RATE*.45: w += np.sin(ph*h+h*.3)*h**-.35*np.exp(-h/(bright*(.35+.65*np.minimum(1, u/.22))*env+.2))
        if rough: w *= 1+rough*signal.square(tau*np.cumsum(f*.5)/RATE)*.5+rough*.4*noise(u, 20, 70)
        put(x, at, w*env*body+breath*noise(u, hz, hz*7)*env*.09); at += dur+gap
    wet = np.zeros_like(x) # the valley answers
    for d, g in ((.11, .26), (.19, .2), (.31, .16), (.47, .11), (.66, .07)): put(wet, d, x*g)
    return x+signal.sosfilt(signal.butter(1, 2400, fs=RATE, output='sos'), wet)


out('horn_west', horn([(196, .34, .02), (294, 1.15, 0)], 4.6, .5), .8, 1.3)
out('horn_elf', horn([(392, .3, .0), (494, .3, .0), (587, 1.05, 0)], 2.4, .35), .6, 1.0)
out('horn_deep', horn([(98, .55, .03), (110, 1.25, 0)], 5.5, .6), .86, 1.5)
out('horn_black', horn([(87, .5, .02), (82, 1.35, 0)], 7.5, 1.1, .75), .86, 2.0)
out('horn_sun', horn([(147, .24, .02), (156, .24, .02), (147, .24, .02), (220, .9, 0)], 5.2, .7, .2), .78, 1.4)
# drums in the deep
t = sec(2.5); x = np.zeros_like(t)
for at, g in ((0, 1), (.34, .6), (.96, 1.1), (1.3, .7)):
    u = sec(1.1); put(x, at, g*(1.6*thud(u, 47, 3.6, 3)+.6*thud(u, 71, 6)+.25*noise(u, 60, 600)*np.exp(-u*20)))
out('drums', x, .95, 2.0)
# a cry from the air that is no bird's
t = sec(1.7); f = 940+760*np.sin(np.pi*np.minimum(1, t/1.15))**1.4-280*t; ph = tau*np.cumsum(f)/RATE; env = np.minimum(1, t/.13)*np.exp(-np.maximum(0, t-.95)*4.2)
x = sum(a*np.sin(ph*m+2.2*np.sin(ph*.503*m)) for m, a in ((1, .7), (1.06, .5), (1.49, .45), (2.02, .3)))*env*(1+.45*noise(t, 30, 110)); x += .4*noise(t, 1800, 7500)*env; wet = x.copy()
for d, g in ((.13, .3), (.29, .22), (.5, .13)): put(wet, d, x*g)
out('screech', wet, .62, 1.6)
# an eagle, twice
t = sec(1.4); x = np.zeros_like(t)
for at, n, g in ((0, .5, .8), (.6, .7, 1)):
    u = sec(n); f = 2350*np.exp(-u*1.25)+320*np.exp(-u*24); ph = tau*np.cumsum(f)/RATE
    put(x, at, g*(np.sin(ph)+.5*np.sin(2*ph+.4)+.25*np.sin(3*ph))*np.minimum(1, u/.03)*np.exp(-u*3.4)*(1+.35*np.sin(tau*31*u)))
out('eagle', x, .5, 1.1)
# wolves, one answering the other
t = sec(2.5); x = np.zeros_like(t)
for at, hz, g in ((0, 390, 1), (.55, 470, .6), (.9, 335, .5)):
    u = sec(1.45); f = hz*(.72+.42*np.sin(np.pi*np.minimum(1, u/1.25))**.6)*(1+.012*np.sin(tau*5.6*u)); ph = tau*np.cumsum(f)/RATE; env = np.minimum(1, u/.16)*np.exp(-np.maximum(0, u-.95)*6)
    put(x, at, g*env*(sum(np.sin(ph*h+h)*a for h, a in ((1, 1), (2, .5), (3, .26), (4, .1)))+.16*noise(u, 500, 3000)))
wet = x.copy()
for d, g in ((.17, .3), (.33, .22), (.55, .15)): put(wet, d, x*g)
out('howl', wet, .62, 1.2)
# falling rock
t = sec(2.0); x = .8*noise(t, 30, 170)*np.minimum(1, t*2.4)*np.exp(-np.maximum(0, t-1.0)*2.6)
for j in range(46):
    at = rng.beta(2.4, 2.2)*1.7; s = rng.uniform(.3, 1); u = sec(.3); put(x, at, s*(sub(u, rng.uniform(40, 75), 20)+.5*noise(u, 200, 2600)*np.exp(-u*40)))
out('rockfall', x, .92, 2.0)
# seal pressed into wax at the end of a battle
t = sec(.5); out('seal', 1.6*sub(t, 60, 20)+.8*noise(t, 160, 900)*np.exp(-t*30), .8)


def bed(name, x, level):
    n = round(1.5*RATE); fade = np.sin(np.linspace(0, np.pi/2, n)); y = x[:-n].copy(); y[:n] = y[:n]*fade+x[-n:]*fade[::-1]; y *= level/np.sqrt(np.mean(y*y)); y = np.clip(y, -.95, .95)
    tmp = Path('/tmp')/(name+'.wav'); wavfile.write(tmp, RATE, np.round(y*32767).astype('<i2'))
    subprocess.run(['ffmpeg', '-v', 'error', '-y', '-i', str(tmp), '-c:a', 'libvorbis', '-q:a', '1', str(ROOT/(name+'.ogg'))], check=True); print(name, round(len(y)/RATE, 1), 's', (ROOT/(name+'.ogg')).stat().st_size)


def swell(t, *w): return 1+sum(a*np.sin(tau*t/p+rng.uniform(0, tau)) for p, a in w)


t = sec(19.5)
wind = noise(t, 90, 520)*swell(t, (6.1, .4), (9.7, .3))+.35*noise(t, 600, 1700)*swell(t, (4.3, .6), (7.9, .3)); bed('wind', wind, .07)
x = .7*noise(t, 35, 150)*swell(t, (8.3, .3)) # hall under the mountain: hum and drops
for j in range(17):
    at = rng.uniform(0, 18.6); u = sec(.5); hz = rng.uniform(900, 2300); d = np.sin(tau*(hz*u+9*u*u*60))*np.exp(-u*26)*rng.uniform(.6, 2.2)
    for k, g in ((0, 1), (.13, .4), (.27, .25), (.44, .14)): put(x, at+k, d*g)
bed('cave', x, .06)
x = .55*noise(t, 250, 1500)*swell(t, (5.3, .5), (8.7, .3))+.2*noise(t, 90, 260) # leaves, and birds far off
for j in range(15):
    at = rng.uniform(0, 18.3); hz = rng.uniform(2300, 4300); g = rng.uniform(.2, .7)
    for k in range(rng.integers(2, 6)):
        u = sec(.09); put(x, at+k*.13, g*np.sin(tau*(hz*u+rng.uniform(-9000, 9000)*u*u))*np.sin(np.pi*u/.09))
bed('leaves', x, .05)
x = .5*noise(t, 140, 700)*swell(t, (3.1, .35), (5.9, .3))*1.0 # many men fighting beyond the hill
for j in range(120):
    at = rng.uniform(0, 19); u = sec(.4); g = rng.uniform(.15, .9)
    put(x, at, g*(steel(u, 1200, 6000, 24, .05) if j % 3 else 1.4*sub(u, rng.uniform(45, 65), 18)))
x = signal.sosfilt(signal.butter(2, 1500, fs=RATE, output='sos'), x); bed('fray', x, .055)
