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


def field(i):
    speed = [1, .935, 1.06][i]
    metal = ("impactMetal_light", 1, -5, .87*speed, 820, 8200, 120)
    click = ("metal_click", 12, -12, .78, 1100, 7800, 83)
    grip = ("cloth_#", 4, -9, .85, 240, 6600, 85)
    hit = ("impactPunch_heavy", 2, -2, 1.18*speed, 88, 1900, 120)
    knock = ("impactWood_medium", 0, 0, .96*speed, 120, 4200, 138)
    cut = ("draw_knife_#", 2, -6, .78, 890, 11000, 52)
    body = ("impactSoft_medium", 8, -4, 1.26*speed, 95, 1800, 95)
    def take(key, length, *layers, peak=-2.5):
        mix("fx/%s_%d.wav" % (key, i+1), length, layers, i, peak)
    take("edge", 530, ("impactMetal_light", 0, 0, .86*speed, 650, 7400, 260),
         ("impactMetal_medium", 4, -3, 1.25*speed, 210, 5600, 200), cut, body)
    take("iron", 410, ("impactPlate_heavy", 0, 0, 1.07*speed, 115, 7200, 155),
         ("impactMetal_medium", 1, -3, .77*speed, 260, 7000, 146), hit, metal, click)
    take("wood", 325, knock, ("impactPlank_medium", 3, -2, .91*speed, 100, 6500, 108),
         ("chop", 0, -7, .92, 540, 6200, 72), click, body)
    take("wound", 290, hit, ("chop", 1, -4, .8*speed, 350, 6500, 55), cut, grip, body)
    take("pierce", 305, ("impactWood_light", 0, 0, 1.24*speed, 240, 5400, 99),
         ("impactPunch_medium", 3, -1, 1.23*speed, 128, 2400, 80), cut,
         ("creak_#", 18, -10, 1.7, 550, 6300, 93))
    take("sweep", 194, ("cloth_#", 0, 0, 1.59*speed, 180, 5800, 105),
         ("knife_slice", 12, -11, .54*speed, 660, 8500, 85), peak=-5)
    take("flex", 287, ("creak_#", 0, 0, 1.28*speed, 280, 4800, 165), grip, peak=-6)
    take("loose", 297, ("impactWood_light", 0, 0, 1.64*speed, 330, 6500, 75),
         ("creak_#", 2, -6, 1.62, 480, 5300, 70), ("cloth_#", 15, -5, 1.6, 540, 7800, 117), cut)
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
    # Quiet weapon tails, kept out of the primary transient.
    for key, material, pitch in [("maul","impactWood_heavy",.77),("axe","chop",.8),
                                 ("lance","impactPlank_medium",1.4),("claw","knife_slice",.44),
                                 ("rattle","metal_latch",.69),("flyby","cloth_#",1.56)]:
        mix("field_audio/%s_%d.wav" % (key,i+1), 309,
            [(material,0,0,pitch*speed,130,5900,145),grip],i,-5)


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
