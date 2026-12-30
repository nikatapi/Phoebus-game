"""Sound effects, synthesized like the music (no samples).
Run: python3 tools/music/sfx.py    -> assets/sfx/<name>.wav (mono 32 kHz, 16-bit)

jump, flutter            Feebus leaving the ground, and his mid-air wing flap
stick, stick_hit         the drumstick swing (a quick swish) and the rim-shot crack when it connects
thunk                    the thunk of a stomp or a lasso hit
lasso                    rope whirring out and cracking at full reach
plane_whistle, plane_crash   the Concert Stage's falling planes
drum_solo, cheer         the stage finale: a 3-bar solo ending on a crash, the crowd
drum_kick, drum_snare, drum_cymbal   the three pads of the Backbeat microgame
pickup_cd, pickup_cartridge, pickup_controller, pickup_zodiac
                         rising in importance: a coin-like chime up to a bell chord
Short sounds stay WAV (Godot plays WAV with the lowest latency).
"""
import os, sys, wave
import numpy as np
sys.path.insert(0, os.path.dirname(__file__))
from compose import SR, hz, midi, lowpass, highpass, bell, RNG, kick, snare, hat, tom, crash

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

def stick():
    # swish: short, bright band of noise swelling then cut
    n = int(0.09 * SR)
    noise = highpass(lowpass(RNG.uniform(-1, 1, n), 0.5), 0.75)
    return noise * np.sin(np.linspace(0, np.pi, n)) ** 1.2 * 2.5

def stick_hit():
    # rim shot: a woody crack (two high partials) over a snare-like snap
    t = t_axis(0.16)
    wood = (np.sin(2 * np.pi * 1180 * t) + 0.6 * np.sin(2 * np.pi * 1730 * t)) * np.exp(-t / 0.018)
    snap = highpass(RNG.uniform(-1, 1, len(t)), 0.45) * np.exp(-t / 0.035)
    body = np.sin(2 * np.pi * 210 * t) * np.exp(-t / 0.05) * 0.6
    return wood + 0.8 * snap + body

def thunk():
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

def plane_whistle():
    """A falling whistle, high to low over the plane's 0.85 s dive."""
    n = int(0.85 * SR); t = np.arange(n) / SR
    f = 1500 * (1 - 0.6 * t / 0.85) * (1 + 0.01 * np.sin(2 * np.pi * 9 * t))
    w = np.sin(2 * np.pi * np.cumsum(f) / SR)
    return w * np.clip(t / 0.1, 0, 1) * (0.6 + 0.4 * t / 0.85)

def plane_crash():
    n = int(0.7 * SR); t = np.arange(n) / SR
    boom = lowpass(RNG.uniform(-1, 1, n), 0.08) * np.exp(-t / 0.18) * 4
    thud = np.zeros(n); k = kick(); thud[:len(k)] = k
    rattle = highpass(RNG.uniform(-1, 1, n), 0.5) * np.exp(-t / 0.06) * 0.5
    return boom + thud + rattle

# Drum solo: 150 bpm sixteenths. K kick, S snare, s ghost snare, h hat,
# 1 2 3 toms high to floor, C crash. One string per bar; the game's
# drummer animation runs at the same sixteenth rate (DrumFinale.STEP).
SOLO_BPM = 150
SOLO = ["K.h.S.hKK.h.S.hs",
        "K.hSs.SKK.SsS.SS",
        "SSSSSSSS11223333",
        "C..............."]

def drum_solo():
    step = 60 / SOLO_BPM / 4
    n = int((len(SOLO) * 16 * step + 1.0) * SR)
    out = np.zeros(n)
    sounds = {"K": (kick, 1.0), "S": (snare, 0.8), "s": (snare, 0.35), "h": (hat, 0.4),
              "1": (lambda: tom(210), 0.9), "2": (lambda: tom(160), 0.9), "3": (lambda: tom(110), 1.0),
              "C": (crash, 0.9)}
    for b, bar in enumerate(SOLO):
        for k, c in enumerate(bar):
            if c == ".":
                continue
            fn, g = sounds[c]
            at = int((b * 16 + k) * step * SR)
            if b == 2 and c == "S":
                g *= 0.4 + 0.6 * k / 8                    # crescendo snare roll
            w = fn(); out[at:at + len(w)] += g * w[:n - at]
            if c == "C":
                kk = kick(); out[at:at + len(kk)] += kk
    return out

def drum_kick():
    return kick()

def drum_snare():
    return snare()

def drum_cymbal():
    n = int(0.45 * SR); t = np.arange(n) / SR
    return highpass(RNG.uniform(-1, 1, n), 0.65) * np.exp(-t / 0.15)

