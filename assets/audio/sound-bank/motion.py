"""Original Scream Beam Simulator one-shots, 48 kHz mono PCM16.

Use kit Python -I -B -X utf8. No external samples, MIDI, presets or network.
Envelope times are seconds. Loudness values report the rendered files, not
the final game mixer. Navigation is for explicit actions only. The claim
burst belongs on confirmed payout, never on a click or failed claim.

Design references, read 2026-12-28:
https://www.asoundeffect.com/mafia-the-old-country-game-audio/
https://create.roblox.com/docs/tutorials/use-case-tutorials/audio/add-2D-audio
https://spotify.github.io/pedalboard/reference/pedalboard.html
"""
from pathlib import Path
import pedalboard as pb
import wave

import numpy as np

ROOT = Path(__file__).resolve().parent
RATE = 48_000
TAU = 2 * np.pi


class Cue:
    def __init__(self, duration, seed):
        self.rng = np.random.default_rng(seed)
        self.t = np.arange(round(duration * RATE)) / RATE
        self.signal = np.zeros_like(self.t)

    def contour(self, at, rise, decay):
        t = np.maximum(self.t - at, 0)
        amp = -np.expm1(-t / rise) * np.exp(-t / decay)
        return amp / amp.max()

    def oscillator(self, freq):
        return np.sin(np.cumsum(np.broadcast_to(freq, self.t.shape)) * (TAU / RATE))

    def ring(self, at, level, pitch, rise, decay, modes, flex=0.0):
        """Damped resonances of an object. Higher modes settle first."""
        t = np.maximum(self.t - at, 0)
        phase = TAU * pitch * (t + flex * .012 * -np.expm1(-t / .012))
        for i, (ratio, strength) in enumerate(modes):
            envelope = self.contour(at, rise, decay / (1 + .23 * i))
            self.signal += np.sin(phase * ratio) * envelope * level * strength

    def band(self, center, octaves):
        freq = np.fft.rfftfreq(len(self.t), 1 / RATE)
        weights = np.exp(-.5 * (np.log2(np.maximum(freq, 1) / center) / octaves) ** 2)
        noise = np.fft.rfft(self.rng.standard_normal(len(self.t)))
        a = np.fft.irfft(noise * weights, n=len(self.t))
        return a / np.std(a)

    def hush(self, at, level, center, width, rise, decay):
        self.signal += level * self.band(center, width) * self.contour(at, rise, decay)

    def air(self, knots, level, width=.58):
        """Crossfade independent turbulent bands along the pressure wave."""
        times, centers, amplitude = np.array(knots).T
        x = np.interp(self.t, times, np.arange(len(knots)))
        strength = np.interp(self.t, times, amplitude)
        for i, center in enumerate(centers):
            w = np.clip(1 - abs(x - i), 0, 1)
            self.signal += level * strength * np.sin(w * TAU / 4) * self.band(center, width)

    def grains(self, at, span, level, freq, n):
        # Small successive contacts, randomized per surface but repeatable.
        for k in range(n):
            frac = (k + self.rng.random()) / n
            self.hush(at + frac * span, level * (1 - .8 * frac),
                      freq * self.rng.uniform(.58, 1.55), .4, .0006,
                      self.rng.uniform(.001, .004))

    def print_to(self, name, peak, cutoff, floor=52):
        bus = pb.Pedalboard([
            pb.HighpassFilter(cutoff_frequency_hz=floor),
            pb.LowpassFilter(cutoff_frequency_hz=cutoff),
            pb.Compressor(threshold_db=-12, ratio=2.0, attack_ms=4, release_ms=48),
        ])
        y = bus(self.signal.astype(np.float32), RATE).reshape(-1).astype(np.float64)
        # A few dark, quiet reflections give depth without a stereo tail.
        for delay, gain in ((.0043, .043), (.0086, -.034), (.0142, .026)):
            lag = round(delay * RATE)
            y[lag:] += gain * y[:-lag]
        y = np.tanh(y * 1.24)
        for window, seconds in ((y, .001), (y[::-1], min(.022, self.t[-1] / 6))):
            samples = round(seconds * RATE)
            window[:samples] *= .5 - .5 * np.cos(np.linspace(0, np.pi, samples))
        y *= 10 ** (peak / 20) / np.max(np.abs(y))
        assert np.isfinite(y).all() and np.max(np.abs(y)) < .51
        pcm = np.rint(y * 32767).astype("<i2")
        dest = ROOT / "Sounds" / (name + ".wav")
        dest.parent.mkdir(exist_ok=True)
        with wave.open(str(dest), "wb") as out:
            out.setparams((1, 2, RATE, len(pcm), "NONE", "not compressed"))
            out.writeframes(pcm.tobytes())
        with wave.open(str(dest)) as check:
            assert check.getparams()[:4] == (1, 2, RATE, len(pcm))
            raw = np.frombuffer(check.readframes(len(pcm)), dtype="<i2")
            assert np.array_equal(raw, pcm) and raw[0] == raw[-1] == 0
        f = raw.astype(np.float64) / 32768
        pk = 20 * np.log10(np.max(np.abs(f)))
        rms = 10 * np.log10(np.mean(f * f))
        print(f"{name:12} {len(f)/RATE:5.3f}s peak {pk:6.2f}  RMS {rms:6.2f} dBFS  crest {pk-rms:5.2f} dB")


# Physical material families. Modes are simultaneous, deliberately inharmonic.
SOLE = [(1, 1), (1.56, .44), (2.39, .3), (4.7, .11)]
CERAMIC = [(1, 1), (1.67, .36), (2.9, .15), (4.16, .05)]
ALLOY = [(1, 1), (1.39, .46), (2.57, .29), (3.83, .21), (5.73, .15)]


