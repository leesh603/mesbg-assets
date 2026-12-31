"""Render the six one-shot field signals, independently of music and combat RNG."""
from pathlib import Path
import numpy as np
from scipy import signal
from scipy.io import wavfile

RATE = 32000
GAME = Path(__file__).resolve().parent / 'game'
# Fundamental, length of breath, rise, upper partials, air, sustain level.
CALLS = {
    'west':  (174, 1.00, .155, (.69, .39, .21, .11, .055, .02), .048, -14.5),
    'elf':   (245,  .86, .175, (.54, .23, .10, .045, .02), .065, -16.0),
    'deep':  (115, 1.16, .198, (.90, .64, .34, .18, .11, .07, .04), .053, -14.9),
    'black': (104, 1.09, .180, (.98, .71, .49, .27, .18, .10, .055), .094, -15.3),
    'sun':   (152,  .92, .135, (.76, .52, .29, .15, .08, .04), .066, -14.7),
    'war':   (162,  .69, .122, (.66, .35, .16, .08, .045), .050, -15.3),
}

def smooth(x):
    x = np.clip(x, 0, 1)
    return x*x*(3-2*x)

def render(key):
    base, hold, rise, partials, air, db = CALLS[key]
    rng = np.random.default_rng(905 + sum(map(ord, key)))
    t = np.arange(round(RATE * (hold+.76))) / RATE

    def noise(low, high):
        filt = signal.butter(3, [low, high], 'bandpass', fs=RATE, output='sos')
        y = signal.sosfilt(filt, rng.normal(size=t.size))
        return y / y.std()

    # A single breath. Darken the tone as pressure drops, without a hard gate.
    strength = smooth((t-.022)/rise) * smooth((hold+.16-t)/.39)
    drift = noise(1.8, 5.8)
    pressure = strength * (1-.16*t/hold + .028*drift)
    pitch = base * (1-.049*np.exp(-t/.088) + .002*drift - .027*smooth((t-hold+.20)/.36))
    phase = 2*np.pi*np.cumsum(pitch)/RATE
    dry = np.zeros_like(t)
    for i, gain in enumerate((1,)+partials, 1):
        dry += gain * pressure**(1+.21*i) * np.sin(i*phase + rng.uniform(-.9, .9))
    dry += air*noise(160, 1150)*smooth(t/.075)*smooth((hold+.25-t)/.42)*(1.15-.63*strength)
    # Diffuse, darker reflections, with no audible repeated attack.
    rt = np.arange(round(.60*RATE))/RATE
    space = rng.normal(size=rt.size)*np.exp(-rt*8)*smooth((rt-.032)/.028)*smooth((.6-rt)/.12)
    space /= np.linalg.norm(space)
    tail = signal.fftconvolve(dry, space)[:t.size]
    tail = signal.sosfilt(signal.butter(2, 710, fs=RATE, output='sos'), tail)
    y = (dry + .20*tail) * smooth((t[-1]-t)/.18)
    # Match the loudest 100 ms rather than amplifying the quieter tails.
    peak = np.sqrt(np.max(signal.fftconvolve(y*y, np.ones(RATE//10)/(RATE//10), mode='valid')))
    y *= 10**(db/20) / peak
    assert np.max(np.abs(y)) < .85
    path = GAME / ('war_horn.wav' if key=='war' else f'fx/horn_{key}.wav')
    wavfile.write(path, RATE, np.rint(y*32767).astype('<i2'))

if __name__ == '__main__':
    for name in CALLS:
        render(name)
