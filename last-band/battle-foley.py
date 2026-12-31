"""Offline mix for the field. Usage: python3 battle-foley.py SOURCE_DIRECTORY
See AUDIO.md for recordings, credits and layout. No network or gameplay RNG."""
import sys
from pathlib import Path
from functools import lru_cache
import subprocess
import numpy as np
from scipy.io.wavfile import write
from scipy.signal import butter, sosfilt, fftconvolve

SRC = Path(sys.argv[1])
OUT = Path(__file__).parent / "game"
RATE = 32000


@lru_cache(maxsize=120)
def read(name, channels=1):
    data = subprocess.check_output([
        "ffmpeg", "-v", "error", "-i", str(SRC / (name + ".ogg")), "-ac", str(channels),
        "-ar", str(RATE), "-f", "f32le", "-"])
    return np.frombuffer(data, "<f4").reshape(-1, channels).squeeze()


def band(x, lo, hi):
    return sosfilt(butter(2, [lo, hi], btype="bandpass", fs=RATE, output="sos"), x, axis=0)


def rms(x):
    return np.mean(x*x)**.5


def db(level):
    return 10**(level/20)


def loop(name, file, start, seconds, level, low, high):
    # Only the join overlaps. The original stereo field survives the wrap.
    n = int(RATE * seconds)
    k = RATE * 2
    x = band(read(name, 2)[start*RATE:start*RATE+n+k], low, high)
    assert len(x) == n+k
    # Soften close drops while retaining the quieter, distant rain.
    x = np.tanh(x/(rms(x)*5))
    t = np.linspace(0, np.pi/2, k)[:, None]
    x[:k] = x[:k]*np.sin(t) + x[n:]*np.cos(t)
    x = x[:n]
    x *= db(level)/rms(x)
    assert np.max(abs(x)) < .96
    subprocess.run(["ffmpeg", "-v", "error", "-y", "-f", "f32le", "-ar", str(RATE),
                    "-ac", "2", "-i", "-", "-c:a", "libvorbis", "-q:a", "3", str(OUT/file)],
                   input=x.astype("<f4").tobytes(), check=True)


