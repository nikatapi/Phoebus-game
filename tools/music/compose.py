"""Original chiptune-style music for Feebus Carderinius, written as notes and
rendered with a tiny synth. Run: python3 tools/music/compose.py [track ...]
Writes assets/music/<track>.ogg (mono 32 kHz Vorbis), each a seamless loop.

Tracks: title (C minor, heroic-gothic), nest (A minor waltz, harpsichord),
backbeat (the Backbeat microgame's backing: no drums, the player adds them),
and one 80s synth-pop track per stage: nave (D minor anthem), catacombs (E
minor new wave), spires (A minor italo-disco), crypt (half-time ballad),
stage (arena pop-rock in E).
Notation: "E5:1" = note and length in beats, "r:1" = rest, "A3+C4+E4:2" = chord.
Needs numpy and ffmpeg with libvorbis.
"""
import os, subprocess, sys, tempfile, wave
import numpy as np

SR = 32000
TARGET_RMS = 0.22  # about -13 dBFS: every area plays at the same loudness
ROOT = os.path.join(os.path.dirname(__file__), "..", "..")
OUT = os.path.join(ROOT, "assets", "music")
RNG = np.random.default_rng(3)

NAMES = {"C": 0, "C#": 1, "Db": 1, "D": 2, "D#": 3, "Eb": 3, "E": 4, "F": 5, "F#": 6, "Gb": 6,
         "G": 7, "G#": 8, "Ab": 8, "A": 9, "A#": 10, "Bb": 10, "B": 11}

def midi(n):
    return 12 * (int(n[-1]) + 1) + NAMES[n[:-1]]

def hz(m):
    return 440.0 * 2 ** ((m - 69) / 12)

def triad(name, octave=3):
    """'Am' -> [A3, C4, E4] as midi numbers; minor if it ends in 'm'."""
    minor = name.endswith("m")
    root = midi(name.rstrip("m") + str(octave))
    return [root, root + (3 if minor else 4), root + 7]

# ---------------------------------------------------------------- instruments
def env(n, a, d, s, r, sustain_len):
    """ADSR envelope of n samples; sustain_len = samples before release."""
    t = np.arange(n) / SR
    e = np.ones(n) * s
    a_n, d_n = int(a * SR), int(d * SR)
    e[:a_n] = np.linspace(0, 1, a_n, endpoint=False) if a_n else e[:a_n]
    e[a_n:a_n + d_n] = np.linspace(1, s, max(1, d_n))[:len(e[a_n:a_n + d_n])]
    rel = np.clip((t - sustain_len / SR) / max(r, 1e-3), 0, 1)
    return e * (1 - rel)

def phase(f, n, vib=0.0, vib_rate=5.5, delay=0.15):
    t = np.arange(n) / SR
    depth = vib * np.clip((t - delay) / 0.2, 0, 1)
    fr = f * (1 + depth * np.sin(2 * np.pi * vib_rate * t))
    return np.cumsum(fr) / SR

def pulse(f, dur, duty=0.25, vib=0.006):
    n = int((dur + 0.08) * SR)
    ph = phase(f, n, vib) % 1.0
    w = np.where(ph < duty, 1.0, -1.0)
    return w * env(n, 0.01, 0.1, 0.65, 0.07, int(dur * SR))

def tri(f, dur):
    n = int((dur + 0.06) * SR)
    ph = phase(f, n) % 1.0
    w = 4 * np.abs(ph - 0.5) - 1
    return w * env(n, 0.005, 0.05, 0.9, 0.05, int(dur * SR))

def organ(f, dur):
    n = int((dur + 0.12) * SR)
    t = np.arange(n) / SR
    w = sum(a * np.sign(np.sin(2 * np.pi * f * k * t)) for k, a in ((1, 0.5), (2, 0.28), (4, 0.12)))
    w *= 1 + 0.08 * np.sin(2 * np.pi * 5.0 * t)        # tremolo
    return lowpass(w, 0.25) * env(n, 0.04, 0.2, 0.8, 0.12, int(dur * SR))

