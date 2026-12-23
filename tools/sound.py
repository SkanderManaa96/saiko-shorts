"""Original music and sound effects, made from maths: no samples, nothing to license.
  python sound.py list                      every sound and mood
  python sound.py demo <out.wav>            hear all sound effects in a row
story.json:  "music": [{"from": "a1", "mood": "playful", "level": -17}, {"from": "a9", "mood": "epic", "level": -13}]   level in dB under the voice, "mood": "none" = silence
             a shot: "sfx": [["whoosh", 0], ["boom", 0.8], ["ding", 1.1, -4]]     name, seconds into the shot, extra dB"""
import sys, wave, zlib
import numpy as np
from common import *
SR = 48000


def T(d): return np.arange(int(d * SR)) / SR
def seed(n): return np.random.default_rng(zlib.crc32(str(n).encode()))
def note(m): return 440 * 2 ** ((m - 69) / 12)
def env(n, a, d): t = np.arange(n) / SR; return np.minimum(1, t / max(a, 1e-4)) * np.exp(-np.maximum(0, t - a) / d)
def sweep(f0, f1, d, curve=1): t = T(d); return np.sin(2 * np.pi * np.cumsum(f0 * (f1 / f0) ** ((t / d) ** curve)) / SR)


def band(x, lo, hi):
    n = len(x) * 2; X = np.fft.rfft(x, n); f = np.fft.rfftfreq(n, 1 / SR)
    g = 1 / np.sqrt(1 + (f / hi) ** 8)
    if lo: g = g * (1 / np.sqrt(1 + (lo / np.maximum(f, 1e-3)) ** 8))
    return np.fft.irfft(X * g, n)[:len(x)]


def noise(d, lo, hi, r): x = band(r.standard_normal(int(d * SR)), lo, hi); return x / (np.abs(x).max() + 1e-9)
def bell(f, d, r=(1, 2.76, 5.4), a=(1, .45, .2)): t = T(d); return sum(k * np.sin(2 * np.pi * f * q * t) * np.exp(-t * (2 + q) / d) for q, k in zip(r, a))
def at(n, *parts):
    o = np.zeros(int(n * SR))
    for t, x in parts:
        i = int(t * SR); m = min(len(x), len(o) - i)
        if m > 0: o[i:i + m] += x[:m]
    return o
def pad(x, n): return np.pad(x, (0, max(0, n - len(x))))[:n]


def _whoosh(r, d=.45, lo=300, hi=3800, up=False):
    n = int(d * SR); x = r.standard_normal(n); a = band(x, lo * .5, lo * 2); b = band(x, hi * .4, hi); p = np.linspace(0, 1, n); c = p if up else np.sin(np.pi * p)
    return (a / np.abs(a).max() * (1 - c) + b / np.abs(b).max() * c) * np.sin(np.pi * p ** (1.7 if up else 1)) ** 2
def _boom(r): d = 1.1; return sweep(120, 36, d, .4) * env(int(d * SR), .003, .3) + noise(d, 30, 900, r) * env(int(d * SR), .002, .07) * .7
def _hit(r): d = .4; return sweep(210, 60, d, .5) * env(int(d * SR), .001, .08) + noise(d, 200, 4500, r) * env(int(d * SR), .001, .035) * .8
def _riser(r, d=1.4): p = np.linspace(0, 1, int(d * SR)); return (noise(d, 500, 6000, r) * .5 + sweep(180, 1100, d, 1.6) * .35) * p ** 2.2 * np.minimum(1, (1 - p) * 40)
def _cheer(r):
    d = 2.2; n = int(d * SR); x = np.zeros(n)
    for _ in range(26):
        f = r.uniform(240, 620); t = T(d); v = np.sin(2 * np.pi * np.cumsum(f * (1 + .12 * np.sin(t * r.uniform(2, 6) + r.uniform(0, 6)))) / SR); x += np.tanh(v * 3) * np.sin(np.pi * np.clip((t - r.uniform(0, .5)) / r.uniform(1, 1.7), 0, 1)) * .12
    x = band(x, 500, 3200); c = np.zeros(n)
    for _ in range(90): i = r.integers(0, n - 2400); c[i:i + 2400] += r.standard_normal(2400) * env(2400, .001, .006) * r.uniform(.2, 1)
    return (x / np.abs(x).max() + .5 * band(c, 900, 6000)) * np.sin(np.pi * np.linspace(0, 1, n)) ** .6


