"""Writes the game's sound effects into Sounds/. Needs numpy; plays nothing.

    python3 raw/sounds/make_sounds.py [OUT]

The landing is low noise under one smooth swell, three takes each for a soft,
a normal and a hard landing. The jump is two swells of low noise, a small one
and then the push, four takes. The menu has a tick and two rising notes. All
are generated here, so none needs a credit. The seeds are fixed, so a run writes
the same takes again.
"""
import sys, wave
from pathlib import Path
import numpy as np

SR = 48000  # the engine's mix rate (project.godot), so nothing is resampled
# Loudness is BS.1770 K weighted over the loudest 200 ms, except the jump's
LAND_DB, TICK_DB, START_DB = -21.5, -25.0, -23.0
# The landing speed each group of takes is made for; ship.gd picks the group
IMPACTS = {"soft": 4.3, "normal": 9.0, "hard": 13.0}
# ship.gd plays a 9.0 landing at this volume, so its file is that much louder
NORMAL_VOLUME = 9.0 / 12.0
# The jump against a 9.0 landing, both A weighted: by the K weighting the two
# would not sound this far apart, their noise sitting so low
JUMP_UNDER_LANDING_DB = 4.0
JUMP_TAKES = 4

def T(sec): return np.arange(int(sec * SR)) / SR

def fade(x, out=0.02, inn=0.0005):
    x = x.copy(); n = int(out * SR); x[-n:] *= np.cos(np.linspace(0, np.pi / 2, n)) ** 2
    m = max(1, int(inn * SR)); x[:m] *= np.linspace(0, 1, m); return x

