"""Render Bloomville's small mono effects. Run with Python, NumPy and SciPy."""
import argparse
from pathlib import Path

import numpy as np
from scipy.io import wavfile
from scipy.signal import butter, sosfilt

RATE = 22050
OUT = Path(__file__).resolve().parents[2] / "assets" / "effects"
rng = np.random.default_rng(3751)


def clock(seconds):
    return np.arange(round(RATE * seconds)) / RATE


def noise(t, lo, hi):
    band = butter(3, [lo, hi], fs=RATE, btype="bandpass", output="sos")
    y = sosfilt(band, rng.standard_normal(t.size))
    return y / y.std()


def shape(t, *values):
    return np.interp(t, np.linspace(0, t[-1], len(values)), values)


def sing(freq):
    return np.sin((2 * np.pi / RATE) * np.cumsum(freq))


def sprinkle(y, at, sound):
    i = round(at * RATE)
    n = min(len(sound), len(y) - i)
    if n > 0:
        y[i:i+n] += sound[:n]


def pulse(t, attack, decay):
    return (1 - np.exp(-t / attack)) * np.exp(-t / decay)


def droplets(y, count, low, high, level):
    t = clock(.071)
    for _ in range(count):
        f = rng.uniform(low, high)
        blip = sing(f * (1 - .27 * np.exp(-t * 180)))
        sprinkle(y, rng.uniform(0, len(y) / RATE), level * rng.uniform(.1, 1)
                 * pulse(t, .001, rng.uniform(.004, .014)) * blip)


def shore(duration):
    t = clock(duration)
    # Low swell, a rolling break, then a thinning layer of foam.
    swell = noise(t, 65, 340) * shape(t, 0, .45, .9, .42, .36, .2, 0)
    spray = noise(t, 330, 1850) * shape(t, 0, .08, .2, .68, .45, .22, .13, .05, 0)
    foam = noise(t, 1500, 6500) * shape(t, 0, .02, .13, .3, .22, .17, .1, 0)
    droplets(foam, 370, 640, 3300, .22)
    return swell + (spray + foam) * shape(t, *rng.uniform(.72, 1.23, 46))


def call(notes):
    y = np.zeros(round(RATE * (notes[-1][0] + notes[-1][1] + .23)))
    for at, length, *pitches in notes:
        t = clock(length)
        f = shape(t, *pitches) + np.sin(t*116)*37
        tone = sing(f) + .085*sing(f*2) + .022*noise(t, 1750, 6200)
        sprinkle(y, at, tone * np.sin(t*np.pi/length)**.68 * rng.uniform(.72, 1))
    for ms, gain in [(31, .12), (68, .075), (125, .04)]:
        sprinkle(y, ms/1000, y.copy()*gain)
    return y


def knock(root, length=.18, decay=.028):
    t = clock(length)
    body = sum(np.sin(2*np.pi*t*root*f) * v for f, v in [(1, 1), (1.61, .6), (2.79, .28)])
    return body*pulse(t, .0015, decay) + .46*noise(t, 420, 5400)*pulse(t, .0006, .007)


def pan(seconds, bubbles):
    t = clock(seconds)
    y = .18*noise(t, 180, 770) + .21*noise(t, 1600, 6400)
    droplets(y, round(seconds*bubbles), 295, 1570, 1.12)
    crackle = clock(.032)
    for _ in range(int(seconds*71)):
        at = rng.uniform(0, seconds)
        sprinkle(y, at, rng.uniform(.1, 1.45)*noise(crackle, 1100, 8300)*pulse(crackle, .0003, .004))
    return y * shape(t, 0, .65, .93, .74, 1, .7, .36, 0)


def sounds():
    yield "shore", shore(5.7)
    yield "surf", shore(4.8)
    t = clock(5.1)
    yield "leaves", (noise(t, 155, 550) + .32*noise(t, 1200, 6400)) * shape(t, 0,.45,.34,.85,.59,.97,.3,0)
    yield "warble", call([(0,.15,2100,3070,2500),(.19,.19,2440,3350,1920),
                          (.45,.088,2180,3090),(.56,.12,2140,2960,2500)])
    yield "whistle", call([(0,.24,1820,2130,2200,2030),(.33,.21,2600,2200,1610)])
    yield "trill", call([(0,.105,2860,3920,3500),(.2,.14,2900,3720,2120)]
                        + [(.4+k*.08,.067,3420,2400,2670) for k in range(4)])
    yield "crickets", call([(i*.34+k*.028,.022,3250,3540,3420) for i in range(4) for k in range(5)])
    yield "simmer", pan(4.6, 24)
    yield "sizzle", pan(1.2, 14)
    t = clock(.83)
    f = shape(t, 70, 181, 214, 218, 220, 197, 66)
    yield "blend", (.85*sing(f)+.4*sing(f*2)+.3*sing(f*3)+.57*noise(t,350,2800))*shape(t,0,.8,1,.93,.85,.4,0)
    t = clock(.62)
    y = noise(t, 450, 3300)*.21
    droplets(y, 100, 350, 1520, 2.2)
    yield "pour", y*shape(t,0,.81,.91,1,.75,0)
    t = clock(.79)
    y = noise(t, 180, 5100)*pulse(t,.018,.095)
    droplets(y, 174, 490, 2650, 1.3)
    yield "splash", y*shape(t,0,1,.66,.35,.16,0)
    t = clock(.28)
    yield "page", (noise(t,490,4200)+.38*noise(t,180,400))*shape(t,0,.89,.05,.67,1,.06,0)
    t = clock(.35)
    for name, freq in [("fridge",104),("cupboard",235),("vend",142),("chop",353)]:
        y = noise(t, 130, 760)*shape(t,0,.1,.08,.017,0)
        sprinkle(y, 0, knock(freq))
        sprinkle(y, .16 if name != "chop" else .117, knock(freq*1.38)*.6)
        if name == "vend":
            sprinkle(y, .25, knock(freq*1.69)*.5)
        yield name, y
    y = knock(737,.38,.047)
    sprinkle(y,.093, knock(1028,.27,.058)*.64)
    yield "plate", y
    yield "tap", knock(557,.115,.015)
    t = clock(.14)
    yield "pop", sing(960-698*np.exp(-t*53))*pulse(t,.003,.023)
    for name, freq in [("step",154),("sand",112)]:
        t = clock(.18)
        yield name, knock(freq)*.29 + noise(t,190,1550 if name=="step" else 4400)*pulse(t,.015,.034)
    y = np.zeros(round(RATE*.26))
    for k in range(17):
        sprinkle(y,.012*k,knock(rng.uniform(530,1140),.05,.005)*rng.uniform(.2,.99))
    yield "bite", y


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--check", action="store_true")
    check = parser.parse_args().check
    OUT.mkdir(parents=True, exist_ok=True)
    for name, y in sounds():
        fade = np.minimum(1, np.arange(len(y)) / 38)
        y *= fade * fade[::-1]
        assert np.isfinite(y).all() and np.max(abs(y)) > 0
        data = np.rint(y * (28500 / np.max(abs(y)))).astype(np.int16)
        path = OUT / (name + ".wav")
        if check:
            rate, old = wavfile.read(path)
            assert rate == RATE and np.allclose(old, data, rtol=0, atol=1), name
        else:
            wavfile.write(path, RATE, data)
        print(f"{name:10} {len(y)/RATE:5.2f}s  rms={np.std(data)/32768:.3f}")
