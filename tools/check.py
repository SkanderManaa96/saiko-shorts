"""Measure the finished video:  python check.py <video folder> [file.mp4]   Prints pass or look, writes out/checks.md, out/contact.jpg and out/opening.jpg"""
import glob, sys
from concurrent.futures import ThreadPoolExecutor
from common import *


def main(d, vid=None):
    s = project(d); tl = timeline(d, s); out = os.path.join(d, "out")
    if not vid:
        c = [p for p in glob.glob(os.path.join(out, "*.mp4")) if "animatic" not in p]
        if not c: die("there is no finished video in out/ yet.")
        vid = max(c, key=os.path.getmtime)
    with ThreadPoolExecutor(3) as ex:
        a = ex.submit(ff_info, "-i", vid, "-vf", "scale=108:192,blackdetect=d=0.2:pix_th=0.05,freezedetect=n=0.0006:d=1.2", "-af", "ebur128=peak=true", "-f", "null", "-")
        b = ex.submit(ff, "-i", vid, "-vf", f"fps={12 / tl['end']:.5f},scale=225:400,tile=6x2", "-frames:v", 1, os.path.join(out, "contact.jpg")); c = ex.submit(ff, "-t", 3, "-i", vid, "-vf", "fps=4,scale=180:320,tile=6x2", "-frames:v", 1, os.path.join(out, "opening.jpg")); r = a.result(); b.result(); c.result()
    R = []; add = lambda n, ok, x: R.append((n, "pass" if ok else "LOOK", x)); n = duration(vid)
    add("Vertical 1080x1920", "1080x1920" in r, (re.search(r"\d{3,4}x\d{3,4}", r) or ["?"])[0]); add("30 frames a second", " 30 fps" in r, (re.search(r"[\d.]+ fps", r) or ["?"])[0])
    add("Same length as the voice plan", abs(n - tl["end"]) < .15, f"{n:.2f} s, planned {tl['end']:.2f} s"); add("Under 3 minutes (the limit for a Short)", n < 180, f"{n:.1f} s")
    k = re.findall(r"black_start:([\d.]+)", r); add("No black picture", not k, "at " + ", ".join(k) if k else "none"); k = [] if "animatic" in vid else re.findall(r"freeze_start: ([\d.]+)", r); add("No frozen picture", not k, "at " + ", ".join(k) if k else "none")
    I, P = float(re.findall(r"I:\s+(-?[\d.]+|-inf) LUFS", r)[-1]), float(re.findall(r"Peak:\s+(-?[\d.]+|-inf) dBFS", r)[-1]); add("Loudness near -14 LUFS", -16 <= I <= -12.5, f"{I} LUFS"); add("No clipping", P <= -.8, f"peak {P} dB")
    if tl["shots"]: q = [x["dur"] for x in tl["shots"]]; add("Pictures change often", max(q) <= 4, f"{len(q)} shots, longest {max(q):.1f} s"); add("Something new in the first 3 seconds", len(q) > 1 and q[0] <= 3, f"first shot {q[0]:.1f} s")
    p = os.path.join(out, "captions.srt")
    if os.path.exists(p): t = " ".join(x for x in open(p, encoding="utf-8").read().splitlines() if x and not x.isdigit() and "-->" not in x); add("Captions match the script", t.split() == " ".join(l["say"] for l in s["lines"]).split(), f"{len(t.split())} words")
    o = f"# Checks: {os.path.basename(vid)}\n\n| Check | Result | Measured |\n|---|---|---|\n" + "".join(f"| {a} | {b} | {c} |\n" for a, b, c in R); open(os.path.join(out, "checks.md"), "w", encoding="utf-8").write(o); print(o); print("Now look at out/contact.jpg and out/opening.jpg. Numbers do not show a hidden face.")


if __name__ == "__main__":
    if len(sys.argv) in (2, 3): main(*sys.argv[1:])
    else: print(__doc__)