def band(x, lo, hi, order):
    """zero-phase Butterworth-shaped filter in the frequency domain, padded so nothing wraps"""
    p = np.concatenate([x, np.zeros(SR // 4)]); X = np.fft.rfft(p); f = np.fft.rfftfreq(len(p), 1 / SR) + 1e-9
    X *= 1 / np.sqrt(1 + (lo / f) ** (2 * order)) / np.sqrt(1 + (f / hi) ** (2 * order))
    return np.fft.irfft(X, len(p))[:len(x)]

def kweight(x):
    n = len(x) + SR // 4; X = np.fft.rfft(x, n); z = np.exp(-2j * np.pi * np.fft.rfftfreq(n, 1 / SR) / SR)
    shelf = (1.53512485958697 - 2.69169618940638 * z + 1.19839281085285 * z**2) / (1 - 1.69065929318241 * z + .73248077421585 * z**2)
    high_pass = (1 - 2 * z + z**2) / (1 - 1.99004745483398 * z + .99007225036621 * z**2)
    return np.fft.irfft(X * shelf * high_pass, n)

def loudness(x):
    e = np.cumsum(np.concatenate([[0], kweight(np.concatenate([x, np.zeros(SR // 5)])) ** 2])); w = SR // 5
    return 10 * np.log10((e[w:] - e[:-w]).max() / w + 1e-12)

def at(x, db): return x * 10 ** ((db - loudness(x)) / 20)

def swell(rng, s):
    """one take; s is the landing's strength, 0 to 1"""
    pad = int(.15 * SR); t = T(.36 + .08 * s); x = band(rng.standard_normal(len(t) + 2 * pad), 36, 95, 4)
    up = .008; env = np.where(t < up, .5 - .5 * np.cos(np.pi * np.clip(t / up, 0, 1)), np.exp(-np.maximum(t - up, 0) / (.046 + .018 * s)))
    # Filtered with room before the start, so nothing is cut off there
    y = band(x * np.concatenate([np.zeros(pad), env, np.zeros(pad)]), 36 * .8, 130, 4)
    y = y[pad - int(.002 * SR):pad + len(t)]; n = int(.008 * SR); y[:n] *= .5 - .5 * np.cos(np.linspace(0, np.pi, n))
    return fade(y / abs(y).max(), .10)

def note_like(x):
    """how much a sound is like a held note: its best match with itself one or more periods later, 0 to 1"""
    h = kweight(np.concatenate([np.zeros(SR // 20), x, np.zeros(SR // 5)])); w = int(.12 * SR); e = np.cumsum(h ** 2); i = int(np.argmax(e[w:] - e[:-w])); y = h[i:i + w][::4]; r = []
    for lag in range(12, 300): a, b = y[:-lag], y[lag:]; r.append((a * b).sum() / np.sqrt((a ** 2).sum() * (b ** 2).sum() + 1e-12))
    r = np.array(r); return float(r[int(np.argmax(r < 0)):].max())

def unevenness(x):
    """how far the loudness climbs again after its peak: a second bump reads as a stutter"""
    w = int(.016 * SR); e = np.sqrt(np.convolve(x ** 2, np.hanning(w) / np.hanning(w).sum(), "same")); p = int(e.argmax()); tail = e[p:] / e[p]
    return float((tail - np.minimum.accumulate(tail)).max()) + .02 * p / SR * 1000 / 10

def landing(impact, take):
    """noise differs each time, so make many and keep the smoothest, least note-like one"""
    s = float(np.clip((impact - 2.5) / 11.5, 0, 1))
    tries = [swell(np.random.default_rng(11000 + 1000 * take + k), s) for k in range(150)]
    return min(tries, key=lambda x: note_like(x) + 1.2 * unevenness(x) + .1 * max(0, abs(x).max() / 10 ** (loudness(x) / 20) - 4.5))

def aweight(x):
    n = len(x) + SR // 4; X = np.fft.rfft(x, n); f = np.fft.rfftfreq(n, 1 / SR)
    gain = 1.2589 * 12194 ** 2 * f ** 4 / ((f ** 2 + 20.6 ** 2) * np.sqrt((f ** 2 + 107.7 ** 2) * (f ** 2 + 737.9 ** 2)) * (f ** 2 + 12194 ** 2))
    return np.fft.irfft(X * gain, n)[:len(x)]

def heard(x):
    """loudest 200 ms, A weighted, in dB"""
    e = np.cumsum(np.concatenate([[0], aweight(np.concatenate([x, np.zeros(SR // 5)])) ** 2])); w = SR // 5
    return 10 * np.log10((e[w:] - e[:-w]).max() / w + 1e-12)

def envelope(x):
    n = len(x); h = np.zeros(n); h[0] = 1; h[1:(n + 1) // 2] = 2
    if n % 2 == 0: h[n // 2] = 1
    return abs(np.fft.ifft(np.fft.fft(x) * h))

def calm(rng, n, lo, hi, rounds):
    """noise between lo and hi Hz whose loudness hardly wanders, so it has no short spikes that crackle"""
    x = band(rng.standard_normal(n), lo, hi, 4)
    for _ in range(rounds): e = envelope(x); x = band(x / (e + .05 * e.mean()), lo, hi, 4)
    return x / np.sqrt((x ** 2).mean())

def push(rng, t, lo, hi, up, down, at_s=0.0, rounds=3):
    """calm noise under a round swell and let-go: no corner anywhere, so nothing can click"""
    pad = int(.2 * SR); since = np.maximum(t - at_s, 0); u = np.maximum(since - up, 0) / down
    env = np.where(since < up, .5 - .5 * np.cos(np.pi * np.clip(since / up, 0, 1)), 1.0) * (1 + u) * np.exp(-u) ** 1.35
    env = np.concatenate([np.zeros(pad), np.where(t >= at_s, env, 0), np.zeros(pad)])
    return band(calm(rng, len(env), lo, hi, rounds) * env, lo * .8, hi * 1.25, 3)[pad:pad + len(t)]

def dip_and_release(rng):
    """the ship dips, then lets go: a small soft touch and a swell 75 ms later"""
    t = T(.45)
    x = .8 * push(rng, t, 50, 150, .012, .016, rounds=1) + push(rng, t, 38, 125, .042, .050, .075, rounds=2)
    x = fade(x, .10); n = int(.006 * SR); x[:n] *= .5 - .5 * np.cos(np.linspace(0, np.pi, n))
    return x / abs(x).max()

def raggedness(x):
    """how spiky the sound is above the deep bass: peak over average of the loudest 120 ms, A weighted"""
    h = aweight(np.concatenate([np.zeros(SR // 20), x, np.zeros(SR // 20)])); w = int(.12 * SR); e = np.cumsum(h ** 2); i = int(np.argmax(e[w:] - e[:-w])); y = h[i:i + w]
    return float(abs(y).max() / np.sqrt((y ** 2).mean()))

def jump(take):
    """the smoothest and least note-like of many; its two swells are meant, so unevenness does not count"""
    tries = [dip_and_release(np.random.default_rng(25000 + 200 * take + k)) for k in range(150)]
    return min(tries, key=lambda x: 1.5 * note_like(x) + .1 * max(0, abs(x).max() / 10 ** (loudness(x) / 20) - 4.5) + .15 * max(0, raggedness(x) - 2.6))

def tick(f=587.33):
    t = T(.09); return fade((np.sin(2 * np.pi * f * t) + .3 * np.sin(4 * np.pi * f * t)) * np.exp(-t / .018), .02, .001)

def two_notes():
    first, second = tick(587.33), np.concatenate([np.zeros(int(.07 * SR)), tick(880)])
    second[:len(first)] += first
    return second

def save(path, x):
    assert abs(x).max() < 1, path
    with wave.open(str(path), "wb") as w:
        w.setnchannels(1); w.setsampwidth(2); w.setframerate(SR)
        w.writeframes((x * 32767).astype("<i2").tobytes())

if __name__ == "__main__":
    out = Path(sys.argv[1]) if len(sys.argv) > 1 else Path(__file__).resolve().parents[2] / "Sounds"
    out.mkdir(parents=True, exist_ok=True)
    normal_landings = []  # as they are heard in the game
    for name, impact in IMPACTS.items():
        for take in range(3):
            x = at(landing(impact, take), LAND_DB)
            if name == "normal":
                normal_landings.append(x)
            save(out / f"land_{name}_{take + 1}.wav", x / NORMAL_VOLUME)
    jump_db = float(np.mean([heard(x) for x in normal_landings])) - JUMP_UNDER_LANDING_DB
    for take in range(JUMP_TAKES):
        x = jump(take)
        save(out / f"jump_{take + 1}.wav", x * 10 ** ((jump_db - heard(x)) / 20))
    save(out / "menu_tick.wav", at(tick(), TICK_DB))
    save(out / "level_start.wav", at(two_notes(), START_DB))
