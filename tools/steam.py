"""Obrázky do knihovny Steamu (balicek/steam) z fotek titulní scény: python3 tools/steam.py <složka s fotkami ze steam_foto.gd>"""
import os, sys
from PIL import Image, ImageFilter
S = sys.argv[1]; O = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "balicek", "steam"); os.makedirs(O, exist_ok=True)
f = lambda n: Image.open(f"{S}/{n}.png").convert("RGBA")
def orez(n, box, w, h): return f(n).crop(box).resize((w, h), Image.LANCZOS)
def logo(n, w):
    q = f(n); q = q.crop(q.getbbox()); q = q.resize((w, round(q.height*w/q.width)), Image.LANCZOS); k = max(6, w//45); o = Image.new("RGBA", (q.width + 4*k, q.height + 4*k)); a = Image.new("L", o.size); a.paste(q.getchannel("A"), (2*k, 2*k))
    o.paste((58, 38, 58, 255), (0, 0), a.filter(ImageFilter.MaxFilter(k | 1)).filter(ImageFilter.GaussianBlur(1.2))); o.alpha_composite(q, (2*k, 2*k)); return o
def dej(im, l, x, y): im.alpha_composite(l, (x - l.width//2, y)); return im
dej(orez("svisle", (120, 450, 1000, 1770), 600, 900), logo("logo2", 540), 300, 14).convert("RGB").save(f"{O}/svisle.png")
dej(orez("vodorovne", (90, 190, 1520, 858), 920, 430), logo("logo1", 620), 520, 2).convert("RGB").save(f"{O}/vodorovne.png")
orez("siroke", (0, 0, 2880, 930), 1920, 620).convert("RGB").save(f"{O}/pozadi.png")
logo("logo2", 900).save(f"{O}/logo.png")
