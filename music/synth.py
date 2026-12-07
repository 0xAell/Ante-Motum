"""Instruments and stereo room for Before the Ink Dries. All sound starts as oscillators or noise."""

import math
import re

import numpy as np

RATE = 48_000
TAIL = 3.5
TAU = 2 * np.pi
PITCHES = dict(C=0, D=2, E=4, F=5, G=7, A=9, B=11)


def frequency(name):
    letter, accidental, octave = re.fullmatch(r'([A-G])([#b]?)([0-8])', name).groups()
    midi = (int(octave) + 1) * 12 + PITCHES[letter] + {'#': 1, 'b': -1, '': 0}[accidental]
    return 440 * 2 ** ((midi - 69) / 12)


def noise_band(rng, count, fast, slow):
    white = rng.standard_normal(count).astype(np.float32)
    def smooth(n):
        return white if n == 1 else np.convolve(white, np.ones(n, dtype=np.float32) / n, 'same')
    band = smooth(fast) - smooth(slow)
    return band / max(0.01, np.sqrt(np.mean(band * band)))


def gate_envelope(t, gate, attack, release):
    return (1 - np.exp(-t / attack)) * np.exp(-np.maximum(0, t - gate) / release)


def instrument(name, freq, gate, rng):
    release = {'felt': .25, 'tine': .43, 'bow': .47, 'reed': .24, 'bass': .12, 'pipe': .32}[name]
    t = np.arange(round((gate + release * 7) * RATE)) / RATE
    phase = TAU * freq * t
    if name == 'felt':
        # Two strings under a felt hammer. The upper partials go away before the fundamental.
        s = .58 * np.sin(phase) * np.exp(-t * .96)
        s += .22 * np.sin(phase * 1.0014) * np.exp(-t * 1.23)
        for ratio, gain, decay in [(2.002, .31, 2.7), (3.012, .17, 3.6), (4.025, .095, 5.2), (5.039, .055, 6.7)]:
            s += gain * np.sin(phase * ratio) * np.exp(-t * decay)
        s += .057 * noise_band(rng, len(t), 7, 37) * np.exp(-t * 77)
        s *= gate_envelope(t, gate, .006, release)
    elif name == 'tine':
        s = .69 * np.sin(phase + .66 * np.exp(-t * 6) * np.sin(2.71 * phase)) * np.exp(-t * 1.45)
        for ratio, gain, decay in [(2.008, .27, 2.45), (3.97, .14, 3.7), (5.57, .11, 5.6)]:
            s += gain * np.sin(ratio * phase) * np.exp(-t * decay)
        s *= gate_envelope(t, gate, .003, release)
    elif name == 'bow':
        a, b = rng.uniform(0, TAU, 2)
        left = phase * .9987 + a + .27 * np.sin(t * 2.4 + a)
        right = phase * 1.0016 + b + .21 * np.sin(t * 3.6 + b)
        s = np.zeros_like(t)
        for harmonic, gain in [(1, .50), (2, .24), (3, .18), (4, .085), (5, .072), (7, .035)]:
            s += gain * (np.sin(left * harmonic) + .86 * np.sin(right * harmonic)) * .58
        s *= gate_envelope(t, gate, .24, release) * (.92 + .08 * np.sin(2.2 * t + a))
    elif name == 'reed':
        # A short scoop, followed by a breath of vibrato late in the note.
        vibrato = .0045 * freq / 5.1 * (1 - np.exp(-t * 2.4)) * np.sin(TAU * 5.1 * t)
        voice = phase - TAU * freq * .042 * .052 * (1 - np.exp(-t / .052)) + vibrato
        s = .70 * np.sin(voice) + .31 * np.sin(voice * 2 + .19) + .19 * np.sin(voice * 3)
        s += (.11 + .06 * np.exp(-t * 2)) * np.sin(voice * 4) + .07 * np.sin(voice * 5)
        s += .027 * noise_band(rng, len(t), 8, 35) * (.4 + np.exp(-t * 10))
        s *= gate_envelope(t, gate, .052, release) * (.97 + .03 * np.sin(t * 7))
    elif name == 'bass':
        s = .74 * np.sin(phase + .50 * np.exp(-t * 10) * np.sin(phase))
        s += (.21 + .14 * np.exp(-t * 5)) * np.sin(phase * 2) + .10 * np.sin(phase * 3)
        s += .07 * np.sin(phase * 5) * np.exp(-t * 4.5)
        s *= gate_envelope(t, gate, .012, release) * (.74 + .26 * np.exp(-t * 2))
    else:  # Tarnished organ pipe. The higher ranks open a little after the fundamental.
        voice = phase - TAU * freq * .022 * .09 * (1 - np.exp(-t / .09))
        s = .64 * np.sin(voice) + .25 * np.sin(voice * 2) + .17 * np.sin(voice * 3)
        s += (1 - np.exp(-t * 5)) * (.15 * np.sin(voice * 4) + .09 * np.sin(voice * 7))
        s += .030 * noise_band(rng, len(t), 16, 99)
        s *= gate_envelope(t, gate, .088, release)
    return s.astype(np.float32)


