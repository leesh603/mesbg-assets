"""Render short mono combat effects with numpy and scipy, without samples."""
from pathlib import Path

import numpy as np
from scipy.io.wavfile import write
from scipy.signal import butter, fftconvolve, sosfilt

OUT = Path(__file__).parent / "game" / "fx"
RATE = 32000


def render(kind, take):
    rng = np.random.default_rng(913 + 13 * sum(map(ord, kind)) + take)
    rand = rng.uniform
    surface = rand(.92, 1.09)
    x = np.zeros(RATE)

    def band(start, lo, hi, gain, decay, rise=.0007):
        # Friction, contact and grit each excite a different band of the surface.
        n = int(RATE * start)
        t = np.arange(min(len(x) - n, int((rise + 6 * decay) * RATE))) / RATE
        filt = butter(2, [lo * surface, hi * surface], 'bandpass', fs=RATE, output='sos')
        v = sosfilt(filt, rng.normal(size=len(t)))
        env = np.minimum(t / rise, 1) ** 1.5 * np.exp(-np.maximum(0, t - rise) / decay)
        x[n:n+len(t)] += gain * v * env / max(.01, np.std(v))

    def modes(start, freqs, gain, decay):
        n = int(RATE * start)
        t = np.arange(len(x) - n) / RATE
        for i, freq in enumerate(freqs):
            phase = 2 * np.pi * t * surface * freq * rand(.97, 1.03)
            tail = np.exp(-t / (decay * rand(.68, 1.15)))
            x[n:] += gain * tail * np.sin(phase) / (1 + .16*i)

    def grit(at, gain, length):
        for t in rand(0, length, 32):
            band(at+t, rand(850, 2400), rand(3100, 7200), gain * rand(.15, 1)
                 * (1-t/length), rand(.001, .006))

    if kind in ('soil', 'canter', 'stomp', 'land'):
        # Weight, toe roll, then gravel falling away. A hoof beat is a pair.
        heavy = kind in ('stomp', 'land')
        for at in ([0, rand(.044, .066)] if kind == 'canter' else [0]):
            band(at, 48 if heavy else 88, 149 if heavy else 240, 1, .055 if heavy else .021, .004)
            band(at+.007, 200, 660, .42, .021)
            band(at+.013, 430, 2500, .18, .032, .016)
            if kind == 'canter':
                modes(at, [329, 572, 945, 1928], .64, .012)
                band(at, 700, 3200, .4, .008)
            else:
                grit(at+.008, .28, .17 if heavy else .109)
        if kind == 'land':
            band(.076, 90, 450, .77, .044, .007)
            grit(.078, .36, .19)
    elif kind == 'sweep':
        for i, (low, high) in enumerate([(350, 2700), (180, 1120), (94, 470), (60, 220)]):
            band(0, low, high, .34+i*.2, .018+i*.004, .053+i*.014)
        band(.035, 2400, 7600, .087, .023, .034)
    elif kind == 'flex':
        band(0, 530, 2100, .22, .025, .081)
        for t in np.linspace(.01, .139, 13):
            band(t, 390, 1440, rand(.18, .52), .005)
            modes(t, [298, 581], .2, .007)
    elif kind == 'loose':
        band(0, 740, 5150, .88, .008)
        modes(0, [172, 350, 526, 878, 1230], .42, .036)
        band(.006, 180, 850, .48, .021)
        band(.011, 940, 3800, .19, .025, .031)
    else:
        # Damped low impact, brief contact crack, then material-specific resonance.
        band(0, 75, 184, 1, .035)
        band(.002, 195, 570, .7, .016)
        band(0, 680, 5150, .89, .008)
        if kind in ('edge', 'iron'):
            modes(.001, [826, 1437, 2284, 3378, 4542, 6106], .33, .049)
            if kind == 'edge':
                modes(.001, [1589, 2627, 3900, 5432], .29, .117)
                band(.005, 1600, 6150, .24, .045)
            else:
                grit(.013, .37, .119)
        elif kind in ('wood', 'pierce'):
            modes(0, [267, 492, 808, 1298], .66, .022)
            band(.014, 410, 1770, .45, .012)
            grit(.001, .5, .08)
            if kind == 'pierce':
                modes(.008, [107, 232, 462], .32, .043)
        else:
            band(.016, 120, 815, .5, .031)
            grit(.007, .29, .06)

    # Very short diffuse outdoor reflections with no long tonal reverb.
    t = np.arange(int(.21*RATE))/RATE
    ir = rng.normal(size=len(t)) * np.exp(-t/.041) * (t>.013)
    x += fftconvolve(x, ir)[:len(x)] * .14 / np.linalg.norm(ir)
    x = sosfilt(butter(2, 44, 'high', fs=RATE, output='sos'), x)
    x = np.tanh(1.65 * x / np.max(np.abs(x)))
    x = x[:np.flatnonzero(np.abs(x)>.001)[-1]+320]
    x[-320:] *= np.linspace(1, 0, 320)
    write(OUT / f'{kind}_{take}.wav', RATE, np.round(25200*x).astype('<i2'))


for material in 'soil canter stomp land sweep flex loose edge iron wood pierce wound'.split():
    for variant in range(1, 4):
        render(material, variant)
