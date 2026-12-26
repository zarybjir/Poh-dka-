#!/usr/bin/env python3
"""Kreslené předlohy tří ikon do hádanek (tečka, rukavice, KONEC). Samolepku z nich udělá tools/obrazky.py.
Spuštění: python3 tools/kresby/ikony.py <složka>; python3 tools/obrazky.py ikony <složka>"""
import os, sys
from PIL import Image, ImageDraw, ImageFont
Z = 3; K = os.path.join(os.path.dirname(os.path.abspath(__file__)), "../../game"); V = sys.argv[1]; os.makedirs(V, exist_ok=True)
def platno(w=700, h=700): im = Image.new("RGBA", (w*Z, h*Z)); return im, ImageDraw.Draw(im)
def uloz(im, n): im.resize((im.width//Z, im.height//Z), Image.LANCZOS).save(f"{V}/{n}.png")
e = lambda g, x, y, a, b, c: g.ellipse([Z*(x-a), Z*(y-b), Z*(x+a), Z*(y+b)], fill=c)
im, g = platno(); e(g, 350, 350, 300, 290, (40, 32, 62, 255)); e(g, 330, 325, 262, 248, (62, 52, 96, 255)); e(g, 318, 300, 215, 196, (80, 70, 124, 255)); e(g, 235, 205, 72, 46, (226, 224, 255, 255)); e(g, 330, 160, 20, 15, (226, 224, 255, 255)); uloz(im, "tecka")
im, g = platno(); B, S, T = (250, 247, 238, 255), (206, 200, 214, 255), 78
def prst(x0, y0, x1, y1, w, c): g.line([Z*x0, Z*y0, Z*x1, Z*y1], fill=c, width=int(w*Z)); e(g, x0, y0, w/2, w/2, c); e(g, x1, y1, w/2, w/2, c)
P = [(255, 360, 190, 130), (322, 340, 300, 85), (392, 340, 412, 90), (455, 365, 515, 150)]
for q, w in [(p, T+22) for p in P] + [((240, 440, 95, 330), T+24)]: prst(*q, w, (58, 38, 58, 255))
g.rounded_rectangle([Z*204, Z*300, Z*506, Z*545], 90*Z, fill=(58, 38, 58, 255))
for q in P: prst(*q, T, B)
prst(240, 440, 95, 330, T+2, B); g.rounded_rectangle([Z*215, Z*311, Z*495, Z*540], 84*Z, fill=B)
for x in (300, 355, 410): prst(x, 400, x, 470, 11, S)
g.rounded_rectangle([Z*195, Z*535, Z*515, Z*640], 40*Z, fill=(204, 58, 62, 255)); g.rounded_rectangle([Z*215, Z*552, Z*495, Z*575], 11*Z, fill=(236, 120, 112, 255)); e(g, 355, 607, 17, 17, (246, 206, 92, 255)); uloz(im, "rukavice")
im, g = platno(900, 420); f = ImageFont.truetype(f"{K}/ui/pisma/berkshire-swash-latin-400-normal.woff2", 250*Z)
g.rounded_rectangle([20*Z, 40*Z, 880*Z, 380*Z], 40*Z, fill=(244, 232, 204, 255)); g.rounded_rectangle([44*Z, 64*Z, 856*Z, 356*Z], 26*Z, outline=(196, 164, 112, 255), width=7*Z); b = g.textbbox((0, 0), "KONEC", font=f); s = min(1, 740*Z/(b[2]-b[0])); f = f.font_variant(size=int(250*Z*s)); g.text((450*Z, 210*Z), "KONEC", font=f, anchor="mm", fill=(58, 38, 58, 255)); uloz(im, "konec")
