"""Ikony a obrázky z herních modelů.
python3 tools/obrazky.py ikony <složka s rendery>   -> game/ui/ikony (samolepky s obrysem)
python3 tools/obrazky.py sceny <složka>             -> game/ui/obrazky (jpg)
Rendery: godot --path game -- --obrazovka=ikony|sceny --snimek=<složka>; úrovně: --uroven=u11 --mista=x:z --barva=1 --bez_hud=1 --snimek=..."""
import glob, os, sys
import numpy as np
from PIL import Image, ImageDraw, ImageFilter
from scipy import ndimage as nd
R = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "game", "ui"); INK = np.array([58, 38, 58])/255.
KTERE = ("kotatko stenatko kachnatko dracek cep_ pismeno_ slabika_ perina baterka velryba motyl vlak lod_papirova polstare lampa_stolni hrnicek pastelka_velka svicen tvar_ kubik anicka lucinka kankal_barevny medved rak pes kankal sova zajic jezibaba brcal skvarek rampouch kral princezna pernicek jezek zaba permonik snehulak mysak jiskra kapka stetec zamek srdicko klic krystal_maly mrkev rohlik rybicka jablko "
         "brana bedna__led chaloupka_pernik deska dlazdice_hvezda dort_obzor dvere_barevne had_velky hodiny_velke houba_pruzna houba_zvuk hrad kalamarnik kalisek kaminky kosa kost_velka koule_snih kvetina med_hrnec mlyn most_drevo mostek_kamenny ohniste podstavec rosa skala_1 skala_tunel pismeno_VEL stena_led svicka velka_kanka vlk zrcadlo pozvanka darecek darecky mlyn "
         "dusicka otaznik poupe tecka rukavice konec knizka bedna zvonek syr klubko koruna houba_jedla lucerna truhla sud ozubene_kolo_ vedro").split()
def samolepka(im, n):
    im = im.convert("RGBA"); im = im.crop(im.getbbox()); W = 1024; s = (W-128)/max(im.size); im = im.resize((max(1, round(im.width*s)), max(1, round(im.height*s))), Image.LANCZOS)
    c = Image.new("RGBA", (W, W)); c.paste(im, ((W-im.width)//2, (W-im.height)//2)); p = np.asarray(c).astype(float)/255; a = p[..., 3]; rgb = p[..., :3]/np.maximum(a, 1e-3)[..., None]*(a > 0)[..., None] if False else p[..., :3]
    d = nd.distance_transform_edt(a < .5); ink = np.clip(13-d, 0, 1); bi = np.clip(36-d, 0, 1); sh = nd.gaussian_filter(np.roll(bi, 10, 0), 8)*.35
    if n == "kapka": y = np.linspace(0, 1, W)[:, None, None]; rgb = rgb*((1-y)*np.array([.45, .80, 1.25])+y*np.array([.12, .45, 1.1]))
    o = np.ones((W, W, 3))*INK; A = sh; o = o*(1-bi[..., None])+np.array([1, .985, .94])*bi[..., None]; A = np.maximum(A, bi); o = o*(1-ink[..., None])+INK*ink[..., None]; o = o*(1-a[..., None])+np.clip(rgb, 0, 1)*a[..., None]
    q = np.dstack([o*A[..., None], A]); q = np.dstack([nd.zoom(q[..., i].reshape(256, 4, 256, 4).mean((1, 3)), 1) for i in range(4)]); q[..., :3] /= np.maximum(q[..., 3:], 1e-3)
    Image.fromarray((np.clip(q, 0, 1)*255).astype(np.uint8)).save(f"{R}/ikony/{n}.png", optimize=True)
JMENO = {"dort_obzor": "dort"}      # obrázek se ve hře jmenuje jinak než model
def _plocha(kresli, w=600, h=600):
    im = Image.new("RGBA", (w*3, h*3)); kresli(ImageDraw.Draw(im)); return im.resize((w, h), Image.LANCZOS)
def nota():
    def k(g):
        c = (120, 74, 200, 255)
        for x, y in ((470, 1330), (1150, 1180)): g.ellipse((x-240, y-170, x+240, y+170), c); g.ellipse((x-150, y-120, x+20, y-20), (176, 134, 236, 255))
        g.rectangle((620, 420, 700, 1330), c); g.rectangle((1300, 270, 1380, 1180), c); g.polygon([(620, 380), (1380, 210), (1380, 480), (620, 650)], c)
    return _plocha(k)
def nitka():      # tři nitky a přestřižené konce
    def k(g):
        for i, x in enumerate((420, 900, 1380)):
            g.line((x, 80, x, 700-i*60), (210, 60, 70, 255), 60); g.line((x, 1000-i*40, x, 1720), (210, 60, 70, 255), 60)
            for d in (-90, 0, 90): g.line((x, 700-i*60, x+d, 800-i*60), (210, 60, 70, 255), 26); g.line((x, 1000-i*40, x+d, 900-i*40), (210, 60, 70, 255), 26)
    return _plocha(k)
def gejzir():
    def k(g):
        a, b = (74, 176, 246, 255), (200, 236, 255, 255); g.rounded_rectangle((690, 420, 1110, 1640), 120, a); g.rounded_rectangle((790, 520, 880, 1560), 45, b)
        for x, y, r in ((480, 470, 210), (900, 330, 270), (1320, 470, 210)): g.ellipse((x-r, y-r, x+r, y+r), a); g.ellipse((x-r*.5, y-r*.6, x, y-r*.1), b)
        for x in (420, 700, 900, 1100, 1380): g.ellipse((x-190, 1480, x+190, 1760), b)
    return _plocha(k)
def obrys():      # dětský obrys na papíře
    im = Image.open(f"{R}/ikony/kubik.png").convert("RGBA").resize((600, 600)); a = np.asarray(im)[..., 3] > 128; d = nd.distance_transform_edt(a); o = np.zeros((600, 600, 4), np.uint8); o[a] = (250, 246, 232, 255); o[(d > 0) & (d < 16)] = (96, 84, 200, 255); return Image.fromarray(o)
def hreben():
    im = Image.new("RGBA", (700, 420)); g = ImageDraw.Draw(im); g.rounded_rectangle((20, 20, 680, 150), 60, (226, 120, 60, 255))
    for i in range(12): x = 34+i*54; g.rounded_rectangle((x, 100, x+34, 400-abs(i-5.5)*4), 16, (240, 146, 76, 255))
    g.rounded_rectangle((20, 20, 680, 130), 55, (240, 146, 76, 255)); g.rounded_rectangle((60, 40, 500, 62), 11, (255, 206, 150, 255))
    for x in (180, 350, 520): g.ellipse((x-24, 72, x+24, 118), (255, 226, 120, 255))
    return im
if sys.argv[1] == "ikony":
    for f in sorted(glob.glob(sys.argv[2]+"/*.png")):
        n = os.path.basename(f)[:-4]
        if any(n == k or (k.endswith("_") and n.startswith(k)) for k in KTERE): samolepka(Image.open(f), JMENO.get(n, n))
    for n, f in (("hreben", hreben), ("nota", nota), ("nitka", nitka), ("gejzir", gejzir), ("obrys", obrys)): samolepka(f(), n)
else:
    for f in sorted(glob.glob(sys.argv[2]+"/*.png")):
        im = Image.open(f).convert("RGB"); im.thumbnail((900, 900), Image.LANCZOS); im.save(f"{R}/obrazky/{os.path.basename(f)[:-4]}.jpg", quality=88)
