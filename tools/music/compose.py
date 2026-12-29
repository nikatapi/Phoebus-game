"""Original chiptune-style music for Feebus Carderinius, written as notes and
rendered with a tiny synth. Run: python3 tools/music/compose.py [track ...]
Writes assets/music/<track>.ogg (mono 32 kHz Vorbis), each a seamless loop.

Tracks: title (C minor, heroic-gothic), nest (A minor waltz, harpsichord),
nave (D minor, driving organ and drums), crypt (E minor, slow, echoing bells),
stage (E minor rock: overdriven power chords, pulse lead, rock beat),
backbeat (the Backbeat microgame's backing: no drums, the player adds them).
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

def nave():
    """Burning Nave: organ chords, driving bass, drums, bright lead."""
    prog = "Dm Bb C A Dm Bb Gm A Dm F C Dm Bb C A A".split()
    tr = Track(132, 4, 16)
    tr.line(chords_line(prog, 4), organ, 0.09)
    tr.line(bass_line(prog, ["r", "r", "o", "r", "r", "r", "o", "f"], 0.5), tri, 0.30)
    tr.hits("x.s.xxs.", kick, 0.55, 0.5, 16, 4)
    tr.hits("..x...x.", snare, 0.30, 0.5, 16, 4)
    tr.hits("xxxxxxxx", hat, 0.07, 0.5, 16, 4)
    tr.line("""D5:1 F5:1 A5:1.5 G5:0.5  F5:1 D5:1 Bb4:2  C5:1 E5:1 G5:1.5 F5:0.5  E5:2 C#5:1 A4:1
               D5:0.5 E5:0.5 F5:1 A5:1 D6:1  C6:1 Bb5:1 F5:2  G5:1 Bb5:1 D5:1 G5:1  A5:1.5 G5:0.5 F5:1 E5:1
               D5:2 A4:1 D5:1  C5:1 F5:1 A5:2  G5:1 E5:1 C5:1 E5:1  F5:2 D5:2
               F5:1 Bb5:1 D6:1.5 C6:0.5  Bb5:1 A5:1 G5:2  A5:1 E5:1 C#5:1 E5:1  A5:3 r:1""",
            pulse, 0.14, duty=0.5)
    return tr

def crypt():
    """Drowned Crypt: slow plucked arpeggios and bells through a long echo, drips."""
    prog = "Em C Am B Em G C B Am Em C B Am C B B".split()
    tr = Track(76, 4, 16)
    tr.line(arp_line(prog, [0, 1, 2, 3, 4, 3, 2, 1], 0.5), pluck, 0.12, tau=0.45)
    tr.line(bass_line(prog, ["r"], 4), tri, 0.28)
    tr.line("""B4:2 G4:2  E5:3 r:1  C5:2 A4:2  D#5:3 r:1
               B4:1 E5:1 G5:2  F#5:1 D5:1 B4:2  E5:2 G5:2  F#5:3 r:1
               A5:2 E5:2  G5:1 F#5:1 E5:2  G5:2 E5:1 C5:1  B4:3 r:1
               C5:2 E5:2  G5:1 E5:1 C5:2  D#5:2 F#5:2  B4:4""", bell, 0.16)
    for beat in (6.5, 19.25, 27.75, 41.5, 50.25, 58.5):
        tr.add(drip(), beat, 0.10)
    tr.echo(0.75, 0.45, 0.35)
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

def stage():
    """Concert Stage: palm-muted power chords, a pulse-lead hook, a rock beat."""
    prog = "Em Em C D Em Em C B Em Em C D Am C B B".split()
    roots = {"Em": "E2", "C": "C3", "D": "D3", "B": "B2", "Am": "A2"}
    tr = Track(150, 4, 16)
    chug = []
    for c in prog:
        r = midi(roots[c]); pc = f"{n_name(r)}+{n_name(r + 7)}+{n_name(r + 12)}"
        chug += [f"{pc}:0.5"] * 6 + [f"{pc}:1"]
    tr.line(" ".join(chug), guitar, 0.11)
    tr.line(bass_line(prog, ["r", "r", "r", "r", "r", "r", "o", "r"], 0.5, octave=1), tri, 0.30)
    tr.hits("x...x.x.", kick, 0.60, 0.5, 16, 4)
    tr.hits("..x...x.", snare, 0.40, 0.5, 16, 4)
    tr.hits("xsxsxsxs", hat, 0.09, 0.5, 16, 4)
    for b in range(0, 16, 4):
        tr.add(crash(), b * 4, 0.10)
    tr.line("""E5:1.5 G5:0.5 A5:1 B5:1  B5:1 A5:1 G5:2  E5:1 G5:1 C6:1.5 B5:0.5  A5:2 F#5:2
               E5:1.5 G5:0.5 A5:1 B5:1  D6:1 B5:1 G5:2  C6:1 B5:1 A5:1 G5:1  F#5:2 D#5:2
               E5:1 E5:0.5 G5:0.5 B5:1 E6:1  D6:1 B5:1 G5:2  C6:1.5 B5:0.5 A5:1 G5:1  A5:1 B5:1 D6:2
               C6:1 A5:1 E5:1 A5:1  E6:1 D6:1 C6:2  B5:1 A5:1 G5:1 F#5:1  D#5:2 B4:2""",
            pulse, 0.12, duty=0.25)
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

