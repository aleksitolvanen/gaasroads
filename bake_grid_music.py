#!/usr/bin/env python3
"""Bake The Grid's electronic loop to Music/grid.ogg.

100 BPM half-time in F minor, 16 bars: brass stabs, eighth-note bass, a sparse FM
bell figure and a slow theme. Every note is written for this game.

Everything that runs past the loop end (note releases, echoes, reverb, filters)
wraps round to its start, which is what makes the loop seamless.

Requires numpy and ffmpeg on PATH. Takes under a minute.

Usage: python bake_grid_music.py
"""
import math
import subprocess
import tempfile
import wave
from pathlib import Path

import numpy as np

SR = 44100
BPM = 100
BARS = 16
TARGET_LUFS = -17.0
# The generator is shared, so reordering any sound that draws from it changes
# the noise and oscillator phases of everything built after it.
RNG = np.random.default_rng(20261214)


def mtof(m):
    return 440.0 * 2.0 ** ((m - 69) / 12.0)


# ---------------------------------------------------------------- oscillators

def _phase(freq, n):
    inc = np.broadcast_to(np.asarray(freq, dtype=float), (n,)) / SR
    return np.cumsum(inc) - inc, inc


def _blep(ph, dt):
    """PolyBLEP residual that band-limits a waveform's jumps."""
    y = np.zeros_like(ph)
    m = ph < dt
    x = ph[m] / dt[m]
    y[m] = x + x - x * x - 1.0
    m = ph > 1.0 - dt
    x = (ph[m] - 1.0) / dt[m]
    y[m] = x * x + x + x + 1.0
    return y


def saw(freq, n, phase0):
    ph, dt = _phase(freq, n)
    ph = (phase0 + ph) % 1.0
    return 2.0 * ph - 1.0 - _blep(ph, dt)


def square(freq, n, phase0):
    ph, dt = _phase(freq, n)
    ph = (phase0 + ph) % 1.0
    return np.where(ph < 0.5, 1.0, -1.0) + _blep(ph, dt) - _blep((ph - 0.5) % 1.0, dt)


def sine(freq, n):
    return np.sin(2 * np.pi * (_phase(freq, n)[0] % 1.0))


# ---------------------------------------------------------------- filters

def svf_lp(x, fc, res):
    """Zero-delay-feedback state-variable lowpass with a moving cutoff."""
    n = len(x)
    fc = np.clip(np.broadcast_to(np.asarray(fc, dtype=float), (n,)), 20.0, SR * 0.45)
    g = np.tan(np.pi * fc / SR)
    k = 2.0 - 2.0 * res
    a1 = 1.0 / (1.0 + g * (g + k))
    a2 = g * a1
    a3 = g * a2
    # Plain lists: the recursion cannot be vectorised, and indexing arrays is slow.
    xs, a1l, a2l, a3l = x.tolist(), a1.tolist(), a2.tolist(), a3.tolist()
    ic1 = ic2 = 0.0
    out = [0.0] * n
    for i in range(n):
        v3 = xs[i] - ic2
        v1 = a1l[i] * ic1 + a2l[i] * v3
        v2 = ic2 + a2l[i] * ic1 + a3l[i] * v3
        ic1 = v1 + v1 - ic1
        ic2 = v2 + v2 - ic2
        out[i] = v2
    return np.asarray(out)


def fft_filter(x, lo=None, hi=None, order=2, circular=False):
    """Butterworth-shaped highpass at `lo` and lowpass at `hi`.

    `circular` treats x as one period of a loop; otherwise x is zero-padded.
    """
    n = x.shape[-1]
    m = n if circular else n * 2
    spec = np.fft.rfft(x, m, axis=-1)
    f = np.fft.rfftfreq(m, 1.0 / SR)
    gain = np.ones_like(f)
    if hi is not None:
        gain /= np.sqrt(1.0 + (f / hi) ** (2 * order))
    if lo is not None:
        gain /= np.sqrt(1.0 + (lo / np.maximum(f, 1e-6)) ** (2 * order))
    return np.fft.irfft(spec * gain, m, axis=-1)[..., :n]


