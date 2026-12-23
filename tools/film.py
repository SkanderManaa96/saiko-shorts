"""Film in Roblox Studio (Windows). Studio must be open with the place named in story.json ("place").
  python film.py preview <video> [.1,.8]        rough drawings of every shot without Studio -> sheets/preview.jpg (needs Node.js)
  python film.py draw <video> [a1 ...]          films the shots WITHOUT Studio: a drawn film in takes/ (needs Node.js)
  python film.py connect <video>                which place is connected
  python film.py push <video>                   send the rig, the set, the cast and the shots into the open place
  python film.py play <video>                   start the playtest, wait until the rig is ready
  python film.py still <video> a1 a2@0.6 ...    pictures of shots at a moment -> sheets/still.jpg   (no names: the middle of every shot)
  python film.py check <video> [a1 ...]         looks for hidden faces, people out of the picture, a camera inside a wall
  python film.py roll <video> [a1 ...]          film shots (no names: all) and cut them into takes/
  python film.py stop <video>                   stop the playtest
  python film.py cut <video> a1,a2 <recording>  cut a recording by hand
  python film.py sheet <video>                  three pictures of every take -> sheets/takes.jpg"""
import base64, glob, io, itertools, sys, threading, time
from concurrent.futures import ThreadPoolExecutor
from common import *
LUAU = os.path.join(SKILL, "luau"); ROOT = 'game:GetService("ReplicatedStorage"):FindFirstChild("SaikoShorts")'


def find_server():
    if os.environ.get("STUDIO_MCP"): return os.environ["STUDIO_MCP"]
    c = [p for v in ("LOCALAPPDATA", "PROGRAMFILES", "PROGRAMFILES(X86)") if os.environ.get(v) for p in glob.glob(os.path.join(os.environ[v], "Roblox", "Versions", "*", "StudioMCP.exe"))]
    if not c: die("Roblox Studio's MCP server was not found. Install or update Roblox Studio, or set STUDIO_MCP to its path.")
    return max(c, key=os.path.getmtime)


class Studio:
    """Speaks to Studio's own MCP server: one JSON message a line."""
    def __init__(s, place, cmd=None):
        s.p = subprocess.Popen(cmd or [find_server()], stdin=subprocess.PIPE, stdout=subprocess.PIPE, stderr=subprocess.DEVNULL, bufsize=0); s.n = itertools.count(1); s.lock = threading.Lock(); s.sid = None
        s.rpc("initialize", {"protocolVersion": "2025-03-26", "capabilities": {}, "clientInfo": {"name": "saiko-shorts", "version": "1"}}); s.send({"jsonrpc": "2.0", "method": "notifications/initialized"})
        names = []
        for _ in range(8):
            try: st = json.loads(s.call("list_roblox_studios")[0])["studios"]
            except (ValueError, KeyError): st = []
            names = [x.get("name", "") for x in st]; hit = [x for x in st if os.path.splitext(x.get("name", ""))[0].lower() == os.path.splitext(place)[0].lower()]
            if len(hit) == 1: s.sid = hit[0]["id"]; s.name = hit[0]["name"]; return
            if len(hit) > 1: die(f'"{place}" is open in {len(hit)} Studio windows. Close one of them.')
            time.sleep(1)
        die(f'no Studio window has the place "{place}" open. Open now: {", ".join(names) or "none"}. Is the MCP server switched on in Studio (Assistant, settings, MCP servers)?')

    def send(s, m): s.p.stdin.write((json.dumps(m) + "\n").encode()); s.p.stdin.flush()

    def rpc(s, method, params):
        with s.lock:
            i = next(s.n); s.send({"jsonrpc": "2.0", "id": i, "method": method, "params": params})
            while True:
                row = s.p.stdout.readline()
                if not row: die("Studio closed the connection.")
                try: m = json.loads(row)
                except ValueError: continue
                if m.get("id") == i:
                    if "error" in m: die(f"Studio: {m['error']}")
                    return m["result"]

    def call(s, name, **a):
        if s.sid: a["studio_id"] = s.sid
        r = s.rpc("tools/call", {"name": name, "arguments": a}); c = r.get("content", [])
        return "".join(x.get("text", "") for x in c), [base64.b64decode(x["data"]) for x in c if x.get("type") == "image"], bool(r.get("isError"))

    def luau(s, code, where="Edit"):
        t, _, bad = s.call("execute_luau", code=code, datamodel_type=where)
        if bad: raise RuntimeError(t)
        return t.strip().strip('"')

    def attr(s, k): return s.luau(f'local f={ROOT} local v=f and f:GetAttribute("{k}") return tostring(v==nil and "" or v)', "Client")
    def set(s, k, v): s.luau(f'{ROOT}:SetAttribute("{k}",{json.dumps(v, ensure_ascii=False)}) return 1', "Client")
    def close(s):
        try: s.p.terminate()
        except OSError: pass