def cheer():
    """Crowd roar: band-limited noise swelling, with whoops on top."""
    n = int(2.2 * SR); t = np.arange(n) / SR
    roar = highpass(lowpass(RNG.uniform(-1, 1, n), 0.18), 0.2) * np.clip(t / 0.25, 0, 1) * np.exp(-np.maximum(t - 1.2, 0) / 0.4)
    out = roar * 2.5
    rnd = np.random.default_rng(5)
    for _ in range(6):
        s = int(rnd.uniform(0.1, 1.2) * SR); m = int(0.35 * SR); tt = np.arange(m) / SR
        f = rnd.uniform(500, 800) * (1 + 0.5 * np.sin(np.pi * tt / 0.35))
        whoop = np.sin(2 * np.pi * np.cumsum(f) / SR) * np.sin(np.pi * tt / 0.35) * 0.25
        out[s:s + m] += whoop[:n - s]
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

def door_locked():
    """Two dull iron clunks: a locked door rattled against its bands."""
    def clunk():
        n = int(0.09 * SR); t = np.arange(n) / SR
        body = np.sin(2 * np.pi * 95 * t) * np.exp(-t / 0.03)
        click = lowpass(RNG.uniform(-1, 1, n), 0.25) * np.exp(-t / 0.012)
        return body + 0.6 * click
    return seq([clunk(), clunk()], 0.11)

def skull_bonk():
    """A hollow skull knocking into stone."""
    n = int(0.16 * SR); t = np.arange(n) / SR
    return (np.sin(2 * np.pi * 420 * t) + 0.5 * np.sin(2 * np.pi * 1130 * t)) * np.exp(-t / 0.035) \
        + 0.4 * lowpass(RNG.uniform(-1, 1, n), 0.3) * np.exp(-t / 0.01)

def root_rumble():
    """Soil churning: low filtered noise with a tremble."""
    n = int(0.5 * SR); t = np.arange(n) / SR
    x = lowpass(RNG.uniform(-1, 1, n), 0.03) * 8
    return x * (0.6 + 0.4 * np.sin(2 * np.pi * 24 * t)) * np.clip(t / 0.05, 0, 1) * np.exp(-np.maximum(t - 0.35, 0) / 0.06)

def bone_crack():
    """Dry bone splintering: a few sharp clicks."""
    out = np.zeros(int(0.22 * SR))
    for k, at in enumerate((0.0, 0.035, 0.09, 0.12)):
        n = int(0.03 * SR); t = np.arange(n) / SR
        c = highpass(RNG.uniform(-1, 1, n), 0.5) * np.exp(-t / (0.004 + 0.002 * k))
        s = int(at * SR); out[s:s + n] += c
    return out

def crow_caw():
    """A harsh caw: a buzzing falling tone, twice."""
    def caw(f0):
        n = int(0.16 * SR); t = np.arange(n) / SR
        f = f0 * (1 - 0.35 * t / 0.16)
        ph = 2 * np.pi * np.cumsum(f) / SR
        buzz = np.sign(np.sin(ph)) * 0.6 + np.sin(ph * 2.01) * 0.4
        return lowpass(buzz, 0.35) * np.sin(np.pi * t / 0.16)
    return seq([caw(900), caw(820)], 0.2)

def bell_clang():
    """A small cracked bell landing: a bright inharmonic ring."""
    f = 880
    return sum(bell(f * r, 0.5)[:int(0.5 * SR)] * g for r, g in ((1, 1), (2.76, 0.5), (5.4, 0.25)))

def bell_ding():
    """Bell Bounce: a clean high ding."""
    return bell(hz(midi("A5")), 0.6)[:int(0.6 * SR)]

def wind_gust():
    """A whistle rising as a gust builds."""
    n = int(0.9 * SR); t = np.arange(n) / SR
    whoosh = lowpass(highpass(RNG.uniform(-1, 1, n), 0.08), 0.15) * 4 * (t / 0.9) ** 1.5
    f = 500 + 500 * t / 0.9
    whistle = np.sin(2 * np.pi * np.cumsum(f) / SR) * 0.15 * (t / 0.9)
    return (whoosh + whistle) * np.clip((0.9 - t) / 0.05, 0, 1)

def level_clear():
    """Rikse Lasso! A whip crack, then a galloping cowboy fanfare in G
    (pulse brass over a twangy low string) ending on a held chord."""
    crack = highpass(RNG.uniform(-1, 1, int(0.05 * SR)), 0.6) * np.exp(-t_axis(0.05) / 0.006) * 1.4
    tune = [("D5", 0.12), ("D5", 0.12), ("G5", 0.12), ("B5", 0.24), ("A5", 0.12), ("B5", 0.12), ("D6", 0.7)]
    lead = np.zeros(int(1.9 * SR))
    at = 0.12
    for n, d in tune:
        x = note(midi(n), d + 0.05, duty=0.25, decay=0.35 if d > 0.5 else 0.1)
        s = int(at * SR); lead[s:s + len(x)] += x[:len(lead) - s]
        at += d
    bass = np.zeros_like(lead)
    for k, n in enumerate(("G2", "D3", "G2", "D3", "G2")):
        x = note(midi(n), 0.2, duty=0.5, decay=0.08) * 0.6
        s = int((0.12 + k * 0.24) * SR); bass[s:s + len(x)] += x[:len(bass) - s]
    chord = sum(bell(hz(midi(n)), 0.9)[:int(0.9 * SR)] for n in ("G4", "B4", "D5"))
    out = lead * 0.7 + bass
    s = int((at - 0.7) * SR); out[s:s + len(chord)] += 0.5 * chord[:len(out) - s]
    out[:len(crack)] += crack
    return fade(out, 0.1)

