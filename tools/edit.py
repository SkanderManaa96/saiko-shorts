"""Cut the video together.
  python edit.py plan <video folder>        prints when every shot starts and how long it must be
  python edit.py animatic <video folder>    a video of labelled cards with the real voice and sound: judge the story before filming
  python edit.py render <video folder>      takes/ + voice + music + captions -> out/<name>.mp4, captions.srt"""
import sys, textwrap
from concurrent.futures import ThreadPoolExecutor
from PIL import Image, ImageDraw, ImageFont
from common import *
W, H = 1080, 1920
COLORS = ["#ffffff", "#8dff9e", "#ff9ae0", "#9fdcff", "#ffc98a"]


def voice_track(d, tl, out):
    n = len(tl["lines"]); ins = []
    for l in tl["lines"]: ins += ["-i", os.path.join(d, "voice", l["file"])]
    f = ";".join(f"[{i}:a]adelay={int(s * 1000)}:all=1[a{i}]" for i, s in enumerate(tl["starts"])) + ";" + "".join(f"[a{i}]" for i in range(n)) + f"amix=inputs={n}:normalize=0,apad=whole_dur={tl['end']}[o]"
    ff(*ins, "-filter_complex", f, "-map", "[o]", "-ar", 48000, out)


def captions(tl, story):
    """Groups of up to 3 words, broken at punctuation, each shown while it is spoken."""
    out = []; who = list((story.get("speakers") or {}).keys()); who = ["narrator"] + [x for x in who if x != "narrator"]
    for l, s, q in zip(tl["lines"], tl["starts"], story["lines"]):
        g = [[]]
        for w in l["words"]:
            g[-1].append(w)
            if re.search(r"[.,!?;:…]$", w["word"]): g.append([])
        for p in filter(None, g):
            k = -(-len(p) // 3); cut = [round(j * len(p) / k) for j in range(k + 1)]
            for a, b in zip(cut, cut[1:]):
                c = p[a:b]; out.append({"a": s + c[0]["start"], "b": s + c[-1]["end"], "t": " ".join(w["word"] for w in c), "col": COLORS[who.index(q.get("who", "narrator")) % len(COLORS)]})
    for a, b in zip(out, out[1:]): a["b"] = b["a"] if b["a"] - a["b"] < .45 else a["b"] + .2
    out[-1]["b"] = min(tl["end"], out[-1]["b"] + .3)
    if " ".join(x["t"] for x in out).split() != " ".join(l["say"] for l in story["lines"]).split(): die("captions do not match the script.")
    return out


def hexa(c, a=255): c = c.lstrip("#"); return tuple(int(c[i:i + 2], 16) for i in (0, 2, 4)) + (a,)


def text_png(text, col, out, size=100, words=None, width=960):
    f = ImageFont.truetype(FONT, size); lines, cur = [], ""
    for w in text.split():
        t = (cur + " " + w).strip()
        if cur and f.getlength(t) > width: lines.append(cur); cur = w
        else: cur = t
    lines.append(cur); im = Image.new("RGBA", (W, int(size * 1.12 * len(lines)) + 60)); dr = ImageDraw.Draw(im); y = 30 + size * .55
    while max(f.getlength(x) for x in lines) > W - 60: size -= 4; f = ImageFont.truetype(FONT, size)
    for x in lines: dr.text((W / 2, y), x, font=f, fill=hexa(col), anchor="mm", stroke_width=max(4, size // 9), stroke_fill=(20, 12, 34, 255)); y += size * 1.12
    im.save(out); return im.height


def srt(cs, path):
    ts = lambda x: (lambda ms: f"{ms // 3600000:02}:{ms // 60000 % 60:02}:{ms // 1000 % 60:02},{ms % 1000:03}")(int(round(x * 1000)))
    open(path, "w", encoding="utf-8", newline="\n").write("".join(f"{i + 1}\n{ts(c['a'])} --> {ts(c['b'])}\n{c['t']}\n\n" for i, c in enumerate(cs)))


def plan(d):
    s = project(d); tl = timeline(d, s)
    if not tl["shots"]:
        for i, (l, a) in enumerate(zip(tl["lines"], tl["starts"])): print(f"{i:2} {a:6.2f}  " + " ".join(f"{w['word']}@{w['start']:.2f}" for w in l["words"]))
        return print(f"end {tl['end']:.2f} s. No shots yet.")
    for x in tl["shots"]:
        t = os.path.join(d, "takes", x["id"] + ".mp4"); have = duration(t) if os.path.exists(t) else None
        print(f"{x['id']:6} {x['start']:6.2f}  {x['dur']:5.2f} s  " + ("not filmed" if have is None else "filmed" if have >= x["dur"] - .04 else f"TOO SHORT by {x['dur'] - have:.2f} s") + f"  {x.get('see', '')}")
    print(f"end {tl['end']:.2f} s, {len(tl['shots'])} shots, longest {max(x['dur'] for x in tl['shots']):.2f} s")


def cards(d, tl, story):
    os.makedirs(os.path.join(d, "out", "cards"), exist_ok=True); cols = ["#26315c", "#5c2649", "#26594a", "#5c4526", "#3f265c"]
    def one(j):
        i, x = j; im = Image.new("RGB", (W, H), cols[i % 5]); dr = ImageDraw.Draw(im); dr.text((W / 2, 330), x["id"], font=ImageFont.truetype(FONT, 190), fill="#ffd640", anchor="mm")
        dr.multiline_text((W / 2, 760), "\n".join(textwrap.wrap(x.get("see", ""), 26)[:7]), font=ImageFont.truetype(FONT, 66), fill="white", anchor="mm", align="center", spacing=16); p = os.path.join(d, "out", "cards", x["id"]); im.save(p + ".png")
        ff("-loop", 1, "-t", f"{x['dur'] + .1:.3f}", "-i", p + ".png", "-r", FPS, "-c:v", "libx264", "-preset", "ultrafast", "-pix_fmt", "yuv420p", p + ".mp4"); return p + ".mp4"
    with ThreadPoolExecutor(4) as ex: return list(ex.map(one, enumerate(tl["shots"])))


def render(d, animatic=False):
    s = project(d); tl = timeline(d, s); sh = tl["shots"]; out = os.path.join(d, "out"); cap = os.path.join(out, "cap"); os.makedirs(cap, exist_ok=True)
    if not sh: die('story.json has no "shots" yet.')
    if animatic: src = cards(d, tl, s)
    else:
        src = [os.path.join(d, "takes", x["id"] + ".mp4") for x in sh]; miss = [x["id"] for x, p in zip(sh, src) if not os.path.exists(p)]
        if miss: die("not filmed yet: " + ", ".join(miss))
        for x, p in zip(sh, src):
            if duration(p) < x["dur"] - .15: die(f'take {x["id"]} is {duration(p):.2f} s but {x["dur"]:.2f} s is needed. Film it again with a longer d.')
    from sound import mix
    au = os.path.join(out, "mix.wav"); mix(d, tl, s, au); cs = captions(tl, s); srt(cs, os.path.join(out, "captions.srt")); font = float(s.get("caption_y", .72)); N = len(sh); ins, f = [], []
    for i, (x, p) in enumerate(zip(sh, src)):
        ins += ["-threads", 1, "-i", p]; fl = f",fade=t=in:st=0:d=0.18:color={x['flash']}" if x.get("flash") else ""
        f.append(f"[{i}:v]fps={FPS},scale={W}:{H},setsar=1,tpad=stop_mode=clone:stop_duration=1,trim=0:{x['dur']:.4f},setpts=PTS-STARTPTS{fl},format=yuv420p[s{i}]")
    f.append("".join(f"[s{i}]" for i in range(N)) + f"concat=n={N}:v=1:a=0[v]")
    # captions as one transparent strip video: a list of pictures with exact times
    hh = 330; blank = os.path.join(cap, "blank.png"); Image.new("RGBA", (W, hh)).save(blank); seq, t = [], 0.0; q = lambda z: round(z * FPS) / FPS
    for i, c in enumerate(cs):
        a, b = q(c["a"]), q(c["b"]); p = os.path.join(cap, f"{i:03}.png"); z = 104; h = text_png(c["t"].upper(), c["col"], p, z)
        while h > hh: z -= 8; h = text_png(c["t"].upper(), c["col"], p, z)
        im = Image.new("RGBA", (W, hh)); g = Image.open(p); im.paste(g, (0, (hh - g.height) // 2)); im.save(p)
        if a > t + 1e-6: seq.append((blank, a - t)); t = a
        if b > t + 1e-6: seq.append((p, b - t)); t = b
    if tl["end"] > t: seq.append((blank, tl["end"] - t))
    lst = os.path.join(cap, "list.txt"); open(lst, "w", encoding="utf-8", newline="\n").write("ffconcat version 1.0\n" + "".join(f"file '{os.path.basename(p)}'\nduration {x:.5f}\n" for p, x in seq) + f"file '{os.path.basename(blank)}'\n")
    ins += ["-f", "concat", "-safe", 0, "-i", lst]; f.append(f"[{N}:v]fps={FPS},format=rgba[c]"); f.append(f"[v][c]overlay=0:{int(H * font - hh / 2)}:eof_action=pass[o0]"); k = N + 1; last = "o0"
    for j, o in enumerate(s.get("overlays", [])):
        b = next((x for x in sh if x["id"] == o["shot"]), None)
        if not b: die(f'overlay: there is no shot "{o["shot"]}".')
        a = b["start"] + float(o.get("at", 0)); e = min(tl["end"], a + float(o.get("for", b["dur"]))); p = os.path.join(cap, f"over{j}.png"); text_png(o["text"], o.get("color", "#ffd640"), p, int(o.get("size", 110)))
        ins += ["-i", p]; f.append(f"[{last}][{k}:v]overlay=0:{int(H * float(o.get('y', .16)))}-overlay_h/2:enable='gte(t,{a:.3f})*lt(t,{e:.3f})'[o{j + 1}]"); last = f"o{j + 1}"; k += 1
    ins += ["-i", au]; f.append(f"[{k}:a]loudnorm=I=-14:TP=-1.5:LRA=11,aresample=48000,alimiter=limit=0.8:level=disabled,atrim=0:{tl['end']}[au]"); fp = os.path.join(out, "filter.txt"); open(fp, "w", encoding="utf-8").write(";\n".join(f))
    name = os.path.join(out, ("animatic" if animatic else re.sub(r"[^a-z0-9]+", "-", s.get("title", "short").lower()).strip("-") or "short") + ".mp4")
    ff(*ins, "-/filter_complex", fp, "-map", f"[{last}]", "-map", "[au]", "-t", tl["end"], "-r", FPS, "-c:v", "libx264", "-preset", "veryfast", "-crf", 24 if animatic else 18, "-pix_fmt", "yuv420p", "-c:a", "aac", "-b:a", "192k", "-movflags", "+faststart", name)
    print("wrote", os.path.abspath(name))


if __name__ == "__main__":
    a = sys.argv[1:]
    if len(a) != 2 or a[0] not in ("plan", "animatic", "render"): print(__doc__)
    elif a[0] == "plan": plan(a[1])
    else: render(a[1], a[0] == "animatic")
