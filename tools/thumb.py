"""Thumbnail from your own filmed picture:
  python thumb.py <video folder> <picture.png or shot@seconds> "TOP WORDS" ["BOTTOM WORDS"] [--zoom 1.2] [--x 0.5] [--y 0.45] [--wide]
Writes out/thumbnail.png (1080x1920, or 1280x720 with --wide) and out/thumbnail_small.jpg, how it looks on a phone."""
import argparse, sys
from PIL import Image, ImageDraw, ImageEnhance, ImageFont
from common import *


def words(d, t, y, W, col, big, room):
    z = big
    while ImageFont.truetype(FONT, z).getlength(t) > W * .92 or z > room: z -= 4
    d.text((W / 2, y), t, font=ImageFont.truetype(FONT, z), fill=col, anchor="mm", stroke_width=max(8, z // 7), stroke_fill="#140c22")


def main():
    p = argparse.ArgumentParser(); p.add_argument("dir"); p.add_argument("pic"); p.add_argument("top"); p.add_argument("bottom", nargs="?", default="")
    p.add_argument("--zoom", type=float, default=1.0); p.add_argument("--x", type=float, default=.5); p.add_argument("--y", type=float, default=.5); p.add_argument("--wide", action="store_true"); a = p.parse_args(); W, H = (1280, 720) if a.wide else (1080, 1920); out = os.path.join(a.dir, "out"); os.makedirs(out, exist_ok=True); src = a.pic
    if not os.path.exists(src):
        if "@" not in src: die(f"{src} was not found. Give a picture, or a shot and a time such as a3@0.8")
        n, t = src.split("@"); v = os.path.join(a.dir, "takes", n + ".mp4"); src = os.path.join(out, "thumb_source.png")
        if not os.path.exists(v): die(f"there is no take {v}")
        ff("-ss", t, "-i", v, "-frames:v", 1, src)
    im = Image.open(src).convert("RGB"); k = max(W / im.width, H / im.height) * a.zoom; im = im.resize((round(im.width * k), round(im.height * k)), Image.LANCZOS); x, y = round((im.width - W) * a.x), round((im.height - H) * a.y); im = im.crop((x, y, x + W, y + H))
    im = ImageEnhance.Contrast(ImageEnhance.Color(im).enhance(1.18)).enhance(1.06); g = Image.new("L", (1, H)); g.putdata([int(150 * max(0, 1 - q / (H * .24), (1 if a.bottom else 0) * (1 - (H - q) / (H * .3)))) for q in range(H)]); im.paste(Image.new("RGB", (W, H), "#140c22"), (0, 0), g.resize((W, H)))
    d = ImageDraw.Draw(im); words(d, a.top.upper(), H * .125, W, "#ffffff", int(H * .11), H * .2)
    if a.bottom: words(d, a.bottom.upper(), H * .845, W, "#ffd21f", int(H * .11), H * .2)
    im.save(os.path.join(out, "thumbnail.png")); s = Image.new("RGB", (560, 420), "#181818"); q = im.resize((round(W * 380 / H), 380) if not a.wide else (330, 186)); s.paste(q, (20, 20)); q = im.resize((round(W * 200 / H), 200) if not a.wide else (168, 94)); s.paste(q, (380, 20)); s.save(os.path.join(out, "thumbnail_small.jpg"), quality=90); print("look at", os.path.abspath(os.path.join(out, "thumbnail.png")), "and thumbnail_small.jpg")


if __name__ == "__main__": main()
