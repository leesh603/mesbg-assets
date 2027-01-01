"""Bakes game/war_audio from the credited recordings in game/ and from filtered noise. No tones are synthesised.

python3 warsound.py            writes the set
A phone speaker gives next to nothing below 300 Hz, so every blow gets a crack above its thump, and what was
only low (drums, falling stone) is driven until its overtones carry it.
"""
import os, sys, wave
import numpy as np
SR = 32000
HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join(HERE, "game/war_audio")
rng = np.random.default_rng(7)

def load(name):
    with wave.open(os.path.join(HERE, "game", name + ".wav")) as w:
        x = np.frombuffer(w.readframes(w.getnframes()), np.int16).astype(float) / 32768
        if w.getnchannels() == 2: x = x.reshape(-1, 2).mean(1)
        rate = w.getframerate()
    return pitch(x, rate / SR) if rate != SR else x

def pitch(x, k):  # k above 1 is higher and shorter
    n = max(8, int(len(x) / k))
    return np.interp(np.linspace(0, len(x) - 1, n), np.arange(len(x)), x)

def band(x, lo, hi, soft=.25):
    X = np.fft.rfft(x, len(x) + 2048); f = np.maximum(np.fft.rfftfreq(len(x) + 2048, 1 / SR), 1)
    g = np.ones_like(f)
    if lo: g /= np.sqrt(1 + (lo / f) ** 6)
    if hi: g /= np.sqrt(1 + (f / hi) ** 6)
    return np.fft.irfft(X * g)[:len(x)]

def noise(t): return rng.standard_normal(int(t * SR))
def fall(n, tau, attack=.0015):
    t = np.arange(n) / SR
    return np.minimum(1, t / attack) * np.exp(-t / tau)
def envelope(x, ms=4):
    k = int(SR * ms / 1000); e = np.convolve(np.abs(x), np.ones(k) / k, "same")
    return e / max(e.max(), 1e-9)
def fit(x, n): return np.pad(x, (0, max(0, n - len(x))))[:n]
def drive(x, k): return np.tanh(x / max(abs(x).max(), 1e-9) * k) / np.tanh(k)
def room(x, t=.9, wet=.3, dark=2600, tail=True):
    ir = band(noise(t) * np.exp(-np.arange(int(t * SR)) / SR / (t / 5)), 180, dark); ir /= np.sqrt((ir ** 2).sum())
    n = len(x) + (len(ir) if tail else 0)
    w = np.fft.irfft(np.fft.rfft(x, n + len(ir)) * np.fft.rfft(ir, n + len(ir)))[:n]
    return fit(x, n) * (1 - wet) + w * wet * 1.6
def mix(n, *parts):  # (sound, second, gain)
    y = np.zeros(int(n * SR))
    for x, at, g in parts:
        i = int(at * SR); x = x[:max(0, len(y) - i)]; y[i:i + len(x)] += x * g
    return y
SHORT = ("iron", "wound", "wood", "pierce", "maul", "axe", "lance", "claw", "stomp", "land", "crush", "kill", "smite", "edge", "sweep", "loose", "aircut", "flyby")
def save(name, x, peak=.89, fade=.02):
    if name.startswith(("kill", "smite")): x = drive(x, 3.2)
    if not name.startswith(SHORT): # long ones are evened out, so that their body is heard and not only their loudest moment
        e = np.convolve(abs(x), np.hanning(961) / np.hanning(961).sum(), "same"); x = drive(x / (e + e.max() * .12) ** .62, 1.4)
    x = x - x.mean(); k = int(fade * SR); x[-k:] *= np.linspace(1, 0, k)
    x = x / max(abs(x).max(), 1e-9) * peak
    quiet = np.nonzero(abs(x) > .0025)[0]; x = x[:min(len(x), quiet[-1] + k)]
    with wave.open(os.path.join(OUT, name + ".wav"), "wb") as w:
        w.setnchannels(1); w.setsampwidth(2); w.setframerate(SR); w.writeframes((x * 32767).astype(np.int16).tobytes())

