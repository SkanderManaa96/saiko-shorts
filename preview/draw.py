"""Draws what run.mjs wrote: python draw.py <out.txt> <sheet.jpg>. A rough preview, not Roblox's own picture: no real shadows or materials."""
import sys, math
import numpy as np
from PIL import Image, ImageDraw
W, H = 270, 480


def ball(n=10):
    v, f = [], []
    for i in range(n + 1):
        for j in range(n * 2): a, b = math.pi * i / n, math.pi * j / n; v.append((math.sin(a) * math.cos(b) / 2, math.cos(a) / 2, math.sin(a) * math.sin(b) / 2))
    for i in range(n):
        for j in range(n * 2): a, b = i * n * 2 + j, i * n * 2 + (j + 1) % (n * 2); f += [(a, b, a + n * 2), (b, b + n * 2, a + n * 2)]
    return np.array(v), np.array(f)


def tube(n=16, flat=1):
    v = [(s / 2, math.cos(2 * math.pi * k / n) / 2, math.sin(2 * math.pi * k / n) / 2) for s in (-1, 1) for k in range(n)] + [(-.5, 0, 0), (.5, 0, 0)]; f = []
    for k in range(n): q = (k + 1) % n; f += [(k, q, n + k), (q, n + q, n + k), (k, q, 2 * n), (n + k, n + q, 2 * n + 1)]
    return np.array(v), np.array(f)


BV = np.array([(x, y, z) for x in (-.5, .5) for y in (-.5, .5) for z in (-.5, .5)]); BF = np.array([(0, 1, 2), (1, 3, 2), (4, 5, 6), (5, 7, 6), (0, 1, 4), (1, 5, 4), (2, 3, 6), (3, 7, 6), (0, 2, 4), (2, 6, 4), (1, 3, 5), (3, 7, 5)])
tv, tf = tube(); SH = {"Block": (BV, BF), "Ball": ball(), "Cylinder": (tv, tf), "Head": (tv[:, [1, 0, 2]], tf)}


def tri(img, zb, p, z, col, uv=None, tex=None):
    x0, x1, y0, y1 = max(0, int(p[:, 0].min())), min(W - 1, int(p[:, 0].max()) + 1), max(0, int(p[:, 1].min())), min(H - 1, int(p[:, 1].max()) + 1)
    if x0 > x1 or y0 > y1: return
    d = (p[1, 1] - p[2, 1]) * (p[0, 0] - p[2, 0]) + (p[2, 0] - p[1, 0]) * (p[0, 1] - p[2, 1])
    if abs(d) < 1e-9: return
    X, Y = np.meshgrid(np.arange(x0, x1 + 1) + .5, np.arange(y0, y1 + 1) + .5); a = ((p[1, 1] - p[2, 1]) * (X - p[2, 0]) + (p[2, 0] - p[1, 0]) * (Y - p[2, 1])) / d; b = ((p[2, 1] - p[0, 1]) * (X - p[2, 0]) + (p[0, 0] - p[2, 0]) * (Y - p[2, 1])) / d; c = 1 - a - b
    iz = a / z[0] + b / z[1] + c / z[2]; m = (a >= -1e-6) & (b >= -1e-6) & (c >= -1e-6) & (iz > zb[y0:y1 + 1, x0:x1 + 1])
    if tex is not None:
        u, v = ((a * uv[0][i] / z[0] + b * uv[1][i] / z[1] + c * uv[2][i] / z[2]) / iz for i in (0, 1)); q = tex[np.clip((v * tex.shape[0]).astype(int), 0, tex.shape[0] - 1), np.clip((u * tex.shape[1]).astype(int), 0, tex.shape[1] - 1)]; m &= q[..., 3] > 100; img[y0:y1 + 1, x0:x1 + 1][m] = q[..., :3][m]
    else: img[y0:y1 + 1, x0:x1 + 1][m] = col
    zb[y0:y1 + 1, x0:x1 + 1][m] = iz[m]


def face(fr):
    S = 300; im = Image.new("RGBA", (S, S))
    for c, r, rot, st, clip in fr:
        w, h = max(2, int(r[2] * S)), max(2, int(r[3] * S)); g = Image.new("RGBA", (S, S)); x, y = r[0] * S, r[1] * S; d = ImageDraw.Draw(g)
        if st: d.ellipse((x, y, x + w, y + h), outline=c + (255,), width=int(st * S / 400))
        else: d.rounded_rectangle((x, y, x + w, y + h), min(w, h) / 2, fill=c + (255,))
        if rot: g = g.rotate(-rot, center=(x + w / 2, y + h / 2), resample=Image.BICUBIC)
        if clip: k = Image.new("L", (S, S)); ImageDraw.Draw(k).rectangle([clip[0] * S, clip[1] * S, (clip[0] + clip[2]) * S, (clip[1] + clip[3]) * S], fill=255); g.putalpha(Image.composite(g.getchannel("A"), Image.new("L", (S, S)), k))
        im.alpha_composite(g)
    return np.array(im)


