"""Render Bloomville's original short scores. Run with Python, NumPy and SciPy.

Godot imports the mono WAVs as QOA. There is no synth work on a player's first tap.
Use --check to compare the scores with the checked-in audio.
"""
import argparse
from pathlib import Path
import wave

import numpy as np
from scipy import signal

RATE = 22050
OUT = Path(__file__).resolve().parents[2] / "assets" / "jingles"


def noise(rng, t, low, high):
    band = signal.butter(2, (low, high), btype="bandpass", fs=RATE, output="sos")
    return signal.sosfilt(band, rng.normal(size=len(t)))


def note(voice, pitch, length, rng):
    """A softly struck attack, a body with its own decay, then a key release."""
    t = np.arange(round(RATE * length)) / RATE
    freq = 440 * 2 ** ((pitch - 69) / 12)
    p = 2 * np.pi * freq * t
    attack, release = .003, .048
    if voice == "wood":  # Tuned bars, with a fast high mode and a felt mallet.
        a = (np.sin(p) + .34 * np.sin(4.03*p) * np.exp(-43*t)
             + .13 * noise(rng, t, 950, 3800) * np.exp(-115*t)) * np.exp(-8*t)
    elif voice == "chime":
        a = (np.sin(p) + .31*np.sin(2.004*p)*np.exp(-6*t)
             + .19*np.sin(3.02*p)*np.exp(-14*t)
             + .075*np.sin(5.41*p)*np.exp(-26*t)) * np.exp(-5.8*t)
        release = .11
    elif voice == "keys":  # Trembling electric piano tines
        attack, release = .008, .09
        a = (.78*np.sin(p + .74*np.sin(p*2.002)*np.exp(-18*t))
             + .34*np.sin(1.003*p) + .18*np.sin(2*p)*np.exp(-12*t)) * np.exp(-4*t)
    elif voice == "bass":
        p += .66 * (1 - np.exp(-63*t))
        a = (np.sin(p) + .52*np.sin(2*p)*np.exp(-3*t)
             + .33*np.sin(3*p)*np.exp(-10*t) + .18*np.sin(4*p)*np.exp(-40*t)) * np.exp(-5*t)
    elif voice == "pluck":
        a = (np.sin(p) + .52*np.sin(p*2.001)*np.exp(-12*t)
             + .33*np.sin(3.004*p)*np.exp(-19*t)
             + .26*noise(rng, t, 700, 4600)*np.exp(-85*t)) * np.exp(-9*t)
    elif voice == "flute":
        attack, release = .018, .068
        p += .18*np.sin(t*34)*np.minimum(1, t*9) + .61*np.exp(-57*t)
        a = (np.sin(p) + .14*np.sin(2*p) + .07*np.sin(3*p)
             + .14*noise(rng, t, 2100, 4900)) * np.exp(-2.3*t)
    elif voice == "horn":  # Muted brass with a small scoop into each note
        attack = .011
        p += 2.1*np.exp(-44*t) + .12*np.sin(33*t)
        a = (.8*np.sin(p) + .45*np.sin(2*p) + .19*np.sin(3*p)
             + .12*np.sin(4*p)*np.exp(-12*t)) * np.exp(-3.8*t)
    elif voice == "slide":
        # A bubble moving up, or a short puzzled downward chirp.
        p = 2*np.pi*freq*(t - .033*(1 - np.exp(-24*t))*np.sign(pitch-60))
        a = (np.sin(p) + .19*np.sin(2*p))*np.exp(-13*t)
    elif voice == "drum":
        a = np.sin(2*np.pi*(87*t + 1.6*(1 - np.exp(-72*t)))) * np.exp(-21*t)
    elif voice == "brush":
        a = noise(rng, t, 3800, 8500) * np.exp(-42*t)
    elif voice == "snap":
        a = (noise(rng, t, 930, 6300)*np.exp(-27*t)
             + .42*np.sin(2*np.pi*385*t)*np.exp(-53*t))
        a *= .75 + .25*np.cos(2*np.pi*102*t)
    else:
        raise ValueError(voice)
    edge = np.minimum(t / attack, (t[-1] - t) / min(release, length*.43))
    return a * (.5 - .5*np.cos(np.pi*np.clip(edge, 0, 1)))