def pluck(f, dur, tau=0.28):
    n = int((dur + 0.3) * SR)
    t = np.arange(n) / SR
    ph = phase(f, n) % 1.0
    w = 2 * ph - 1
    return lowpass(w, 0.35) * np.exp(-t / tau) * env(n, 0.002, 0, 1, 0.08, int(dur * SR) + int(0.2 * SR))

def bell(f, dur):
    n = int((dur + 1.4) * SR)
    t = np.arange(n) / SR
    w = np.sin(2 * np.pi * f * t) + 0.4 * np.sin(2 * np.pi * 2.76 * f * t) * np.exp(-t / 0.4) \
        + 0.18 * np.sin(2 * np.pi * 5.4 * f * t) * np.exp(-t / 0.15)
    return w * np.exp(-t / 1.1) * env(n, 0.003, 0, 1, 0.3, n)

def guitar(f, dur):
    """Overdriven guitar: two detuned saws through a soft clipper."""
    n = int((dur + 0.05) * SR)
    w = sum((2 * (phase(f * d, n) % 1.0) - 1) for d in (0.997, 1.003)) / 2
    w = np.tanh(3.5 * w)
    return lowpass(w, 0.22) * env(n, 0.003, 0.06, 0.75, 0.04, int(dur * SR))

def tom(f=150, _d=0):
    n = int(0.3 * SR); t = np.arange(n) / SR
    fr = f * (1 + 0.6 * np.exp(-t / 0.04))
    return np.sin(2 * np.pi * np.cumsum(fr) / SR) * np.exp(-t / 0.14) \
        + 0.15 * highpass(RNG.uniform(-1, 1, n), 0.4) * np.exp(-t / 0.02)

def crash(_f=0, _d=0):
    n = int(1.6 * SR); t = np.arange(n) / SR
    return highpass(RNG.uniform(-1, 1, n), 0.6) * (np.exp(-t / 0.5) * 0.8 + 0.4 * np.exp(-t / 0.05))

def kick(_f=0, _d=0):
    n = int(0.22 * SR); t = np.arange(n) / SR
    f = 45 + 90 * np.exp(-t / 0.03)
    return np.sin(2 * np.pi * np.cumsum(f) / SR) * np.exp(-t / 0.09)

def snare(_f=0, _d=0):
    n = int(0.18 * SR); t = np.arange(n) / SR
    noise = highpass(RNG.uniform(-1, 1, n), 0.3)
    return (0.8 * noise * np.exp(-t / 0.055) + 0.4 * np.sin(2 * np.pi * 190 * t) * np.exp(-t / 0.03))

def hat(_f=0, _d=0):
    n = int(0.05 * SR); t = np.arange(n) / SR
    return highpass(RNG.uniform(-1, 1, n), 0.85) * np.exp(-t / 0.012)

def drip(_f=0, _d=0):
    n = int(0.09 * SR); t = np.arange(n) / SR
    f = 1500 + 900 * np.exp(-t / 0.02)
    return np.sin(2 * np.pi * np.cumsum(f) / SR) * np.exp(-t / 0.025)

def lowpass(x, a):
    y = np.empty_like(x); acc = 0.0
    for i, v in enumerate(x):      # one-pole; arrays are short (one note)
        acc += a * (v - acc); y[i] = acc
    return y

def highpass(x, a):
    return x - lowpass(x, 1 - a)

