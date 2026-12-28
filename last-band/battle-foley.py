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

    def thump(at, high, low, gain, decay):
        # The brief pitch drop of a resonating surface taking load.
        n = int(at * RATE)
        t = np.arange(len(x) - n) / RATE
        phase = low*t + (high-low)*.016*(1-np.exp(-t/.016))
        x[n:] += gain*np.sin(2*np.pi*phase*surface)*np.exp(-t/decay)

    if kind == 'soil':
        band(0, 98, 250, .86, .018, .005)
        band(.009, 300, 1400, .35, .017)
        toe = rand(.033, .058)
        band(toe, 150, 500, .48, .019, .011)
        band(toe, 680, 3400, .18, .036, .013)
        grit(toe, .25, .104)
    elif kind == 'canter':
        # Alternating leads, a hard rim followed by a softer weight-bearing hoof.
        for at, level in [(0, 1), (rand(.054, .081), rand(.52, .82))]:
            modes(at, [273, 508, 855, 1357], .57*level, .016)
            band(at, 600, 2750, level*.49, .006)
            thump(at, 177, 83, .85*level, .034)
            band(at+.004, 107, 350, level*.68, .022)
            grit(at+.006, .23*level, .077)
    elif kind in ('stomp', 'land'):
        thump(0, 137, 54, 1.05, .072)
        band(0, 65, 170, .93, .047, .004)
        band(.004, 196, 610, .59, .022)
        band(.009, 530, 2240, .25, .034, .008)
        grit(.009, .31, .148)
        if kind == 'land':
            # Shoulder, gear settling, cloth dragging to rest.
            at = rand(.065, .098)
            band(at, 105, 412, .62, .041, .006)
            band(at+.018, 350, 1800, .23, .061, .029)
            for t in (at, at+rand(.034, .068), at+rand(.094, .139)):
                modes(t, [580, 1043, 1661, 2620], .18*(at/t), .018)
                band(t, 915, 3850, .25*(at/t), .008)
            grit(at, .32, .235)
    elif kind == 'sweep':
        # Air accelerated at the leading edge, then the broader low wake.
        for i, (low, high) in enumerate([(600, 2750), (245, 1190), (112, 590), (83, 265)]):
            band(.008*i, low, high, .23+i*.19, .013+i*.007, .046+i*.008)
        band(.022, 1850, 5900, .068, .022, .037)
    elif kind == 'flex':
        band(0, 530, 2100, .22, .025, .081)
        for t in np.sort(rand(.008, .137, 13)):
            band(t, 390, 1440, rand(.18, .52), .005)
            modes(t, [298, 581], .13, .007)
    elif kind == 'loose':
        band(0, 740, 5150, .88, .008)
        modes(0, [166, 337, 505, 855, 1170], .32, .031)
        band(.006, 180, 850, .48, .021)
        band(.011, 940, 3800, .19, .025, .031)
    else:
        # Damped low impact, brief contact crack, then material-specific resonance.
        band(0, 75, 184, 1, .035)
        band(.002, 195, 570, .7, .016)
        band(0, 680, 4250, .65, .007)
        thump(.001, 192, 88, .81, .035)
        if kind in ('edge', 'iron'):
            modes(.001, [599, 841, 1333, 2162, 3278, 4572], .32, .036)
            if kind == 'edge':
                modes(.001, [1206, 1871, 2690, 4041], .23, .064)
                band(.004, 1260, 4900, .31, .028)
                band(.016, 510, 2040, .24, .044, .019)
                grit(.018, .21, .082)
            else:
                modes(.015, [314, 490, 777, 1260], .39, .031)
                band(.029, 320, 1120, .35, .028)
                grit(.013, .32, .119)
        elif kind in ('wood', 'pierce'):
            modes(0, [267, 492, 808, 1298], .66, .022)
            band(.014, 410, 1770, .45, .012)
            grit(.001, .5, .08)
            if kind == 'pierce':
                modes(.008, [122, 235, 456], .34, .054)
                band(.023, 480, 1800, .23, .025)
            else:
                band(.027, 158, 366, .57, .036)
                modes(.021, [185, 348, 625], .38, .033)
        else:
            band(.011, 120, 815, .59, .035)
            band(.025, 474, 1880, .18, .031, .017)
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