def movement():
    c = Cue(.224, 61)
    c.hush(0, .13, 590, .86, .0012, .020)
    c.ring(.003, .28, 152, .002, .021, SOLE, .58)
    c.grains(.009, .045, .052, 1850, 7)
    c.air([(0, 220, 0), (.022, 460, .75), (.043, 670, 1),
           (.096, 1040, .5), (.21, 2270, 0)], .14, .77)
    c.hush(.024, .041, 2160, .41, .01, .053)
    c.signal += c.oscillator(413 + 3150 * c.t) * c.contour(.024, .025, .04) * .033
    c.print_to("jump", -7.7, 6600)

    c = Cue(.250, 62)
    c.hush(0, .129, 920, .79, .0016, .021)
    c.ring(.004, .47, 91, .0016, .037, SOLE, .72)
    c.hush(.008, .155, 257, .7, .004, .041)
    c.grains(.015, .121, .067, 2350, 16)
    c.ring(.038, .18, 141, .002, .035, SOLE, .31)
    c.hush(.051, .071, 620, .66, .005, .043)
    c.print_to("landing", -7, 6400, 42)

    c = Cue(.170, 63)
    c.ring(.002, .17, 167, .001, .019, SOLE, .4)
    c.grains(.001, .029, .036, 2500, 7)
    c.air([(0, 380, 0), (.018, 870, 1), (.042, 1680, .66),
           (.069, 580, .42), (.084, 760, .65), (.152, 2800, 0)], .127)
    c.hush(.011, .067, 330, .58, .015, .047)
    c.print_to("sprint", -8.5, 6500)

    c = Cue(.263, 64)
    c.air([(0, 1700, 0), (.013, 2450, .31), (.037, 1050, .8),
           (.051, 650, 1), (.081, 425, .85), (.18, 165, .24),
           (.25, 96, 0)], .198, .68)
    c.hush(.018, .042, 3570, .45, .007, .045)
    c.ring(.034, .29, 88, .004, .042, SOLE, 1.14)
    c.grains(.059, .085, .038, 2700, 10)
    c.signal += .114 * c.oscillator(94 + 923 * np.exp(-c.t / .044)) * c.contour(.009, .024, .042)
    c.print_to("dodge", -6.5, 8200, 39)


def board():
    for on in (True, False):
        c = Cue(.3 if on else .21, 65 + on)
        u = c.t / c.t[-1]
        rise = 1 - (1 - u) ** 3 if on else (1 - u) ** 3
        # Slipping electromagnets lock into phase as the pressure pad spins.
        rotor = np.cumsum((83 + 37 * rise) * TAU / RATE)
        drive = np.sin(.19 * rotor) * .19 + .81
        tone = np.sin(rotor + .15 * np.sin(rotor * 2.19))
        c.signal += .17 * tone * c.contour(.008, .028, .135 if on else .065)
        c.signal += c.band(361, .53) * drive * .128 * c.contour(.003, .021, .11)
        if on:
            c.air([(0, 270, 0), (.019, 490, .91), (.084, 850, .65),
                   (.176, 1510, .7), (.288, 2800, 0)], .112, .46)
        else:
            c.air([(0, 2150, 0), (.044, 1450, .78), (.081, 660, .72),
                   (.165, 450, .49), (.21, 215, 0)], .114, .56)
        field = c.oscillator(1070 + 885 * rise + 45 * np.cos(.56 * rotor))
        c.signal += .036 * field * c.contour(.008, .056, .092) * drive
        t = .002 if on else .108
        c.ring(t, .24, 504 if on else 186, .0012, .016, ALLOY, .36)
        c.grains(t, .028, .076, 1500, 5)
        c.print_to("board" if on else "board_off", -7.6 if on else -8.3, 6300, 39)


def feedback():
    for forward in (True, False):
        c = Cue(.094 if forward else .11, 67 + forward)
        c.ring(.001, .31, 582 if forward else 403, .0016, .012, CERAMIC, -.11 if forward else .24)
        c.hush(.002, .068, 1505 if forward else 1040, .63, .001, .007)
        c.ring(.005, .16, 275 if forward else 214, .002, .016, SOLE, .24)
        c.print_to("choose" if forward else "back", -8.9, 4700)

    c = Cue(.319, 71)
    c.ring(.003, .275, 352, .003, .044, CERAMIC, -.15)
    c.air([(0, 300, 0), (.038, 650, .91), (.096, 1550, .61),
           (.218, 2530, 0)], .061)
    # A small cluster of loose bright tokens spilling from the clasp.
    for t, freq, gain in [(.032, 1131, .081), (.047, 1894, .038),
                          (.061, 1347, .082), (.088, 960, .056),
                          (.106, 2112, .033), (.149, 1513, .043)]:
        c.ring(t, gain, freq, .0018, .071, ALLOY, .011)
    c.grains(.025, .122, .027, 3060, 16)
    c.print_to("daily", -7.4, 5600)

    c = Cue(.245, 73)
    c.air([(0, 360, 0), (.042, 785, 1), (.087, 1940, .62),
           (.105, 1540, 0)], .074)
    c.grains(0, .09, .062, 1800, 13)
    c.ring(.001, .11, 647, .001, .014, ALLOY, .08)
    c.ring(.078, .27, 166, .001, .028, SOLE, .6)
    c.hush(.079, .116, 740, .93, .001, .016)
    c.ring(.089, .145, 758, .0013, .019, ALLOY, .07)
    c.hush(.099, .069, 1274, .46, .0011, .024)
    c.ring(.104, .061, 1529, .001, .022, ALLOY, .07)
    c.print_to("gear", -7.5, 7500)


if __name__ == "__main__":
    movement()
    board()
    feedback()