class Score:
    def __init__(self, name, beat_ms, level):
        self.name = name
        self.step = beat_ms / 1000
        self.level = level
        self.rng = np.random.default_rng(list(name.encode()))
        self.mix = np.zeros(0)

    def line(self, voice, events, volume=1):
        # Each event gives the onset in subdivisions, pitch (or chord), duration
        # in subdivisions and velocity. Roll the chord like a hand on the keys.
        for at, pitches, beats, velocity in events:
            chord = pitches if isinstance(pitches, tuple) else (pitches,)
            for i, pitch in enumerate(chord):
                start = round(RATE*(at*self.step + i*.009))
                part = note(voice, pitch, beats*self.step, self.rng)
                end = start + len(part)
                if len(self.mix) < end:
                    self.mix = np.pad(self.mix, (0, end - len(self.mix)))
                self.mix[start:end] += part * velocity * volume / np.sqrt(len(chord))
        return self

    def rhythm(self, drum=(), snap=(), brush=()):
        for voice, hits, gain, length in (("drum", drum, .67, .19),
                                          ("snap", snap, .46, .14),
                                          ("brush", brush, .24, .1)):
            self.line(voice, [(at, 0, length/self.step, gain) for at in hits])
        return self

    def render(self):
        # Short room reflections with a diffuse, dark tail. Keep the attack dry.
        t = np.arange(round(.14*RATE))/RATE
        room = noise(self.rng, t, 340, 4300)*np.exp(-t*34)*.009
        room[t < .016] = 0
        room[0], room[459], room[798], room[1317] = 1, .095, -.068, .045
        out = signal.fftconvolve(self.mix, room)
        out = signal.sosfilt(signal.butter(2, 62, 'highpass', fs=RATE, output='sos'), out)
        # Level match the loudest 100 ms, then round off peaks for mix headroom.
        rms = np.sqrt(signal.fftconvolve(out**2, np.ones(2205)/2205, mode="valid").max())
        out = .38*np.tanh(out * self.level / (.38*rms))
        out[-1323:] *= np.linspace(1, 0, 1323)
        return np.rint(out*32767).astype('<i2')


