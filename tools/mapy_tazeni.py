#!/usr/bin/env python3
"""Mapy oblastí pro tažení: stínovaný reliéf nad ortofotem v tlumených barvách, voda, lesy a silnice.
Použití: mapy_tazeni.py [oblast ...]  ->  game/ui/mapa_<oblast>.webp"""
import json, os, subprocess, sys
import numpy as np
from PIL import Image
Image.MAX_IMAGE_PIXELS = None
G = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "game")
N = 4096
OUT = 1536

def zst(p):
    try:
        import zstandard
        return zstandard.ZstdDecompressor().decompressobj().decompress(open(p, "rb").read())
    except ImportError:
        return subprocess.run(["zstd", "-dc", p], check=True, capture_output=True).stdout

def down(a, n):
    k = a.shape[0] // n
    return a[:n * k, :n * k].reshape(n, k, n, k, *a.shape[2:]).mean((1, 3))

def make(r):
    d = f"{G}/regions/{r}/"
    m = json.load(open(d + "meta.json"))
    raw = np.frombuffer(zst(d + "height.zst"), "<u2")
    n = int(len(raw) ** 0.5)
    h = raw.reshape(n, n).astype(np.float32) / 65535 * (m["h_max"] - m["h_min"]) + m["h_min"]
    im = Image.fromarray(h).resize((OUT, OUT), Image.BOX)
    h = np.asarray(im)
    px = m["size"] / OUT
    city = os.path.exists(d + "mesto_vyska.zst")
    gy, gx = np.gradient(h, px)
    ex = 1.25 if not city else 3.0
    nz = 1 / np.sqrt(1 + (gx * ex) ** 2 + (gy * ex) ** 2)
    nx, ny = -gx * ex * nz, -gy * ex * nz
    L = np.array([-0.55, -0.55, 0.63]); L /= np.linalg.norm(L)
    sh = np.clip(nx * L[0] + ny * L[1] + nz * L[2], 0, 1)
    soft = np.asarray(Image.fromarray(h).resize((48, 48), Image.BOX).resize((OUT, OUT), Image.BICUBIC))
    ridge = np.clip((h - soft) / 160, -1, 1)
    mk = Image.open(d + "masks.png").convert("RGBA").split()       # po kanálech, aby průhlednost nemíchala ostatní
    mk = np.stack([np.asarray(c.resize((OUT, OUT), Image.BOX)) for c in mk], -1).astype(np.float32) / 255
    if os.path.exists(d + "albedo.webp"):
        a = np.asarray(Image.open(d + "albedo.webp").convert("RGB").resize((OUT, OUT), Image.LANCZOS)).astype(np.float32) / 255
    else:
        a = np.full((OUT, OUT, 3), 0.42, np.float32)
        t = np.frombuffer(zst(d + "mesto_vyska.zst"), "<u2")
        k = int(len(t) ** 0.5)
        t = np.asarray(Image.fromarray(t.reshape(k, k).astype(np.float32) / 65535 * (m["h_max"] - m["h_min"]) + m["h_min"]).resize((OUT, OUT), Image.BOX))
        b = np.clip((t - h) / 60, 0, 1)
        a += (b ** 0.6)[..., None] * 0.38
        a = np.where(mk[..., :1] > 0.3, a * [0.62, 0.80, 0.55], a)
        ty, tx = np.gradient(t, px)
        sh = np.clip(0.72 - (tx + ty) * 0.35, 0.25, 1.2)
        if r == "dubaj": a *= [1.12, 1.02, 0.84]
    l = a @ np.array([0.3, 0.59, 0.11])
    c = l[..., None] * 0.55 + a * 0.45                       # tlumené barvy
    c = np.clip((c - 0.08) * 1.25 + 0.10, 0, 1)
    c = c * (0.35 + 0.95 * sh[..., None]) * (1 + 0.22 * ridge[..., None])
    if not city: c = np.where((mk[..., :1] > 0.4), c * [0.72, 0.86, 0.72], c)
    w = np.clip((mk[..., 2:3] - 0.42) / 0.16, 0, 1)
    if city:
        wl = np.clip((h[..., None] < 0.5).astype(np.float32), 0, 1); w = np.maximum(w, wl * (mk[..., 2:3] > 0.3))
    c = c * (1 - w) + np.array([0.075, 0.150, 0.205]) * w
    rd = np.clip((mk[..., 3:4] - 0.46) / 0.1, 0, 1) if mk[..., 3].min() < 0.9 else 0
    c = c * (1 - rd * 0.45) + np.array([0.80, 0.74, 0.60]) * rd * 0.45
    st = 200 if not city else 1e9                            # vrstevnice
    f = np.abs(((h / st + 0.5) % 1) - 0.5) * st / np.maximum(np.hypot(gx, gy) * px, 1e-3)
    c *= 1 - 0.20 * np.clip(1.1 - f, 0, 1)[..., None] * (1 - w)
    yy, xx = np.mgrid[0:OUT, 0:OUT] / OUT * 2 - 1
    c *= (1 - 0.35 * np.clip(np.maximum(abs(xx), abs(yy)) - 0.72, 0, 1) / 0.28)[..., None]
    Image.fromarray((np.clip(c, 0, 1) * 255).astype(np.uint8)).save(f"{G}/ui/mapa_{r}.webp", quality=86, method=6)
    print(r, n, os.path.getsize(f"{G}/ui/mapa_{r}.webp"))

for r in sys.argv[1:] or ["hallstatt", "glockner", "geiranger", "eiger", "zion", "yosemite", "fitzroy", "newyork", "dubaj"]: make(r)
