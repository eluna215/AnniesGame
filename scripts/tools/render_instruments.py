"""Make the small set of shared instruments for the live score.

Run Python with NumPy and SciPy. The source for the mallets, rhythm section
and solo instruments is shared with the jingles. Godot transposes each note.
"""
import argparse
import wave
from pathlib import Path

import numpy as np
from scipy import signal

from render_jingles import note, noise, RATE

OUT = Path(__file__).resolve().parents[2] / "assets" / "music"
# MIDI note at original speed, duration in seconds, peak before room reflections.
SAMPLES = {
    "wood": (74, .55, .77), "pluck": (69, .52, .78), "keys": (64, 1.04, .74),
    "chime": (81, .93, .65), "bass": (48, .88, .82), "horn": (70, .69, .63),
    "flute": (76, .72, .63), "guitar": (65, 1.03, .67), "strings": (64, 1.64, .54),
    "air": (76, .98, .56), "brush": (60, .13, .78), "snap": (60, .17, .75),
    "drum": (60, .21, .83), "shaker": (60, .16, .76),
}
# A second register keeps both the attack and the release natural when
# neighboring instruments trade a phrase in different octaves.
for voice in ("chime", "air", "flute", "guitar", "keys", "pluck", "horn", "wood"):
    root, length, gain = SAMPLES[voice]
    SAMPLES[voice + "_alt"] = (root + (-12 if root >= 76 else 12), length, gain)


def instrument(name, pitch, duration, level):
    rng = np.random.default_rng(list(name.encode()))
    t = np.arange(round(duration*RATE)) / RATE
    phase = 2*np.pi * 440 * 2**((pitch-69)/12) * t
    if name == "strings":
        # Small section of bowed strings, with different bow angles and vibrato.
        sound = np.zeros_like(t)
        for i, detune in enumerate([1.0021, .997, 1., 1.004]):
            p = phase*detune + .16*np.sin(t*(30+i*1.6)+i) + i*.72
            for h, amp in enumerate([1., .39, .27, .15, .09, .05, .03], 1):
                sound += amp*np.sin(h*p)
        sound *= (1-np.exp(-13*t))*np.exp(-1.1*t)
    elif name == "guitar":
        sound = .22*noise(rng, t, 1400, 5200)*np.exp(-100*t)
        for h in range(1, 11):
            sound += (np.sin(.73*h) * np.sin(h*phase*(1+.00002*h*h))
                      * np.exp(-(2.2+.67*h)*t)/h)
    elif name == "air":
        p = phase + .26*np.sin(t*32) + .5*np.exp(-65*t)
        sound = np.sin(p) + .11*np.sin(3*p) + .11*noise(rng, t, 900, 3900)
        sound *= (1-np.exp(-28*t))*np.exp(-2.1*t)
    elif name == "shaker":
        sound = noise(rng, t, 4400, 8700)*np.exp(-((t-.045)/.026)**2)
    else:
        sound = note(name, pitch, duration, rng)
    sound *= np.clip(t/.003, 0, 1) * np.clip((duration-t)/(.24*duration), 0, 1)
    sound *= level / np.max(abs(sound))
    if name not in ("bass", "drum", "shaker", "snap", "brush"):
        # Short, dark reflections keep each note in the same acoustic space.
        rt = np.arange(round(.23*RATE))/RATE
        room = noise(rng, rt, 320, 4400)*np.exp(-rt*22)*.013
        room[rt < .017] = 0
        room[0], room[486], room[841], room[1269] = 1, .11, -.067, .056
        sound = signal.fftconvolve(sound, room)
    sound[-110:] *= np.linspace(1, 0, 110)
    assert max(abs(sound)) < .98 and np.isfinite(sound).all()
    return np.rint(sound*32767).astype("<i2")


def main():
    options = argparse.ArgumentParser(description=__doc__)
    options.add_argument("--check", action="store_true")
    check = options.parse_args().check
    if not check:
        OUT.mkdir(parents=True, exist_ok=True)
    for name, spec in SAMPLES.items():
        path = OUT / (name+".wav")
        samples = instrument(name.removesuffix("_alt"), *spec)
        if check:
            with wave.open(str(path), "rb") as f:
                assert f.getparams()[:3] == (1, 2, RATE)
                actual = np.frombuffer(f.readframes(f.getnframes()), "<i2")
                np.testing.assert_allclose(samples, actual, rtol=0, atol=1, err_msg=str(path))
        else:
            with wave.open(str(path), "wb") as f:
                f.setparams((1, 2, RATE, 0, "NONE", "not compressed"))
                f.writeframes(samples.tobytes())
    print(len(SAMPLES), "instruments checked" if check else "instruments rendered")


if __name__ == "__main__":
    main()
