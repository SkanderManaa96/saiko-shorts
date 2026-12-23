"""Voices and word times.
  python voice.py check                      which voices are ready (never prints keys)
  python voice.py make <video folder>        speaks every line -> voice/voice.mp3 parts + voice/timing.json
  python voice.py import <video folder> <recording>   your own voice: read the lines in order, any app, one file
story.json:  "speakers": {"narrator": {"provider": "free", "voice": "en-US-AndrewNeural", "speed": 1.15}, "milo": {...}}
providers:   free (Microsoft Edge voices, no key), fish (FISH_AUDIO_API_KEY), elevenlabs (ELEVENLABS_API_KEY)
Lines that did not change are not made again."""
import asyncio, base64, difflib, hashlib, json, os, sys, urllib.error, urllib.request
import time
from common import *

DEFAULT = {"provider": "free", "voice": "en-US-AndrewNeural", "speed": 1.12}


def keys():
    k = {}
    for f in (os.path.join(SKILL, ".env"), ".env"):
        if os.path.exists(f):
            for row in open(f, encoding="utf-8-sig"):
                if "=" in row and not row.lstrip().startswith("#"):
                    a, b = row.split("=", 1); k.setdefault(a.strip(), b.strip().strip("'\""))
    return {n: os.environ.get(n) or k.get(n, "") for n in ("FISH_AUDIO_API_KEY", "ELEVENLABS_API_KEY")}


def post(url, headers, body, service):
    try:
        with urllib.request.urlopen(urllib.request.Request(url, json.dumps(body).encode(), {"Content-Type": "application/json", **headers}), timeout=120) as r: return r.read()
    except urllib.error.HTTPError as e:
        why = {401: "the key was refused", 402: "the account has no credit", 403: "the key has no access to this voice", 429: "too many requests, wait a minute"}.get(e.code, "")
        die(f"{service} answered {e.code}. {why}")
    except urllib.error.URLError as e: die(f"{service} could not be reached: {e.reason}")


def free(text, sp, out):
    try: import edge_tts
    except ImportError: die("edge-tts is missing. Run: python -m pip install -r requirements.txt")
    async def go():
        words = []; rate = f"{round((float(sp.get('speed', 1)) - 1) * 100):+d}%"
        with open(out, "wb") as f:
            async for c in edge_tts.Communicate(text, sp.get("voice") or DEFAULT["voice"], rate=rate, pitch=sp.get("pitch", "+0Hz"), boundary="WordBoundary").stream():
                if c["type"] == "audio": f.write(c["data"])
                elif c["type"] == "WordBoundary": words.append({"word": c["text"], "start": c["offset"] / 1e7, "end": (c["offset"] + c["duration"]) / 1e7})
        return words
    for n in range(5):
        try: return asyncio.run(asyncio.wait_for(go(), 40))
        except Exception as e: err = e; time.sleep(2 + 4 * n)
    die(f"the free voice service does not answer. Finished lines are kept: run the same command again in a few minutes. ({str(err)[:160]})")


def fish(text, sp, out):
    if not sp.get("voice"): die('Fish needs a "voice" id: open the voice on fish.audio and copy the id from its address.')
    open(out, "wb").write(post("https://api.fish.audio/v1/tts", {"Authorization": "Bearer " + keys()["FISH_AUDIO_API_KEY"], "model": sp.get("model", "s2.1-pro")},
        {"text": text, "reference_id": sp["voice"], "format": "mp3", "prosody": {"speed": float(sp.get("speed", 1))}}, "Fish Audio"))


def elevenlabs(text, sp, out):
    if not sp.get("voice"): die('ElevenLabs needs a "voice" id.')
    r = json.loads(post(f"https://api.elevenlabs.io/v1/text-to-speech/{sp['voice']}/with-timestamps?output_format=mp3_44100_128", {"xi-api-key": keys()["ELEVENLABS_API_KEY"]},
        {"text": text, "model_id": sp.get("model", "eleven_multilingual_v2"), "voice_settings": {"stability": .4, "similarity_boost": .75, "speed": float(sp.get("speed", 1))}}, "ElevenLabs"))
    open(out, "wb").write(base64.b64decode(r["audio_base64"])); a = r.get("alignment") or {}; words, cur = [], None
    for c, s, e in zip(a.get("characters", []), a.get("character_start_times_seconds", []), a.get("character_end_times_seconds", [])):
        if c.isspace(): cur = None
        elif cur is None: cur = {"word": c, "start": s, "end": e}; words.append(cur)
        else: cur["word"] += c; cur["end"] = e
    return words