# ---------------------------------------------------------------- sequencing
class Track:
    def __init__(self, bpm, beats_per_bar, bars):
        self.beat = 60.0 / bpm
        self.total_beats = beats_per_bar * bars
        self.length = int(round(bars * beats_per_bar * self.beat * SR))
        self.buf = np.zeros(self.length + 3 * SR)

    def add(self, wave_, at_beat, gain):
        i = int(round(at_beat * self.beat * SR))
        self.buf[i:i + len(wave_)] += gain * wave_[:len(self.buf) - i]

    def line(self, tokens, inst, gain, transpose=0, **kw):
        """Sequential notes: 'E5:1 r:0.5 A3+C4+E4:2'."""
        at = 0.0
        for tok in tokens.split():
            n, beats = tok.split(":"); beats = float(beats)
            if n != "r":
                for part in n.split("+"):
                    self.add(inst(hz(midi(part) + transpose), beats * self.beat * 0.95, **kw), at, gain)
            at += beats
        # every part spans the whole loop, so a miscounted bar can't drift
        assert abs(at - self.total_beats) < 1e-6, f"part lasts {at} beats, loop is {self.total_beats}"
        return at

    def hits(self, pattern, inst, gain, step, bars, bar_beats):
        """Drum grid per bar: 'x.x.' with one char per step (in beats)."""
        for b in range(bars):
            for k, c in enumerate(pattern):
                if c != ".":
                    self.add(inst(), b * bar_beats + k * step, gain * (1.0 if c == "x" else 0.6))

    def echo(self, delay_beats, feedback, mix):
        d = int(delay_beats * self.beat * SR)
        wet = np.zeros_like(self.buf)
        src = self.buf.copy()
        for k in range(1, 6):
            g = mix * feedback ** (k - 1)
            wet[d * k:] += g * src[:len(src) - d * k]
        self.buf += wet

    def render(self):
        loop = self.buf[:self.length].copy()
        tail = self.buf[self.length:]
        loop[:len(tail)] += tail[:len(loop)]       # wrap release tails: seamless loop
        # Match loudness across tracks (RMS), then soft-clip the peaks.
        loop *= TARGET_RMS / (np.sqrt(np.mean(loop ** 2)) + 1e-9)
        return 0.9 * np.tanh(loop / 0.9)

def chords_line(prog, beats, octave=3):
    return " ".join("+".join(n_name(m) for m in triad(c, octave)) + f":{beats}" for c in prog)

def n_name(m):
    inv = {v: k for k, v in NAMES.items() if len(k) == 1 or k.endswith("b")}
    names = ["C", "Db", "D", "Eb", "E", "F", "Gb", "G", "Ab", "A", "Bb", "B"]
    return f"{names[m % 12]}{m // 12 - 1}"

def arp_line(prog, pattern, step, octave=3):
    """pattern: indexes into [root, third, fifth, root+12, third+12, fifth+12]."""
    out = []
    for c in prog:
        r, t, f = triad(c, octave)
        pool = [r, t, f, r + 12, t + 12, f + 12]
        out += [f"{n_name(pool[i])}:{step}" for i in pattern]
    return " ".join(out)

def bass_line(prog, pattern, step, octave=2):
    out = []
    for c in prog:
        r = triad(c, octave)[0]
        out += [f"{n_name(r + (12 if p == 'o' else 7 if p == 'f' else 0))}:{step}" for p in pattern]
    return " ".join(out)

# ---------------------------------------------------------------- the tracks
def nest():
    """Candle-lit waltz: harpsichord arpeggios, soft lead, triangle bass."""
    prog = "Am F C E Am Dm E Am F G C Am Dm Am E E".split()
    tr = Track(92, 3, 16)
    tr.line(arp_line(prog, [0, 2, 3, 4, 5, 4], 0.5), pluck, 0.16)
    tr.line(bass_line(prog, ["r"], 3), tri, 0.30)
    tr.line("""E5:1 C5:0.5 D5:0.5 E5:1  F5:1.5 E5:0.5 C5:1  E5:1 G5:1 E5:1  D5:1 B4:1 G#4:1
               A4:1 C5:0.5 B4:0.5 A4:1  F5:1.5 E5:0.5 D5:1  B4:1 D5:1 G#4:1  A4:3
               C5:1 A4:0.5 C5:0.5 F5:1  D5:1.5 B4:0.5 G4:1  E5:1 D5:0.5 C5:0.5 G5:1  E5:2 r:1
               F5:1 E5:0.5 D5:0.5 A5:1  E5:1 C5:1 A4:1  B4:1 C5:0.5 B4:0.5 G#4:1  E4:2 r:1""",
            pulse, 0.13, duty=0.25)
    return tr