def xylo(f, dur):
    """Bone xylophone: a hard, short, hollow knock with a woody overtone."""
    n = int(min(dur, 0.6) * SR); t = np.arange(n) / SR
    body = np.sin(2 * np.pi * f * t) + 0.35 * np.sin(2 * np.pi * f * 3.98 * t) * np.exp(-t / 0.02)
    return body * np.exp(-t / 0.09) * np.clip(t / 0.002, 0, 1)

def wind_noise(seconds, seed):
    """A gust of filtered noise swelling and dying, for the Spires."""
    n = int(seconds * SR); t = np.arange(n) / SR
    rnd = np.random.default_rng(seed)
    x = lowpass(highpass(rnd.uniform(-1, 1, n), 0.05), 0.08)
    swell = np.sin(np.pi * t / seconds) ** 2
    return x * swell * 6.0

def catacombs():
    """Root Catacombs: a slow bone-xylophone dirge in E Phrygian over a
    droning bass and a tom heartbeat, with a hollow lead."""
    prog = "Em F Em Dm Em F G Em Am F Em Dm F G F Em".split()
    tr = Track(84, 4, 16)
    tr.line(arp_line(prog, [0, 2, 1, 2, 3, 2, 1, 2], 0.5, octave=4), xylo, 0.20)
    tr.line(bass_line(prog, ["r", "f"], 2, octave=1), tri, 0.34)
    for b in range(16):                                    # heartbeat: thump-thump, rest
        tr.add(tom(70), b * 4, 0.40); tr.add(tom(64), b * 4 + 0.5, 0.28)
    tr.hits("....x...", hat, 0.04, 0.5, 16, 4)
    tr.line("""E4:3 F4:1  G4:2 F4:2  E4:4  r:4
               B4:2 A4:1 G4:1  F4:2 E4:2  D4:3 E4:1  F4:4
               A4:2 C5:2  B4:1 A4:1 G4:2  F4:2 G4:2  A4:4
               G4:2 F4:2  E4:1 F4:1 G4:2  F4:2 D4:2  E4:4""", organ, 0.07)
    tr.echo(0.5, 0.35, 0.22)
    return tr

def spires():
    """Bell Spires: a brisk waltz of peals over an organ pad, a running
    pulse bass and gusts of wind."""
    prog = "D Bm G A D F#m G A Bm G D A G A D D".split()
    tr = Track(120, 3, 16)
    tr.line(chords_line(prog, 3, octave=4), organ, 0.06)
    tr.line(bass_line(prog, ["r", "f", "o"], 1, octave=2), pulse, 0.12, duty=0.5)
    tr.line(arp_line(prog, [3, 4, 5, 4, 3, 2], 0.5, octave=4), bell, 0.08)
    tr.line("""A5:2 F#5:1  D6:2 A5:1  B5:1.5 A5:0.5 G5:1  A5:3
               F#5:2 E5:1  D5:1 F#5:1 A5:1  B5:2 G5:1  E5:3
               F#5:1 G5:1 A5:1  B5:2 D6:1  A5:1.5 G5:0.5 F#5:1  E5:3
               G5:2 B5:1  A5:2 E5:1  F#5:1 E5:1 D5:1  D5:3""", pulse, 0.11, duty=0.25)
    for k, beat in enumerate((4, 17, 29, 40)):
        tr.add(wind_noise(3.0, k), beat, 0.06)
    tr.echo(1.0, 0.3, 0.2)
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