def crack(tau=.018, lo=1800, hi=7500, grit=0):  # the edge of a blow
    n = int(.16 * SR); x = band(noise(.16), lo, hi) * fall(n, tau, .0006)
    for _ in range(grit):
        i = int(rng.uniform(.008, .09) * SR); k = int(.02 * SR); x[i:i + k] += band(noise(.02), lo * .7, hi) * fall(k, .004, .0004) * rng.uniform(.2, .55)
    return x / abs(x).max()
def harden(x, body, bite, tau, lo, hi, grit=0, push=2.2):
    """body keeps the recording, pushed so that its low end has overtones; bite is how much crack lies over it"""
    x = band(drive(x, push), 65, None); x = x - .45 * band(x, None, 170); n = len(x)  # less of what only costs headroom
    air = band(noise(n / SR), 900, 5200) * envelope(x) ** 1.4  # the recording's own shape, filled with air
    air /= max(abs(air).max(), 1e-9)
    hit = np.argmax(envelope(x, 2) > .35)
    c = np.zeros(n); k = crack(tau, lo, hi, grit)[:n - hit]; c[hit:hit + len(k)] = k
    return drive(x * body + air * .42 * bite + c * bite, 1.5)

def rocks(t, n, lo=250, hi=3800, size=(.01, .05), early=2.0):
    y = np.zeros(int(t * SR))
    for _ in range(n):
        at = int(t * .92 * rng.random() ** early * SR); k = int(rng.uniform(*size) * SR * 3); k = min(k, len(y) - at)
        c = rng.uniform(lo, hi); y[at:at + k] += band(rng.standard_normal(k + 64), c * .6, c * 1.7)[:k] * fall(k, k / SR / 5, .0008) * rng.uniform(.25, 1)
    return y / abs(y).max()
def rumble(t, lo=55, hi=420, tau=None):
    x = band(noise(t), lo, hi) * (1 + .5 * band(noise(t), 2, 9) * 8); n = len(x)
    return drive(x * (fall(n, tau or t / 3, .03)), 2.6)
def rush(t, a, b, peak=.5, width=.25):  # air moving past: a band that slides from a to b
    n = int(t * SR); u = np.arange(n) / n; y = np.zeros(n); x = noise(t)
    steps = 14
    for i in range(steps):
        c = a * (b / a) ** (i / (steps - 1)); w = np.exp(-((u - i / (steps - 1)) / (1.1 / steps)) ** 2)
        y += band(x, c * .65, c * 1.5) * w
    y *= np.exp(-((u - peak) / width) ** 2); return y / abs(y).max()
def taiko(tone=92, skin=1.0, t=1.0):  # a skin struck: a falling thump, and the slap that a phone can play
    n = int(t * SR); k = np.arange(n) / SR
    f = tone * (1 + 1.1 * np.exp(-k / .018)); low = np.sin(2 * np.pi * np.cumsum(f) / SR) * fall(n, .17, .002)
    mid = band(noise(t), 300, 1000) * fall(n, .075, .001); mid /= abs(mid).max()
    slap = fit(crack(.012, 1500, 6000), n)
    return room(drive(low * .5 + mid * 1.25 * skin + slap * .8 * skin, 1.5), .7, .22)

