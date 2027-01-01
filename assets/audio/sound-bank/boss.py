r"""Seven original one-shot strike cues. No samples, presets, music or Roblox IDs.

Run with python -I -B -X utf8 boss.py in a reviewed authoring environment.

Technique references, checked 2026-12-28 (no audio taken):
https://www.soundonsound.com/techniques/sound-design-visual-media-radio
https://www.asoundeffect.com/angry-birds-journey-game-audio/
https://spotify.github.io/pedalboard/reference/pedalboard.html
Separate the attack from the material tail. Any echo or debris should read
as a consequence of the one strike, never a second damage event.
"""
from pathlib import Path
import pedalboard as pb
import wave

import numpy as np

ROOT = Path(__file__).resolve().parent

RATE = 48000
TAU = 2 * np.pi


def rms(x):
    return np.sqrt(np.mean(x * x))


class Hit:
    def __init__(self, length, seed):
        self.rng = np.random.default_rng(seed)
        self.t = np.arange(round(length * RATE)) / RATE
        self.x = np.zeros_like(self.t)

    def modal(self, modes, start=0., attack=.0007, sweep=0., bend=.017,
              rough=0., fm=131.):
        """Damped inharmonic modes. Instantaneous frequency settles exponentially."""
        t = np.maximum(self.t - start, 0)
        onset = -np.expm1(-t / attack)
        cycle = t - sweep * bend * np.expm1(-t / bend)
        grit = rough * np.sin(TAU * fm * t) * np.exp(-t / .045)
        for hz, amplitude, decay in modes:
            phase = hz * TAU * cycle + grit + self.rng.uniform(-np.pi, np.pi)
            self.x += amplitude * np.sin(phase) * onset * np.exp(-t / decay)

    def spray(self, lo, hi, amplitude, decay, start=0., attack=.0006, flutter=0.):
        """Smooth band edges, independent phase per bin, non-repeating texture."""
        f = np.fft.rfftfreq(len(self.t), 1 / RATE)
        band = (1 / np.sqrt((1 + (lo / (f + .1))**8) * (1 + (f / hi)**8)))
        y = np.fft.irfft(band * np.exp(1j * self.rng.uniform(0, TAU, len(f))), n=len(self.t))
        t = np.maximum(self.t - start, 0)
        env = -np.expm1(-t / attack) * np.exp(-t / decay)
        if flutter:
            env *= np.interp(t, np.arange(0, 1.25, .013), self.rng.uniform(1-flutter, 1, 97))
        self.x += amplitude * env * y / rms(y)

    def bubbles(self, n, span, hz, amplitude, duration):
        # Irregular upward chirps without repeating a shared sample.
        for offset in self.rng.uniform(.018, span, n):
            freq = self.rng.uniform(*hz)
            gain = amplitude * self.rng.uniform(.3, 1) * np.exp(-2.1 * offset / span)
            decay = duration * self.rng.uniform(.35, 1)
            self.modal([(freq, gain, decay), (freq * 1.63, gain * .46, decay * .6)],
                       offset, .00032, -.24, .01)

    def finish(self, peak_db, space):
        # Short reflections preserve a mono point source when spatialized in game.
        y = self.x.copy()
        for delay, gain in ((.019, .14), (.033, -.095), (.059, .081), (.091, .035)):
            i = round(RATE * delay)
            y[i:] += space * gain * self.x[:-i]
        y *= .23 / rms(y[:RATE // 10])
        board = pb.Pedalboard([pb.HighpassFilter(39), pb.LowpassFilter(10500),
                               pb.Compressor(threshold_db=-15, ratio=2.1, attack_ms=7,
                                             release_ms=93)])
        y = np.tanh(1.95 * board(y.astype(np.float32), RATE)).astype(float)
        # A final high-pass also rejects DC from asymmetric transient saturation.
        y = pb.HighpassFilter(31)(y, RATE).astype(float)
        y *= np.sin(np.clip((self.t[-1] - self.t) / .075, 0, 1) * np.pi / 2)**2
        y *= 10**(peak_db / 20) / np.max(np.abs(y))
        if not np.all(np.isfinite(y)) or np.argmax(abs(y)) > .075 * RATE:
            raise ValueError("Invalid or late strike")
        return np.rint(y * 32767).astype("<i2")


def metronome():
    # Escapement catches a hollow walnut case, then the pinion skitters to rest.
    h = Hit(.62, 710)
    h.modal([(159, .76, .066), (428, .67, .066), (859, .27, .047),
             (1380, .28, .032), (2680, .16, .017)], sweep=.21, bend=.004)
    h.spray(750, 6700, .49, .012)
    h.modal([(712, .33, .077), (2316, .16, .071), (3412, .083, .035)], .012)
    h.spray(190, 540, .31, .075, attack=.003)
    for i, onset in enumerate((.039, .069, .106, .157, .224)):
        h.spray(1600, 5500, .23 * .79**i, .007, onset)
        h.modal([(1462, .21 * .8**i, .013)], onset)
    return h.finish(-7, 1.18)


def aurelia():
    # Three differently tensioned tines collide almost simultaneously.
    h = Hit(.91, 720)
    h.spray(950, 8600, .55, .025)
    h.modal([(113, .83, .083), (256, .45, .067), (542, .27, .045)], sweep=1.52)
    h.spray(320, 1900, .26, .074)
    for delay, freq in ((.001, 774), (.005, 788), (.011, 766)):
        h.modal([(freq, .135, .155), (freq*1.72, .127, .212),
                 (freq*2.87, .081, .102), (freq*4.3, .081, .059)], delay,
                sweep=.018, rough=.21, fm=427)
    h.spray(1650, 3900, .13, .141, attack=.034)
    return h.finish(-7.8, 1.32)


def golem():
    # A crushed slab splits, with a low torn speaker growl under loose shale.
    h = Hit(1.02, 730)
    h.spray(335, 2800, .63, .033)
    h.spray(74, 410, .42, .177, .012, .004, .55)
    h.modal([(62, .81, .161), (127, .52, .139), (194, .39, .109),
             (317, .26, .066)], sweep=2.16, bend=.022, rough=1.21, fm=59)
    for t, amp in ((.021, .41), (.054, .29), (.083, .16), (.167, .1), (.206, .085)):
        h.spray(190, 1370, amp, .022, t)
    for t in h.rng.uniform(.032, .54, 31):
        amp = h.rng.uniform(.12, .32) * np.exp(-t/.215)
        h.spray(340, h.rng.uniform(990, 3800), amp, h.rng.uniform(.004, .019), t, .0004)
    h.spray(310, 680, .157, .13, .055, .011, .66)
    return h.finish(-6.4, 1.1)


def typhon():
    # One padded stroke against a stretched skin, with brief shell and wire chatter.
    h = Hit(.84, 740)
    h.modal([(92, .92, .144), (148, .56, .135), (198, .42, .108),
             (212, .32, .09), (341, .39, .069), (496, .25, .054)],
            sweep=.71, bend=.027)
    h.spray(370, 2200, .48, .018)
    h.spray(1430, 5300, .21, .057, .003, .002, .54)
    h.modal([(650, .26, .039), (1014, .23, .03), (1826, .15, .021)], .004)
    return h.finish(-8.45, .73)


def ignis():
    # Pressure front gives way to a moving flame and sparse burning grit.
    h = Hit(.99, 750)
    h.spray(620, 7800, .52, .012)
    h.modal([(77, .78, .096), (165, .51, .082)], sweep=2.8, bend=.014, rough=.55)
    h.spray(142, 1300, .53, .11, .006, .003)
    h.spray(92, 550, .56, .18, .018, .015, .63)
    h.spray(1100, 4600, .235, .139, .014, .027, .48)
    for t in h.rng.uniform(.034, .58, 37):
        h.spray(1720, 8200, .16 * np.exp(-t/.24), .003, t, .00019)
    return h.finish(-7.8, .76)


def leviathan():
    # A cutlass scrapes across the rail. Twin spray fans break into air bubbles.
    h = Hit(.93, 770)
    h.modal([(144, .8, .077), (341, .36, .055)], sweep=.92)
    h.modal([(1190, .28, .092), (1953, .22, .068), (3687, .17, .056)],
            sweep=.53, bend=.049, rough=.39)
    h.spray(1080, 7500, .47, .046)
    h.spray(168, 1400, .29, .112, .007, .003)
    h.spray(1420, 6700, .197, .125, .036, .014, .66)
    h.bubbles(89, .47, (398, 2290), .204, .024)
    return h.finish(-7.8, .88)


def conductor():
    # A single cracked, collapsing bell. The dark tail has no tuned sequence.
    h = Hit(1.06, 795)
    h.spray(700, 5900, .62, .024)
    h.modal([(73, .96, .146), (171, .45, .105), (248, .35, .085)],
            sweep=1.14, bend=.021, rough=.71, fm=113)
    h.modal([(214, .226, .195), (220, .211, .216), (592, .19, .174),
             (918, .184, .224), (1511, .127, .131), (2307, .105, .079)],
            sweep=.036, bend=.08, rough=.85, fm=187)
    h.spray(151, 720, .335, .186, .012, .032, .44)
    h.spray(932, 2120, .191, .102, .033, .015, .57)
    return h.finish(-7.1, 1.56)


def main():
    out = ROOT / "Sounds"
    out.mkdir(exist_ok=True)
    print("cue / duration s / peak dBFS / peak ms / RMS first 200ms / RMS 300-6000 Hz first 200ms")
    for recipe in (metronome, aurelia, golem, typhon, ignis, leviathan, conductor):
        name = recipe.__name__
        pcm = recipe()
        with wave.open(str(out / (name + ".wav")), "wb") as wav:
            wav.setparams((1, 2, RATE, 0, "NONE", "not compressed"))
            wav.writeframes(pcm.tobytes())
        y = pcm / 32768
        band = pb.Pedalboard([pb.HighpassFilter(300), pb.LowpassFilter(6000)])(y, RATE)
        db = 20 * np.log10([max(abs(y)), rms(y[:9600]), rms(band[:9600])])
        print(f"{name:<12} {len(pcm)/RATE:.2f} {db[0]:.2f} {np.argmax(abs(y))/48:.1f} "
              f"{db[1]:.1f} {db[2]:.1f}")


if __name__ == "__main__":
    main()