def long(src):
    n = 0
    while "]" + "=" * n + "]" in src: n += 1
    return "[" + "=" * n + "[\n" + src + "]" + "=" * n + "]"


def times(d, s, tl):
    """For every shot: its length, the words spoken in it, and who speaks when."""
    actor = {k: v.get("actor", k) for k, v in (s.get("speakers") or {}).items()}; out = []
    for x in tl["shots"]:
        a, b, words, say = x["start"], x["start"] + x["dur"], [], []
        for l, q, t0 in zip(tl["lines"], s["lines"], tl["starts"]):
            for w in l["words"]:
                p, e = t0 + w["start"], t0 + w["end"]
                if a - .02 <= p < b: words.append((clean(w["word"]), max(0, p - a)))
                if e > a and p < b and q.get("lips", True):
                    k = actor.get(q.get("who", "narrator"), q.get("who", "narrator")); p, e = max(0, p - a), min(x["dur"], e - a)
                    if say and say[-1][0] == k and p - say[-1][2] < .12: say[-1] = (k, say[-1][1], e)
                    else: say.append((k, p, e))
        out.append(f'\t["{x["id"]}"] = {{ dur = {x["dur"]:.3f}, words = {{ ' + ", ".join(f"{{ {json.dumps(w, ensure_ascii=False)}, {t:.2f} }}" for w, t in words) + " }, say = { " + ", ".join(f"{{ {json.dumps(k)}, {p:.2f}, {e:.2f} }}" for k, p, e in say) + " } },")
    return "return {\n" + "\n".join(out) + "\n}\n"


def files(d, s, tl):
    r = lambda p: open(p, encoding="utf-8").read(); o = {"Core": r(LUAU + "/Core.luau"), "World": r(LUAU + "/World.luau"), "Time": times(d, s, tl)}
    for n in ("Cast", "Sets", "Shots"):
        p = os.path.join(d, n.lower() + ".luau")
        if not os.path.exists(p): die(f"{p} does not exist yet.")
        o[n] = r(p)
    return o


def run_scene(d, s, moments, only=""):
    """Runs the real scripts in a small stand-in for Roblox (preview/): finds mistakes, bad framing and hidden faces without Studio."""
    import shutil
    P = os.path.join(SKILL, "preview"); node, npm = shutil.which("node"), shutil.which("npm")
    if not node or not npm: die("this needs Node.js (nodejs.org).")
    if not all(os.path.isdir(os.path.join(P, "node_modules", x)) for x in ("luau-web", "three", "puppeteer")):
        print("setting up the preview once (this downloads a small browser)...", flush=True); subprocess.run([npm, "install", "--silent", "--no-audit", "--no-fund"], cwd=P, check=True)
    m = os.path.abspath(os.path.join(d, "out", "preview")); os.makedirs(m, exist_ok=True); os.makedirs(os.path.join(d, "sheets"), exist_ok=True)
    for n, t in files(d, s, timeline(d, s)).items(): open(os.path.join(m, n + ".luau"), "w", encoding="utf-8", newline="\n").write(t)
    o = os.path.join(m, "film.txt" if moments == "film" else "parts.txt")
    r = subprocess.run([node, os.path.join(P, "run.mjs"), m, o, moments, only], cwd=P, capture_output=True, text=True, encoding="utf-8", errors="replace"); print(r.stdout.strip(), flush=True)
    if r.returncode:
        e = next((x for x in r.stderr.splitlines() if "Error" in x), r.stderr[-600:]); g = re.search(r'"(?:rig)"\]:(\d+)', e)
        if g and "is not spoken" not in e: print("near:", open(os.path.join(m, "all.luau"), encoding="utf-8").read().splitlines()[int(g[1]) - 1].strip())
        die("the scripts have a mistake: " + e)
    return P, node, o


def preview(d, s, moments):
    if not re.fullmatch(r"[\d.,]+", moments): die("moments are parts of a shot, such as .1,.5,.9")
    P, _, parts = run_scene(d, s, moments); o = os.path.join(d, "sheets", "preview.jpg")
    subprocess.run([sys.executable, os.path.join(P, "draw.py"), parts, o], check=True); print("look at", os.path.abspath(o))


def draw(d, s, names):
    P, node, parts = run_scene(d, s, "film", ",".join(names)); t = os.path.abspath(os.path.join(d, "takes"))
    if subprocess.run([node, os.path.join(P, "film.mjs"), parts, t, ffmpeg_path()], cwd=P).returncode: die("drawing failed, see above.")
    os.remove(parts); print("takes are in", t)