def draw(s):
    day = 6 < s["clock"] < 18; sky = np.array([150, 200, 245] if day else [22, 28, 62]); img = np.ones((H, W, 3)) * sky; zb = np.zeros((H, W)); C = s["cam"]; R = np.array(C[3:]).reshape(3, 3); R = R @ np.array([[0, 1, 0], [-1, 0, 0], [0, 0, 1]]); t = math.tan(math.radians(s["fov"]) / 2); amb = np.array(s["amb"]) / 255; sun = np.array([.4, .8, -.45])
    for sh, col, size, cf, see, mat, fr, txt in s["parts"]:
        v, f = SH[sh]; r = np.array(cf[3:]).reshape(3, 3); w = (v * size) @ r.T + cf[:3]; c = (w - C[:3]) @ R
        if (c[:, 2] > -.1).all(): continue
        near = c[:, 2] > -.1; k = np.where(near, .1, -c[:, 2]); p = np.stack([W / 2 + c[:, 0] / k / t * W / 2, H / 2 - c[:, 1] / k / t * W / 2], 1)
        if see < .95:
            for q in f:
                if near[q].any():
                    if sh != "Block": continue
                    n = 16; A_, B_, D_ = w[q]                         # cut big triangles up so those that pass the camera still draw
                    g = [(i / n, j / n) for i in range(n + 1) for j in range(n + 1 - i)]; ix = {k_: i for i, k_ in enumerate(g)}; ww = np.array([A_ + (B_ - A_) * a + (D_ - A_) * b for a, b in g]); cc = (ww - C[:3]) @ R; kk = -cc[:, 2]; pp = np.stack([W / 2 + cc[:, 0] / np.maximum(kk, .1) / t * W / 2, H / 2 - cc[:, 1] / np.maximum(kk, .1) / t * W / 2], 1); nn = np.cross(B_ - A_, D_ - A_); nn = nn / (np.linalg.norm(nn) + 1e-9); L = shade(nn, (A_ + B_ + D_) / 3 - C[:3], col, mat, amb, sun, day)
                    for i in range(n):
                        for j in range(n - i):
                            for T in ((ix[(i / n, j / n)], ix[((i + 1) / n, j / n)], ix[(i / n, (j + 1) / n)]),) + (((ix[((i + 1) / n, j / n)], ix[((i + 1) / n, (j + 1) / n)], ix[(i / n, (j + 1) / n)]),) if i + j < n - 1 else ()):
                                T = list(T)
                                if (kk[T] > .1).all(): tri(img, zb, pp[T], kk[T], L)
                    continue
                a, b, d = w[q]; n = np.cross(b - a, d - a); n = n / (np.linalg.norm(n) + 1e-9); tri(img, zb, p[q], k[q], shade(n, (a + b + d) / 3 - C[:3], col, mat, amb, sun, day))
        if fr and not near.any():
            e = np.array([(.5, .5, -.51), (-.5, .5, -.51), (-.5, -.5, -.51), (.5, -.5, -.51)]) * size; w = e @ r.T + cf[:3]; c = (w - C[:3]) @ R; k = -c[:, 2]; p = np.stack([W / 2 + c[:, 0] / k / t * W / 2, H / 2 - c[:, 1] / k / t * W / 2], 1); uv = np.array([(0, 0), (1, 0), (1, 1), (0, 1)])
            if (np.array(C[:3]) - cf[:3]) @ (r @ np.array([0, 0, -1])) > 0:
                tx = face(fr)
                for q in ([0, 1, 2], [0, 2, 3]): tri(img, zb, p[q], k[q], None, uv[q], tx)
    im = Image.fromarray(np.clip(img, 0, 255).astype("uint8")); d = ImageDraw.Draw(im); d.text((5, 5), s["name"], fill=(255, 60, 60)); d.rectangle((20, int(H * .72) - 22, W - 20, int(H * .72) + 22), outline=(255, 255, 255)); return im


def shade(n, view, col, mat, amb, sun, day):
    if mat == "Neon": return np.array(col)
    if n @ view > 0: n = -n
    return np.array(col) * np.clip(amb * 1.05 + (.55 if day else .3) * max(0, n @ sun) + .12, 0, 1.15)


shots, nums = [], lambda s: [float(x) for x in s.split(",")]
for l in open(sys.argv[1], encoding="utf-8").read().split("\n"):
    k = l.split(" ")
    if k[0] == "SHOT": shots.append({"name": f"{k[1]} {k[2]}", "fov": float(k[3]), "amb": nums(k[4]), "clock": float(k[5]), "parts": []})
    elif k[0] == "CAM": shots[-1]["cam"] = np.array(nums(k[1]))
    elif k[0] == "P": shots[-1]["parts"].append([k[1], nums(k[2]), np.array(nums(k[3])), np.array(nums(k[4])), float(k[5]), k[6], [], None])
    elif k[0] == "F": shots[-1]["parts"][-1][6].append((tuple(int(float(x)) for x in k[1].split(",")), nums(k[2]), float(k[3]), int(k[4]), None if k[5] == "-" else nums(k[5])))
from concurrent.futures import ProcessPoolExecutor
if __name__ == "__main__":
    with ProcessPoolExecutor(4) as ex: ims = list(ex.map(draw, shots))
    n = 8; o = Image.new("RGB", (W * min(n, len(ims)), H * -(-len(ims) // n)))
    for i, im in enumerate(ims): o.paste(im, (i % n * W, i // n * H))
    o.save(sys.argv[2], quality=88)