def title():
    """Title: organ and a heroic minor-key lead over a slow beat."""
    prog = "Cm Ab Eb G Cm Fm G G Ab Bb Eb Cm Fm G Cm G".split()
    tr = Track(100, 4, 16)
    tr.line(chords_line(prog, 4), organ, 0.10)
    tr.line(bass_line(prog, ["r", "f"], 2), tri, 0.30)
    tr.hits("x...s...", kick, 0.45, 0.5, 16, 4)
    tr.hits("....x...", snare, 0.22, 0.5, 16, 4)
    tr.hits("..x...x.", hat, 0.06, 0.5, 16, 4)
    tr.line("""G4:1 C5:1 Eb5:1.5 D5:0.5  C5:2 Ab4:2  Bb4:1 Eb5:1 G5:1.5 F5:0.5  D5:3 r:1
               G5:1 Eb5:1 C5:1 G5:1  Ab5:1.5 G5:0.5 F5:1 C5:1  B4:1 D5:1 G5:1 F5:1  D5:3 r:1
               Eb5:1 C5:1 Ab5:2  F5:1 D5:1 Bb5:2  G5:1.5 F5:0.5 Eb5:1 Bb4:1  C5:3 r:1
               Ab5:1 G5:1 F5:1 C5:1  B4:1 D5:1 F5:1 D5:1  Eb5:1 D5:1 C5:2  B4:2 r:2""",
            pulse, 0.14, duty=0.25)
    tr.echo(0.5, 0.3, 0.18)
    return tr

def backbeat():
    """Backbeat microgame backing: bass, keys and a shaker, no kick, snare or
    cymbal (the player plays those). 120 bpm, 24 bars = 48 s, played once.
    Bars 1-2 are a count-in: four hats per bar so the beat is clear."""
    prog = "Am F C G".split() * 6
    tr = Track(120, 4, 24)
    tr.line(chords_line(prog, 4, octave=4), organ, 0.06)
    tr.line(bass_line(prog, ["r", "r", "o", "r", "r", "f", "o", "r"], 0.5), tri, 0.32)
    tr.hits("x.x.x.x.", hat, 0.30, 0.5, 2, 4)                   # count-in
    for b in range(2, 24):
        for k, c in enumerate("xsxsxsxs"):
            tr.add(hat(), b * 4 + k * 0.5, 0.06 if c == "x" else 0.03)
    tr.line("r:8 " + arp_line(prog[2:], [0, 2, 4, 2, 3, 2, 4, 2], 0.5, octave=4), pluck, 0.07)
    return tr

# ---------------------------------------------------------------- 80s pop kit
# The five stages are 80s synth-pop: detuned saw basses and pads, FM electric
# piano, synth brass, drum machines with gated-reverb snares and handclaps.

def saw(f, n, detune=(1.0,)):
    return sum(2 * (phase(f * d, n) % 1.0) - 1 for d in detune) / len(detune)

def synth_bass(f, dur):
    """Plucky saw bass: the filter opens on the attack and closes fast."""
    n = int((dur + 0.04) * SR); t = np.arange(n) / SR
    w = saw(f, n, (0.996, 1.004))
    body = lowpass(w, 0.07) * 1.6 + lowpass(w, 0.35) * np.exp(-t / 0.04)
    return body * env(n, 0.003, 0.08, 0.7, 0.03, int(dur * SR))

def pad(f, dur):
    """Poly-synth pad: three detuned saws, soft attack, long release."""
    n = int((dur + 0.35) * SR)
    w = saw(f, n, (0.993, 1.0, 1.007))
    return lowpass(w, 0.10) * env(n, 0.09, 0.3, 0.75, 0.3, int(dur * SR))

def ep(f, dur):
    """FM electric piano: a bell-like tine over a soft body."""
    n = int((dur + 0.5) * SR); t = np.arange(n) / SR
    index = 1.6 * np.exp(-t / 0.25)
    body = np.sin(2 * np.pi * f * t + index * np.sin(2 * np.pi * f * t))
    tine = 0.25 * np.sin(2 * np.pi * f * 14 * t) * np.exp(-t / 0.03)
    return (body + tine) * np.exp(-t / 1.0) * env(n, 0.002, 0, 1, 0.2, int(dur * SR) + int(0.3 * SR))