def push(d, s, st):
    if st.luau('return tostring(game:GetService("RunService"):IsRunning())') == "true": die("a playtest is running. Stop it first.")
    st.luau('local R=game:GetService("ReplicatedStorage") local f=R:FindFirstChild("SaikoShorts") or Instance.new("Folder") f.Name="SaikoShorts" f.Parent=R return 1'); bad = 0
    put = lambda par, cls, n, src: st.luau(f"local p={par} local s=p:FindFirstChild('{n}') if s and s.ClassName~='{cls}' then s:Destroy() s=nil end s=s or Instance.new('{cls}') s.Name='{n}' s.Source={long(src)} s.Parent=p local f,e=loadstring(s.Source) return f and 'ok' or tostring(e)")
    for n, src in files(d, s, timeline(d, s)).items(): r = put(ROOT, "ModuleScript", n, src); bad += r != "ok"; print(n, r)
    r = put('game:GetService("StarterPlayer").StarterPlayerScripts', "LocalScript", "SaikoFilm", open(LUAU + "/Film.luau", encoding="utf-8").read()); print("SaikoFilm", r)
    if bad or r != "ok": die("fix the lines above and push again.")


def play(st):
    st.luau(f'{ROOT}:SetAttribute("Filming",true) return 1'); st.call("start_stop_play", is_start=True)
    for _ in range(45):
        try:
            if st.attr("Ready") == "true":
                p = st.attr("Problem"); 
                if p: die("the scene has a mistake:\n" + p)
                return print("ready to film")
        except RuntimeError: pass
        time.sleep(1)
    die("the rig did not start within 45 seconds. Look at Studio's output window.")


def stop(st):
    st.call("start_stop_play", is_start=False)
    for _ in range(15):
        try: st.luau(f'{ROOT}:SetAttribute("Filming",nil) return 1'); return print("stopped")
        except RuntimeError: time.sleep(1)