# ---------------------------------------------------------------- envelopes, loop

def pan(sig, p):
    """p in -1..1, constant power."""
    a = (p + 1.0) * np.pi / 4.0
    return np.vstack([sig * np.cos(a), sig * np.sin(a)])


def adsr(n_gate, a, d, s, r):
    """Envelope for a note held n_gate samples, plus its release."""
    n = n_gate + int(r * SR * 5)
    t = np.arange(n) / SR
    e = np.where(t < a, t / a, s + (1.0 - s) * np.exp(-(t - a) / d))
    tg = n_gate / SR
    return np.where(t < tg, e, e[n_gate] * np.exp(-(t - tg) / r))


def beats(b):
    """Length of b beats in samples."""
    return int(round(b * 60.0 / BPM * SR))


def secs(b):
    """Length of b beats in seconds."""
    return b * 60.0 / BPM


LENGTH = beats(BARS * 4)


class Loop:
    def __init__(self):
        self.tail = int(8 * SR)
        self.buses = {}

    def add(self, bus, start, sig):
        if sig.ndim == 1:
            sig = np.vstack([sig, sig]) * math.sqrt(0.5)
        b = self.buses.setdefault(bus, np.zeros((2, LENGTH + self.tail)))
        start %= LENGTH
        n = min(sig.shape[1], b.shape[1] - start)
        b[:, start:start + n] += sig[:, :n]

    def folded(self, bus):
        """The bus as one loop, with its tail added back onto the start."""
        b = self.buses[bus]
        out = b[:, :LENGTH].copy()
        for i in range(LENGTH, b.shape[1], LENGTH):
            seg = b[:, i:i + LENGTH]
            out[:, :seg.shape[1]] += seg
        return out


def duck(kick_beats, depth, release):
    """Gain curve that dips on every kick, the pumping under the beat."""
    pos = np.array(sorted(beats(b) % LENGTH for b in kick_beats))
    idx = np.arange(LENGTH)
    k = np.searchsorted(pos, idx, side="right") - 1
    last = np.where(k >= 0, pos[np.maximum(k, 0)], pos[-1] - LENGTH)
    ts = (idx - last) / SR
    return 1.0 - depth * np.exp(-ts / release) * np.clip(ts / 0.004, 0, 1)


# ---------------------------------------------------------------- effects

def make_ir(seconds=2.6, rt60=2.2, predelay=0.018, bright=4500.0):
    """Stereo reverb impulse: noise bands that decay faster the higher they are."""
    n = int(seconds * SR)
    t = np.arange(n) / SR
    edges = [0, 200, 600, 1500, 3500, 7000, 22050]
    ir = np.zeros((2, n))
    for ch in range(2):
        spec = np.fft.rfft(RNG.standard_normal(n))
        f = np.fft.rfftfreq(n, 1.0 / SR)
        out = np.zeros(n)
        for lo, hi in zip(edges[:-1], edges[1:]):
            band = np.fft.irfft(spec * ((f >= lo) & (f < hi)), n)
            rt = rt60 * min(1.15, (1200.0 / math.sqrt(max(lo, 60) * hi)) ** 0.35)
            out += band * 10.0 ** (-3.0 * t / rt)
        out *= np.clip(t / 0.03, 0, 1)
        out = fft_filter(out, hi=bright, order=1)
        pd = int(predelay * SR)
        out = np.concatenate([np.zeros(pd), out[:-pd]])
        ir[ch] = out / np.sqrt(np.sum(out ** 2))
    return ir