def brass(f, dur):
    """Synth brass stab: saws with a filter swell."""
    n = int((dur + 0.1) * SR); t = np.arange(n) / SR
    w = saw(f, n, (0.995, 1.005))
    bright = lowpass(w, 0.32)
    dark = lowpass(w, 0.08)
    k = np.clip(t / 0.06, 0, 1) * np.exp(-t / 0.25)
    return (dark * (1 - k) + bright * k) * 1.3 * env(n, 0.01, 0.15, 0.7, 0.08, int(dur * SR))

def lead(f, dur):
    """Singing lead: saw plus square an octave down, vibrato."""
    n = int((dur + 0.12) * SR)
    ph = phase(f, n, vib=0.007, vib_rate=5.8, delay=0.18)
    w = (2 * (ph % 1.0) - 1) * 0.6 + np.where((ph / 2) % 1.0 < 0.5, 1.0, -1.0) * 0.3
    return lowpass(w, 0.22) * env(n, 0.012, 0.1, 0.8, 0.1, int(dur * SR))

def arp(f, dur):
    """Short sequencer blip for the arpeggiator."""
    n = int((dur + 0.05) * SR); t = np.arange(n) / SR
    w = saw(f, n, (0.997, 1.003))
    return lowpass(w, 0.18 + 0.2 * 0.0) * np.exp(-t / 0.09) * env(n, 0.002, 0, 1, 0.03, int(dur * SR))

def chime(f, dur):
    """Glassy FM bell for the crypt."""
    n = int((dur + 1.0) * SR); t = np.arange(n) / SR
    w = np.sin(2 * np.pi * f * t + 2.0 * np.exp(-t / 0.4) * np.sin(2 * np.pi * f * 3.5 * t))
    return w * np.exp(-t / 0.9)

def kick80(_f=0, _d=0):
    n = int(0.3 * SR); t = np.arange(n) / SR
    f = 48 + 140 * np.exp(-t / 0.025)
    click = highpass(RNG.uniform(-1, 1, n), 0.7) * np.exp(-t / 0.003) * 0.5
    return np.tanh(1.6 * np.sin(2 * np.pi * np.cumsum(f) / SR) * np.exp(-t / 0.12)) + click

def gated_snare(_f=0, _d=0):
    """The 80s snare: a crack, then a burst of 'room' cut off by a gate."""
    n = int(0.26 * SR); t = np.arange(n) / SR
    crack = (np.sin(2 * np.pi * 185 * t) * np.exp(-t / 0.025) * 0.6
             + highpass(RNG.uniform(-1, 1, n), 0.35) * np.exp(-t / 0.04))
    room = lowpass(RNG.uniform(-1, 1, n), 0.45)
    gate = np.clip(1 - (t - 0.17) / 0.03, 0, 1) * np.clip(t / 0.01, 0, 1)
    return crack + room * gate * 0.7

def clap(_f=0, _d=0):
    n = int(0.2 * SR); t = np.arange(n) / SR
    out = np.zeros(n)
    for k, at in enumerate((0.0, 0.011, 0.022)):
        s = int(at * SR)
        burst = highpass(RNG.uniform(-1, 1, n - s), 0.5) * np.exp(-np.arange(n - s) / SR / (0.008 if k < 2 else 0.06))
        out[s:] += burst
    return lowpass(out, 0.6)

def hat80(_f=0, _d=0):
    n = int(0.04 * SR); t = np.arange(n) / SR
    return highpass(RNG.uniform(-1, 1, n), 0.9) * np.exp(-t / 0.01)

def open_hat(_f=0, _d=0):
    n = int(0.25 * SR); t = np.arange(n) / SR
    return highpass(RNG.uniform(-1, 1, n), 0.9) * np.exp(-t / 0.08)

def syn_tom(f=140):
    n = int(0.35 * SR); t = np.arange(n) / SR
    fr = f * (1 + 0.9 * np.exp(-t / 0.06))
    return np.sin(2 * np.pi * np.cumsum(fr) / SR) * np.exp(-t / 0.2)

def fill(tr, bar, gain=0.35):
    """Classic descending synth-tom fill over the last beat of a bar."""
    for k, f in enumerate((220, 180, 145, 115)):
        tr.add(syn_tom(f), bar * 4 + 3 + k * 0.25, gain)