def tall(im):
    from PIL import Image
    im = im.transpose(Image.ROTATE_90); w = min(im.width, int(im.height * 9 / 16)); h = int(w * 16 / 9); return im.crop(((im.width - w) // 2, (im.height - h) // 2, (im.width + w) // 2, (im.height + h) // 2))


def grid(ims, out, n=6, size=(270, 480)):
    from PIL import Image, ImageDraw
    o = Image.new("RGB", (size[0] * min(n, len(ims)), size[1] * -(-len(ims) // n)))
    for k, (name, im) in enumerate(ims): im = im.resize(size); ImageDraw.Draw(im).text((6, 6), name, fill=(255, 40, 40)); o.paste(im, (k % n * size[0], k // n * size[1]))
    os.makedirs(os.path.dirname(out), exist_ok=True); o.save(out, quality=86); print("look at", os.path.abspath(out))


def still(d, st, names, tl):
    from PIL import Image
    ims = []
    for x in names or [f'{q["id"]}@{q["dur"] / 2:.2f}' for q in tl["shots"]]:
        x = x if "@" in x else x + "@0.5"; n0 = st.attr("RollDone"); st.set("Roll", ""); st.set("Roll", x); t = time.time()
        while st.attr("RollDone") == n0 and time.time() - t < 6 and not st.attr("Problem"): time.sleep(.1)
        p = st.attr("Problem")
        if p: print(p); continue
        time.sleep(float(x.split("@")[1]) + .25); r = st.call("screen_capture", capture_id="saiko", datamodel_type="Client")
        if r[1]: ims.append((x, tall(Image.open(io.BytesIO(r[1][0])).convert("RGB")))); os.makedirs(os.path.join(d, "sheets"), exist_ok=True); ims[-1][1].save(os.path.join(d, "sheets", x.replace("@", "_") + ".png"))
        else: print(x, "no picture:", r[0][:200])
    if ims: grid(ims, os.path.join(d, "sheets", "still.jpg"))


def check(st, names, tl):
    names = names or [x["id"] for x in tl["shots"]]; st.set("Report", ""); st.set("Check", ""); st.set("Check", ",".join(names)); t = time.time()
    while time.time() - t < 40:
        r = st.attr("Report")
        if r: return print(r)
        time.sleep(.5)
    die("the check gave no answer.")


def recording(rid):
    for _ in range(20):
        for v in ("LOCALAPPDATA", "TEMP", "USERPROFILE"):
            if os.environ.get(v):
                g = glob.glob(os.path.join(os.environ[v], "Roblox", "**", rid + "*", "*.mp4"), recursive=True) + glob.glob(os.path.join(os.environ[v], "Roblox", "**", rid + "*.mp4"), recursive=True)
                if g: return max(g, key=os.path.getmtime)
        time.sleep(.5)
    die(f"the recording {rid} was not found. Use: film.py cut <video> <shots> <recording.mp4>")


def roll(d, st, names, tl):
    q = {x["id"]: x["dur"] for x in tl["shots"]}; names = names or list(q); wrong = [n for n in names if n not in q]
    if wrong: die("no shot called " + ", ".join(wrong))
    batch, cur, t = [], [], 0
    for n in names:                                     # Studio records about 30 seconds at a time
        c = q[n] + .9
        if cur and t + c > 22: batch.append(cur); cur, t = [], 0
        cur.append(n); t += c
    for b in batch + [cur]:
        n0 = st.attr("RollDone"); st.set("Roll", ""); r = st.call("video_capture", is_start=True, datamodel_type="Client")
        if r[2]: die("Studio could not start recording: " + r[0][:300])
        st.set("Roll", ",".join(b)); t = time.time()
        while st.attr("RollDone") == n0 and time.time() - t < 45: time.sleep(.5)
        txt = st.call("video_capture", is_start=False, datamodel_type="Client")[0]; p = st.attr("Problem")
        if p: die("a shot has a mistake:\n" + p)
        g = re.search(r'recording_id"?\s*[:=]\s*"?([\w-]+)', txt)
        if not g: die("Studio gave no recording: " + txt[:300])
        cut(d, b, recording(g[1]))


def segments(src):
    """Times between the pink slates."""
    import numpy as np
    raw = ff("-i", src, "-vf", "fps=60,scale=8:8", "-f", "rawvideo", "-pix_fmt", "rgb24", "-"); a = np.frombuffer(raw, np.uint8).reshape(-1, 64, 3).astype(int); pink = ((a[..., 0] > 200) & (a[..., 2] > 200) & (a[..., 1] < 70)).mean(1) > .6; out, st, seen = [], None, False
    for i, x in enumerate(list(pink) + [True]):
        if x:
            if st is not None and i - st > 9: out.append((st / 60, i / 60))
            st, seen = None, True
        elif st is None and seen: st = i
    return out


def cut(d, names, src):
    seg = segments(src)
    if len(seg) != len(names): die(f"found {len(seg)} shots in the recording but expected {len(names)} ({', '.join(names)}). Film them again.")
    os.makedirs(os.path.join(d, "takes"), exist_ok=True)
    for n, (a, b) in zip(names, seg):
        o = os.path.join(d, "takes", n + ".mp4"); ff("-ss", f"{a + .02:.3f}", "-t", f"{b - a - .05:.3f}", "-i", src, "-an", "-vf", f"transpose=2,scale=1080:1920:flags=lanczos:force_original_aspect_ratio=increase,crop=1080:1920,fps={FPS},setsar=1", "-c:v", "libx264", "-preset", "veryfast", "-crf", 15, "-pix_fmt", "yuv420p", o); print(f"{n} {b - a:.2f} s")


def sheet(d, tl):
    from PIL import Image
    def one(j): x, k = j; p = os.path.join(d, "takes", x["id"] + ".mp4"); t = x["dur"] * k; return f'{x["id"]} {t:.1f}', Image.open(io.BytesIO(ff("-ss", f"{t:.2f}", "-i", p, "-frames:v", 1, "-vf", "scale=270:480", "-f", "image2pipe", "-c:v", "png", "-"))).convert("RGB")
    with ThreadPoolExecutor(4) as ex: grid(list(ex.map(one, [(x, k) for x in tl["shots"] if os.path.exists(os.path.join(d, "takes", x["id"] + ".mp4")) for k in (.05, .5, .92)])), os.path.join(d, "sheets", "takes.jpg"), 9, (200, 356))


if __name__ == "__main__":
    a = sys.argv[1:]
    if len(a) < 2 or a[0] not in ("preview", "draw", "connect", "push", "play", "still", "check", "roll", "stop", "cut", "sheet"): print(__doc__); sys.exit()
    m, d, rest = a[0], a[1], a[2:]; s = project(d)
    if m == "cut": cut(d, rest[0].split(","), rest[1])
    elif m == "preview": preview(d, s, rest[0] if rest else ".05,.85")
    elif m == "draw": draw(d, s, rest)
    elif m == "sheet": sheet(d, timeline(d, s))
    else:
        if not s.get("place"): die('story.json needs "place": the name of the Studio place to film in.')
        st = Studio(s["place"])
        try:
            if m == "connect": print("connected to", st.name)
            elif m == "push": push(d, s, st)
            elif m == "play": play(st)
            elif m == "stop": stop(st)
            elif m == "still": still(d, st, rest, timeline(d, s))
            elif m == "check": check(st, rest, timeline(d, s))
            elif m == "roll": roll(d, st, rest, timeline(d, s))
        except RuntimeError as e: die("Studio: " + str(e)[:1200])
        finally: st.close()