# ---------------------------------------------------------------- zodiac powers
def pound_dive():
    # Taurus: a falling whoosh that drops in pitch
    n = int(0.22 * SR)
    noise = lowpass(RNG.uniform(-1, 1, n), np.linspace(0.35, 0.08, n).mean())
    return noise * np.linspace(0.3, 1.0, n) ** 2 * 2.0 + sweep_square(420, 140, 0.22, 0.5) * 0.25

def pound_land():
    # a heavy boom and a rumble of grit
    t = t_axis(0.45)
    f = 90 * np.exp(-t / 0.08) + 38
    boom = np.sin(2 * np.pi * np.cumsum(f) / SR) * np.exp(-t / 0.16)
    grit = lowpass(RNG.uniform(-1, 1, len(t)), 0.08) * np.exp(-t / 0.12) * 2.5
    return boom + grit

def frost_pour():
    # a short glassy splash: bright noise with a falling sparkle
    t = t_axis(0.25)
    splash = highpass(RNG.uniform(-1, 1, len(t)), 0.5) * np.exp(-t / 0.06)
    sparkle = np.sin(2 * np.pi * (2600 - 1400 * t / 0.25) * t) * np.exp(-t / 0.1) * 0.4
    return splash + sparkle

def ice_form():
    # crystals locking: three quick high glass pings
    return seq([bell(hz(midi(n)), 0.25)[:int(0.25 * SR)] for n in ("E6", "B6", "E7")], 0.04)

def ice_break():
    t = t_axis(0.3)
    shards = highpass(RNG.uniform(-1, 1, len(t)), 0.6) * np.exp(-t / 0.05)
    tink = sum(np.sin(2 * np.pi * f * t) * np.exp(-t / d) for f, d in ((3100, 0.04), (4300, 0.03), (2400, 0.06)))
    return shards + 0.4 * tink

def shell_up():
    # Cancer: a hollow rising "whomp" like a shell closing round him
    t = t_axis(0.28)
    f = 180 + 260 * (t / 0.28)
    body = np.sin(2 * np.pi * np.cumsum(f) / SR) * np.sin(np.pi * t / 0.28)
    return body + 0.3 * np.sin(2 * np.pi * 2 * np.cumsum(f) / SR) * np.sin(np.pi * t / 0.28)

def shell_block():
    # a hard clack on the shell
    t = t_axis(0.2)
    clack = (np.sin(2 * np.pi * 820 * t) + 0.7 * np.sin(2 * np.pi * 1340 * t)) * np.exp(-t / 0.025)
    knock = np.sin(2 * np.pi * 260 * t) * np.exp(-t / 0.06)
    return clack + knock + 0.5 * highpass(RNG.uniform(-1, 1, len(t)), 0.5) * np.exp(-t / 0.015)

# name: (generator, loudness). Frequent sounds sit lower so they never tire.
SOUNDS = {
    "jump": (jump, 0.26), "flutter": (flutter, 0.45),
    "stick": (stick, 0.38), "stick_hit": (stick_hit, 0.70), "thunk": (thunk, 0.70), "lasso": (lasso, 0.45),
    "plane_whistle": (plane_whistle, 0.30), "plane_crash": (plane_crash, 0.70),
    "drum_solo": (drum_solo, 0.85), "cheer": (cheer, 0.55),
    "drum_kick": (drum_kick, 0.75), "drum_snare": (drum_snare, 0.6), "drum_cymbal": (drum_cymbal, 0.4),
    "pickup_cd": (pickup_cd, 0.40), "pickup_cartridge": (pickup_cartridge, 0.55),
    "pickup_controller": (pickup_controller, 0.55), "pickup_zodiac": (pickup_zodiac, 0.60),
    "door_locked": (door_locked, 0.55),
    "skull_bonk": (skull_bonk, 0.5), "root_rumble": (root_rumble, 0.5), "bone_crack": (bone_crack, 0.45),
    "crow_caw": (crow_caw, 0.45), "bell_clang": (bell_clang, 0.4), "bell_ding": (bell_ding, 0.5),
    "wind_gust": (wind_gust, 0.4),
    "level_clear": (level_clear, 0.5),
    "pound_dive": (pound_dive, 0.45), "pound_land": (pound_land, 0.8),
    "frost_pour": (frost_pour, 0.4), "ice_form": (ice_form, 0.35), "ice_break": (ice_break, 0.4),
    "shell_up": (shell_up, 0.45), "shell_block": (shell_block, 0.6),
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