def percussion(name, rng):
    length = {'kick': .42, 'press': .32, 'hat': .15, 'tick': .105, 'tock': .17, 'steam': 1.0}[name]
    t = np.arange(round(length * RATE)) / RATE
    if name == 'kick':
        phase = TAU * (45 * t + 88 * .041 * (1 - np.exp(-t / .041)))
        s = .93 * np.sin(phase) * np.exp(-t * 11) + .065 * noise_band(rng, len(t), 3, 16) * np.exp(-t * 155)
    elif name == 'press':
        snare = noise_band(rng, len(t), 3, 45)
        s = .53 * snare * np.exp(-t * 20) + .23 * np.sin(TAU * 196 * t) * np.exp(-t * 25)
        s += .14 * np.sin(TAU * 329 * t) * np.exp(-t * 42)
    elif name == 'hat':
        s = .42 * noise_band(rng, len(t), 1, 6) * np.exp(-t * 40)
        s += .14 * (np.sin(TAU * 4491 * t) + np.sin(TAU * 6227 * t)) * np.exp(-t * 55)
    elif name == 'steam':
        s = noise_band(rng, len(t), 6, 65) * np.sin(np.pi * t / length) ** 2 * (.22 + .18 * t)
    else:
        f = 1480 if name == 'tick' else 815
        s = (.55 * np.sin(TAU * f * t) + .26 * np.sin(TAU * f * 2.62 * t)) * np.exp(-t * 68)
        s += .22 * noise_band(rng, len(t), 2, 17) * np.exp(-t * 112)
    return (s * (1 - np.exp(-t * 950)) * np.minimum(1, (length - t) / .012)).astype(np.float32)


def room_response(rng, decay, channel):
    n = round(RATE * decay * 5)
    t = np.arange(n) / RATE
    # Dense, damped reflections in the iron room, with a distinct first reflection on each side.
    ir = noise_band(rng, n, 12 + 3 * channel, 110) * np.exp(-t / decay) * (1 - np.exp(-t / .06))
    ir /= np.sqrt(np.sum(ir * ir))
    ir *= .71
    for delay, gain in [(0.023 + .006 * channel, .32), (.071 - .013 * channel, -.22), (.131 + .01 * channel, .15)]:
        ir[round(delay * RATE)] += gain
    return ir


def convolve_room(signal, ir):
    block = 65536
    size = 1 << (block + len(ir) - 2).bit_length()
    spectrum = np.fft.rfft(ir, size)
    out = np.zeros(len(signal), dtype=np.float32)
    for start in range(0, len(signal), block):
        end = min(len(signal), start + size)
        reflection = np.fft.irfft(np.fft.rfft(signal[start:start + block], size) * spectrum, size)
        out[start:end] += reflection[:end - start]
    return out


class Desk:
    """Place written notes in beats. The room return and ringing notes can wrap around a game loop."""
    def __init__(self, cue, seed, decay):
        self.beat = 60 / cue['bpm']
        self.meter = cue['beats']
        self.frames = round(cue['bars'] * self.meter * self.beat * RATE)
        self.dry = np.zeros((self.frames + round(TAIL * RATE), 2), dtype=np.float32)
        self.send = np.zeros(len(self.dry), dtype=np.float32)
        self.rng = np.random.default_rng(seed)
        self.room_seed = seed + 99
        self.decay = decay
        self.drums = {n: [percussion(n, self.rng) for _ in range(3)] for n in ('kick', 'press', 'hat', 'tick', 'tock', 'steam')}

    def place(self, signal, seconds, volume, pan, room):
        start = max(0, round(seconds * RATE))
        n = min(len(signal), len(self.dry) - start)
        if n <= 0:
            return
        source = signal[:n] * volume
        angle = (pan + 1) * np.pi / 4
        self.dry[start:start+n, 0] += source * math.cos(angle)
        self.dry[start:start+n, 1] += source * math.sin(angle)
        self.send[start:start+n] += source * room

    def note(self, patch, bar, beat, pitch, length, volume, pan=0, room=.16, echo=0):
        at = (bar * self.meter + beat) * self.beat
        signal = instrument(patch, frequency(pitch), length * self.beat, self.rng)
        self.place(signal, at, volume, pan, room)
        if echo:
            self.place(signal, at + .75 * self.beat, volume * echo, -.59, room * .6)
            self.place(signal, at + 1.50 * self.beat, volume * echo * .49, .66, room * .5)

    def hit(self, name, bar, beat, level, pan=0, room=.13):
        sample = self.drums[name][self.rng.integers(3)]
        self.place(sample, (bar * self.meter + beat) * self.beat, level, pan, room)

    def mix(self):
        rng = np.random.default_rng(self.room_seed)
        for side in range(2):
            self.dry[:, side] += convolve_room(self.send, room_response(rng, self.decay, side))
        return self.dry
