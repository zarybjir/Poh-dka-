"""Ikona hry z rendrů modelů: python3 tools/ikona.py <složka s rendery ikon>"""
import os, sys
import numpy as np
from PIL import Image, ImageDraw, ImageFilter
S = sys.argv[1]; W = 1024; y, x = np.mgrid[0:W, 0:W]/W
h = ((np.arctan2(y-.5, x-.5)/np.pi/2+.5+np.hypot(x-.5, y-.5)*.5) % 1)*6
rgb = np.clip(np.dstack([np.abs(h-3)-1, 2-np.abs(h-2), 2-np.abs(h-4)]), 0, 1)*.42+.58
im = Image.fromarray((rgb*255).astype("uint8")).convert("RGBA"); m = Image.new("L", (W, W)); ImageDraw.Draw(m).rounded_rectangle((24, 24, W-24, W-24), 200, fill=255)
o = Image.new("RGBA", (W, W)); o.paste(im, (0, 0), m)
def put(n, h, cx, cy, rot=0):
    q = Image.open(f"{S}/{n}.png").convert("RGBA"); q = q.crop(q.getbbox()); q = q.resize((int(q.width*h/q.height), h), Image.LANCZOS).rotate(rot, expand=True, resample=Image.BICUBIC)
    ex = Image.new("L", (q.width+60, q.height+60)); ex.paste(q.getchannel("A"), (30, 30)); ink = ex.filter(ImageFilter.MaxFilter(23)).filter(ImageFilter.GaussianBlur(1.5)); px, py = int(cx-ex.width/2), int(cy-ex.height/2)
    t = Image.new("RGBA", (W, W)); t.paste(Image.new("RGBA", ex.size, (58, 38, 58, 255)), (px, py), ink); o.alpha_composite(t); t = Image.new("RGBA", (W, W)); t.paste(q, (px+30, py+30)); o.alpha_composite(t)
put("kniha_velka", 700, 512, 400); put("lucinka", 610, 300, 590); put("anicka", 590, 730, 600); put("kubik", 610, 515, 655)
o.putalpha(Image.fromarray(np.minimum(np.asarray(o.getchannel("A")), np.asarray(m)))); ImageDraw.Draw(o).rounded_rectangle((24, 24, W-24, W-24), 200, outline=(58, 38, 58, 255), width=26)
o.resize((512, 512), Image.LANCZOS).save(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "game", "ui", "ikona.png"))