FX = {
    "whoosh": (-9, lambda r: _whoosh(r)), "swish": (-11, lambda r: _whoosh(r, .22, 900, 7000)), "rise": (-10, lambda r: _whoosh(r, .6, 300, 5200, True)),
    "boom": (-3, _boom), "hit": (-5, _hit), "thud": (-6, lambda r: sweep(130, 48, .35, .5) * env(int(.35 * SR), .002, .09)),
    "clap": (-4, lambda r: at(.3, *[(q, noise(.12, 700, 5200, r) * env(int(.12 * SR), .0008, .02) * g) for q, g in ((0, .7), (.011, .8), (.022, 1))])),
    "pop": (-8, lambda r: sweep(380, 1150, .09) * env(int(.09 * SR), .002, .025)), "click": (-13, lambda r: noise(.03, 1500, 8000, r) * env(int(.03 * SR), .0005, .005)),
    "ding": (-10, lambda r: bell(1318.5, 1.1)), "sparkle": (-13, lambda r: at(1.3, *[(i * .06, bell(note(84 + s), .8) * .6) for i, s in enumerate((0, 4, 7, 12, 16, 19))])),
    "correct": (-10, lambda r: at(1, (0, bell(note(76), .7)), (.11, bell(note(83), .8)))), "wrong": (-10, lambda r: at(.6, (0, np.tanh(3 * np.sin(2 * np.pi * 196 * T(.2))) * .5), (.24, np.tanh(3 * np.sin(2 * np.pi * 147 * T(.32))) * .5))),
    "riser": (-9, _riser), "footstep": (-14, lambda r: noise(.12, 80, 1300, r) * env(int(.12 * SR), .002, .025)), "cheer": (-9, _cheer),
    "boing": (-10, lambda r: np.sin(2 * np.pi * np.cumsum(230 + 120 * np.exp(-T(.6) * 4) * np.sin(2 * np.pi * 11 * T(.6))) / SR) * env(int(.6 * SR), .004, .17)),
    "typing": (-14, lambda r: at(.9, *[(i * .1 + r.uniform(0, .03), noise(.03, 1200, 7000, r) * env(int(.03 * SR), .0005, .006) * r.uniform(.6, 1)) for i in range(8)])),
    "heartbeat": (-5, lambda r: at(.9, (0, sweep(75, 42, .2) * env(int(.2 * SR), .005, .06)), (.24, sweep(68, 38, .22) * env(int(.22 * SR), .005, .06) * .75))),
    "alarm": (-13, lambda r: at(1.2, *[(i * .3, np.tanh(2 * np.sin(2 * np.pi * (880 if i % 2 else 660) * T(.26))) * .5) for i in range(4)])),
    "power_down": (-9, lambda r: np.tanh(2 * sweep(520, 55, .9, .8)) * np.linspace(1, 0, int(.9 * SR)) * .6), "splash": (-9, lambda r: noise(.8, 400, 5200, r) * env(int(.8 * SR), .01, .16)),
}


def fx(name, variant=0):
    if name not in FX: die(f'no sound called "{name}". There are: {", ".join(FX)}')
    g, f = FX[name]; x = f(seed(f"{name}{variant}")); return x / (np.abs(x).max() + 1e-9) * 10 ** (g / 20)


