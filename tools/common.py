"""Shared helpers: project files, ffmpeg, timeline."""
import json, os, re, subprocess, sys
os.environ.setdefault("HF_HUB_DISABLE_SYMLINKS_WARNING", "1"); os.environ.setdefault("HF_HUB_DISABLE_TELEMETRY", "1")
for s in (sys.stdout, sys.stderr):
    try: s.reconfigure(encoding="utf-8", errors="replace")
    except Exception: pass

SKILL = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
FONT = os.path.join(SKILL, "fonts", "LilitaOne-Regular.ttf")
FPS = 30


def die(msg):
    raise SystemExit("STOP: " + msg)


def ffmpeg_path():
    if os.environ.get("FFMPEG"): return os.environ["FFMPEG"]
    try:
        import imageio_ffmpeg
        return imageio_ffmpeg.get_ffmpeg_exe()
    except ImportError:
        die("ffmpeg is missing. Run: python -m pip install -r requirements.txt")


def ff(*args, stdin=None):
    r = subprocess.run([ffmpeg_path(), "-y", "-hide_banner", "-loglevel", "error", *map(str, args)], capture_output=True, input=stdin)
    if r.returncode: die("ffmpeg: " + r.stderr.decode("utf-8", "replace")[-900:])
    return r.stdout


def ff_info(*args):
    r = subprocess.run([ffmpeg_path(), "-hide_banner", *map(str, args)], capture_output=True)
    return r.stderr.decode("utf-8", "replace")


def duration(path):
    m = re.search(r"Duration: (\d+):(\d+):([\d.]+)", ff_info("-i", path))
    return int(m[1]) * 3600 + int(m[2]) * 60 + float(m[3]) if m else 0.0


def load(path):
    if not os.path.exists(path): die(f"{path} does not exist yet.")
    with open(path, encoding="utf-8-sig") as f:
        try: return json.load(f)
        except ValueError as e: die(f"{path} is not valid JSON: {e}")


def save(path, data):
    os.makedirs(os.path.dirname(path) or ".", exist_ok=True)
    with open(path, "w", encoding="utf-8", newline="\n") as f: json.dump(data, f, indent=1, ensure_ascii=False)


def project(d):
    """The story of a video folder, checked."""
    s = load(os.path.join(d, "story.json"))
    if not s.get("lines"): die('story.json needs "lines".')
    speakers = s.get("speakers") or {}
    for i, l in enumerate(s["lines"]):
        if not str(l.get("say", "")).split(): die(f'line {i} has no "say".')
        if l.get("who", "narrator") not in speakers and l.get("who", "narrator") != "narrator":
            die(f'line {i}: speaker "{l["who"]}" is not in "speakers".')
    return s


def clean(w):
    return re.sub(r"[^\w']", "", w.lower())


def anchor(line, at):
    """Seconds after the line starts: a number, a spoken word, or "word#2" (its 2nd time in that line), "+0.2" allowed at the end."""
    if isinstance(at, (int, float)): return float(at)
    m = re.match(r"^(.+?)(?:#(\d+))?([+-][\d.]+)?$", at); want, n, off = clean(m[1]), int(m[2] or 1), float(m[3] or 0)
    hits = [w for w in line["words"] if clean(w["word"]) == want]
    if len(hits) < n: die(f'"{at}" is not spoken in: {line["text"]}')
    return hits[n - 1]["start"] + off


def timeline(d, story=None):
    """Where every line and shot sits in the finished video.
    The voice is the clock: a line starts when the one before it ends plus its pause; a shot starts on a line or on a spoken word."""
    s = story or project(d); t = load(os.path.join(d, "voice", "timing.json"))["lines"]
    if [x["text"] for x in t] != [l["say"] for l in s["lines"]]: die("The script changed after the voice was made. Run voice.py make again.")
    starts, cur = [], .05
    for l, v in zip(s["lines"], t):
        starts.append(round(cur, 3)); cur += v["duration"] + float(l.get("pause", .12))
    end = round(cur * FPS) / FPS; shots = []
    for sh in s.get("shots", []):
        i = sh.get("line")
        if not isinstance(i, int) or not 0 <= i < len(t): die(f'shot {sh.get("id")}: "line" must be 0 to {len(t) - 1}.')
        at = starts[i] + anchor(t[i], sh.get("at", 0)) - (.04 if sh.get("at") else 0)
        shots.append({**sh, "start": max(0, round(at * FPS) / FPS)})
    if shots:
        shots[0]["start"] = 0.0
        ids = [x["id"] for x in shots]
        if len(set(ids)) != len(ids): die("Two shots have the same id.")
        for a, b in zip(shots, shots[1:]):
            a["dur"] = round(b["start"] - a["start"], 4)
            if a["dur"] < .2: die(f'shot {b["id"]} starts {a["dur"]:.2f} s after {a["id"]}. Shots must be in order and at least 0.2 s long.')
        shots[-1]["dur"] = round(end - shots[-1]["start"], 4)
    return {"lines": t, "starts": starts, "shots": shots, "end": end}