def mix(path, length, layers, variant, peak=-2.5):
    # Each layer has its own attack, pitch, passband and decay. Work in ms.
    y = np.zeros(round(RATE*length/1000))
    for name, at, gain, pitch, lo, hi, decay in layers:
        if name.startswith("impact") or name.startswith("footstep_") and "@" not in name:
            name = "Audio/%s_%03d" % (name, variant)
        else:
            name = name.replace("#", str(1+variant)).replace("@", str(variant))
        raw = read(name)
        x = band(raw, lo, hi)
        # Preserve a short lead to avoid a discontinuity at the cut.
        first = np.flatnonzero(abs(x) > np.max(abs(x))*.055)[0]
        x = x[max(0, first-36):]
        off = int(at*RATE/1000)
        indices = np.arange(len(y)-off)*pitch
        x = np.interp(indices, np.arange(len(x)), x, right=0)
        x *= np.exp(-np.arange(len(x))*1000/(decay*RATE))
        x[:18] *= np.linspace(0, 1, 18)
        y[off:] += x * db(gain) / rms(x[:RATE//10])
    # Sparse early reflections, with a short diffuse tail. No tonal oscillator.
    rng = np.random.default_rng(809+variant)
    ir = rng.standard_normal(4000)*np.exp(-np.arange(4000)/1050)
    ir[:380] = 0
    y += .11*fftconvolve(y, ir/np.linalg.norm(ir))[:len(y)]
    # Short, bright mechanical clicks carry too far on phone speakers.
    cutoff = 4100 if path.startswith(("fx/loose", "field_audio/rattle")) else (4850 if "/" not in path else 12600)
    y = sosfilt(butter(4, cutoff, fs=RATE, output="sos"), band(y, 54, 13200))
    y[-950:] *= np.linspace(1, 0, 950)**2
    # Limit isolated peaks, preserve the attack envelope across all takes.
    y = np.tanh(y/(rms(y[:RATE//10])*4.5))
    y *= db(peak)/np.max(abs(y))
    write(OUT/path, RATE, np.round(y*32767).astype("<i2"))


def contact(i):
    """Print the material and weapon layers separately for the runtime mixer."""
    rate = [1., .936, 1.057][i]
    rng = np.random.default_rng(8642+i)

    def render(key, length, hits, resonances=(), field=False, peak=-4):
        t = np.arange(round(RATE*length/1000))/RATE
        y = np.zeros_like(t)
        # Strike recordings supply the transient. Keep the scrape/creak
        # beyond the attack and avoid retriggering the hard leading edge.
        for name, ms, level, pitch, lo, hi in hits:
            if name.startswith("impact"):
                name = "Audio/%s_%03d" % (name, i)
            raw = band(read(name.replace("#",str(i+1))), lo, hi)
            onset = np.flatnonzero(abs(raw) > np.max(abs(raw))*.045)[0]
            age = t-ms*.001
            piece = np.interp(age*RATE*pitch*rate + onset-48, np.arange(len(raw)), raw, left=0, right=0)
            piece *= np.clip(age/.005,0,1)**2
            y += piece * db(level) / rms(piece[:RATE//5])
        # A short, falling low resonance adds weight. Inharmonic modes
        # above it ring independently and decay faster towards the top.
        for hz, ms, level in resonances:
            a = np.maximum(t-.004,0)
            env = (1-np.exp(-a/.009))*np.exp(-a*1000/ms)
            phase = hz*rate*(a+(.011 if hz<350 else .0004)*(1-np.exp(-a/.027)))
            y += db(level)*env*np.sin(2*np.pi*phase + rng.uniform(-np.pi,np.pi))
        # Diffuse reflections follow the blow. No separate late taps.
        lag = np.arange(round(RATE*.45))/RATE
        ir = band(rng.normal(size=len(lag)),100,3800)*np.exp(-lag/.092)
        ir *= np.clip((lag-.012)/.04,0,1)
        y += .21*fftconvolve(y,ir/np.linalg.norm(ir))[:len(t)]
        y = band(y,65,6200)
        y *= np.exp(-np.maximum(0, t-.030)/(.17 if field else .195))
        y = np.tanh(y/(4.2*rms(y[:RATE//8])))
        y *= np.clip(t/.004,0,1)*np.clip((t[-1]-t)/.075,0,1)**2
        y *= db(peak)/np.max(abs(y))
        folder = "field_audio" if field else "fx"
        write(OUT/folder/("%s_%d.wav" % (key,i+1)), RATE, np.round(y*32767).astype("<i2"))

    plate = ("impactPlate_heavy",0,0,.79,115,4800)
    metal = ("impactMetal_medium",14,-3,.78,310,5100)
    hide = ("drop_leather",28,-6,.83,165,3300)
    punch = ("impactPunch_heavy",0,0,.84,72,2000)
    cloth = ("cloth_#",25,-5,.94,150,3500)
    scrape = ("draw_knife_#",22,-5,.76,410,5200)
    plank = ("impactPlank_medium",5,0,.74,110,2800)
    render("edge",760,[("impactMetal_light",0,0,.85,350,5700),metal,scrape],
           [(436,115,0),(868,154,1),(1595,213,2),(2270,128,-3),(3201,91,-7)])
    render("iron",610,[plate,metal,("metal_latch",44,-8,.6,260,3300),hide],
           [(172,86,6),(276,128,2),(594,173,1),(1057,118,0),(1872,86,-1)])
    render("wood",505,[plank,("impactWood_heavy",0,-1,.71,82,2500),
           ("creak_#",25,-5,1.1,230,2900),hide],[(122,103,5),(211,99,3),(383,77,0)])
    render("wound",426,[punch,("chop",6,-3,.77,160,3700),
           ("knife_slice",18,-6,.67,440,4700),cloth],[(108,84,5),(243,68,0)])
    render("pierce",510,[("impactWood_light",0,0,1.08,210,4150),punch,
           ("creak_#",19,-5,1.36,550,3900),cloth],[(174,65,3),(701,127,-1),(993,85,-6)])
    render("loose",423,[("creak_#",0,0,1.54,240,5200),("cloth_#",23,-3,1.62,420,6100),
           ("impactWood_light",2,-8,1.3,200,3200)],[(247,74,5),(495,55,1),(1180,53,0)])
    render("sweep",328,[("cloth_#",0,0,1.3,120,4600),
           ("knife_slice_2",24,-4,.85,240,5400)],peak=-6)
    # Weapon tails include no second hard impact. They share the surface's onset.
    render("aircut",495,[scrape,("knife_slice",5,0,.8,260,5200),cloth],
           [(1130,132,0),(2214,88,-2)],True)
    render("axe",510,[("chop",1,0,.58,120,3900),plank,scrape],
           [(145,134,6),(290,94,1),(690,111,0)],True)
    render("maul",680,[("impactSoft_heavy",3,0,.7,65,1500),plate,hide],
           [(85,160,6),(139,144,5),(207,98,3),(457,82,0)],True)
    render("lance",477,[("impactWood_medium",4,0,.93,160,3400),
           ("creak_#",16,-4,.82,180,4300),scrape],[(231,89,2),(504,124,1),(917,84,0)],True)
    render("claw",494,[("knife_slice",0,0,.54,200,4600),
           ("knife_slice_2",38,-4,.63,300,4100),hide],[(132,76,4)],True)


def field(i):
    contact(i)
    speed = [1, .935, 1.06][i]
    grip = ("cloth_#", 4, -9, .85, 240, 6600, 85)
    def take(key, length, *layers, peak=-2.5):
        mix("fx/%s_%d.wav" % (key, i+1), length, layers, i, peak)
    take("flex", 287, ("creak_#", 0, 0, 1.28*speed, 280, 4800, 165), grip, peak=-6)
    take("soil", 270, ("footstep_@", 0, -1, speed, 100, 5300, 130),
         ("footstep_grass", 6, -5, 1.2, 190, 5800, 139), grip, peak=-5)
    take("canter", 285, ("impactWood_medium", 0, -1, 1.1*speed, 105, 3600, 75),
         ("footstep_carpet", 6, -3, .88, 80, 2200, 78),
         ("impactWood_light", 76, -5, 1.22, 230, 3900, 65), grip, peak=-5)
    take("stomp", 460, ("impactSoft_heavy", 2, 0, .83*speed, 70, 1500, 240),
         ("impactPlank_medium", 9, -5, .65, 110, 4900, 179), grip, peak=-4)
    take("land", 523, ("drop_leather", 0, -1, .81*speed, 80, 6300, 222),
         ("impactSoft_heavy", 5, -2, .93*speed, 76, 1700, 190),
         ("footstep_grass", 31, -5, .79, 240, 5200, 174),
         ("metal_latch", 58, -12, .71, 440, 7800, 105), peak=-4)
    for key, material, pitch in [("rattle","metal_latch",.69),("flyby","cloth_#",1.56)]:
        mix("field_audio/%s_%d.wav" % (key,i+1), 309,
            [(material,0,0,pitch*speed,130,5900,145),grip],i,-5)


if "--contacts" in sys.argv:
    for index in range(3):
        contact(index)
    sys.exit(0)

loop("rain","shower.ogg",17,38,-23,105,7400)
loop("wind","fx/wind.ogg",1,11,-26,68,4800)
for index in range(3):
    field(index)
for key, name, pitch in [("page","book_flip_1",.76),("ui_select","book_place_2",1.4),
                         ("ui_confirm","book_close",1.24),("tap","impactGeneric_light",1.32),
                         ("coin","handle_coins",.67),("reward_select","handle_coins_2",.81),
                         ("deny","impactWood_light",.82),("base_contact","impactWood_medium",1.08),
                         ("forge","impactMetal_medium",.91),("gate","metal_latch",.72)]:
    mix(key+".wav", 170 if key in ["tap","ui_select"] else 363,
        [(name,0,0,pitch,168,6200,154)],0,-8 if key in ["coin","reward_select","forge","gate"] else -10)