def melody(*phrases):
    return " ".join(phrases)

# ---------------------------------------------------------------- the stages
def nave():
    """Burning Nave: a synth-pop anthem in D minor, 124 bpm. Octave-jumping
    saw bass, poly pads, brass stabs, gated snare on 2 and 4, heroic lead."""
    prog = "Dm Bb F C Dm Bb F A Gm Bb F C Gm Bb A A".split()
    tr = Track(124, 4, 16)
    tr.line(chords_line(prog, 4, octave=4), pad, 0.096)
    tr.line(bass_line(prog, ["r", "o"] * 4, 0.5, octave=2), synth_bass, 0.132)
    stabs = []
    for c in prog:
        ch = "+".join(n_name(m) for m in triad(c, 4))
        stabs += ["r:1.5", f"{ch}:0.5", "r:1", f"{ch}:0.5", "r:0.5"]
    tr.line(" ".join(stabs), brass, 0.105)
    tr.hits("x.......x.......", kick80, 0.303, 0.25, 16, 4)
    tr.hits("....x.......x...", gated_snare, 0.33, 0.25, 16, 4)
    tr.hits("x.x.x.x.x.x.x.x.", hat80, 0.108, 0.25, 16, 4)
    for b in (7, 15):
        fill(tr, b)
    tr.add(crash(), 0, 0.08); tr.add(crash(), 32, 0.08)
    a = "A4:1 D5:1 F5:1.5 E5:0.5  D5:1 C5:1 D5:2  F5:1 A5:1 G5:1.5 F5:0.5  E5:2 C5:2"
    b = "A4:1 D5:1 F5:1.5 G5:0.5  A5:1 G5:1 F5:2  E5:1 F5:1 G5:1 A5:1  C#5:4"
    c = "Bb4:1 D5:1 G5:2  F5:1 D5:1 Bb4:2  A4:1 C5:1 F5:1.5 E5:0.5  E5:2 C5:2"
    d = "Bb4:1 D5:1 G5:1.5 A5:0.5  Bb5:1 A5:1 G5:2  E5:1 F5:1 G5:1 E5:1  A5:4"
    tr.line(melody(a, b, c, d), lead, 0.195)
    tr.echo(0.75, 0.3, 0.18)
    return tr

def catacombs():
    """Root Catacombs: dark new-wave in E minor, 132 bpm. Driving eighth-note
    bass, a chorused plucked riff, floor-tom beat, a cool distant lead."""
    prog = "Em C G D Em C B B Am C Em D Am C B B".split()
    tr = Track(132, 4, 16)
    tr.line(bass_line(prog, ["r"] * 8, 0.5, octave=2), synth_bass, 0.115)
    tr.line(arp_line(prog, [0, 2, 3, 2, 4, 2, 3, 1], 0.5, octave=4), pluck, 0.176, tau=0.2)
    tr.line(chords_line(prog, 4, octave=3), pad, 0.08)
    tr.hits("x.....x.x.......", kick80, 0.193, 0.25, 16, 4)
    tr.hits("....x.......x...", gated_snare, 0.286, 0.25, 16, 4)
    tr.hits("..x...x...x...x.", hat80, 0.09, 0.25, 16, 4)
    for b in range(16):                                   # rolling floor tom
        tr.add(syn_tom(90), b * 4 + 1.5, 0.18); tr.add(syn_tom(90), b * 4 + 3.5, 0.18)
    for b in (7, 15):
        fill(tr, b, 0.3)
    a = "B4:2 G4:1 E4:1  G4:2 A4:2  B4:1.5 D5:0.5 B4:1 A4:1  F#4:4"
    b = "B4:2 G4:1 E4:1  G4:2 C5:2  B4:2 A4:1 F#4:1  D#4:4"
    c = "A4:1 C5:1 E5:2  D5:1 C5:1 A4:2  B4:1 G4:1 E4:2  F#4:2 A4:2"
    d = "A4:1 C5:1 E5:1.5 F#5:0.5  G5:2 E5:2  F#5:2 D#5:1 B4:1  B4:4"
    tr.line(melody(a, b, c, d), lead, 0.215)
    tr.echo(0.5, 0.35, 0.2)
    return tr