# mood: (root note, minor, beats a minute, chords as (step, minor?), lead instrument, drums, brightness)
MOOD = {
    "playful": (60, 0, 116, [(0, 0), (5, 0), (7, 0), (0, 0), (9, 1), (5, 0), (2, 1), (7, 0)], "pluck", 1, 1700), "upbeat": (62, 0, 124, [(0, 0), (7, 0), (9, 1), (5, 0)], "pluck", 2, 2200),
    "mystery": (57, 1, 82, [(0, 1), (8, 0), (5, 1), (7, 0)], "bell", 0, 900), "tense": (50, 1, 96, [(0, 1), (0, 1), (8, 0), (7, 0)], "pulse", 1, 1000),
    "warm": (65, 0, 86, [(0, 0), (9, 1), (5, 0), (7, 0)], "bell", 0, 1200), "sad": (57, 1, 70, [(0, 1), (8, 0), (3, 0), (10, 0)], "bell", 0, 800),
    "epic": (50, 1, 104, [(0, 1), (8, 0), (3, 0), (10, 0)], "brass", 2, 2000), "spooky": (54, 1, 76, [(0, 1), (1, 0), (0, 1), (6, 0)], "bell", 0, 750),
}


def tone(kind, f, d):
    t = T(d); n = len(t)
    if kind == "pluck": return (np.sin(2 * np.pi * f * t) + .4 * np.sin(4 * np.pi * f * t) + .15 * np.sin(6 * np.pi * f * t)) * env(n, .003, .16)
    if kind == "bell": return bell(f, max(d, .9))[:n] * np.minimum(1, (d - t) * 20)
    s = sum(np.sin(2 * np.pi * f * k * t) / k for k in range(1, 9 if kind == "brass" else 6)); a = .06 if kind == "brass" else .005
    return s * np.minimum(1, t / a) * np.minimum(1, (d - t) * 14) * (.6 if kind == "brass" else np.exp(-t * 6))