def main():
    os.makedirs(OUT, exist_ok=True)
    sets = {"iron": ("fx/iron", .8, .62, .026, 2100, 8000, 3), "wound": ("fx/wound", .9, .42, .020, 1100, 5200, 4), "wood": ("fx/wood", .85, .58, .016, 900, 4600, 2),
            "pierce": ("fx/pierce", .85, .5, .012, 1800, 7000, 1), "maul": ("field_audio/maul", .95, .5, .024, 800, 4200, 4), "axe": ("field_audio/axe", .85, .5, .016, 1500, 6500, 2),
            "lance": ("field_audio/lance", .85, .46, .014, 1700, 6500, 2), "claw": ("field_audio/claw", .85, .42, .030, 1400, 6000, 5), "stomp": ("fx/stomp", 1.0, .26, .030, 350, 2200, 3),
            "land": ("fx/land", .9, .34, .030, 600, 3800, 5), "crush": ("fx/crush", .9, .5, .030, 900, 5000, 6),
            "edge": ("fx/edge", .9, .34, .012, 2400, 8000, 1), "sweep": ("fx/sweep", .9, .10, .02, 1200, 5000, 0), "loose": ("fx/loose", .9, .22, .010, 1500, 6500, 0),
            "aircut": ("field_audio/aircut", .9, .12, .012, 2000, 7000, 0), "flyby": ("field_audio/flyby", .9, .05, .01, 2000, 7000, 0)}
    for k, (src, body, bite, tau, lo, hi, grit) in sets.items():
        for i in (1, 2, 3): save(f"{k}_{i}", harden(load(f"{src}_{i}"), body, bite, tau, lo, hi, grit), {"edge": .5, "aircut": .46, "sweep": .56, "loose": .6, "flyby": .6}.get(k, .84)) # ringing steel and air stay under the blow
    L = {k: [load(f"war_audio/{k}_{i}") for i in (1, 2, 3)] for k in sets}
    board = [load(f"field_audio/shield_{i}") for i in (1, 2, 3)]; mail = [load(f"field_audio/mail_{i}") for i in (1, 2, 3)]
    sweep = [load(f"fx/sweep_{i}") for i in (1, 2, 3)]; canter = [load(f"fx/canter_{i}") for i in (1, 2, 3)]; soil = [load(f"fx/soil_{i}") for i in (1, 2, 3)]
    fly = [load(f"field_audio/flyby_{i}") for i in (1, 2, 3)]; loose = [load(f"fx/loose_{i}") for i in (1, 2, 3)]; rattle = [load(f"field_audio/rattle_{i}") for i in (1, 2, 3)]
    wing = load("wingbeat"); clash = [load(f"field_audio/clash_{i}") for i in (1, 2, 3)]
    # a life ended, a blow of might
    for i in range(3):
        save(f"kill_{i+1}", room(mix(1.0, (L["crush"][i], .0, .8), (L["wound"][(i + 1) % 3], .012, .55), (rocks(.5, 16, 500, 4200, (.004, .016), 1.6), .03, .5), (drive(pitch(L["stomp"][i], .8), 3), .0, .45), (rattle[i], .11, .35)), .5, .16))
        save(f"smite_{i+1}", room(mix(1.3, (rush(.16, 700, 2600, .9, .3), .0, .35), (L["iron"][i], .13, .7), (pitch(L["maul"][i], .82), .13, .8), (taiko(70, .6), .13, .55), (rocks(.6, 14, 400, 3000, (.006, .02)), .17, .3)), .8, .2))
    save("drum_1", taiko(96)); save("drum_2", taiko(82, .8)); save("drum_3", taiko(118, 1.25, .6))
    save("drums", mix(2.9, *[(taiko(t, s), at, g) for at, t, s, g in ((0, 80, .9, 1), (.42, 104, 1, .62), (.63, 104, 1, .7), (.84, 80, .9, 1), (1.26, 118, 1.2, .5), (1.47, 104, 1.1, .6), (1.68, 76, 1, 1.1))]))
    save("round", mix(1.5, (taiko(88), 0, .8), (taiko(74, 1.1), .24, 1.0)))
    save("beat", mix(1.0, (taiko(58, .35, .5), 0, 1.0), (taiko(52, .3, .5), .23, .7)))
    save("rockfall", room(mix(2.6, (rumble(2.4), 0, .7), (rocks(2.2, 60), .05, .9), (L["crush"][0], .08, .6), (L["stomp"][1], .5, .6)), 1.0, .2))
    # the great deeds
    at = np.sort(rng.uniform(0, .55, 12))
    save("volley", mix(1.9, *[(pitch(loose[i % 3], rng.uniform(.9, 1.15)), t * .5, .55) for i, t in enumerate(at[:7])], *[(pitch(fly[i % 3], rng.uniform(.85, 1.2)), .2 + t, .5) for i, t in enumerate(at)], *[(pitch(L["pierce"][i % 3], rng.uniform(.85, 1.2)), .55 + t * 1.1, rng.uniform(.45, .9)) for i, t in enumerate(at)]))
    water = band(noise(2.6), 260, 5200) * (1 + .6 * band(noise(2.6), 3, 14) * 6); u = np.arange(len(water)) / len(water)
    save("flood", room(water / abs(water).max() * np.interp(u, [0, .22, .38, 1], [0, .55, 1, 0]) ** 1.3 + fit(rumble(2.4, 60, 500), len(water)) * .45 + mix(2.6, (L["land"][0], .85, .6), (L["land"][1], 1.0, .5)), .8, .2))
    save("quake", room(mix(2.4, (L["stomp"][0], 0, 1), (pitch(L["crush"][1], .7), .01, .9), (rumble(2.0, 55, 520), .02, .75), (rocks(1.8, 44, 300, 3600), .08, .7)), .9, .2))
    save("collapse", room(mix(3.0, (L["crush"][2], 0, .7), (rocks(.5, 24, 900, 5200, (.004, .02), 1), .0, .5), (pitch(L["crush"][0], .62), .5, 1), (rumble(2.2, 55, 480), .5, .8), (rocks(2.0, 64, 250, 3000), .55, .9), (pitch(L["stomp"][2], .7), 1.5, .5)), 1.3, .28))
    save("radiance", room(mix(2.0, (rush(1.0, 700, 6800, .8, .38), 0, .8), (rush(1.1, 6500, 1600, .15, .3), .78, .8), (crack(.05, 2500, 9000), .8, .35)), 1.4, .35, 7000))
    save("dread", room(mix(2.4, (rush(1.1, 2600, 260, .75, .4), 0, .9), (rumble(1.5, 70, 700), .8, .8), (rush(1.2, 300, 900, .3, .3), 1.05, .5), (taiko(56, .5), .95, .7)), 1.5, .35, 3000))
    hoof = np.cumsum(np.tile([.085, .085, .17], 7)); g = np.interp(hoof, [0, 1.2, 2.3], [.25, 1, .9])
    save("gallop", mix(2.7, *[(pitch(canter[i % 3], rng.uniform(.9, 1.1)), t, g[i]) for i, t in enumerate(hoof)], *[(pitch(L["stomp"][i % 3], 1.3), t, g[i] * .3) for i, t in enumerate(hoof) if i % 3 == 2]))
    save("wall", room(mix(1.7, *[(pitch(board[i % 3], rng.uniform(.9, 1.1)), i * .085, .6 + .05 * i) for i in range(6)], (L["wood"][0], .56, 1), (L["wood"][1], .575, .9), (mail[0], .6, .5), (taiko(84, .7), .56, .5)), .6, .18))
    step = np.arange(7) * .3
    save("host", room(mix(2.9, *[(pitch(soil[i % 3], .9), t, .9) for i, t in enumerate(step)], *[(pitch(soil[(i + 1) % 3], .85), t + .02, .7) for i, t in enumerate(step)], *[(mail[i % 3], t + .01, .32) for i, t in enumerate(step)], (L["wood"][0], 2.12, .9), (L["wood"][2], 2.14, .8), (taiko(80), 2.12, .7)), .7, .2))
    save("ghosts", room(mix(2.8, (rush(1.6, 500, 1700, .5, .3), 0, .8), (rush(1.5, 1900, 420, .5, .3), 1.0, .8), (rush(1.0, 900, 3000, .6, .25), .5, .35)), 2.2, .5, 3600))
    save("bind", room(mix(1.2, *[(pitch(rattle[i % 3], 1 + .06 * i), i * .07, .7) for i in range(5)], (L["iron"][0], .4, .9), (clash[1], .41, .25)), .5, .16))
    save("surge", room(mix(1.5, (rush(.6, 260, 2800, .9, .4), 0, .8), (pitch(L["maul"][0], .9), .54, .8), (taiko(78, .9), .54, .8), (mail[1], .56, .5)), .7, .2))
    save("dive", room(mix(2.0, (wing, 0, .7), (wing, .22, .8), (rush(.7, 2600, 420, .8, .4), .3, .9), (pitch(L["stomp"][0], .8), .95, 1), (L["crush"][1], .96, .7), (rocks(.7, 20), 1.0, .4)), .8, .2))
    save("longshot", room(mix(1.5, (pitch(loose[0], .8), 0, .9), (load("fx/flex_1"), 0, .3), (rush(.5, 3200, 900, .4, .3), .08, .8), (L["pierce"][0], .52, 1), (pitch(L["crush"][2], 1.1), .525, .7)), .6, .18))
    fire = band(noise(2.2), 180, 2600) * (1 + .8 * band(noise(2.2), 5, 26) * 5); u = np.arange(len(fire)) / len(fire)
    save("blaze", mix(2.2, (drive(fire * np.interp(u, [0, .07, .3, 1], [0, 1, .7, 0]), 1.6), 0, .8), (rocks(2.0, 70, 1800, 7000, (.001, .004), 1), .1, .45), (rush(.5, 300, 1500, .6), 0, .6)))
    # on horseback, and off it; a step up
    save("unseat", room(mix(1.7, (L["wood"][1], 0, .7), (rush(.3, 900, 400, .5), .05, .4), (pitch(L["stomp"][0], .9), .34, .9), (L["land"][2], .36, 1), (rattle[1], .4, .7), (mail[2], .47, .6), (pitch(canter[0], 1.05), .72, .4), (pitch(canter[1], 1.05), .86, .35), (pitch(canter[2], 1.05), 1.03, .25)), .5, .15))
    save("promote", room(mix(1.5, (L["wood"][0], 0, .7), (L["wood"][1], .17, .8), (L["wood"][2], .34, 1), (clash[0], .35, .22), (taiko(92), .34, .8), (mail[0], .36, .4)), .8, .22))
    # far away
    far = lambda x, t, lp: band(room(x, t, .8, lp), 150, lp)
    save("far_thunder", far(rumble(3.0, 50, 700, .9) + fit(rocks(2.0, 20, 200, 900, (.03, .08)), 3 * SR) * .5, 2.6, 1100), .7)
    save("far_clash", far(mix(1.9, *[(pitch([*clash, *L["wood"]][int(rng.integers(6))], rng.uniform(.9, 1.1)), t, rng.uniform(.3, 1)) for t in np.sort(rng.uniform(0, 1.3, 9))]), 1.3, 2200), .6)
    save("far_drums", far(mix(2.6, *[(taiko(84), t, 1) for t in (0, .5, .75, 1.5)]), 1.8, 1300), .7)
    save("far_horn", far(mix(2.2, (load("fx/horn_west"), 0, 1)), 2.2, 1500), .6)
    drip = lambda f: band(noise(.08), f * .8, f * 1.25) * fall(int(.08 * SR), .010, .002)
    save("drip", room(mix(.9, (drip(1500), 0, 1), (drip(2100), .035, .5), (drip(1800), .46, .5)), 2.0, .6, 5000), .6)
    creak = np.zeros(int(1.1 * SR)); t = 0.0
    while t < 1.0:
        k = int(.012 * SR); i = int(t * SR); k = min(k, len(creak) - i); creak[i:i + k] += band(noise(.012)[:k], 420, 1700) * fall(k, .003, .0006) * np.sin(np.pi * t) ** 2; t += .014 + .012 * (1 - np.sin(np.pi * t)) + rng.uniform(0, .004)
    save("creak", room(creak, .6, .3), .6)
    save("gust", rush(3.0, 260, 900, .5, .24) + .25 * fit(rush(2.0, 1200, 2600, .6, .2), 3 * SR), .6, .3)
    save("stones", far(rocks(1.3, 12, 500, 3200, (.008, .03), 1.3), 1.2, 4200), .6)
    # The riders' horns: one calls, others take it up a fifth above and below, and the hooves come in under them.
    def blown(name, k, hold=1.0):  # drawn out by looping the steady middle, not by slowing it
        x = pitch(load(name), k); a, b = int(len(x) * .30), int(len(x) * .52); mid = x[a:b]; f = int(.06 * SR)
        y = x[:b].copy()
        while len(y) < b + int(hold * SR):
            ramp = np.linspace(0, 1, f); y[-f:] = y[-f:] * np.sqrt(1 - ramp) + mid[:f] * np.sqrt(ramp); y = np.concatenate([y, mid[f:]])
        ramp = np.linspace(0, 1, f); tail = x[a:][int(.0 * SR):]; y[-f:] = y[-f:] * np.sqrt(1 - ramp) + tail[:f] * np.sqrt(ramp)
        return np.concatenate([y, tail[f:]])
    def brass(x, k=2.2): return .55 * x / abs(x).max() + .45 * band(drive(x, k), 420, 5200)
    r = mix(5.2, (brass(blown("fx/horn_west", 1.0, .35)), 0, 1.0),
        (brass(blown("fx/horn_west", 1.498, .55)), .92, .62), (brass(blown("fx/horn_west", 1.006, .6)), 1.02, .7),
        (brass(blown("fx/horn_west", 1.49, .9)), 2.02, .55), (brass(blown("fx/horn_west", .997, .9)), 2.08, .7), (brass(blown("fx/horn_west", .751, .9)), 2.16, .6))
    hoof = fit(load("war_audio/gallop"), int(3.2 * SR)); hoof = hoof * np.linspace(.25, 1, len(hoof))
    save("../fx/horn_rohan", mix(5.2, (room(r, 1.1, .26, 3400, False), 0, 1), (hoof, 1.7, .5)), .86, .25)
    # The great horn of the White City: two long low blasts, and the hills give them back.
    b = mix(5.0, (brass(blown("war_horn", .74, .25), 3.0), 0, .9), (brass(blown("war_horn", .74, 1.15), 3.0), 1.15, 1.0),
        (brass(blown("fx/horn_west", 1.033, 1.05), 2.4), 1.2, .38))
    back = band(b, 260, 1700)
    save("../fx/horn_gondor", mix(5.6, (room(b, 1.5, .3, 2600, False), 0, 1), (back, .62, .22), (back, 1.24, .12)), .88, .4)

def report():
    import glob
    def ear(x):  # what a phone speaker leaves of the first half second
        X = np.fft.rfft(x); f = np.fft.rfftfreq(len(x), 1 / SR); y = np.fft.irfft(X / np.sqrt(1 + (350 / np.maximum(f, 1)) ** 6), len(x))
        return 20 * np.log10(max(np.sqrt(np.convolve(y ** 2, np.ones(3200) / 3200)).max(), 1e-5)), 100 * (abs(X[f > 300]) ** 2).max() / (abs(X[f > 300]) ** 2).sum()
    for p in sorted(glob.glob(OUT + "/*.wav")):
        n = os.path.basename(p)[:-4]; x = load("war_audio/" + n); a = ear(x); was = ""
        for d in ("fx/", "field_audio/"):
            if os.path.exists(os.path.join(HERE, "game", d + n + ".wav")): was = "  before %.1f" % ear(load(d + n))[0]
        print("%-12s %.2fs  on a phone %.1f dB%s  one line %.1f%%" % (n, len(x) / SR, a[0], was, a[1]))

if __name__ == "__main__":
    report() if "--report" in sys.argv else main()