def spires():
    """Bell Spires: bright italo-disco in A minor, 120 bpm. Four on the
    floor, offbeat octave bass, a sixteenth-note arpeggiator, claps, open
    hats, a soaring lead with echo and FM bells on top."""
    prog = "Am F C G Am F C E F G Em Am Dm F E E".split()
    tr = Track(120, 4, 16)
    tr.line(bass_line(prog, ["r", "o"] * 4, 0.5, octave=2), synth_bass, 0.106)
    tr.line(arp_line(prog, [0, 1, 2, 3, 4, 3, 2, 1] * 2, 0.25, octave=4), arp, 0.125)
    tr.line(chords_line(prog, 4, octave=4), pad, 0.08)
    tr.hits("x...x...x...x...", kick80, 0.212, 0.25, 16, 4)
    tr.hits("....x.......x...", clap, 0.286, 0.25, 16, 4)
    tr.hits("..x...x...x...x.", open_hat, 0.096, 0.25, 16, 4)
    tr.hits("x.x.x.x.x.x.x.x.", hat80, 0.072, 0.25, 16, 4)
    for b in (7, 15):
        fill(tr, b, 0.28)
    a = "E5:1.5 C5:0.5 A4:1 C5:1  F5:2 E5:1 C5:1  G5:1.5 E5:0.5 C5:1 E5:1  D5:4"
    b = "E5:1.5 C5:0.5 A4:1 C5:1  F5:2 A5:1 F5:1  E5:1 G5:1 C6:1.5 B5:0.5  G#5:4"
    c = "A5:1.5 G5:0.5 F5:1 A5:1  B5:1.5 A5:0.5 G5:2  E5:1 G5:1 B5:1 C6:1  A5:4"
    d = "D6:1.5 C6:0.5 A5:1 F5:1  A5:1.5 G5:0.5 F5:2  E5:1 G#5:1 B5:1 D6:1  E6:2 B5:2"
    tr.line(melody(a, b, c, d), lead, 0.225)
    tr.line(" ".join(f"r:3 {x}:1 r:3 {y}:1" for x, y in
            (("E6", "A6"), ("E6", "G6"), ("E6", "A6"), ("G#6", "B6"),
             ("A6", "C7"), ("G6", "E6"), ("A6", "F6"), ("G#6", "E6"))), chime, 0.075)
    tr.echo(0.75, 0.35, 0.2)
    return tr

def crypt():
    """Drowned Crypt: a misty 80s ballad in C major / A minor, 92 bpm, half-
    time. FM electric piano chords, a fretless-style bass, huge gated snare
    on beat 3, airy pad, glass-chime lead through a long echo, drips."""
    prog = "Am F C G Am F G G F G Em Am F G C E".split()
    tr = Track(92, 4, 16)
    eps = []
    for c in prog:
        ch = "+".join(n_name(m) for m in triad(c, 4))
        eps += [f"{ch}:1.5", f"{ch}:1", f"{ch}:1.5"]
    tr.line(" ".join(eps), ep, 0.096)
    tr.line(bass_line(prog, ["r", "r", "f", "r"], 1, octave=2), tri, 0.195)
    tr.line(chords_line(prog, 4, octave=3), pad, 0.064)
    tr.hits("x.....x.........", kick80, 0.248, 0.25, 16, 4)
    tr.hits("........x.......", gated_snare, 0.33, 0.25, 16, 4)
    tr.hits("x.x.x.x.x.x.x.x.", hat80, 0.054, 0.25, 16, 4)
    for b in (7, 15):
        fill(tr, b, 0.25)
    a = "E5:2 C5:1 A4:1  A4:2 C5:1 D5:1  E5:1.5 G5:0.5 E5:1 D5:1  D5:4"
    b = "E5:2 C5:1 A4:1  F5:2 E5:1 C5:1  D5:2 B4:1 G4:1  G4:4"
    c = "A4:1 C5:1 F5:2  G5:1 F5:1 D5:2  E5:1 G5:1 B5:2  A5:3 E5:1"
    d = "F5:1 A5:1 C6:2  B5:1 A5:1 G5:2  E5:1.5 G5:0.5 C6:2  B5:2 G#5:2"
    tr.line(melody(a, b, c, d), chime, 0.195)
    for beat in (6.5, 19.25, 27.75, 41.5, 50.25, 58.5):
        tr.add(drip(), beat, 0.06)
    tr.echo(0.75, 0.45, 0.3)
    return tr