_model = None
def hear(path):
    """Word times by listening to the audio (runs on this computer)."""
    global _model
    import numpy as np
    from faster_whisper import WhisperModel
    if _model is None: _model = WhisperModel("base", device="cpu", compute_type="int8")
    pcm = np.frombuffer(ff("-i", path, "-f", "f32le", "-ac", 1, "-ar", 16000, "-"), np.float32)
    seg, _ = _model.transcribe(pcm, word_timestamps=True)
    return [{"word": w.word.strip(), "start": w.start, "end": w.end} for s in seg for w in s.words]


def fit(tokens, heard, length):
    """Give every word of the script a time. Words that were heard differently are spread over the gap they sit in."""
    a, b = [clean(x) for x in tokens], [clean(x["word"]) for x in heard]; got = {}
    for m in difflib.SequenceMatcher(None, a, b, autojunk=False).get_matching_blocks():
        for k in range(m.size): got[m.a + k] = (heard[m.b + k]["start"], heard[m.b + k]["end"])
    exact = len(got); i = 0
    while i < len(tokens):
        if i in got: i += 1; continue
        j = i
        while j < len(tokens) and j not in got: j += 1
        s = got[i - 1][1] if i else (max(0, got[j][0] - .3 * (j - i)) if j < len(tokens) else 0); e = got[j][0] if j < len(tokens) else length
        size = [len(x) + 1 for x in tokens[i:j]]; tot, c = sum(size), s
        for k, z in zip(range(i, j), size): n = c + max(0, e - s) * z / tot; got[k] = (c, n); c = n
        i = j
    out, last = [], 0.0
    for k, x in enumerate(tokens):
        s = min(max(got[k][0], last), length); e = min(max(got[k][1], s + .02), max(length, s + .02)); last = s
        out.append({"word": x, "start": round(s, 3), "end": round(e, 3)})
    return out, exact / len(tokens)


def trim(src, out):
    """Cut the silence before and after a line, keep the rest; returns (start cut, new length)."""
    import numpy as np
    x = np.frombuffer(ff("-i", src, "-f", "f32le", "-ac", 1, "-ar", 48000, "-"), np.float32); h = 480; n = len(x) // h
    if not n: die("the voice came back empty.")
    loud = np.abs(x[:n * h].reshape(n, h)).max(1); on = np.where(loud > max(.008, loud.max() * .025))[0]
    a, b = max(0, on[0] * h - 1440), min(len(x), (on[-1] + 1) * h + 4320); y = x[a:b].copy(); f = 480; y[:f] *= np.linspace(0, 1, f); y[-f * 3:] *= np.linspace(1, 0, f * 3)
    ff("-f", "f32le", "-ar", 48000, "-ac", 1, "-i", "-", out, stdin=y.astype(np.float32).tobytes())
    return a / 48000, len(y) / 48000


def report(d, lines):
    words = sum(len(l["words"]) for l in lines); t = sum(l["duration"] for l in lines)
    print(f"{len(lines)} lines, {words} words, {t:.1f} s of speech, {words / t * 60:.0f} words a minute (170 to 250 suits a fast Short)")
    bad = [i for i, l in enumerate(lines) if l["match"] < .7]
    if bad: print("LISTEN to lines", bad, "- many words were heard differently, the reading may be wrong.")