def conv_loop(x, ir):
    """Circular convolution: the reverb a seamless loop hears in steady state."""
    irf = np.zeros((2, LENGTH))
    for i in range(0, ir.shape[1], LENGTH):
        seg = ir[:, i:i + LENGTH]
        irf[:, :seg.shape[1]] += seg
    return np.fft.irfft(np.fft.rfft(x, axis=1) * np.fft.rfft(irf, axis=1), LENGTH, axis=1)


def pingpong(x, delay, fb, taps=8, hi=5000.0):
    out = np.zeros_like(x)
    tap = x.mean(axis=0)
    for i in range(taps):
        tap = fft_filter(np.roll(tap, delay), hi=hi, order=1, circular=True)
        out[i % 2] += tap * fb ** i
    return out


# ---------------------------------------------------------------- drums

def kick(decay=0.42, f0=42.0, f1=150.0, drive=2.2):
    n = int(0.7 * SR)
    t = np.arange(n) / SR
    f = f0 + (f1 - f0) * np.exp(-t / 0.032)
    body = np.sin(2 * np.pi * np.cumsum(f) / SR) * np.exp(-t / decay)
    click = fft_filter(RNG.standard_normal(n), lo=1500, hi=8000) * np.exp(-t / 0.003) * 0.25
    return np.tanh(drive * (body + click)) / np.tanh(drive) * np.clip(t / 0.001, 0, 1)


def snare(tone=170.0, decay=0.22):
    n = int(0.7 * SR)
    t = np.arange(n) / SR
    body = np.sin(2 * np.pi * tone * t * (1 + 0.4 * np.exp(-t / 0.01))) * np.exp(-t / 0.06)
    noise = fft_filter(RNG.standard_normal(n), lo=1200, hi=9000) * np.exp(-t / decay)
    y = 0.6 * body + 0.8 * noise
    return y / np.max(np.abs(y))


def hat(decay=0.022, metal=0.6):
    n = int(0.5 * SR)
    t = np.arange(n) / SR
    noise = RNG.standard_normal(n)
    ring = sum(square(f, n, RNG.random()) for f in (205.3, 304.4, 369.6, 522.7, 540.0, 800.0))
    y = fft_filter((1 - metal) * noise + metal * ring * 0.5, lo=7000, hi=14000, order=3)
    y *= np.exp(-t / decay) * np.clip(t / 0.0005, 0, 1)
    return y / np.max(np.abs(y))


def boom(decay=1.4):
    """Low impact: a falling sine under a noise burst."""
    n = int(3.0 * SR)
    t = np.arange(n) / SR
    f = 32 + 60 * np.exp(-t / 0.08)
    y = np.sin(2 * np.pi * np.cumsum(f) / SR) * np.exp(-t / decay)
    y += 0.3 * fft_filter(RNG.standard_normal(n), hi=1200) * np.exp(-t / 0.25)
    y = np.tanh(1.5 * y)
    return y / np.max(np.abs(y))


def riser(seconds, top=9000.0):
    n = int(seconds * SR)
    t = np.arange(n) / SR
    fc = 300 * (top / 300) ** (t / seconds) ** 1.6
    y = svf_lp(RNG.standard_normal(n), fc, res=0.55) * (t / seconds) ** 2
    return y / np.max(np.abs(y))


# ---------------------------------------------------------------- voices

def bass_note(midi, dur, vel):
    env = adsr(int(dur * SR), 0.002, 0.25, 0.75, 0.03)
    n = len(env)
    f = mtof(midi)
    x = 0.65 * saw(f * 0.997, n, RNG.random()) + 0.55 * saw(f * 1.003, n, RNG.random())
    x += 0.4 * square(f / 2.0, n, RNG.random())
    fc = 110 + 900 * vel * np.exp(-np.arange(n) / SR / 0.14)
    return svf_lp(x, fc, 0.4) * env * vel + 0.35 * sine(f / 2.0, n) * env * vel


def supersaw(midi, n, voices, detune, spread=0.85):
    out = np.zeros((2, n))
    for v in range(voices):
        u = v / (voices - 1) * 2.0 - 1.0
        s = saw(mtof(midi) * 2.0 ** (u * detune / 1200.0), n, RNG.random())
        out += pan(s, u * spread)
    return out / math.sqrt(voices)