def stage():
    """Concert Stage: 80s arena pop-rock in E, 140 bpm. Driving guitar and
    synth brass on I-V-vi-IV, gated drums with claps on 2 and 4, a big
    singalong lead, crashes on every phrase."""
    prog = "E B C#m A E B A A C#m A E B C#m A B B".split()
    tr = Track(140, 4, 16)
    roots = {"E": "E2", "B": "B2", "C#m": "C#3", "A": "A2"}
    chug = []
    for c in prog:
        r = midi(roots[c]); pc = f"{n_name(r)}+{n_name(r + 7)}+{n_name(r + 12)}"
        chug += [f"{pc}:0.5"] * 8
    tr.line(" ".join(chug), guitar, 0.078)
    tr.line(bass_line(prog, ["r"] * 8, 0.5, octave=2), synth_bass, 0.132)
    stabs = []
    for c in prog:
        ch = "+".join(n_name(m) for m in triad(c, 4))
        stabs += [f"{ch}:1.5", f"{ch}:1", "r:1.5"]
    tr.line(" ".join(stabs), brass, 0.117)
    tr.hits("x.....x.x.......", kick80, 0.303, 0.25, 16, 4)
    tr.hits("....x.......x...", gated_snare, 0.33, 0.25, 16, 4)
    tr.hits("....x.......x...", clap, 0.156, 0.25, 16, 4)
    tr.hits("x.x.x.x.x.x.x.x.", hat80, 0.126, 0.25, 16, 4)
    for b in (3, 7, 11, 15):
        fill(tr, b, 0.3)
    for b in range(0, 16, 4):
        tr.add(crash(), b * 4, 0.09)
    a = "G#4:1 B4:1 E5:1.5 D#5:0.5  D#5:2 B4:2  C#5:1 E5:1 G#5:1.5 F#5:0.5  E5:2 C#5:2"
    b = "G#4:1 B4:1 E5:1.5 F#5:0.5  G#5:2 F#5:1 E5:1  C#5:1 E5:1 A5:2  G#5:2 F#5:2"
    c = "E5:1 G#5:1 B5:2  A5:1 G#5:1 E5:2  F#5:1 A5:1 C#6:1.5 B5:0.5  A5:2 E5:2"
    d = "E5:1 G#5:1 B5:1.5 C#6:0.5  B5:1 A5:1 G#5:2  F#5:1 G#5:1 A5:1 F#5:1  D#5:4"
    tr.line(melody(a, b, c, d), lead, 0.254)
    tr.echo(0.5, 0.25, 0.12)
    return tr


TRACKS = {"title": title, "nest": nest, "nave": nave, "crypt": crypt, "stage": stage, "backbeat": backbeat,
          "catacombs": catacombs, "spires": spires}

def write_ogg(name, x):
    os.makedirs(OUT, exist_ok=True)
    with tempfile.TemporaryDirectory() as tmp:
        wav = os.path.join(tmp, name + ".wav")
        with wave.open(wav, "wb") as w:
            w.setnchannels(1); w.setsampwidth(2); w.setframerate(SR)
            w.writeframes((x * 32767).astype(np.int16).tobytes())
        subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", wav, "-c:a", "libvorbis",
                        "-q:a", "4", os.path.join(OUT, name + ".ogg")], check=True)

if __name__ == "__main__":
    for name in sys.argv[1:] or TRACKS:
        tr = TRACKS[name]()
        x = tr.render()
        write_ogg(name, x)
        print(f"{name}: {len(x) / SR:.1f} s loop, {os.path.getsize(os.path.join(OUT, name + '.ogg')) // 1024} KB")