def scores():
    # The little leap G-A-E that opens a game comes back upside down at the finish.
    yield (Score("game_start", 108, .098)
           .line("wood", [(0, 79, 2, .8), (1, 81, 1.7, .62), (1.75, 76, 2, .8), (3, 84, 3, 1)])
           .line("pluck", [(0, 55, 2, .61), (1.75, 60, 2, .5), (3, (64, 67, 72), 3, .83)])
           .line("chime", [(3.08, 88, 2.8, .23)]).rhythm([0], [3], [1.7]))
    yield (Score("game_complete", 124, .113)
           .line("flute", [(0, 76, 1.2, .92), (1, 79, 1.2, .79), (2, 81, 2, 1),
                           (3.72, 79, 1.1, .7), (4.5, 86, .87, .57), (5.2, 84, 3.1, 1)])
           .line("keys", [(0, (60, 64, 67), 3, .62), (2, (62, 65, 69), 2.9, .64),
                          (4, (59, 65, 67), 1.45, .58), (5.2, (60, 64, 67, 74), 4, .79)])
           .line("bass", [(0, 48, 1.65, .86), (2, 53, 1.8, .66), (4, 43, 1.4, .7), (5.2, 48, 3, .97)])
           .line("chime", [(5.25, 76, 2, .52), (5.92, 79, 2, .39), (6.6, 88, 3.1, .29)])
           .rhythm([0, 5.2], [2, 5.2], [1, 3.6, 4.5]))
    yield (Score("game_try", 149, .084)
           .line("wood", [(0, 76, 2, .96), (1.45, 72, 2.5, .7), (2.65, 74, 2.6, .76)])
           .line("keys", [(0, (57, 64), 2.7, .46), (2.65, (55, 60, 64), 3.3, .63)]))
    # Two different voices answer each other before landing together in G.
    yield (Score("party_start", 105, .104)
           .line("horn", [(0, 67, 1.6, .86), (1, 71, 1.35, .72), (3.5, 74, 2.45, .72)])
           .line("wood", [(1.66, 81, 1.8, .82), (2.55, 83, 1.6, .75), (3.5, 79, 3.1, 1)])
           .line("bass", [(0, 43, 2, .9), (1.7, 50, 2, .66), (3.5, 55, 2.5, .87)])
           .rhythm([0], [1.7, 3.5], [2.55]))
    yield (Score("party_complete", 127, .114)
           .line("horn", [(0, 71, 1.8, .95), (1.5, 74, 1, .77), (2.25, 76, 1.55, .76),
                          (5.5, 69, .95, .6), (6.25, 71, 3.3, .93)])
           .line("flute", [(2.2, 79, 1.6, .68), (3.5, 83, 1.15, .8), (4.3, 81, 1.6, .73),
                           (5.55, 78, 1.15, .68), (6.25, 79, 3.5, 1)])
           .line("keys", [(0, (59, 62, 67), 2, .47), (2.25, (60, 64, 67), 2.3, .54),
                          (4.3, (60, 62, 66), 2.1, .58), (6.25, (59, 62, 67, 76), 4, .78)])
           .line("bass", [(0, 43, 2, .93), (2.25, 48, 1.8, .77), (4.3, 50, 1.8, .83), (6.25, 43, 3.1, 1)])
           .line("chime", [(6.3, 83, 2.2, .48), (7, 86, 2, .35), (7.7, 91, 3.1, .22)])
           .rhythm([0, 4.3, 6.25], [2.25, 6.25, 6.54], [1.5, 3.5, 5.54]))
    yield (Score("time_low", 123, .075)
           .line("wood", [(0, 76, 1.4, .98), (1.45, 71, 1.65, .85)])
           .rhythm(brush=[0, 1.45]))

    # Arcade. A drum pickup leads to the strike, the spare answers more softly.
    yield (Score("bowling_strike", 98, .116)
           .line("horn", [(0, 64, 1.5, .82), (1.5, 67, 1.1, .86), (2.3, 69, 2, .95),
                          (4.3, 76, .95, .82), (5.13, 74, .96, .66), (6, 72, 3.2, 1)])
           .line("keys", [(2.3, (57, 60, 64), 2, .56), (6, (60, 64, 67, 69), 3.8, .77)])
           .line("bass", [(0, 45, 2, .93), (2.3, 53, 2, .72), (4.3, 55, 1.8, .78), (6, 48, 3.1, .98)])
           .line("chime", [(6.07, 84, 4, .55), (6.36, 88, 3.6, .28)])
           .rhythm([0, 2.3, 6], [1, 1.5, 4.3, 6], [2, 3.6, 4.8, 5.6]))
    yield (Score("bowling_spare", 107, .102)
           .line("wood", [(0, 64, 1.7, .8), (1.5, 67, 1.6, .68), (2.3, 69, 3.3, 1)])
           .line("horn", [(2.3, 76, 2.6, .57)])
           .line("bass", [(0, 52, 2, .69), (2.3, 45, 2.45, .97)]).rhythm([0], [2.3]))
    yield (Score("table_clear", 103, .105)
           .line("wood", [(0, 79, 2.2, 1), (.8, 76, 1.8, .9), (1.55, 72, 2.3, .81),
                          (2.25, 67, 1.9, .75), (3.6, 81, 3.4, 1)])
           .line("keys", [(0, (55, 64), 3, .5), (3.6, (53, 60, 65, 72), 4, .78)])
           .rhythm([0, 3.6], [3.6], [1.55]))
    yield (Score("race_boost", 68, .083)
           .line("slide", [(0, 72, 3.9, .83), (.8, 79, 3, .67), (1.6, 88, 2.35, .33)])
           .rhythm(brush=[0, .48, .96]))
    yield (Score("race_finish", 98, .109)
           .line("horn", [(0, 69, .85, .9), (1.04, 69, .92, .68), (2, 76, 2.1, 1),
                          (3.75, 74, 1.1, .73), (4.46, 71, .82, .61), (5.3, 72, 3.3, .9)])
           .line("chime", [(2, 84, 2.2, .38), (5.3, 79, 3, .53), (6, 84, 3.5, .45)])
           .line("bass", [(0, 45, 1.9, .84), (2, 48, 2, .82), (3.75, 43, 1.6, .84), (5.3, 48, 3, 1)])
           .rhythm([0, 2, 5.3], [1, 3.75, 4.46, 5.3], [2.5, 3, 4, 5]))
    # Studio pieces are tuned to the D major backing theme.
    yield (Score("picture_complete", 125, .09)
           .line("chime", [(0, 74, 2.5, .75), (.68, 78, 2.5, .77), (1.34, 81, 2.6, .8),
                           (2.4, 88, 2.68, .5), (3.67, 86, 4, .88)])
           .line("keys", [(0, (55, 59, 66), 3.5, .74), (3.67, (50, 57, 62, 66), 4.3, .97)]))
    yield (Score("bridge_complete", 118, .102)
           .line("pluck", [(0, 50, 2, .95), (.95, 57, 2, .87), (1.9, 62, 2.2, .79), (2.85, 66, 2.3, .71)])
           .line("wood", [(1.9, 74, 2.2, .68), (2.85, 78, 2.6, .71), (4.3, 81, 3.3, .87)])
           .line("keys", [(4.3, (50, 57, 66, 71), 4, .86)]).rhythm([0, 4.3], [1.9, 4.3]))
    # Small interactions leave space for the next touch.
    yield (Score("good", 76, .071)
           .line("wood", [(0, 76, 1.58, .87), (1.2, 79, 2.06, 1)])
           .line("pluck", [(1.2, 67, 1.99, .45)]))
    yield (Score("streak", 85, .067)
           .line("wood", [(0, 79, 2.5, .89)])
           .line("pluck", [(0, 67, 2, .5)]))
    yield (Score("bad", 84, .066)
           .line("slide", [(0, 54, 2.2, .89), (1.1, 49, 2.1, .71)])
           .line("wood", [(0, 59, 2.1, .44)]))
    yield (Score("coin", 72, .077)
           .line("chime", [(0, 83, 1.65, .73), (1.16, 88, 2.6, .86)])
           .line("wood", [(0, 71, 1.8, .54), (1.16, 76, 2.4, .63)]))
    yield (Score("win", 104, .101)
           .line("wood", [(0, 76, 1.9, .86), (.74, 79, 2, .76), (1.48, 81, 1.6, .65), (2.85, 84, 3.1, 1)])
           .line("chime", [(2.9, 88, 3, .34)])
           .line("keys", [(0, (55, 62), 2.7, .44), (2.85, (48, 60, 64, 67), 3.7, .72)])
           .rhythm([2.85], [2.85], [.74]))
    yield (Score("gift", 115, .095)
           .line("pluck", [(0, 55, 2.3, .92), (1, 62, 1.6, .58), (2, 71, 2.3, .7)])
           .line("chime", [(0, 79, 2.3, .69), (.72, 83, 2.2, .74), (1.4, 86, 2, .62),
                           (2.55, 81, 2, .5), (3.5, 83, 2, .68), (4.25, 91, 3, .38)])
           .line("keys", [(3.5, (55, 62, 71, 76), 4.5, .7)]).rhythm(brush=[.1, .43, 1.1]))
    yield (Score("recipe_ready", 109, .089)
           .line("wood", [(0, 71, 1.8, .87), (.95, 74, 1.7, .73), (2.35, 79, 2.6, 1)])
           .line("chime", [(2.38, 83, 3.2, .58)])
           .line("pluck", [(0, 50, 2, .73), (2.35, (55, 62, 67), 3, .77)])
           .rhythm(snap=[.95], brush=[2.35]))
    yield (Score("checkout", 102, .093)
           .line("pluck", [(0, 60, 2, .77), (1, 64, 1.7, .74), (2.6, (60, 67), 2.8, .87)])
           .line("chime", [(1, 79, 2.1, .68), (2.6, 84, 3.1, .86)])
           .rhythm([0], [2.6]))
    yield (Score("bath_clean", 139, .088)
           .line("slide", [(0, 71, 1.8, .8), (.59, 74, 2, .78), (1.65, 79, 1.6, .91), (2.05, 83, 1.7, .56)])
           .line("keys", [(0, (55, 62), 2.5, .56), (2.83, (55, 62, 67, 71), 3.3, .65)])
           .line("chime", [(2.83, 86, 2.8, .54), (3.43, 91, 2.6, .28)]))
    # Leave the first few beats clear for the opening door and the last tapped shell.
    yield (Score("doors_complete", 118, .095)
           .line("chime", [(3.1, 74, 2.6, .77), (4, 78, 2.5, .69), (4.85, 81, 2.4, .6),
                           (6, 88, 2.2, .49), (7.35, 86, 4, .67)])
           .line("flute", [(4.85, 69, 1.5, .58), (6, 73, 1.6, .68), (7.35, 74, 3.45, .76)])
           .line("keys", [(3.1, (55, 62, 71), 3.3, .65), (6, (57, 64, 67), 1.65, .71),
                          (7.35, (50, 57, 62, 66), 4, .89)]).rhythm([7.35], brush=[6]))
    yield (Score("shell_song", 159, .078)
           .line("flute", [(1.23, 79, 1.65, .73), (2.63, 76, 1.3, .61),
                           (3.64, 74, 1.4, .63), (4.82, 72, 2.8, .71)])
           .line("chime", [(1.2, 84, 2.9, .37), (3.64, 79, 3.1, .37), (4.82, 76, 3, .48)])
           .line("keys", [(1.2, (53, 60, 69), 3, .52), (4.82, (48, 55, 64, 67), 3.7, .63)]))
    yield (Score("shadow_show", 177, .076)
           .line("keys", [(0, (45, 52, 60), 3, .68), (2.76, (41, 48, 57, 64), 3.5, .65)])
           .line("chime", [(0, 76, 2.7, .59), (1, 79, 1.9, .48), (1.82, 83, 2, .51),
                           (2.76, 81, 3.25, .64)]))
    yield (Score("duck_parade", 112, .087)
           .line("horn", [(0, 67, 1.2, .9), (1.5, 72, 1.1, .78), (2.23, 76, 1.34, .86),
                          (4, 74, 1.1, .86), (4.8, 72, 2.3, 1)])
           .line("bass", [(0, 48, 2, .74), (2.23, 55, 1.65, .8), (4.8, 48, 2.6, .77)])
           .rhythm([0, 4], [2.23, 4.8], [1, 3.2, 4.4]))


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--check", action="store_true")
    args = parser.parse_args()
    if not args.check:
        OUT.mkdir(parents=True, exist_ok=True)
    seen = set()
    for score in scores():
        path = OUT / (score.name + ".wav")
        data = score.render()
        assert score.name not in seen and len(data) < RATE*1.6 and data[-1] == data[0] == 0
        seen.add(score.name)
        if args.check:
            with wave.open(str(path), "rb") as file:
                assert file.getparams()[:3] == (1, 2, RATE), path
                actual = np.frombuffer(file.readframes(file.getnframes()), dtype="<i2")
                np.testing.assert_allclose(actual, data, rtol=0, atol=1, err_msg=str(path))
        else:
            with wave.open(str(path), "wb") as file:
                file.setparams((1, 2, RATE, 0, "NONE", "not compressed"))
                file.writeframes(data.tobytes())
        print(f"{score.name:19} {len(data)/RATE:.2f}s   {np.max(abs(data))/32768:.3f} peak")
    assert seen == {p.stem for p in OUT.glob("*.wav")}


if __name__ == "__main__":
    main()