def pad_chord(notes, dur, attack, release, voices=7, detune=16.0):
    env = adsr(int(dur * SR), attack, 1.0, 1.0, release)
    out = np.zeros((2, len(env)))
    for m in notes:
        out += supersaw(m, len(env), voices, detune)
    return out * env / len(notes) ** 0.5


def fm_bell(midi, ratio=3.5, index=3.2, decay=0.6, idx_decay=0.25):
    n = int(decay * 5 * SR)
    t = np.arange(n) / SR
    f = mtof(midi)
    mod = np.sin(2 * np.pi * f * ratio * t) * index * np.exp(-t / idx_decay)
    return np.sin(2 * np.pi * f * t + mod) * np.exp(-t / decay) * np.clip(t / 0.002, 0, 1)


def lead_phrase(notes, voices=5, detune=14.0, glide=0.08, cut=300.0, swell=1800.0,
                swell_t=0.25, res=0.3, vib_cents=10.0):
    """notes: (start_beat, length_beats, midi). One legato voice with glide.

    Returns the start sample and the rendered phrase.
    """
    start = beats(notes[0][0])
    n = beats(notes[-1][0] + notes[-1][1]) - start + int(1.2 * SR)
    target = np.zeros(n)
    gate = np.zeros(n)
    since = np.full(n, 10.0)
    for b, length, m in notes:
        a = beats(b) - start
        target[a:] = mtof(m)
        gate[a:beats(b + length) - start] = 1.0
        since[a:] = np.arange(n - a) / SR
    # Glide is a one-pole smoothing run every `hop` samples and interpolated.
    hop = 32
    coef = math.exp(-hop / (glide * SR))
    ctrl = target[::hop].tolist()
    v = ctrl[0]
    for i, c in enumerate(ctrl):
        v = c + (v - c) * coef
        ctrl[i] = v
    freq = np.interp(np.arange(n), np.arange(len(ctrl)) * hop, ctrl)
    # Vibrato fades in on held notes.
    freq *= 1.0 + (2.0 ** (vib_cents / 1200.0) - 1.0) * np.sin(2 * np.pi * 5.2 * np.arange(n) / SR) \
        * np.clip((since - 0.28) / 0.3, 0, 1)
    x = np.zeros(n)
    for voice in range(voices):
        u = voice / (voices - 1) * 2.0 - 1.0
        x += saw(freq * 2.0 ** (u * detune / 1200.0), n, RNG.random())
    x /= math.sqrt(voices)
    fc = cut + swell * (1.0 - np.exp(-since / swell_t)) * (0.75 + 0.25 * np.exp(-since / 0.6))
    k = int(0.012 * SR)
    amp = np.convolve(gate, np.ones(k) / k, mode="same").tolist()
    tail = 0.0
    r = math.exp(-1.0 / (0.12 * SR))
    for i, gv in enumerate(amp):
        tail = gv if gv > tail else tail * r
        amp[i] = tail
    return start, svf_lp(x, fc, res) * np.array(amp)


# ---------------------------------------------------------------- the song

# Two bars each, twice over: (voicing, bass root, bell notes).
CHORDS = [
    ([41, 56, 60, 65], 29, [65, 68, 72, 77]),  # Fm
    ([37, 56, 61, 65], 25, [65, 68, 73, 77]),  # Db
    ([34, 53, 58, 61], 34, [65, 70, 73, 77]),  # Bbm
    ([36, 55, 60, 64], 36, [64, 67, 72, 76]),  # C
]

# A short answer in every second bar, kept sparse so the bells stay in the
# background: (beat within the bar, index into the chord's bell notes).
BELLS = [(1.5, 2), (2.25, 1), (3.0, 3)]