def music(mood, length, name="x"):
    """A small piece of music of exactly this length. The same name always gives the same tune."""
    if mood not in MOOD: die(f'no mood called "{mood}". There are: {", ".join(MOOD)}, none')
    root, minor, bpm, prog, lead, drums, bright = MOOD[mood]; r = seed("tune" + name); beat = 60 / bpm; bar = beat * 4; n = int(length * SR); L = np.zeros(n + SR * 3); P, B, D = L.copy(), L.copy(), L.copy()
    scale = [0, 2, 3, 5, 7, 8, 10] if minor else [0, 2, 4, 5, 7, 9, 11]
    def add(bus, t, x, g):
        i = int(t * SR)
        if i < n: m = min(len(x), len(bus) - i); bus[i:i + m] += x[:m] * g
    motif = [(s, int(r.integers(0, 3))) for s in sorted(r.choice(8, 5, replace=False))]; bars = int(np.ceil(length / bar)); kick = sweep(140, 45, .25, .5) * env(int(.25 * SR), .002, .07)
    for b in range(bars):
        t0 = b * bar; step, mi = prog[b % len(prog)]; ch = [root + step, root + step + (3 if mi else 4), root + step + 7]; last = b == bars - 1
        for c in ch + [ch[0] + 12]:
            t = T(bar * 1.08); v = sum(np.sin(2 * np.pi * note(c) * q * t + r.uniform(0, 6)) for q in (.997, 1, 1.003)) + .3 * np.sin(4 * np.pi * note(c) * t); add(P, t0, v * np.minimum(1, t / .25) * np.minimum(1, (t[-1] - t) / .2 + 1e-6), .055)
        for k in ([0, 1.5, 2, 3.5] if drums else [0, 2]): add(B, t0 + k * beat, tone("pluck", note(ch[0] - 24), beat * 1.4), .42)
        if not last:
            for s, c in motif:
                p = ch[(c + b // 2) % 3] + 12
                if s % 2 and r.random() < .4: p = min((root + 12 + 12 * o + q for o in (0, 1) for q in scale), key=lambda z: abs(z - p - 2))
                add(L, t0 + s * beat / 2, tone(lead, note(p), beat * (.9 if lead == "brass" else .6)), .2 if lead == "brass" else .3)
        if drums:
            for k in range(4):
                if k % 2 == 0 or drums == 2: add(D, t0 + k * beat, kick, .5)
                if k % 2: add(D, t0 + k * beat, noise(.14, 900, 6000, r) * env(int(.14 * SR), .001, .03), .2)
                for h in (0, .5): add(D, t0 + (k + h) * beat, noise(.05, 6000, 13000, r) * env(int(.05 * SR), .001, .01), .07)
    dry = band(P, 90, bright) + band(L, 200, bright * 3) + band(B, 35, 700) + D; wet = np.zeros((2, len(dry))); src = band(P * .5 + L, 250, 4500)
    for ch_ in (0, 1):
        for dl, g in ((.031, .3), (.047, .26), (.071, .22), (.113, .17), (.173, .12), (.241, .08)): k = int((dl + ch_ * .007) * SR); wet[ch_, k:] += src[:-k] * g
    x = (np.stack([dry, dry]) + wet)[:, :n]; f = min(n // 3, int(.35 * SR)); x[:, :int(.02 * SR)] *= np.linspace(0, 1, int(.02 * SR)); x[:, -f:] *= np.linspace(1, 0, f)
    return x / (np.sqrt((x ** 2).mean()) + 1e-9)


def write(path, x):
    x = np.atleast_2d(x); x = np.repeat(x, 2, 0) if len(x) == 1 else x; m = np.abs(x).max()
    with wave.open(path, "wb") as w: w.setnchannels(2); w.setsampwidth(2); w.setframerate(SR); w.writeframes((x.T / max(1, m / .97) * 32767).astype("<i2").tobytes())


def read(path): return np.frombuffer(ff("-i", path, "-f", "f32le", "-ac", 1, "-ar", SR, "-"), np.float32).astype(float)


def mix(d, tl, story, out):
    """Voice, ducked music and effects in one file."""
    n = int(tl["end"] * SR); voice = np.zeros(n)
    for l, s in zip(tl["lines"], tl["starts"]):
        x = read(os.path.join(d, "voice", l["file"])); x = x / (np.sqrt((x ** 2).mean()) + 1e-9) * 10 ** (-20 / 20); i = int(s * SR); m = min(len(x), n - i); voice[i:i + m] += x[:m]
    h = SR // 100; e = np.abs(voice[:n // h * h].reshape(-1, h)).max(1); e = np.convolve(e > .02, np.ones(25) / 25, "same"); duck = np.interp(np.arange(n), np.arange(len(e)) * h, 10 ** (-5 * np.clip(e * 1.6, 0, 1) / 20))
    bed, fxb = np.zeros((2, n)), np.zeros(n); at_ = {s["id"]: s["start"] for s in tl["shots"]}; sec = story.get("music") or []
    for k, q in enumerate(sec):
        if q.get("from") is not None and q["from"] not in at_: die(f'music: there is no shot "{q["from"]}".')
        a = at_.get(q.get("from"), 0); b = at_[sec[k + 1]["from"]] if k + 1 < len(sec) else tl["end"]
        if q["mood"] != "none" and b > a: x = music(q["mood"], b - a, f'{story.get("title", "")}{k}') * 10 ** ((-20 + q.get("level", -15)) / 20); i = int(a * SR); m = min(x.shape[1], n - i); bed[:, i:i + m] += x[:, :m]
    for s in tl["shots"]:
        for j, q in enumerate(s.get("sfx", [])):
            if not 0 <= q[1] <= s["dur"]: print(f'note: {s["id"]} "{q[0]}" at {q[1]} s is outside the shot ({s["dur"]:.2f} s), left out'); continue
            x = fx(q[0], j) * 10 ** ((-9 + (q[2] if len(q) > 2 else 0)) / 20); i = int((s["start"] + q[1]) * SR); m = min(len(x), n - i); fxb[i:i + m] += x[:m]
    y = bed * duck + fxb + voice; f = int(.06 * SR); y[:, -f:] *= np.linspace(1, 0, f); write(out, y)


if __name__ == "__main__":
    a = sys.argv[1:]
    if a[:1] == ["list"]: print("sounds:", ", ".join(FX)); print("moods: ", ", ".join(MOOD), "none")
    elif a[:1] == ["demo"] and len(a) == 2: write(a[1], np.concatenate([np.concatenate([fx(k), np.zeros(SR // 3)]) for k in FX])); print("order:", ", ".join(FX))
    else: print(__doc__)