def make(d):
    from concurrent.futures import CancelledError, ThreadPoolExecutor, as_completed
    s = project(d); v = os.path.join(d, "voice"); os.makedirs(v, exist_ok=True); jobs = []
    for l in s["lines"]:
        sp = {**(DEFAULT if l.get("who", "narrator") == "narrator" else {}), **(s.get("speakers") or {}).get(l.get("who", "narrator"), {})}; p = sp.get("provider", "free")
        if p not in ("free", "fish", "elevenlabs"): die(f'unknown provider "{p}".')
        need = {"fish": "FISH_AUDIO_API_KEY", "elevenlabs": "ELEVENLABS_API_KEY"}.get(p)
        if need and not keys()[need]: die(f"{need} is not set. Put it in the .env file yourself (never in the chat), or use the free voice.")
        text = l.get("read") or l["say"]; how = {k: x for k, x in sp.items() if k != "actor"}; jobs.append((l["say"], text, sp, p, hashlib.sha1(json.dumps([text, l["say"], how], sort_keys=True).encode()).hexdigest()[:12]))
    f = lambda h, e: os.path.join(v, h + e); new = {j[4]: j for j in jobs if not (os.path.exists(f(j[4], ".wav")) and os.path.exists(f(j[4], ".json")))}
    def speak(j): return j, {"free": free, "fish": fish, "elevenlabs": elevenlabs}[j[3]](j[1], j[2], f(j[4], ".raw.mp3"))
    # every line is stored as soon as it is ready, so a broken connection costs nothing
    with ThreadPoolExecutor(3) as ex:
        failed = None
        for q in as_completed([ex.submit(speak, j) for j in new.values()]):
            try: (say, _, _, _, h), w = q.result()
            except SystemExit as e: failed = e; ex.shutdown(wait=False, cancel_futures=True); continue
            except CancelledError: continue
            cut, n = trim(f(h, ".raw.mp3"), f(h, ".wav")); w = [{**x, "start": x["start"] - cut, "end": x["end"] - cut} for x in w] if w else hear(f(h, ".wav")); tk = say.split(); fitted, m = fit(tk, w, n)
            if m < .7: fitted, m = max([(fitted, m), fit(tk, hear(f(h, ".wav")), n)], key=lambda q: q[1])
            save(f(h, ".json"), {"duration": round(n, 3), "words": fitted, "match": round(m, 2)}); os.remove(f(h, ".raw.mp3")); print(f"{n:5.2f} s  {say}", flush=True)
        if failed: raise failed
    lines = [{"text": j[0], "file": j[4] + ".wav", **load(f(j[4], ".json"))} for j in jobs]
    save(os.path.join(v, "timing.json"), {"lines": lines}); print(f"{len(new)} new, {len(lines) - len(new)} kept"); report(d, lines); sample(d)


def sample(d):
    from edit import voice_track
    t = timeline(d); voice_track(d, t, os.path.join(d, "voice", "voice.mp3")); print("listen:", os.path.abspath(os.path.join(d, "voice", "voice.mp3")))


def own(d, src):
    s = project(d); v = os.path.join(d, "voice"); os.makedirs(v, exist_ok=True); full = os.path.join(v, "own.wav"); ff("-i", src, "-ac", 1, "-ar", 48000, full)
    n = duration(full); tk = [w for l in s["lines"] for w in l["say"].split()]; w, m = fit(tk, hear(full), n); k = 0; lines = []; stamp = hashlib.sha1(open(full, "rb").read()).hexdigest()[:8]
    if m < .6: die(f"only {m:.0%} of the script was heard in that recording. Is it the right file?")
    spans = []
    for l in s["lines"]: c = len(l["say"].split()); spans.append((w[k]["start"], w[k + c - 1]["end"], w[k:k + c])); k += c
    for i, (a, b, ws) in enumerate(spans):
        a0 = max(0, a - .08, (spans[i - 1][1] + a) / 2 if i else 0); b0 = min(n, b + .15, (b + spans[i + 1][0]) / 2 if i < len(spans) - 1 else n); f = f"own_{stamp}_{i:02}.wav"
        ff("-ss", f"{a0:.3f}", "-t", f"{b0 - a0:.3f}", "-i", full, "-af", "afade=t=in:d=0.01", os.path.join(v, f))
        lines.append({"text": s["lines"][i]["say"], "file": f, "duration": round(b0 - a0, 3), "match": m, "words": [{"word": x["word"], "start": round(x["start"] - a0, 3), "end": round(x["end"] - a0, 3)} for x in ws]})
    save(os.path.join(v, "timing.json"), {"lines": lines}); print(f"{m:.0%} of the script matched"); report(d, lines); sample(d)


if __name__ == "__main__":
    a = sys.argv[1:]
    if a[:1] == ["check"]: print("free voice: ready"); [print(f"{n}: {'set' if x else 'not set'}") for n, x in keys().items()]
    elif a[:1] == ["make"] and len(a) == 2: make(a[1])
    elif a[:1] == ["import"] and len(a) == 3: own(a[1], a[2])
    else: print(__doc__)