# The slow theme of bars 9-16: (beat, length in beats, midi).
THEME = [
    (0, 1.5, 65), (1.5, 1.5, 68), (3, 1, 72),
    (4, 2, 73), (6, 2, 72),
    (8, 1.5, 68), (9.5, 1.5, 65), (11, 1, 68),
    (12, 4, 70),
    (16, 1.5, 73), (17.5, 1.5, 72), (19, 1, 70),
    (20, 2, 77), (22, 2, 73),
    (24, 1.5, 72), (25.5, 1.5, 76), (27, 1, 79),
    (28, 3.75, 76),
]


def compose():
    """Return the loop's instrument buses and the beats the kick lands on."""
    lp = Loop()
    bd, sd, hh, impact = kick(), snare(), hat(), boom()
    kicks = []
    for bar in range(BARS):
        voicing, root, bells = CHORDS[(bar // 2) % 4]
        for b in (0, 1.75, 2.5):
            if b == 1.75 and bar % 2 == 0:
                continue
            lp.add("kick", beats(bar * 4 + b), bd)
            kicks.append(bar * 4 + b)
        lp.add("snare", beats(bar * 4 + 2), sd)
        if bar % 4 == 3:
            lp.add("snare", beats(bar * 4 + 3.75), sd * 0.45)
        for i in range(16):
            lp.add("hats", beats(bar * 4 + i * 0.25), hh * (0.9, 0.35, 0.6, 0.35)[i % 4])
        for i in range(8):
            note = root + 12 if root < 30 else root
            lp.add("bass", beats(bar * 4 + i * 0.5),
                   bass_note(note, secs(0.5) * 0.85, 1.0 if i % 2 == 0 else 0.7))
        # A brass stab on beat 1, longer and brighter on every other bar.
        big = bar % 2 == 0
        stab = pad_chord([m + 12 for m in voicing[1:]] + [voicing[0] + 12], secs(1.25 if big else 0.6),
                         attack=0.04, release=0.35, voices=5, detune=12)
        t = np.arange(stab.shape[1]) / SR
        fc = 350 + (2600 if big else 1500) * (1 - np.exp(-t / 0.12)) * np.exp(-t / 0.9)
        stab = np.vstack([svf_lp(stab[0], fc, 0.25), svf_lp(stab[1], fc, 0.25)])
        lp.add("brass", beats(bar * 4), stab * (1.0 if big else 0.6))
        if bar % 2 == 1:
            for b, idx in BELLS:
                lp.add("bell", beats(bar * 4 + b), fm_bell(bells[idx] + 12) * 0.8)
    for k in range(8):
        lp.add("pad", beats(k * 8),
               pad_chord(CHORDS[k % 4][0], secs(8) - 0.05, attack=1.2, release=1.5, detune=20))
    lp.add("boom", 0, impact)
    lp.add("boom", beats(32), impact * 0.8)
    lp.add("fx", beats(48), riser(secs(16)) * 0.5)
    start, y = lead_phrase([(32 + b, length, m) for b, length, m in THEME])
    lp.add("lead", start, pan(y, 0.0))
    return lp, kicks


# ---------------------------------------------------------------- mix and master

MIX = {"kick": 0.9, "snare": 0.38, "hats": 0.12, "bass": 0.40, "brass": 0.15, "pad": 0.11,
       "bell": 0.07, "lead": 0.20, "boom": 0.30, "fx": 0.30}
REVERB_SEND = {"snare": 0.6, "brass": 0.45, "pad": 0.5, "bell": 0.6, "lead": 0.5, "boom": 0.3,
               "fx": 0.6}
ECHO = {"bell": (1.5, 0.45), "lead": (0.75, 0.3)}  # (beats, feedback)

# Per-octave energy (dB, relative to the loudest octave) of a bright, bass-led
# electronic mix: octaves from 20 Hz up.
TARGET_OCTAVES = np.array([-14, -3, -3.5, -6.5, -8.5, -10.5, -12.5, -15, -18, -23.0])


def match_eq(x, limit=6.0):
    """Cut (never boost) octaves towards TARGET_OCTAVES, by at most `limit` dB."""
    edges = 20.0 * 2.0 ** np.arange(11)
    spec = np.abs(np.fft.rfft(x.mean(0))) ** 2
    f = np.fft.rfftfreq(x.shape[1], 1 / SR)
    db = 10 * np.log10(np.array([spec[(f >= a) & (f < b)].sum() for a, b in zip(edges[:-1], edges[1:])]) + 1e-20)
    corr = np.clip(TARGET_OCTAVES - (db - db.max()), -limit, limit)
    corr -= max(corr.max(), 0)
    centres = np.sqrt(edges[:-1] * edges[1:])
    g_db = np.interp(np.log2(np.maximum(f, 1)), np.log2(centres), corr)
    return np.fft.irfft(np.fft.rfft(x, axis=1) * 10 ** (g_db / 20), x.shape[1], axis=1)


def mixdown():
    lp, kicks = compose()
    ir = make_ir()
    buses = {bus: lp.folded(bus) for bus in lp.buses}
    pump = duck(kicks, depth=0.5, release=0.16)
    buses["pad"] *= pump
    buses["bass"] *= pump ** 0.5
    buses["brass"] *= pump ** 0.5
    for bus, (delay, fb) in ECHO.items():
        buses[bus] += pingpong(buses[bus], beats(delay), fb) * 0.6
    dry = np.zeros((2, LENGTH))
    send = np.zeros((2, LENGTH))
    for bus, x in buses.items():
        dry += x * MIX[bus]
        send += x * MIX[bus] * REVERB_SEND.get(bus, 0.0)
    out = dry + conv_loop(send, ir) * 0.9
    return match_eq(fft_filter(out, lo=32, order=3, circular=True))


def write_wav(path, x):
    pcm = (np.clip(x, -1, 1).T * 32767).astype("<i2")
    with wave.open(str(path), "wb") as wf:
        wf.setnchannels(2)
        wf.setsampwidth(2)
        wf.setframerate(SR)
        wf.writeframes(pcm.tobytes())


def loudness(path):
    """Integrated loudness in LUFS, as ffmpeg's EBU R128 meter reads it."""
    r = subprocess.run(["ffmpeg", "-hide_banner", "-nostats", "-i", str(path),
                        "-af", "ebur128", "-f", "null", "-"],
                       capture_output=True, text=True, check=True)
    return float([line for line in r.stderr.splitlines() if line.strip().startswith("I:")][-1].split()[1])


def main():
    ogg = Path(__file__).parent / "Music" / "grid.ogg"
    mix = mixdown()
    peak = np.max(np.abs(mix))
    with tempfile.TemporaryDirectory() as tmp:
        wav = Path(tmp) / "grid.wav"
        write_wav(wav, mix / peak * 0.5)
        y = mix * 10 ** ((TARGET_LUFS - loudness(wav)) / 20) * 0.5 / peak
        # Soft limit: Vorbis overshoots, so stay under -1 dBFS with room to spare.
        lim = 10 ** (-1.5 / 20)
        knee = lim * 0.8
        y = np.where(np.abs(y) > knee,
                     np.sign(y) * (knee + (lim - knee) * np.tanh((np.abs(y) - knee) / (lim - knee))), y)
        write_wav(wav, y)
        # bitexact drops Ogg's random stream serial, so a rebake gives the same file.
        subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", str(wav),
                        "-c:a", "libvorbis", "-q:a", "2", "-fflags", "+bitexact",
                        "-flags:a", "+bitexact", str(ogg)], check=True)
    print(f"{ogg.name}: {LENGTH / SR:.2f}s loop, {ogg.stat().st_size // 1024} KB, "
          f"{loudness(ogg):.1f} LUFS")


if __name__ == "__main__":
    main()
