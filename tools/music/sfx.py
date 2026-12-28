"""Sound effects, synthesized like the music (no samples).
Run: python3 tools/music/sfx.py    -> assets/sfx/<name>.wav (mono 32 kHz, 16-bit)

jump, flutter            Feebus leaving the ground, and his mid-air wing flap
headbutt, headbutt_hit   the swing (whoosh) and the thunk when it connects
lasso                    rope whirring out and cracking at full reach
pickup_cd, pickup_cartridge, pickup_controller, pickup_zodiac
                         rising in importance: a coin-like chime up to a bell chord
Short sounds stay WAV (Godot plays WAV with the lowest latency).
"""
import os, sys, wave
import numpy as np
sys.path.insert(0, os.path.dirname(__file__))
from compose import SR, hz, midi, lowpass, highpass, bell, RNG

OUT = os.path.join(os.path.dirname(__file__), "..", "..", "assets", "sfx")

def t_axis(dur):
    return np.arange(int(dur * SR)) / SR

def sweep_square(f0, f1, dur, duty=0.25, curve=2.0):
    t = t_axis(dur)
    f = f0 + (f1 - f0) * (t / dur) ** (1 / curve)
    ph = np.cumsum(f) / SR % 1.0
    return np.where(ph < duty, 1.0, -1.0)

def note(m, dur, duty=0.25, decay=0.12):
    t = t_axis(dur)
    ph = hz(m) * t % 1.0
    return np.where(ph < duty, 1.0, -1.0) * np.exp(-t / decay)

def seq(parts, gap):
    """Notes laid end to end, each starting `gap` seconds after the last."""
    total = gap * (len(parts) - 1) + max(len(p) for p in parts) / SR
    out = np.zeros(int(total * SR) + 1)
    for i, p in enumerate(parts):
        s = int(i * gap * SR); out[s:s + len(p)] += p
    return out

def fade(x, out_s=0.02, in_s=0.003):
    """Short fade-in (square waves start at full level and would click) and fade-out."""
    x = x.copy()
    n = int(in_s * SR); x[:n] *= np.linspace(0, 1, n)
    n = int(out_s * SR); x[-n:] *= np.linspace(1, 0, n)
    return x

def jump():
    t = t_axis(0.14)
    return sweep_square(260, 620, 0.14) * np.exp(-t / 0.07)

def flutter():
    # two soft wing flaps (filtered noise) over a short upward chirp
    flap = lambda: lowpass(RNG.uniform(-1, 1, int(0.06 * SR)), 0.12) * np.hanning(int(0.06 * SR)) * 3.0
    t = t_axis(0.12)
    chirp = 0.35 * sweep_square(520, 780, 0.12, duty=0.5) * np.exp(-t / 0.05)
    return seq([flap(), flap(), chirp], 0.06)

def headbutt():
    # whoosh: band-limited noise swelling then falling
    n = int(0.14 * SR)
    noise = highpass(lowpass(RNG.uniform(-1, 1, n), 0.25), 0.6)
    return noise * np.sin(np.linspace(0, np.pi, n)) ** 1.5 * 2.5

def headbutt_hit():
    t = t_axis(0.18)
    f = 55 + 140 * np.exp(-t / 0.025)
    thunk = np.sin(2 * np.pi * np.cumsum(f) / SR) * np.exp(-t / 0.06)
    click = highpass(RNG.uniform(-1, 1, len(t)), 0.5) * np.exp(-t / 0.008)
    crunch = lowpass(RNG.uniform(-1, 1, len(t)), 0.3) * np.exp(-t / 0.03) * 0.5
    return thunk + 0.6 * click + crunch

def lasso():
    """Rope whirring out, then the crack at full reach."""
    n = int(0.2 * SR); t = np.arange(n) / SR
    whirr = highpass(lowpass(RNG.uniform(-1, 1, n), 0.35), 0.5) * np.sin(np.linspace(0, np.pi, n)) ** 2
    whirr *= 1 + 0.6 * np.sin(2 * np.pi * 28 * t)          # rope spinning
    crack_at = int(0.13 * SR)
    m = n - crack_at; tc = np.arange(m) / SR
    crack = highpass(RNG.uniform(-1, 1, m), 0.8) * np.exp(-tc / 0.012) * 3.0
    out = 1.4 * whirr; out[crack_at:] += crack
    return out

def pickup_cd():
    return seq([note(midi("B5"), 0.08, decay=0.05), note(midi("E6"), 0.28, decay=0.11)], 0.06)

def pickup_cartridge():
    ms = [midi(n) for n in ("C5", "E5", "G5", "C6")]
    parts = [note(m, 0.09, duty=0.5, decay=0.08) for m in ms[:-1]] + [note(ms[-1], 0.45, duty=0.5, decay=0.25)]
    return seq(parts, 0.07)

def pickup_controller():
    ms = [midi(n) for n in ("G4", "C5", "E5", "G5", "C6", "E6")]
    run = seq([note(m, 0.08, duty=0.125, decay=0.06) for m in ms], 0.045)
    t = t_axis(0.5)
    swell = 0.5 * sweep_square(hz(midi("C5")), hz(midi("C6")), 0.5, duty=0.5) * np.exp(-t / 0.2)
    out = np.zeros(max(len(run), len(swell)))
    out[:len(run)] += run; out[:len(swell)] += swell
    return out

def pickup_zodiac():
    chord = sum(bell(hz(midi(n)), 0.8)[:int(1.1 * SR)] for n in ("E5", "G#5", "B5", "E6"))
    sparkle = seq([note(midi(n), 0.06, duty=0.125, decay=0.03) for n in ("E7", "B6", "G#6", "E7", "B7")], 0.05)
    out = chord.copy(); out[:len(sparkle)] += 0.5 * sparkle
    return out

# name: (generator, loudness). Frequent sounds sit lower so they never tire.
SOUNDS = {
    "jump": (jump, 0.26), "flutter": (flutter, 0.45),
    "headbutt": (headbutt, 0.40), "headbutt_hit": (headbutt_hit, 0.70), "lasso": (lasso, 0.45),
    "pickup_cd": (pickup_cd, 0.40), "pickup_cartridge": (pickup_cartridge, 0.55),
    "pickup_controller": (pickup_controller, 0.55), "pickup_zodiac": (pickup_zodiac, 0.60),
}

if __name__ == "__main__":
    os.makedirs(OUT, exist_ok=True)
    for name, (gen, level) in SOUNDS.items():
        x = gen()
        x = fade(x / (np.max(np.abs(x)) + 1e-9) * level)
        with wave.open(os.path.join(OUT, name + ".wav"), "wb") as w:
            w.setnchannels(1); w.setsampwidth(2); w.setframerate(SR)
            w.writeframes((x * 32767).astype(np.int16).tobytes())
        print(f"{name}: {len(x) / SR:.2f} s")
