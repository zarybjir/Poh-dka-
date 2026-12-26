#!/usr/bin/env python3
"""Vozidla, lodě a drobné rekvizity pro městské mapy (vše procedurálně, bez textur).

Spuštění:  python rekvizity.py [jméno ...]            vytvoří modely a veci.json
           python rekvizity.py --nahled KAM jméno ... vykreslí náhled v Blenderu (modul bpy)

Jeden mesh, jeden povrch. COLOR = lineární barva (alfa 0 = lak, který hra přebarví),
UV = metry, UV2 = (drsnost, kovovost); UV2.x > 1.5 značí světlo:
2 bílý světlomet, 3 červené koncové, 4 teplá lampa / okno, 5 červený maják, 6 zelené.
Barva u světel je denní vzhled (nesvítícího) povrchu.
Dopředu = -Z, počátek na zemi uprostřed (lodě: na čáře ponoru).
"""
import json, math, os, random, struct, sys
import numpy as np

KAM = os.path.normpath(os.path.join(os.path.dirname(os.path.abspath(__file__)), '../../game/models/city/veci'))

# ------------------------------------------------------------------ materiály


def lin(h):
    h = h.lstrip('#')
    v = np.array([int(h[i:i + 2], 16) / 255 for i in (0, 2, 4)])
    return np.where(v <= .04045, v / 12.92, ((v + .055) / 1.055) ** 2.4)


class Mat:
    __slots__ = ('c', 'r', 'm', 'a')

    def __init__(s, c, r=.6, m=0., a=1.):
        s.c = lin(c) if isinstance(c, str) else np.array(c, float)
        s.r, s.m, s.a = r, m, a

    def x(s, k):
        return Mat(np.clip(s.c * k, 0, 1), s.r, s.m, s.a)


LAK = Mat('#e4e5e6', .28, 0, 0)            # přebarvitelný lak
SKLO = Mat('#14191d', .06)
GUMA = Mat('#17181a', .85)
PLAST = Mat('#1f2123', .6)
CERNA = Mat('#0d0e0f', .8)
CHROM = Mat('#c3c6c9', .22, .9)
RAFEK = Mat('#a4a8ac', .35, .7)
RAFEK2 = Mat('#33363a', .5, .4)
SPZ = Mat('#e9e6d6', .5)
OCEL = Mat('#8d9296', .5, .6)
ZINEK = Mat('#a9adaf', .5, .5)
BILA = Mat('#e9e9e5', .45)
S_BILE = Mat('#a9b1b7', 2)
S_CERV = Mat('#8c0f12', 3)
S_TEPLE = Mat('#e8dcb8', 4)
S_OKNO = Mat('#2b3036', 4)
S_MAJAK = Mat('#b01512', 5)
S_ZEL = Mat('#1d8a4b', 6)

# ------------------------------------------------------------------ síť


def V(*a):
    return np.array(a, float)


class Sit:
    """Seznam trojúhelníků; vyhlazovací skupina g (0 = ploché hrany)."""
    _g = 0

    def __init__(s):
        s.P, s.M, s.G, s.UV, s.N, s.K = [], [], [], [], [], []

    @classmethod
    def sk(cls):
        cls._g += 1
        return cls._g

    def tri(s, a, b, c, mat, g=0, uv=None, n=None, k=None):
        """k = násobiče barvy v rozích"""
        a, b, c = (np.asarray(q, float) for q in (a, b, c))
        if np.linalg.norm(np.cross(b - a, c - a)) < 2e-7:
            return
        s.P.append((a, b, c)); s.M.append(mat); s.G.append(g); s.UV.append(uv); s.N.append(n); s.K.append(k)

    def quad(s, a, b, c, d, mat, g=0, uv=None, k=None):
        a, b, c, d = (np.asarray(q, float) for q in (a, b, c, d))
        u = uv or [None] * 4
        k = k or [None] * 4
        t = lambda i, j, l: ([u[i], u[j], u[l]] if uv else None, None, [k[i], k[j], k[l]] if k[0] is not None else None)
        if np.linalg.norm(a - c) <= np.linalg.norm(b - d) + 1e-6:
            s.tri(a, b, c, mat, g, *t(0, 1, 2)); s.tri(a, c, d, mat, g, *t(0, 2, 3))
        else:
            s.tri(a, b, d, mat, g, *t(0, 1, 3)); s.tri(b, c, d, mat, g, *t(1, 2, 3))

    def poly(s, pts, mat, g=0):
        """Rovinný mnohoúhelník (i nekonvexní), proti směru hodin z líce."""
        pts = [np.asarray(p, float) for p in pts]
        n = sum(np.cross(pts[i], pts[(i + 1) % len(pts)]) for i in range(len(pts)))
        n = n / (np.linalg.norm(n) + 1e-12)
        ix = list(range(len(pts)))
        while len(ix) > 3:
            best = None
            for q in range(len(ix)):
                a, b, c = (pts[ix[q - 1]], pts[ix[q]], pts[ix[(q + 1) % len(ix)]])
                cr = np.dot(np.cross(b - a, c - b), n)
                if cr < 1e-10:
                    continue
                if any(all(np.dot(np.cross(w - v, pts[o] - v), n) > 1e-9 for v, w in ((a, b), (b, c), (c, a)))
                       for o in ix if o not in (ix[q - 1], ix[q], ix[(q + 1) % len(ix)])):
                    continue
                e = [np.linalg.norm(b - a), np.linalg.norm(c - b), np.linalg.norm(a - c)]
                kv = cr / (sum(x * x for x in e) + 1e-12)
                if best is None or kv > best[0]:
                    best = (kv, q)
            if best is None:
                del ix[0]
                continue
            q = best[1]
            s.tri(pts[ix[q - 1]], pts[ix[q]], pts[ix[(q + 1) % len(ix)]], mat, g)
            del ix[q]
        s.tri(*(pts[i] for i in ix), mat, g)

    def pas(s, A, B, mat, g=0, zavri=False):
        """Pás mezi dvěma lomenými čarami; mat může být seznam po dílcích nebo None (vynechat)."""
        n = len(A)
        for i in range(n if zavri else n - 1):
            j = (i + 1) % n
            m = mat[i] if isinstance(mat, (list, tuple)) else mat
            if m is not None:
                s.quad(A[i], A[j], B[j], B[i], m, g)

    def mriz(s, R, mat, g=0):
        for i in range(len(R) - 1):
            s.pas(R[i + 1], R[i], mat, g)

    def pridej(s, o, t=(0, 0, 0), ry=0., k=1., zrc=False):
        t = np.asarray(t, float)
        c, q = math.cos(ry), math.sin(ry)
        R = np.array([[c, 0, q], [0, 1, 0], [-q, 0, c]]) * k
        if zrc:
            R = R @ np.diag([-1., 1, 1])
        gm = {}
        for p, m, g, u, n, kk in zip(o.P, o.M, o.G, o.UV, o.N, o.K):
            p = [R @ x + t for x in p]
            n = None if n is None else [R @ x / k for x in n]
            if zrc:
                p = p[::-1]; u = u and u[::-1]; n = n and n[::-1]; kk = kk and kk[::-1]
            if g and not zrc:
                if g not in gm:
                    gm[g] = Sit.sk()
                g = gm[g]
            s.P.append(tuple(p)); s.M.append(m); s.G.append(g); s.UV.append(u); s.N.append(n); s.K.append(kk)
        return s

    def zrcadli(s):
        """Doplní zrcadlovou polovinu (x -> -x)."""
        o = Sit(); o.__dict__.update({k: list(v) for k, v in s.__dict__.items()})
        return s.pridej(o, zrc=True)

    def obrat(s):
        s.P = [p[::-1] for p in s.P]; s.UV = [u and u[::-1] for u in s.UV]; s.K = [k and k[::-1] for k in s.K]
        return s

    # -------- tělesa
    def box(s, x0, x1, y0, y1, z0, z1, mat, bez='', m2=None):
        """bez: vynechané stěny z 'lrbtfz' (−x +x dole nahoře vpředu(−z) vzadu); m2 = jiný materiál stěn {'t': Mat}"""
        a = lambda i, j, k: V((x0, x1)[i], (y0, y1)[j], (z0, z1)[k])
        F = {'l': ((0, 0, 0), (0, 0, 1), (0, 1, 1), (0, 1, 0)), 'r': ((1, 0, 1), (1, 0, 0), (1, 1, 0), (1, 1, 1)),
             'b': ((0, 0, 0), (1, 0, 0), (1, 0, 1), (0, 0, 1)), 't': ((0, 1, 1), (1, 1, 1), (1, 1, 0), (0, 1, 0)),
             'f': ((1, 0, 0), (0, 0, 0), (0, 1, 0), (1, 1, 0)), 'z': ((0, 0, 1), (1, 0, 1), (1, 1, 1), (0, 1, 1))}
        for k, f in F.items():
            if k not in bez:
                s.quad(*(a(*q) for q in f), (m2 or {}).get(k, mat))

    def plast(s, obr, urovne, vrch=None, spod=None, g=0, vrch_g=0):
        """Plášť nad půdorysem obr [(x,z)]: urovne = [(y, odsazení dovnitř, mat výš)], mat = Mat | f(j) | seznam."""
        o = np.array(obr, float)
        n = len(o)
        A = sum(o[i][0] * o[(i + 1) % n][1] - o[(i + 1) % n][0] * o[i][1] for i in range(n))
        if A > 0:
            o = o[::-1]
        e = np.roll(o, -1, 0) - o
        e /= np.linalg.norm(e, axis=1)[:, None]
        nr = np.stack([-e[:, 1], e[:, 0]], 1)           # ven
        nv = nr + np.roll(nr, 1, 0)
        nv = nv / np.maximum((nv * nv).sum(1)[:, None] / 2, .3)
        R = []
        for u in urovne:
            q = o - nv * u[1]
            y = u[0] if callable(u[0]) else (lambda x, z, y=u[0]: y)
            R.append([V(p[0], y(p[0], p[1]), p[1]) for p in q])
        for i in range(len(R) - 1):
            m = urovne[i][2]
            if callable(m):
                m = [m(j) for j in range(n)]
            s.pas(R[i], R[i + 1], m, g, True)
        if vrch is not None:
            s.poly(R[-1], vrch, vrch_g)
        if spod is not None:
            s.poly(R[0][::-1], spod)
        return R

    def rbox(s, x0, x1, y0, y1, z0, z1, b, mat, vrch=None, g=None, spod=None):
        """Kvádr se sraženými svislými a horními hranami."""
        s.plast(srazeny(x0, x1, z0, z1, b), [(y0, 0, mat), (y1 - b, 0, mat), (y1, b, mat)], vrch or mat, spod, Sit.sk() if g is None else g)

    def valec(s, a, b, r0, r1, n, mat, c0=None, c1=None, g=None, f0=0.):
        a, b = np.asarray(a, float), np.asarray(b, float)
        d = b - a; d /= np.linalg.norm(d)
        u = np.cross(d, V(0, 0, 1) if abs(d[2]) < .9 else V(1, 0, 0)); u /= np.linalg.norm(u)
        v = np.cross(d, u)
        g = Sit.sk() if g is None else g
        K = [(math.cos(t), math.sin(t)) for t in (f0 + 2 * math.pi * i / n for i in range(n))]
        A = [a + (u * c + v * q) * r0 for c, q in K]
        B = [b + (u * c + v * q) * r1 for c, q in K]
        s.pas(A, B, mat, g, True)
        if c1 is not None and r1 > 0:
            s.poly(B, c1)
        if c0 is not None and r0 > 0:
            s.poly(A[::-1], c0)

    def tyc(s, a, b, r, mat, n=3):
        s.valec(a, b, r, r, n, mat, g=None if n > 4 else 0)

    def trubka(s, pts, r, n, mat, konec=True):
        """Ohnutá trubka; r číslo nebo seznam."""
        pts = [np.asarray(p, float) for p in pts]
        rr = r if isinstance(r, (list, tuple)) else [r] * len(pts)
        g = Sit.sk() if n > 4 else 0
        R, u = [], None
        for i, p in enumerate(pts):
            d = pts[min(i + 1, len(pts) - 1)] - pts[max(i - 1, 0)]
            d /= np.linalg.norm(d)
            if u is None:
                u = np.cross(d, V(0, 0, 1) if abs(d[2]) < .9 else V(1, 0, 0))
            u = u - d * np.dot(u, d); u /= np.linalg.norm(u)
            v = np.cross(d, u)
            R.append([p + (u * math.cos(2 * math.pi * k / n) + v * math.sin(2 * math.pi * k / n)) * rr[i] for k in range(n)])
        for i in range(len(R) - 1):
            s.pas(R[i], R[i + 1], mat, g, True)
        if konec:
            s.poly(R[-1], mat)
            s.poly(R[0][::-1], mat)

    def okna(s, a, b, h, n, mezera, mat, ven=.03, zkos=0.):
        """n obdélníků na stěně od a do b (spodní hrana, líc vpravo od směru a->b při pohledu shora), výška h."""
        a, b = np.asarray(a, float), np.asarray(b, float)
        d = (b - a) / n
        nn = np.cross(d, V(0, 1, 0)); nn /= np.linalg.norm(nn)
        a = a + nn * ven
        up = V(0, h, 0) - nn * zkos
        for i in range(n):
            m = mat(i) if callable(mat) else mat
            if m is None:
                continue
            p, q = a + d * (i + mezera / 2), a + d * (i + 1 - mezera / 2)
            s.quad(p, q, q + up, p + up, m)

    # -------- výstup
    def hotovo(s, ao=1.5, sila=.75, zem=True, uhel=48):
        T = np.array(s.P, float)
        n = len(T)
        fn = np.cross(T[:, 1] - T[:, 0], T[:, 2] - T[:, 0])
        ar = np.linalg.norm(fn, axis=1)
        fu = fn / ar[:, None]
        N = np.repeat(fu[:, None], 3, 1)
        # vyhlazení ve skupinách
        mp = {}
        kl = np.round(T * 2000).astype(np.int64)
        for i in range(n):
            if s.G[i] and s.N[i] is None:
                for c in range(3):
                    mp.setdefault((s.G[i], *kl[i, c]), []).append(i)
        cu = math.cos(math.radians(uhel))
        for i in range(n):
            if s.N[i] is not None:
                N[i] = [x / np.linalg.norm(x) for x in s.N[i]]
            elif s.G[i]:
                for c in range(3):
                    L = [j for j in mp[(s.G[i], *kl[i, c])] if fu[j] @ fu[i] > cu]
                    v = sum(fu[j] * min(ar[j], 1e3) ** .5 for j in L)
                    N[i, c] = v / np.linalg.norm(v)
        C = np.zeros((n, 3, 4)); U2 = np.zeros((n, 3, 2)); UV = np.zeros((n, 3, 2))
        for i, m in enumerate(s.M):
            C[i, :, :3] = m.c; C[i, :, 3] = m.a; U2[i] = m.r, m.m
            if s.K[i] is not None:
                C[i, :, :3] = np.clip(m.c[None] * np.array([np.ones(3) * x for x in s.K[i]]), 0, 1)
            if s.UV[i] is not None:
                UV[i] = s.UV[i]
            else:
                a = np.abs(fu[i])
                UV[i] = T[i][:, [0, 2]] if a[1] > .8 else np.stack([T[i][:, 0] if a[2] > a[0] else T[i][:, 2], -T[i][:, 1]], 1)
        if ao:
            C[..., :3] *= zastineni(T, N, fu, U2[..., 0] > 1.5, ao, sila, zem)[..., None]
        return T.reshape(-1, 3), N.reshape(-1, 3), C.reshape(-1, 4), UV.reshape(-1, 2), U2.reshape(-1, 2)


def srazeny(x0, x1, z0, z1, b):
    return [(x0 + b, z0), (x1 - b, z0), (x1, z0 + b), (x1, z1 - b), (x1 - b, z1), (x0 + b, z1), (x0, z1 - b), (x0, z0 + b)]


def oblouk_obr(x, z0, z1, r, n=3):
    """Půdorys obdélníku ±x se zaoblenými rohy."""
    o = []
    for cx, cz, f in ((x - r, z0 + r, -90), (x - r, z1 - r, 0), (-x + r, z1 - r, 90), (-x + r, z0 + r, 180)):
        for i in range(n + 1):
            t = math.radians(f + 90 * i / n)
            o.append((cx + r * math.cos(t), cz + r * math.sin(t)))
    return o


def zastineni(T, N, fu, svetla, dosah, sila, zem, paprsku=48):
    """Okolní zastínění v rozích trojúhelníků (paprsky v Blenderu BVH)."""
    import bpy  # noqa: F401 (zpřístupní mathutils)
    from mathutils.bvhtree import BVHTree
    from mathutils import Vector
    bv = BVHTree.FromPolygons([tuple(p) for p in T.reshape(-1, 3)], [(3 * i, 3 * i + 1, 3 * i + 2) for i in range(len(T))])
    i = np.arange(paprsku) + .5
    r = np.sqrt(i / paprsku); f = i * 2.399963
    L = np.stack([r * np.cos(f), r * np.sin(f), np.sqrt(1 - r * r)], 1)
    vys = np.ones(T.shape[:2]); cache = {}
    st = T.mean(1)
    for t in range(len(T)):
        for c in range(3):
            if svetla[t, c]:
                continue
            nn = N[t, c]
            k = (*np.round(T[t, c] * 500).astype(int), *np.round(nn * 20).astype(int))
            if k in cache:
                vys[t, c] = cache[k]; continue
            d = st[t] - T[t, c]
            ld = np.linalg.norm(d)
            o = T[t, c] + d * min(.12, .12 / max(ld, 1e-6)) + fu[t] * .012 + nn * .004
            u = np.cross(nn, V(0, 1, 0) if abs(nn[1]) < .9 else V(1, 0, 0)); u /= np.linalg.norm(u)
            D = L @ np.stack([u, np.cross(nn, u), nn])
            z = 0.
            for q in D:
                h = bv.ray_cast(Vector(o), Vector(q), dosah)
                m = h[3] if h[0] is not None else None
                if zem and q[1] < -.05 and o[1] / -q[1] < dosah and (m is None or o[1] / -q[1] < m):
                    m = max(o[1], 0) / -q[1]
                if m is not None:
                    z += (1 - m / dosah) ** .7
            cache[k] = vys[t, c] = 1 - sila * z / paprsku
    return np.clip(vys, .12, 1)


def zapis_glb(cesta, data, obe=False):
    P, N, C, UV, U2 = data
    q = np.concatenate([np.round(P, 4), np.round(N, 2), np.round(C, 3), np.round(UV, 3), np.round(U2, 3)], 1)
    _, a, ix = np.unique(q, axis=0, return_index=True, return_inverse=True)
    ix = ix.reshape(-1)
    por = np.argsort(np.argsort(a)); a = np.sort(a); ix = por[ix]
    casti = [(P[a], 'VEC3', 'POSITION'), (N[a], 'VEC3', 'NORMAL'), (UV[a], 'VEC2', 'TEXCOORD_0'), (U2[a], 'VEC2', 'TEXCOORD_1'), (C[a], 'VEC4', 'COLOR_0')]
    bv, ac, atr, b = [], [], {}, b''
    for d, typ, jm in casti:
        d = d.astype('<f4')
        atr[jm] = len(ac)
        x = dict(bufferView=len(bv), componentType=5126, count=len(d), type=typ)
        if jm == 'POSITION':
            x['min'] = [float(v) for v in d.min(0)]; x['max'] = [float(v) for v in d.max(0)]
        ac.append(x); bv.append(dict(buffer=0, byteOffset=len(b), byteLength=d.nbytes, target=34962)); b += d.tobytes()
    i = ix.astype('<u2' if len(a) < 65535 else '<u4')
    ac.append(dict(bufferView=len(bv), componentType=5123 if i.itemsize == 2 else 5125, count=len(i), type='SCALAR'))
    bv.append(dict(buffer=0, byteOffset=len(b), byteLength=i.nbytes, target=34963)); b += i.tobytes()
    b += b'\0' * (-len(b) % 4)
    jm = os.path.basename(cesta)[:-4]
    mt = dict(name='vec', pbrMetallicRoughness=dict(baseColorFactor=[1, 1, 1, 1], metallicFactor=0, roughnessFactor=.6))
    if obe:
        mt['doubleSided'] = True
    j = dict(asset=dict(version='2.0', generator='rekvizity.py'), scene=0, scenes=[dict(nodes=[0])], nodes=[dict(mesh=0, name=jm)],
             meshes=[dict(name=jm, primitives=[dict(attributes=atr, indices=len(casti), material=0)])], materials=[mt],
             accessors=ac, bufferViews=bv, buffers=[dict(byteLength=len(b))])
    j = json.dumps(j, separators=(',', ':')).encode(); j += b' ' * (-len(j) % 4)
    with open(cesta, 'wb') as f:
        f.write(struct.pack('<III', 0x46546C67, 2, 28 + len(j) + len(b)) + struct.pack('<II', len(j), 0x4E4F534A) + j + struct.pack('<II', len(b), 0x4E4942) + b)
    return len(i) // 3, P.max(0) - P.min(0)

# ------------------------------------------------------------------ vozidla


def ip(x, T):
    return float(np.interp(x, [t[0] for t in T], [t[1] for t in T]))


def kolo(M, x, y, z, r, s, n=14, paprsky=True, rafek=RAFEK, dvoj=False, rr=.68):
    """Kolo s vnější stranou v x (x>0 vpravo), šířka s."""
    q = 1 if x > 0 else -1
    K = [(math.cos(2 * math.pi * i / n), math.sin(2 * math.pi * i / n)) for i in range(n)]
    kr = lambda xx, rrr: [V(xx, y + rrr * a, z + rrr * b * q) for a, b in K]
    g = Sit.sk()
    M.pas(kr(x - q * s, r), kr(x - q * .02, r), GUMA, g, True)
    M.pas(kr(x - q * .02, r), kr(x, r * rr), GUMA, 0, True)
    st = V(x - q * (.09 if dvoj else .035), y, z)
    R = kr(x, r * rr)
    for i in range(n):
        m = rafek if not paprsky or i % 2 else RAFEK2
        M.tri(R[i], R[(i + 1) % n], st, m)


def auto(L, W, r, sf, sr, ys, pas, predni, zadni, kab, strecha, spodni=.2, hrana=(.05, .09), kapota=.03,
         mrizka=.5, svet=(.62, .5), kon=(.5, .4), lak=LAK, cern=False, lem=False, dvere=(), kliky=(), korba=None,
         strlak=None, ohn=.35, rafek=RAFEK, sloupek=PLAST, yp=(.42, .57, .69), yz=(.42, .70, .9), zrcz=None, klen=.035, spz=True, chrom=False, ploutev=False):
    """Karoserie: s = vzdálenost od předku. pas = ramenní linie [(s,y)], predni/zadni = půdorys [(podíl šířky, s)],
    kab = půdorys kabiny [(x dole, s dole, x nahoře, s nahoře, materiál k dalšímu bodu)], strecha = [(s, y)] v ose."""
    M = Sit()
    hw = W / 2
    ra = r + .05
    # --- sloupce pláště
    obrys = [(s_, x_) for x_, s_ in predni] + [(L - s_, x_) for x_, s_ in zadni[::-1]]
    def xf(s_):
        return ip(s_, obrys[len(predni) - 1:len(obrys) - len(zadni) + 1])
    S = [(s_, x_, 'p', spodni) for x_, s_ in predni]
    for sc in (sf, sr):
        S.append((sc - ra, None, 'b', spodni))
        for t in range(180, -1, -30):
            c, q = math.cos(math.radians(t)), math.sin(math.radians(t))
            S.append((sc + ra * c, None, 'a', max(spodni, r + ra * q)))
        S.append((sc + ra, None, 'b', spodni))
        if sc == sf:
            S += [(sf + ra + (sr - sf - 2 * ra) * f, None, 'b', spodni) for f in (.36, .72)]
    S += [(L - s_, x_, 'z', spodni) for x_, s_ in zadni[::-1]]
    nP, nZ = len(predni), len(zadni)
    sl = [(s_, x_ if x_ is not None else xf(s_), t, b) for s_, x_, t, b in S]
    pl = np.array([(x_ * hw, s_) for s_, x_, _, _ in sl])
    # normály půdorysu
    nr = []
    for i, p in enumerate(pl):
        a = b = p
        for j in range(i - 1, -1, -1):
            if np.linalg.norm(pl[j] - p) > .02:
                a = pl[j]; break
        for j in range(i + 1, len(pl)):
            if np.linalg.norm(pl[j] - p) > .02:
                b = pl[j]; break
        d = b - a
        v = np.array([d[1], -d[0]]); v /= np.linalg.norm(v)
        if i == 0: v = np.array([0, -1.])
        if i == len(pl) - 1: v = np.array([0, 1.])
        nr.append(v)
    def urov(s_):
        """výšky hladin: spodek, spodní hrana dveří, největší šířka, rameno, hrana kapoty"""
        y3 = ip(s_, pas)
        f = min(1, max(0, s_ / (sf - ra))); z = min(1, max(0, (L - s_) / (L - sr - ra)))
        y1 = .42 + (yp[0] - .42) * (1 - f) + (yz[0] - .42) * (1 - z)
        y2 = ys + (yp[1] - ys) * (1 - f) + (yz[1] - ys) * (1 - z)
        y3 = y3 + (yp[2] - ip(0, pas)) * (1 - f) + (yz[2] - ip(L, pas)) * (1 - z)
        return [spodni, y1, y2, y3, y3 + hrana[0]]
    def ods(i, y):
        s_ = sl[i][0]
        e = abs(nr[i][1])
        u = urov(s_)
        D1 = [.05, .012, 0, .035, hrana[1]]
        D2 = [.07, 0, .012, .05, .13] if s_ < L / 2 else [.08, 0, .01, .03, .07]
        d = [a * (1 - e) + b * e for a, b in zip(D1, D2)]
        bl = .014 * sum(math.exp(-((s_ - q) / (ra * 1.05)) ** 4) for q in (sf, sr)) * (1 - e)
        return float(np.interp(y, u, d)) - bl * (y > spodni + .02)
    def bod(i, y):
        d = ods(i, y)
        p = pl[i] - nr[i] * d
        return V(max(p[0], 0) if i not in (0, len(pl) - 1) else 0, y, p[1] - L / 2)
    R = []
    for i in range(len(sl)):
        u = urov(sl[i][0]); b = sl[i][3]
        R.append([bod(i, max(y, b)) for y in u])
    g = Sit.sk()
    LK = lak
    for i in range(len(sl) - 1):
        sm = (sl[i][0] + sl[i + 1][0]) / 2; xm = (sl[i][1] + sl[i + 1][1]) / 2
        for k in range(4):
            m = LK
            if sm < predni[-1][1]:
                if k == 0: m = PLAST if xm < .75 or cern else LK
                if k == 1 and xm < mrizka: m = CERNA
                if k == 2 and xm < mrizka * .9: m = CERNA if mrizka > .55 else LK
                if k == 2 and xm > svet[0] and sm < svet[1]: m = S_BILE
            elif sm > L - zadni[-1][1]:
                if k == 0: m = PLAST
                if k == 2 and xm > kon[0] and sm > L - kon[1]: m = S_CERV
            elif k == 0 and cern: m = PLAST
            M.quad(R[i + 1][k], R[i][k], R[i][k + 1], R[i + 1][k + 1], m, g)
    # --- podběhy a kola
    for sc in (sf, sr):
        ix = [i for i in range(len(sl)) if sl[i][2] in 'ab' and abs(sl[i][0] - sc) < ra + .01]
        E = [R[i][0] for i in ix]
        hl = .26
        I = [V(p[0] - hl, p[1], p[2]) for p in E]
        M.pas(E, I, CERNA)
        M.poly([V(min(q[0] for q in I), q[1], q[2]) for q in I], CERNA)
        if lem:
            O = []
            for i in ix[1:-1]:
                t = math.atan2(sl[i][3] - r, sl[i][0] - sc)
                q = r + (ra + .06) * math.sin(t); so = sc + (ra + .06) * math.cos(t)
                O.append(V(R[i][0][0] + .012, q, so - L / 2))
            Ei = [e + V(.012, 0, 0) for e in E[1:-1]]
            M.pas(O, Ei, PLAST)
        kolo(M, xf(sc) * hw - .035, r, sc - L / 2, r, .2, rafek=rafek)
    # --- horní kryty
    nf = [p[0] for p in predni]; fr = [f / nf[-1] for f in nf]
    nzf = [p[0] for p in zadni]; frz = [f / nzf[-1] for f in nzf]
    def radek(p, fr_, kl):
        return [V(p[0] * f, p[1] + kl * (1 - f * f), p[2]) for f in fr_]
    sA = kab[3][1]; sB = kab[-4][1]           # rohy kabiny
    def bokhrana(s_):
        i = [j for j in range(nP - 1, len(sl) - nZ + 1)]
        Z = [R[j][4] for j in i]
        zz = s_ - L / 2
        return V(np.interp(zz, [p[2] for p in Z], [p[0] for p in Z]), np.interp(zz, [p[2] for p in Z], [p[1] for p in Z]), zz)
    uzly = sorted({round(R[j][4][2] + L / 2, 4) for j in range(nP - 1, len(sl) - nZ + 1)})
    gk = g
    # kapota
    rad = [[R[i][4] for i in range(nP)]]
    for s_ in [u for u in uzly if u < sA - .02][1:] + [sA]:
        t = min(1, (s_ - R[nP - 1][4][2] - L / 2) / .6)
        rad.append(radek(bokhrana(s_), fr, kapota * t))
    M.mriz(rad, lak, gk)
    # zadní kryt / korba
    if korba is None:
        rad = [radek(bokhrana(s_), frz, kapota * min(1, (L - s_) / .5)) for s_ in [sB] + [u for u in uzly if u > sB + .02][:-1]]
        rad.append([R[len(sl) - 1 - i][4] for i in range(nZ)])
        M.mriz(rad, lak, gk)
    else:
        Q = Sit()
        k0 = korba[0]
        H = [bokhrana(k0)] + [bokhrana(u) for u in uzly if u > k0 + .02]
        zz = L - korba[1] - L / 2
        J = [V(p[0] - .07, p[1] + .005, min(p[2], zz)) for p in H]
        Q.pas(H, J, PLAST)
        Q.pas(J, [V(p[0], korba[2], p[2]) for p in J], lak)
        rz = [R[len(sl) - 1 - i][4] for i in range(nZ)][::-1]
        Q.pas(rz, [V(min(p[0], J[-1][0]), p[1], zz) for p in rz], lak)
        x_ = J[-1][0]; y_ = J[-1][1]
        Q.quad(V(x_, korba[2], zz), V(x_, y_, zz), V(0, y_, zz), V(0, korba[2], zz), lak)
        a = J[0]
        Q.quad(V(0, korba[2], a[2]), V(0, a[1], a[2]), V(a[0], a[1], a[2]), V(a[0], korba[2], a[2]), lak)
        Q.quad(V(0, korba[2], zz), V(0, korba[2], a[2]), V(a[0], korba[2], a[2]), V(x_, korba[2], zz), PLAST)
        Q.quad(V(0, a[1], sB - L / 2), V(H[0][0], a[1], sB - L / 2), H[0], V(0, H[0][1], H[0][2]), lak)
        M.pridej(Q.obrat())
    # --- kabina
    def yvrch(s_, x):
        if s_ < sf - ra or s_ < sA:
            p = bokhrana(max(s_, R[nP - 1][4][2] + L / 2))
        else:
            p = bokhrana(min(s_, R[-nZ][4][2] + L / 2))
        return p[1] + kapota * (1 - min(1, x / max(p[0], .1)) ** 2) - .012
    B, T = [], []
    xm = max(k[2] for k in kab)
    for k in kab:
        B.append(V(k[0], yvrch(k[1], k[0]), k[1] - L / 2))
        T.append(V(k[2], ip(k[3], strecha) - klen * (k[2] / xm) ** 2 - .03, k[3] - L / 2))
    gg = Sit.sk(); gs = Sit.sk()
    us = sorted({k[1] for k in kab[3:-3]} | {u for u in uzly if sA < u < sB})
    H = [bokhrana(u) for u in us]
    J = [V(np.interp(u, [k[1] for k in kab[3:-3]], [k[0] for k in kab[3:-3]]) - .01, h[1] + .004, h[2]) for u, h in zip(us, H)]
    if max(h[0] - j[0] for h, j in zip(H, J)) > .04:
        M.pas(J, H, lak, gk)
    n = len(kab)
    P = [[B[i], B[i] * .94 + T[i] * .06, B[i] * .07 + T[i] * .93, T[i]] for i in range(n)]
    sl_ = strlak or lak
    for i in range(n - 1):
        m = kab[i][4]
        sklo = m == 'sklo'
        for k in range(3):
            if m == 'okno':      # okno jen v horní části (dodávka)
                mm = SKLO if k == 1 else lak
            else:
                mm = (SKLO if k == 1 else (PLAST if k == 0 else sl_)) if sklo else (m if isinstance(m, Mat) else (sl_ if k == 2 or m == 'strlak' else lak))
                if m == 'strlak' and strlak: mm = strlak
            M.quad(P[i + 1][k], P[i][k], P[i][k + 1], P[i + 1][k + 1], mm, gg if mm is not SKLO else gs)
    # střecha
    f4 = [T[i][0] / T[3][0] for i in range(4)]
    rad = [[T[i] for i in range(4)]]
    def hr(s_, k):
        return [V(k[0] * f, k[1] + (.022 + klen * 1.0) * (1 - f * f) ** .7 + (.012 if f < 1 else 0), k[2]) for f in f4]
    # odsazená první řada, aby hrana střechy byla zaoblená
    boky = T[4:-4]
    prvni = [p + V(-.0, .022 + (0.012 if p[0] < T[3][0] - .01 else -.022), .09) for p in rad[0]]
    rad.append(prvni)
    for b in boky:
        rad.append(hr(b[2], b))
    posl = [T[-1 - i] for i in range(4)]
    fz = [p[0] / posl[3][0] for p in posl]
    rad.append([p + V(0, .022 + (0.012 if p[0] < posl[3][0] - .01 else -.022), -.09) for p in posl])
    rad.append(posl)
    M.mriz(rad, sl_, gg)
    # --- drobnosti
    def bok(s_, y):
        """bod na boku karoserie"""
        c = [j for j in range(nP - 1, len(sl) - nZ + 1)]
        ss = [sl[j][0] for j in c]
        j = max(0, min(len(ss) - 2, int(np.searchsorted(ss, s_)) - 1))
        a, b = c[j], c[j + 1]
        f = (s_ - sl[a][0]) / max(1e-6, sl[b][0] - sl[a][0])
        return bod(a, y) * (1 - f) + bod(b, y) * f + V(.004, 0, 0)
    for d in dvere:
        u = urov(d)
        Y = [spodni + .05, u[1], u[2], u[3], u[4] - .01]
        A = [bok(d - .008, y) for y in Y]; Bq = [bok(d + .008, y) for y in Y]
        M.pas(A, Bq, Mat('#08090a', .9))
    for d in kliky:
        y = urov(d)[2] + .07
        a, b = bok(d, y), bok(d + .17, y)
        h = V(.02, 0, 0); v = V(0, .035, 0)
        M.quad(b + h, a + h, a + h + v, b + h + v, CHROM if chrom else (lak if lak.a == 0 else lak.x(.8)))
        M.quad(a + v, b + v, b + h + v, a + h + v, CHROM if chrom else lak)
    # zpětné zrcátko
    zk = zrcz or (kab[3][1] + .28)
    a = bokhrana(zk)
    zx, zy, zz = a[0] - .02, a[1] + .04, zk - L / 2
    m = Sit(); m.plast([(zx + .06, zz + .0), (zx + .2, zz - .02), (zx + .24, zz + .05), (zx + .22, zz + .12), (zx + .05, zz + .12)],
                       [(zy, .02, sl_ if lak.a else lak), (zy + .06, 0, sl_ if lak.a else lak), (zy + .15, .02, lak)], lak, PLAST, Sit.sk())
    M.pridej(m)
    # spodek a značka
    M.quad(V(0, spodni, -L / 2 + .1), V(hw * .7, spodni, -L / 2 + .15), V(hw * .7, spodni, L / 2 - .15), V(0, spodni, L / 2 - .1), CERNA)
    M.zrcadli()
    if spz:
        y = (urov(0)[0] + urov(0)[1]) / 2 + .02
        yz_ = urov(L)[1] + .05
        zf = min(R[0][0][2], R[0][1][2]) - .012; zr_ = max(R[-1][1][2], R[-1][2][2]) + .012
        M.quad(V(.15, y, zf), V(-.15, y, zf), V(-.15, y + .12, zf), V(.15, y + .12, zf), SPZ)
        M.quad(V(-.16, yz_, zr_), V(.16, yz_, zr_), V(.16, yz_ + .13, zr_), V(-.16, yz_ + .13, zr_), SPZ)
    if ploutev:
        a = T[-1] + V(0, .035, -.12)
        A_, B_, C_, D_ = a + V(.022, 0, .06), a + V(-.022, 0, .06), a + V(0, 0, -.13), a + V(0, .06, .05)
        M.tri(A_, C_, D_, sl_); M.tri(B_, D_, C_, sl_); M.tri(A_, D_, B_, sl_)
    M.info = dict(L=L, W=W, r=r, sf=sf, sr=sr, B=B, T=T, R=R, lak=lak, sl=sl_, spodni=spodni, urov=urov, sirP=nP, kab=kab, korba=korba, strecha=strecha)
    return M


def auto_dal(M, lakuj=None):
    """Zjednodušený vůz z parametrů auta (do 60 trojúhelníků)."""
    i = M.info; L, W = i['L'], i['W']; hw = W / 2
    D = Sit()
    u0, um, u1 = i['urov'](0), i['urov'](L / 2), i['urov'](L)
    A, Bz = i['B'][3], i['B'][-4]
    g = 0
    lak = i['lak']
    z0, z1 = -L / 2, L / 2
    P = [(0.62, z0 + .05, u0[4]), (1, z0 + .55, u0[4] + .05), (1, A[2], A[1]), (1, Bz[2], Bz[1]), (.9, z1 - .03, u1[4])]
    S = [V(f * hw - .02, i['spodni'], z) for f, z, y in P]; H = [V(f * hw - .05, y, z) for f, z, y in P]
    for k in range(4):
        D.quad(S[k + 1], S[k], H[k], H[k + 1], lak)
    Hz = lambda p: V(-p[0], p[1], p[2])
    D.zrcadli()
    D.quad(S[0], Hz(S[0]), Hz(H[0]), H[0], PLAST)
    D.quad(Hz(S[-1]), S[-1], H[-1], Hz(H[-1]), lak)
    D.quad(H[0], Hz(H[0]), Hz(H[1]), H[1], lak); D.quad(H[1], Hz(H[1]), Hz(H[2]), H[2], lak)
    if i['korba']:
        a = H[3]
        D.quad(a, Hz(a), Hz(H[4]), H[4], PLAST)
    else:
        D.quad(H[3], Hz(H[3]), Hz(H[4]), H[4], lak)
    t0, t1 = i['T'][3], i['T'][-4]
    y = max(q[1] for q in i['strecha']) - .02
    t0 = V(t0[0], y, t0[2]); t1 = V(t1[0], y, t1[2])
    a, b = H[2], H[3]
    zas = i['kab'][4][4] == 'strlak'
    D.quad(a, Hz(a), Hz(t0), t0, SKLO)
    D.quad(Hz(b), b, t1, Hz(t1), SKLO)
    if zas:                       # dodávka: sklo jen vpředu
        f = (i['kab'][4][1] - i['kab'][3][1]) / (b[2] - a[2]); c, tc = a * (1 - f) + b * f, None
        tc = V(t0[0], y, i['T'][4][2]); c = V(a[0], a[1], i['B'][4][2])
        for q in (0, 1):
            m = Sit(); m.quad(c, a, t0, tc, SKLO); m.quad(b, c, tc, t1, lak)
            D.pridej(m, zrc=bool(q))
    else:
        D.quad(b, a, t0, t1, SKLO); D.quad(Hz(a), Hz(b), Hz(t1), Hz(t0), SKLO)
    D.quad(t0, Hz(t0), Hz(t1), t1, i['sl'])
    # světla a kola
    m = Sit()
    zf, zb = z0 - .0, z1 + .0
    m.quad(V(hw * .92, u0[2], z0 + .22), V(hw * .5, u0[2], z0 + .02), V(hw * .5, u0[3], z0 + .02), V(hw * .92, u0[3], z0 + .22), S_BILE)
    m.quad(V(hw * .48, u1[2], z1 + .01), V(hw * .93, u1[2], z1 - .08), V(hw * .93, u1[3], z1 - .08), V(hw * .48, u1[3], z1 + .01), S_CERV)
    for sc in (i['sf'], i['sr']):
        z = sc - L / 2; r = i['r']
        m.quad(V(hw, 0, z + r * .7), V(hw, 0, z - r * .7), V(hw - .01, r * 1.8, z - r * .55), V(hw - .01, r * 1.8, z + r * .55), GUMA)
    D.pridej(m).pridej(m, zrc=True)
    if i.get('cedule'):
        y, z = i['cedule']; a, b, c, d = V(.33, y, z), V(-.33, y, z), V(-.3, y + .22, z), V(.3, y + .22, z)
        o = V(0, 0, .04); D.quad(a - o, b - o, c - o, d - o, S_TEPLE); D.quad(b + o, a + o, d + o, c + o, S_TEPLE)
    return D


def m_sedan(lak=LAK, strlak=None, **k):
    return auto(4.86, 1.85, .335, .93, 3.77, .73, [(0, .70), (.6, .80), (1.45, .93), (3, .945), (4.86, 1.02)],
                [(0, 0), (.42, .02), (.74, .1), (.93, .33)], [(0, 0), (.42, .015), (.78, .07), (.95, .3)],
                [(0, 1.38, 0, 2.2, 'sklo'), (.38, 1.42, .3, 2.22, 'sklo'), (.72, 1.56, .52, 2.32, lak), (.80, 1.66, .575, 2.42, 'sklo'),
                 (.82, 2.62, .60, 2.7, sloupekm()), (.82, 2.70, .60, 2.78, 'sklo'), (.80, 3.62, .585, 3.42, 'lak'),
                 (.77, 4.12, .55, 3.52, 'lak'), (.70, 4.22, .5, 3.6, 'sklo'), (.36, 4.28, .28, 3.66, 'sklo'), (0, 4.3, 0, 3.68, None)],
                [(2.1, 1.40), (2.4, 1.445), (2.8, 1.465), (3.2, 1.45), (3.7, 1.385)], lak=lak, strlak=strlak,
                dvere=(1.52, 2.66, 3.4), kliky=(2.36, 3.2), ploutev=True, **k)


def sloupekm():
    return PLAST


def m_suv(lak=LAK, strlak=None, **k):
    M = auto(4.68, 1.87, .365, .92, 3.62, .82, [(0, .86), (.6, .96), (1.4, 1.07), (3, 1.10), (4.68, 1.14)],
                [(0, 0), (.42, .02), (.76, .09), (.94, .33)], [(0, 0), (.42, .015), (.8, .06), (.96, .26)],
                [(0, 1.18, 0, 1.92, 'sklo'), (.38, 1.21, .32, 1.94, 'sklo'), (.74, 1.32, .57, 2.02, lak), (.82, 1.42, .625, 2.12, 'sklo'),
                 (.835, 2.48, .655, 2.52, PLAST), (.835, 2.56, .655, 2.6, 'sklo'), (.83, 3.5, .65, 3.42, lak), (.83, 3.6, .65, 3.52, 'sklo'),
                 (.81, 4.1, .63, 3.96, lak),
                 (.80, 4.34, .61, 4.1, lak), (.72, 4.5, .55, 4.18, 'sklo'), (.36, 4.54, .3, 4.22, 'sklo'), (0, 4.55, 0, 4.23, None)],
                [(1.8, 1.60), (2.1, 1.655), (2.6, 1.69), (3.3, 1.68), (4.3, 1.60)], spodni=.24, lak=lak, strlak=strlak, cern=True, lem=True,
                yp=(.5, .70, .84), yz=(.52, .84, 1.08), dvere=(1.42, 2.52, 3.5), kliky=(2.22, 3.2), mrizka=.6, kon=(.56, .42), ploutev=True, **k)
    for x in (-.6, .6):                                   # podélné nosiče
        M.trubka([(x, 1.635, -.1), (x * .985, 1.70, .02), (x * .985, 1.705, 1.35), (x, 1.63, 1.5)], .016, 3, CHROM if lak.a == 0 else PLAST, konec=False)
    return M


def m_taxi_ny():
    M = m_suv(Mat('#f2a900', .35), Mat('#f2a900', .35))
    y = 1.705; z = 2.75 - 4.68 / 2
    M.box(-.36, .36, y - .02, y + .05, z - .09, z + .09, PLAST, 'b')
    s = Sit(); s.plast(srazeny(-.33, .33, z - .07, z + .07, .03), [(y + .05, 0, S_TEPLE), (y + .2, .025, S_TEPLE)], S_TEPLE)
    M.pridej(s)
    M.info['cedule'] = (y, z)
    # nápis na dveřích jen jako shluk tmavých plošek
    for q in (-1, 1):
        for i, (a, w, h) in enumerate(((0, .10, .16), (.13, .10, .16), (.26, .10, .16), (.44, .16, .16), (.63, .10, .16), (.76, .04, .16))):
            z = -.45 + a; x = q * .951
            c = [V(x, .72, z), V(x, .72, z + w), V(x - q * .003, .72 + h, z + w), V(x - q * .003, .72 + h, z)]
            M.quad(*(c[::-1] if q > 0 else c), PLAST)
    return M


def m_taxi_dubaj():
    k = Mat('#dccfa9', .35)
    M = m_sedan(k, Mat('#b3161b', .35))
    y = 1.47; z = 2.75 - 4.86 / 2
    s = Sit(); s.plast(srazeny(-.3, .3, z - .08, z + .08, .04), [(y - .02, 0, S_TEPLE), (y + .15, .035, S_TEPLE)], S_TEPLE)
    M.pridej(s); M.info['cedule'] = (y, z)
    return M


def m_dodavka():
    lak = LAK
    M = auto(5.9, 2.02, .35, 1.0, 4.68, .82, [(0, .92), (.6, 1.06), (1.1, 1.16), (2, 1.2), (5.9, 1.2)],
             [(0, 0), (.42, .02), (.78, .1), (.96, .36)], [(0, 0), (.45, .0), (.9, .01), (.985, .07)],
             [(0, .78, 0, 1.55, 'sklo'), (.4, .82, .36, 1.58, 'sklo'), (.78, .98, .72, 1.68, lak), (.895, 1.12, .80, 1.8, 'sklo'),
              (.945, 2.15, .835, 2.15, 'strlak'), (.945, 2.3, .835, 2.3, 'strlak'), (.945, 4.0, .835, 4.0, 'strlak'),
              (.945, 5.72, .835, 5.7, 'strlak'), (.88, 5.84, .78, 5.8, 'okno'), (.42, 5.86, .38, 5.82, 'okno'), (0, 5.86, 0, 5.82, None)],
             [(1.5, 2.36), (1.8, 2.46), (2.4, 2.52), (5.0, 2.52), (5.85, 2.47)], spodni=.26, hrana=(.05, .045), kapota=.05, cern=True,
             yp=(.52, .76, .92), yz=(.5, .78, 1.2), mrizka=.55, svet=(.6, .6), kon=(.86, .3), dvere=(1.2, 2.2, 3.5), kliky=(1.92,), rafek=Mat('#6d7174', .5, .5), klen=.05)
    # sloupky dělící zadní okna už tvoří lak; dveřní spára
    M.quad(V(-.01, .5, 2.957), V(.01, .5, 2.957), V(.01, 2.3, 2.93), V(-.01, 2.3, 2.93), CERNA)
    return M


def m_pickup():
    M = auto(5.88, 2.02, .40, 1.0, 4.62, .92, [(0, 1.0), (.6, 1.08), (1.5, 1.16), (3.6, 1.2), (5.88, 1.23)],
                [(0, 0), (.44, .01), (.80, .05), (.97, .26)], [(0, 0), (.45, .0), (.9, .015), (.985, .1)],
                [(0, 1.5, 0, 2.18, 'sklo'), (.4, 1.53, .34, 2.2, 'sklo'), (.80, 1.63, .62, 2.27, LAK), (.88, 1.74, .68, 2.38, 'sklo'),
                 (.9, 2.78, .71, 2.8, PLAST), (.9, 2.87, .71, 2.89, 'sklo'), (.9, 3.66, .7, 3.6, LAK),
                 (.89, 3.86, .69, 3.74, LAK), (.8, 3.9, .62, 3.78, 'sklo'), (.4, 3.9, .32, 3.78, 'sklo'), (0, 3.9, 0, 3.78, None)],
                [(2.1, 1.80), (2.4, 1.87), (2.9, 1.90), (3.4, 1.89), (3.85, 1.84)], spodni=.36, hrana=(.05, .06), cern=False,
                yp=(.56, .8, 1.0), yz=(.62, .86, 1.17), mrizka=.74, svet=(.74, .3), kon=(.84, .3), dvere=(1.7, 2.82, 3.76), kliky=(2.52, 3.5),
                korba=(3.98, .1, .78), lem=True, chrom=True)
    M.box(-.68, .68, .84, .90, -2.965, -2.88, CHROM, 'z'); M.box(-.84, .84, .42, .60, -2.975, -2.85, CHROM.x(.8), 'z')
    return M


def m_sport():
    M = auto(4.52, 1.93, .345, 1.0, 3.55, .70, [(0, .60), (.6, .73), (1.0, .80), (1.7, .81), (2.6, .84), (3.5, .92), (4.52, .93)],
                [(0, 0), (.42, .03), (.76, .16), (.95, .42)], [(0, 0), (.42, .015), (.8, .08), (.97, .34)],
                [(0, 1.35, 0, 2.28, 'sklo'), (.4, 1.4, .28, 2.3, 'sklo'), (.72, 1.6, .47, 2.4, LAK), (.79, 1.75, .52, 2.52, 'sklo'),
                 (.80, 2.3, .54, 2.6, 'sklo'), (.79, 2.85, .53, 2.9, LAK),
                 (.70, 3.75, .48, 3.12, LAK), (.62, 3.86, .43, 3.18, 'sklo'), (.32, 3.92, .24, 3.22, 'sklo'), (0, 3.94, 0, 3.24, None)],
                [(2.2, 1.175), (2.5, 1.225), (2.8, 1.24), (3.0, 1.23), (3.3, 1.19)], spodni=.13, hrana=(.045, .12), kapota=.02,
                yp=(.33, .5, .60), yz=(.36, .72, .85), mrizka=.0, svet=(.6, .62), kon=(.3, .3), dvere=(1.62, 2.86), kliky=(2.55,),
                rafek=Mat('#5d6166', .35, .6), klen=.03)
    # přítlačné křídlo
    lak = LAK
    M.box(-.78, .78, 1.12, 1.15, 1.9, 2.18, lak)
    for x in (-.5, .5):
        M.box(x - .02, x + .02, .9, 1.13, 1.98, 2.12, PLAST, 'tb')
    return M

def bok_s_koly(M, x, za, zb, yb, y1, osy, r, mat, dalsi=()):
    """Pravý bok (x>0) od za po zb mezi yb a y1 s výřezy kol; y1 musí být nad výřezem."""
    ra = r + .07
    pts = [(za, yb)]
    for o in osy:
        pts += [(o - ra, yb)] + [(o + ra * math.cos(math.radians(t)), max(yb, r + ra * math.sin(math.radians(t)))) for t in range(180, -1, -30)] + [(o + ra, yb)]
    pts += [(z, yb) for z in dalsi] + [(zb, yb)]
    pts.sort(key=lambda p: p[0]) if not osy else None
    E = [V(x, y, z) for z, y in pts]
    T = [V(x, y1, z) for z, y in pts]
    M.pas(E[::-1], T[::-1], mat)
    for o in osy:
        A = [e for e in E if abs(e[2] - o) < ra + .001]
        I = [e - V(.5, 0, 0) for e in A]
        M.pas(A, I, CERNA)
        M.poly(I, CERNA)


def m_autobus():
    M = Sit()
    L, x, H = 12.2, 1.29, 3.05
    z0, z1 = -L / 2, L / 2
    MOD = Mat('#1d4f91', .35); BI = Mat('#dfe3e6', .35); PR = Mat('#e8b21c', .4)
    r = .48; osy = (z0 + 2.75, z1 - 3.3)
    rr = .16
    O = oblouk_obr(x, z0, z1, rr, 2)
    # pravý bok s výřezy, levý zrcadlem
    B = Sit()
    bok_s_koly(B, x, z0 + rr, z1 - rr, .32, 1.12, osy, r, MOD)
    B.quad(V(x, 1.12, z1 - rr), V(x, 1.12, z0 + rr), V(x, 1.22, z0 + rr), V(x, 1.22, z1 - rr), PR)
    B.quad(V(x, 1.22, z1 - rr), V(x, 1.22, z0 + rr), V(x - .05, 2.62, z0 + rr), V(x - .05, 2.62, z1 - rr), PLAST)
    B.quad(V(x - .05, 2.62, z1 - rr), V(x - .05, 2.62, z0 + rr), V(x - .09, 2.86, z0 + rr), V(x - .09, 2.86, z1 - rr), BI)
    M.pridej(B).pridej(B, zrc=True)
    # čelo a záď (rohy zaoblené)
    g = Sit.sk()
    n = len(O)
    A = [(.30, 0), (.62, 0), (1.12, 0), (1.22, 0), (2.62, .05), (2.86, .09)]
    def bod(j, k):
        y, d = A[k]
        q = O[j % n]
        f = 1 - d / x
        return V(q[0] * f, y, q[1] + (0 if abs(q[1]) < L / 2 - rr + .001 else (-d * .8 if q[1] > 0 else d * .8)))
    for j in range(n):
        a, b = O[j], O[(j + 1) % n]
        if abs(a[0] - b[0]) < 1e-6 and abs(a[1] - b[1]) > 1:
            continue
        vpr = (a[1] + b[1]) < 0
        stred = abs(a[1] - b[1]) < 1e-6
        for k in range(5):
            m = [PLAST, MOD, PR, SKLO, BI][k] if vpr else [PLAST, MOD, PR, BI, BI][k]
            M.quad(bod(j + 1, k), bod(j, k), bod(j, k + 1), bod(j + 1, k + 1), m, g)
    # střecha
    R0 = [bod(j, 5) for j in range(n)]
    R1 = [V(p[0] * .86, 2.99, p[2] * .985) for p in R0]
    M.pas(R0[::-1], R1[::-1], BI, g, True); M.poly(R1[::-1], BI, g)
    # klimatizace a zádní kryt na střeše
    M.rbox(-.85, .85, 2.97, 3.26, z1 - 3.4, z1 - .5, .08, BI); M.rbox(-.78, .78, 2.97, 3.18, z0 + 2.2, z0 + 4.8, .07, BI.x(.93))
    for z in (z1 - 2.7, z1 - 1.95, z1 - 1.2):
        M.valec((0, 3.255, z), (0, 3.285, z), .28, .28, 10, PLAST, None, PLAST)
    for z in (-1.2, 1.4):
        M.box(-.32, .32, 2.98, 3.03, z - .32, z + .32, BI.x(.8), 'b')
    # boční okna (svítící), dveře vpravo
    W = 8
    zz = np.linspace(z0 + 1.62, z1 - 1.5, W + 1)
    for q in (1, -1):
        for i in range(W):
            dv = q > 0 and i == 3
            a, b = zz[i] + .05, zz[i + 1] - .05
            lo, hi = (1.34, 2.52)
            if dv:
                continue
            xa = lambda y: q * (x + .006 - .05 * (y - 1.22) / 1.4)
            P = [V(xa(lo), lo, b), V(xa(lo), lo, a), V(xa(hi), hi, a), V(xa(hi), hi, b)]
            M.quad(*(P if q > 0 else P[::-1]), S_OKNO)
    for a, b in ((z0 + .32, z0 + 1.52), (zz[3] + .02, zz[4] - .02)):
        for u, v in ((a, (a + b) / 2 - .02), ((a + b) / 2 + .02, b)):
            M.quad(V(x + .008, .42, v), V(x + .008, .42, u), V(x + .008, 1.24, u), V(x + .008, 1.24, v), PLAST)
            M.quad(V(x + .012, .55, v - .07), V(x + .012, .55, u + .07), V(x - .035, 2.5, u + .07), V(x - .035, 2.5, v - .07), S_OKNO)
    M.quad(V(-x - .006, 1.34, z0 + .35), V(-x - .006, 1.34, z0 + 1.55), V(-x + .035, 2.5, z0 + 1.55), V(-x + .035, 2.5, z0 + .35), SKLO)
    # transparent, světla, nárazník
    f = z0 - .012
    M.quad(V(.85, 2.60, f + .07), V(-.85, 2.60, f + .07), V(-.85, 2.80, f + .085), V(.85, 2.80, f + .085), Mat('#5a4a20', 4))
    M.quad(V(-x - .01 + .03, 2.62, z0 + 1.3), V(-x + .02, 2.62, z0 + 2.5), V(-x + .05, 2.8, z0 + 2.5), V(-x + .05, 2.8, z0 + 1.3), Mat('#5a4a20', 4))
    M.quad(V(x - .02, 2.62, z0 + 2.9), V(x - .02, 2.62, z0 + 1.7), V(x - .05, 2.8, z0 + 1.7), V(x - .05, 2.8, z0 + 2.9), Mat('#5a4a20', 4))
    M.box(-.02, .02, 1.25, 2.6, z0 - .008, z0 + .04, PLAST, 'bt')
    S = Sit()
    S.quad(V(1.08, .72, f), V(.72, .72, f), V(.72, .92, f), V(1.08, .92, f), S_BILE)
    e = z1 + .012
    S.quad(V(.93, .8, e), V(1.1, .8, e), V(1.1, 1.08, e), V(.93, 1.08, e), S_CERV)
    S.quad(V(.93, 2.5, e - .035), V(1.08, 2.5, e - .035), V(1.08, 2.62, e - .04), V(.93, 2.62, e - .04), S_CERV)
    # zrcátka
    S.box(1.32, 1.5, 1.95, 2.35, z0 - .18, z0 - .06, PLAST); S.box(1.15, 1.4, 2.3, 2.34, z0 - .12, z0 + .1, PLAST)
    M.pridej(S).pridej(S, zrc=True)
    M.box(-.8, .8, .62, 1.5, z1 - .01, z1 + .02, PLAST, 'bf')       # mříž motoru
    M.quad(V(-.75, 1.75, z1 + .0), V(.75, 1.75, z1 + .0), V(.72, 2.4, z1 - .02), V(-.72, 2.4, z1 - .02), SKLO)
    # stojan na kola na přídi
    M.box(-.8, .8, .55, .6, z0 - .16, z0 - .1, PLAST); M.box(-.75, -.7, .4, .95, z0 - .2, z0 - .02, PLAST, 'b'); M.box(.7, .75, .4, .95, z0 - .2, z0 - .02, PLAST, 'b')
    for o in osy:
        for q in (-1, 1):
            kolo(M, q * (x - .05), r, o, r, .3, 14, dvoj=o > 0, rafek=RAFEK, rr=.6)
    M.quad(V(-1, .32, z0 + .1), V(1, .32, z0 + .1), V(1, .32, z1 - .1), V(-1, .32, z1 - .1), CERNA)
    return M


def d_autobus():
    M = Sit(); L, x = 12.2, 1.29; z0, z1 = -L / 2, L / 2
    MOD = Mat('#1d4f91', .35); BI = Mat('#dfe3e6', .35)
    M.box(-x, x, .32, 1.22, z0, z1, MOD, 'tb')
    M.box(-x + .03, x - .03, 1.22, 2.62, z0 + .02, z1 - .02, SKLO, 'tbz', {'l': S_OKNO, 'r': S_OKNO})
    M.quad(V(-x, 1.22, z1), V(x, 1.22, z1), V(x, 2.62, z1), V(-x, 2.62, z1), BI)
    M.box(-x + .06, x - .06, 2.62, 2.98, z0 + .04, z1 - .02, BI, 'b')
    M.box(-.85, .85, 2.97, 3.26, z1 - 3.4, z1 - .5, BI.x(.8), 'b')
    S = Sit()
    S.quad(V(1.1, .7, z0 - .02), V(.6, .7, z0 - .02), V(.6, .95, z0 - .02), V(1.1, .95, z0 - .02), S_BILE)
    S.quad(V(.7, .8, z1 + .02), V(1.15, .8, z1 + .02), V(1.15, 1.1, z1 + .02), V(.7, 1.1, z1 + .02), S_CERV)
    for o in (z0 + 2.75, z1 - 3.3):
        S.quad(V(x + .01, 0, o + .42), V(x + .01, 0, o - .42), V(x + .01, .95, o - .42), V(x + .01, .95, o + .42), GUMA)
    M.pridej(S).pridej(S, zrc=True)
    M.quad(V(.85, 2.62, z0 - .0), V(-.85, 2.62, z0 - .0), V(-.85, 2.85, z0 + .03), V(.85, 2.85, z0 + .03), Mat('#5a4a20', 4))
    return M


def m_nakladak():
    M = Sit()
    L, H = 7.9, 3.55; z0, z1 = -L / 2, L / 2
    x, xb = 1.05, 1.22
    r = .42; osy = (z0 + 1.15, z1 - 1.75)
    ZB = z0 + 2.0                                       # začátek skříně
    SK = Mat('#e6e6e2', .45)
    g = Sit.sk()
    # kabina nad motorem: hladiny s nakloněným čelním sklem
    F = [(.42, .02), (.62, -.02), (.98, 0), (1.28, .05), (2.08, .40), (2.28, .55), (2.36, .75)]
    def rada(k):
        y, d = F[k]
        w = x - [.02, 0, 0, 0, .08, .13, .22][k]
        return [V(0, y, z0 + d), V(w * .62, y, z0 + d + .015), V(w * .92, y, z0 + d + .09), V(w, y, z0 + d + .28)]
    R = [rada(k) for k in range(len(F))]
    for k in range(len(F) - 1):
        for j in range(3):
            m = LAK
            if k == 0: m = PLAST
            if k == 1: m = S_BILE if j == 1 else (PLAST if j == 0 else LAK)
            if k == 3 and j < 2: m = SKLO
            M.quad(R[k][j + 1], R[k][j], R[k + 1][j], R[k + 1][j + 1], m, g if m is LAK else 0)
    zk = ZB - .12
    K = Sit()
    bok_s_koly(K, x, z0 + .30, zk, .42, .98, osy[:1], r, LAK)
    M.pridej(K)
    M.quad(V(x, .98, zk), R[2][3], R[3][3], V(x, 1.28, zk), LAK, g)
    P = [R[3][3], R[4][3]]
    a, b = V(x, 1.28, zk), V(x - .08, 2.08, zk)
    s1 = P[0] + V(0, 0, .16); s2 = P[1] + V(0, 0, .12); s3 = s1 * 0 + V(x, 1.28, zk - .32); s4 = V(x - .08, 2.08, zk - .32)
    M.quad(s1, P[0], P[1], s2, LAK); M.quad(s3, s1, s2, s4, SKLO); M.quad(a, s3, s4, b, LAK)
    c = V(x - .13, 2.28, zk); d = V(x - .22, 2.36, zk)
    M.quad(b, P[1], R[5][3], c, LAK, g); M.quad(c, R[5][3], R[6][3], d, LAK, g)
    M.poly([R[6][3], R[6][2], R[6][1], R[6][0], V(0, 2.4, zk), d][::1], LAK, g)
    M.poly([V(0, .42, zk), V(x, .42, zk), a, b, c, d, V(0, 2.4, zk)], LAK)
    for dz in (.62, 1.72):
        M.quad(V(x + .004, .5, z0 + dz + .016), V(x + .004, .5, z0 + dz), V(x + .004, 1.28, z0 + dz), V(x + .004, 1.28, z0 + dz + .016), CERNA) if dz > 1.6 else None
    M.box(x + .06, x + .2, 1.35, 1.75, z0 + .22, z0 + .32, PLAST); M.box(x - .05, x + .1, 1.7, 1.74, z0 + .26, z0 + .3, PLAST)
    # rám
    M.box(.28, .45, .62, .92, zk, z1 - .05, CERNA)
    M.box(.55, 1.05, .42, .8, ZB + .5, ZB + 1.35, OCEL.x(.7))       # nádrž
    kolo(M, x - .03, r, osy[0], r, .24, 14, rr=.62); kolo(M, xb - .08, r, osy[1], r, .5, 14, dvoj=True, rr=.62)
    M.box(xb - .12, xb - .05, .35, .85, osy[1] + .5, osy[1] + .53, CERNA)
    M.box(0, 1.05, .45, .6, z1 - .12, z1 + .02, PLAST)
    M.quad(V(.72, .66, z1 + .02), V(1.02, .66, z1 + .02), V(1.02, .82, z1 + .02), V(.72, .82, z1 + .02), S_CERV)
    M.zrcadli()
    # skříň se žebry a lištami
    M.box(-xb, xb, .95, H, ZB, z1, SK, 't')
    M.quad(V(-xb, H, z1), V(xb, H, z1), V(xb, H, ZB), V(-xb, H, ZB), BILA.x(.85))
    for q in (-1, 1):
        for y in (.95, H - .1):
            M.box(min(q * xb, q * (xb + .02)), max(q * xb, q * (xb + .02)), y, y + .1, ZB, z1, OCEL, 'fz' + ('l' if q > 0 else 'r'))
        for z in np.linspace(ZB + .02, z1 - .02, 5):
            M.box(min(q * xb, q * (xb + .012)), max(q * xb, q * (xb + .012)), 1.05, H - .1, z - .02, z + .02, OCEL, 'tb' + ('l' if q > 0 else 'r'))
        M.box(q * xb - .04, q * xb + .04, .95, H + .01, z1 - .02, z1 + .03, OCEL, 'bf')
        M.box(q * .4 - .03, q * .4 + .03, H - .12, H - .06, ZB - .03, ZB, Mat('#7d5a12', 4), 'z')
    M.box(-xb, xb, H - .12, H + .015, ZB - .015, ZB + .05, OCEL, 'b')
    M.box(-xb, xb, H - .16, H + .015, z1 - .05, z1 + .03, OCEL, 'bf')
    for y in (1.6, 2.2, 2.8):                                    # rolovací vrata
        M.box(-xb + .06, xb - .06, y, y + .025, z1 - .01, z1 + .012, OCEL.x(.6), 'bfz')
    M.box(-.25, .25, 1.05, 1.13, z1, z1 + .03, OCEL, 'f')
    # chladicí jednotka nad kabinou
    M.rbox(-.75, .75, 2.55, 3.3, ZB - .42, ZB, .06, BILA)
    M.box(-.6, .6, 2.7, 3.1, ZB - .43, ZB - .41, PLAST, 'zb')
    return M


def d_nakladak():
    M = Sit(); L, H = 7.9, 3.55; z0, z1 = -L / 2, L / 2; ZB = z0 + 2.; SK = Mat('#e6e6e2', .45)
    M.box(-1.22, 1.22, .95, H, ZB, z1, SK, 'b'); M.box(-1.05, 1.05, .45, .95, z0 + 1.6, z1 - .1, CERNA, 'tbf')
    S = Sit()
    A = [V(1.05, .42, z0), V(1.05, 1.28, z0 + .05), V(.95, 2.1, z0 + .42), V(.86, 2.36, z0 + .7), V(.86, 2.36, ZB), V(1.05, 1.28, ZB), V(1.05, .42, ZB)]
    h = lambda p: V(-p[0], p[1], p[2])
    S.quad(A[6], A[0], A[1], A[5], LAK); S.quad(A[5], A[1], A[2], V(.95, 2.1, ZB), SKLO); S.quad(V(.95, 2.1, ZB), A[2], A[3], A[4], LAK)
    S.quad(V(1, .6, z0 - .01), V(.5, .6, z0 - .01), V(.5, .95, z0 - .01), V(1, .95, z0 - .01), S_BILE)
    S.quad(V(.7, .66, z1 + .02), V(1.05, .66, z1 + .02), V(1.05, .9, z1 + .02), V(.7, .9, z1 + .02), S_CERV)
    for o, x in ((z0 + 1.15, 1.06), (z1 - 1.75, 1.2)):
        S.quad(V(x, 0, o + .36), V(x, 0, o - .36), V(x, .82, o - .36), V(x, .82, o + .36), GUMA)
    M.pridej(S).pridej(S, zrc=True)
    for i, m in ((0, LAK), (1, SKLO), (2, LAK), (3, LAK)):
        M.quad(A[i], h(A[i]), h(A[i + 1]), A[i + 1], m)
    return M


# ------------------------------------------------------------------ lodě


def trup(M, T, urovne, mat, g=None, zad=None, zmat=None):
    """Plášť trupu (pravá půlka): T = podíly délky od přídě, urovne = funkce t -> (x, y, z) shora dolů, mat = materiál pásů."""
    g = Sit.sk() if g is None else g
    R = [[V(*u(t)) for t in T] for u in urovne]
    for k in range(len(R) - 1):
        M.pas(R[k + 1][::-1], R[k][::-1], mat[k], g)
    if zad is not None:                                   # zrcadlo zádě
        for k in range(len(R) - 1):
            a, b = R[k][-1], R[k + 1][-1]
            M.quad(V(0, b[1], b[2]), b, a, V(0, a[1], a[2]), zad if isinstance(zad, Mat) else zad[k], 0)
    return R


def vnitrek(R, dy, odsaz=.14):
    """Hrana vnitřku trupu dy pod okrajem (sleduje rozevření boků, aby paluba netrčela ven)."""
    O = []
    for i in range(len(R[0])):
        S = [r[i] for r in R]
        y = S[0][1] - (dy(i) if callable(dy) else dy)
        Y = [q[1] for q in S][::-1]
        f = lambda k: float(np.interp(y, Y, [q[k] for q in S][::-1]))
        O.append(V(max(0, f(0) - odsaz), y, f(2) + (odsaz if i == 0 else (-.05 if i == len(R[0]) - 1 else 0))))
    return O


def paluba(M, hrana, mat, dy=0., dx=0.):
    """Paluba z hrany pravého boku po osu lodi."""
    H = [p + V(-min(dx, p[0]), dy, 0) for p in hrana]
    M.pas([V(0, p[1], p[2]) for p in H], H, mat)
    return H


def zabradli(M, pts, h=1.05, krok=2.5, mat=None, r=.03, madla=2):
    mat = mat or Mat('#d9dcdd', .4, .2)
    pts = [np.asarray(p, float) for p in pts]
    for a, b in zip(pts, pts[1:]):
        n = max(1, round(np.linalg.norm(b - a) / krok))
        for i in range(madla):
            y = V(0, h * (i + 1) / madla, 0)
            M.tyc(a + y, b + y, r if i == madla - 1 else r * .7, mat)
        for i in range(n):
            p = a + (b - a) * i / n
            M.tyc(p, p + V(0, h, 0), r, mat)
    M.tyc(pts[-1], pts[-1] + V(0, h, 0), r, mat)


def svetlo(M, p, r, mat):
    """Malé světlo: dvojjehlan"""
    p = np.asarray(p, float)
    K = [V(r, 0, 0), V(0, 0, r), V(-r, 0, 0), V(0, 0, -r)]
    for i in range(4):
        a, b = p + K[i], p + K[(i + 1) % 4]
        M.tri(a, p + V(0, r, 0), b, mat); M.tri(b, p - V(0, r, 0), a, mat)


def poziciky(M, x, y, z, r=.15):
    svetlo(M, (x, y, z), r, S_ZEL); svetlo(M, (-x, y, z), r, S_CERV)


def nahodne(p=.85, tma=SKLO, sv=S_OKNO):
    return lambda i: sv if random.random() < p else tma


ORANZ = Mat('#d9651f', .5)
ORANZ2 = Mat('#b9501a', .55)


def m_trajekt(dal=False):
    M = Sit()
    L, B = 92., 10.6
    def sir(t, e):                                        # půlšířka, obě špičky stejné
        u = abs(2 * t - 1)
        return B * max(0, 1 - u ** e) ** .62
    T = [0, .02, .06, .12, .2, .32, .5, .68, .8, .88, .94, .98, 1] if not dal else [0, .06, .2, .5, .8, .94, 1]
    z = lambda t, k: (t - .5) * L * k
    U = [lambda t: (sir(t, 8), 4.3 + 1.0 * abs(2 * t - 1) ** 4, z(t, 1)), lambda t: (sir(t, 8), 3.7 + 1.0 * abs(2 * t - 1) ** 4, z(t, 1)),
         lambda t: (sir(t, 6) * .985, 1.2, z(t, .975)), lambda t: (sir(t, 5) * .97, .35, z(t, .955)), lambda t: (sir(t, 4) * .93, -1.8, z(t, .92))]
    H = Sit(); mt = [CERNA, ORANZ, Mat('#23262b', .6), Mat('#5a1f1a', .7)]
    if dal: U = [U[0], U[2], U[4]]; mt = [ORANZ, Mat('#23262b', .6)]
    R = trup(H, T, U, mt)
    paluba(H, R[0], Mat('#5b5f61', .8), dy=-.25)
    # nástavba
    PAL = Mat('#8a8f90', .8); KR = Mat('#e9e4d6', .5)
    def ob(l, x, k, n=4 if not dal else 2):
        o = []
        for q in (-1, 1):
            for i in range(n + 1):
                t = math.pi * i / n
                o.append((x * math.cos(t) * -q, q * (l / 2 - k) + q * k * math.sin(t)))
        return o
    K = Sit()
    P = [(4.0, 8.0, 68, 9.5, 3.), (8.0, 11.6, 76, 10.4, 4.), (11.6, 15.0, 72, 9.9, 4.)]
    for i, (y0, y1, l, x, k) in enumerate(P):
        K.plast(ob(l, x, k), [(y0, 0, ORANZ), (y1, 0, ORANZ)], PAL)
        if not dal:                                       # římsa paluby
            K.plast(ob(l + 1.2, x + .35, k + .5), [(y1 - .28, 0, KR if i == 1 else ORANZ2), (y1 + .1, 0, ORANZ)], PAL, ORANZ2)
    N = [(5.4, 1.5, 17, .42), (9.1, 1.55, 34, .3), (12.7, 1.45, 32, .3)]
    for (y, h, n, m), (y0, y1, l, x, k) in zip(N, P):
        a = l / 2 - k - 1.
        if dal:
            K.okna((x, y, a), (x, y, -a), h, 1, 0, S_OKNO, .06); K.okna((-x, y, -a), (-x, y, a), h, 1, 0, S_OKNO, .06)
        else:
            K.okna((x, y, a), (x, y, -a), h, n, m, nahodne(.88), .05); K.okna((-x, y, -a), (-x, y, a), h, n, m, nahodne(.88), .05)
    # čela: vozové vjezdy a prosklené salonky
    for q in (-1, 1):
        E = Sit()
        for (y, h, n, m), (y0, y1, l, x, k), w in zip([(4.15, 3.2, 1, 0), (9.0, 1.7, 7, .22), (12.6, 1.6, 7, .22)], P, (4.6, 6.6, 6.2)):
            zz = -l / 2 - .06 + k * (1 - math.sqrt(1 - (w / x) ** 2)) * .0
            o = ob(l, x, k, 4)
            if y < 5:
                E.box(-w, w, y, y + h, -l / 2 - .5, -l / 2 + 2, CERNA, 'zb')
            else:
                E.box(-w, w, y - .3, y + h + .3, -l / 2 - .25, -l / 2 + 2, ORANZ, 'zb')
                E.okna((w, y, -l / 2 - .25), (-w, y, -l / 2 - .25), h, 1 if dal else n, 0 if dal else m, S_OKNO if dal else nahodne(.9), .05)
        # kormidelna
        zc = -29.
        if dal:
            E.box(-3.6, 3.6, 15, 16.4, zc - 2.5, zc + 3, ORANZ, 'tb'); E.box(-3.6, 3.6, 16.4, 17.7, zc - 2.5, zc + 3, SKLO, 'tb'); E.box(-3.8, 3.8, 17.7, 18.1, zc - 2.8, zc + 3.2, KR, 'b')
        else: E.plast([(3.4, zc + 3), (-3.4, zc + 3), (-3.8, zc - 1.2), (-2.4, zc - 3), (2.4, zc - 3), (3.8, zc - 1.2)],
                [(15.0, 0, ORANZ), (16.4, 0, SKLO), (17.7, .12, ORANZ), (18.1, -.25, ORANZ)], KR)
        if not dal:
            E.trubka([(0, 18, zc), (0, 22.5, zc)], .12, 4, KR); E.box(-1.3, 1.3, 20.2, 20.4, zc - .12, zc + .12, KR)
            svetlo(E, (0, 22.7, zc), .22, S_BILE)
            poziciky(E, 3.95 * q * -1, 16.6, zc - 1, .2) if q < 0 else None
            for x in (-6, 6):
                for i in range(3):
                    E.valec((x, 15.55, zc + 9 + 2.4 * i), (x, 15.55, zc + 10.7 + 2.4 * i), .42, .42, 6, BILA, BILA, BILA)
        K.pridej(E, ry=0 if q < 0 else math.pi)
    # komíny a strojní nástavba
    K.box(-4, 4, 15, 17.2, -9, 9, ORANZ, 'b', {'t': PAL})
    for zc in (-4.5, 4.5):
        if dal: K.box(-1.5, 1.5, 17.2, 21.7, zc - 2, zc + 2, Mat('#182644', .6), 'b')
        else: K.plast(srazeny(-1.6, 1.6, zc - 2.2, zc + 2.2, .6), [(17.2, 0, Mat('#1c2f57', .5)), (21, .25, CERNA), (21.7, .3, CERNA)], CERNA, g=0)
        if not dal:
            K.valec((0, 21.6, zc), (0, 22.4, zc), .55, .55, 8, OCEL.x(.4), None, CERNA)
    if not dal:
        for q in (-1, 1):
            zabradli(K, [(q * 9.8, 15.1, -31), (q * 9.8, 15.1, 31)], krok=4.5, mat=ORANZ2, r=.05)
        for x, zc in ((-3, -1), (3, 1.2), (6.8, 5), (-6.8, -5)):
            K.rbox(x - .9, x + .9, 15 if abs(x) > 5 else 17.2, 16.4 if abs(x) > 5 else 18.4, zc - 1.2, zc + 1.2, .12, Mat('#b9bcba', .5))
    H.zrcadli()
    return M.pridej(H).pridej(K)


KONT = [Mat(c, .55, .1) for c in ('#73352d', '#7f3f30', '#2a405c', '#345577', '#4a6655', '#bfc0bc', '#8a9092', '#a5623a', '#57303a', '#41696f', '#c9c6ba', '#4f5356', '#96823f', '#6b3a30', '#2f4358')]


def m_kontejnerova(dal=False):
    M = Sit(); H = Sit()
    L, B, D = 252., 16.1, 11.5
    TR = Mat('#16263d', .5); CV = Mat('#7a241d', .65); PAL = Mat('#5e3a30', .8); BI = Mat('#e4e4de', .5)
    def sir(t, e, zad):
        if t < .24:
            return B * (math.sin(math.pi / 2 * (t / .24) ** .8)) ** e
        return B * (1 - (1 - zad) * max(0, (t - .82) / .18) ** 2)
    z = lambda t, a, b: -L / 2 + a + t * (L - a - b)
    zv = lambda t: 3.2 * max(0, 1 - t / .13) ** .7 if t < .13 else 0
    T = [0, .008, .025, .05, .085, .128, .13, .18, .24, .5, .82, .92, 1] if not dal else [0, .03, .1, .24, .82, 1]
    U = [lambda t: (sir(t, .75, .93), D + 1.2 + zv(t), z(t, 0, 0)) if t < .1285 else (sir(t, .75, .93), D + .1, z(t, 0, 0)), lambda t: (sir(t, .95, .92), D - 2, z(t, 3, 0)),
         lambda t: (sir(t, 1.5, .85), 1.6, z(t, 8, 1.5)), lambda t: (sir(t, 1.6, .8), -.2, z(t, 8.5, 3)), lambda t: (sir(t, 1.7, .6), -3, z(t, 8, 8))]
    mt = [TR, TR, CV, CV]
    if dal: U = [U[0], U[2], U[4]]; mt = [TR, CV]
    R = trup(H, T, U, mt, zad=TR)
    hr = vnitrek(R, lambda i: 1.2 + .25 * zv(T[i]) if T[i] < .1285 else 0, .3)
    paluba(H, hr, PAL)
    if not dal:
        J = [V(max(0, p[0] - .25), p[1], p[2]) for p in R[0]]
        H.pas(J, R[0], TR.x(1.4)); H.pas(hr, J, TR.x(1.4))           # vnitřek štítnice
    H.zrcadli()
    M.pridej(H)
    # kontejnery po stozích
    zc = -L / 2 + 33.
    dl, si, vy = 12.2, 2.44, 2.62
    house = 57.
    bays = []
    q = zc
    while q + dl < house - 1: bays.append(q); q += dl + (.9 if len(bays) % 2 else 2.0)
    q = house + 17
    while q + dl < L / 2 - 2: bays.append(q); q += dl + .9
    y0 = D + 1.9
    dvoj = {b for i, b in enumerate(bays) if i % 2 and b - bays[i - 1] < dl + 3} if dal else ()
    for bi, zb in enumerate(bays):
        w = 13 if zb > -L / 2 + 46 else 11
        if zb < -L / 2 + 34: w = 9
        zkl = 3 + (bi > 0) + (bi > 2) + (random.random() < .6) - (zb > house) * 1
        hh = [max(1, zkl - (random.random() < .25) - (random.random() < .1)) for _ in range(w)]
        if dal:
            if zb in dvoj: continue
            z2 = bays[bi + 1] + dl if bi + 1 < len(bays) and bays[bi + 1] in dvoj else zb + dl
            h = np.mean(hh)
            prum = sum(k.c for k in KONT) / len(KONT)
            for a, b, c in ((0, w // 2, 0), (w // 2, w, 2)):
                x0, x1 = (a - w / 2) * (si + .06), (b - w / 2) * (si + .06)
                k = [Mat(random.choice(KONT).c * .55 + prum * .45, .6) for _ in range(2)]
                M.box(x0, x1, y0 - 1.5, y0 + vy * round(h + random.choice((-.5, 0, .4))), zb, z2, k[0], 'b' + ('l' if c else '') + ('r' if c < 2 else ''), {'t': k[1]})
            continue
        krajni = bi == 0 or zb - bays[bi - 1] > dl + 3
        kon = bi == len(bays) - 1 or bays[bi + 1] - zb > dl + 3
        barvy = [[random.choice(KONT).x(random.uniform(.8, 1.1)) for _ in range(h)] for h in hh]
        for i in range(w):
            x0 = (i - w / 2) * (si + .06) + .03; x1 = x0 + si
            yt = y0 + hh[i] * vy
            M.quad(V(x0, yt, zb + dl), V(x1, yt, zb + dl), V(x1, yt, zb), V(x0, yt, zb), barvy[i][-1].x(.93))
            for q in (-1, 1):
                so = hh[i + q] if 0 <= i + q < w else 0
                for k in range(so, hh[i]):
                    a, b = y0 + k * vy + .03, y0 + (k + 1) * vy
                    X = x0 if q < 0 else x1
                    p = [V(X, a, zb + dl), V(X, a, zb), V(X, b, zb), V(X, b, zb + dl)]
                    M.quad(*(p if q > 0 else p[::-1]), barvy[i][k])
            for q, pln in ((-1, krajni), (1, kon)):
                Z = zb if q < 0 else zb + dl
                for k in (range(hh[i]) if pln else [hh[i] - 1]):
                    a, b = (y0 + k * vy + .03) if pln else max(y0, yt - 1.5 * vy), y0 + (k + 1) * vy
                    p = [V(x1, a, Z), V(x0, a, Z), V(x0, b, Z), V(x1, b, Z)]
                    M.quad(*(p if q < 0 else p[::-1]), barvy[i][k])
        # jícen, vázací můstek
        M.box(-w * si / 2 - .3, w * si / 2 + .3, D, y0 - .1, zb + .2, zb + dl - .2, Mat('#4b4f52', .7), 'tb')
        if bi % 2 == 0 and not krajni:
            for q in (-1, 1):
                M.box(q * 15.6 - .25, q * 15.6 + .25, D, y0 + 2 * vy, zb - 1.3, zb - .7, Mat('#b7a24a', .6), 'b')
            M.box(-15.4, 15.4, y0 + 1.8 * vy, y0 + 2 * vy, zb - 1.25, zb - .75, Mat('#b7a24a', .6), 'b')
    # nástavba
    h0, h1 = house + 1.5, house + 14.5
    M.box(-15.2, 15.2, D, D + 3, h0, h1, BI, 'b')
    top = D + 3
    if dal:
        M.box(-12, 12, top, top + 18, h0, h1, BI, 'b')
        for i in range(3):
            y = top + 1.5 + i * 5.6
            M.okna((12, y, h0), (-12, y, h0), 1.4, 1, .1, S_OKNO, .08); M.okna((-12, y, h1), (12, y, h1), 1.4, 1, .1, S_OKNO, .08)
    else:
        for i in range(6):
            y = top + 3 * i
            M.box(-12, 12, y, y + 2.75, h0, h1, BI, 'tb')
            M.box(-12.8, 12.8, y + 2.75, y + 3, h0 - .3, h1 + 1.4, BI.x(.85))
            M.okna((12, y + 1, h0), (-12, y + 1, h0), 1., 13, .55, nahodne(.5), .05)
            M.okna((-12, y + 1, h1), (12, y + 1, h1), 1., 10, .6, nahodne(.45), .05)
            for q in (-1, 1):
                M.okna((q * 12, y + 1, h1 if q > 0 else h0), (q * 12, y + 1, h0 if q > 0 else h1), 1., 5, .55, nahodne(.4), .05)
    top += 18
    M.plast([(9, h1 - 4), (-9, h1 - 4), (-9, h0 + .6), (-7, h0 - .4), (7, h0 - .4), (9, h0 + .6)], [(top, 0, BI), (top + 1, 0, SKLO), (top + 2.4, -.25, BI), (top + 3, -.2, BI)], BI.x(.9))
    M.box(-16, 16, top - .2, top + 1.1, h0 + .2, h0 + 3, BI, 'b')     # křídla můstku
    # komín
    if dal: M.box(-3.6, 3.6, D, top + 3, h1 - .6, h1 + 6.6, Mat('#26405e', .5), 'b')
    else: M.plast(srazeny(-4, 4, h1 - 1, h1 + 7, 1.2), [(D, 0, BI), (top - 3, 0, Mat('#1f4a7a', .5)), (top + 2, .3, CERNA), (top + 3.6, .5, CERNA)], CERNA)
    if not dal:
        for x in (-1.6, 0, 1.6):
            M.valec((x, top + 3.4, h1 + 3), (x, top + 5, h1 + 3.6), .5, .5, 6, OCEL.x(.4), None, CERNA)
        M.trubka([(0, top + 3, h0 + 4), (0, top + 12, h0 + 4)], [.35, .15], 5, BI); M.box(-3, 3, top + 7, top + 7.25, h0 + 3.8, h0 + 4.2, BI)
        M.box(-2, 2, top + 9, top + 9.35, h0 + 3.4, h0 + 3.7, BI)
        svetlo(M, (0, top + 12.3, h0 + 4), .4, S_BILE)
        M.trubka([(0, D + 2.5, -L / 2 + 14), (0, D + 15, -L / 2 + 14)], [.4, .2], 5, BI); svetlo(M, (0, D + 15.3, -L / 2 + 14), .4, S_BILE)
        for q in (-1, 1):                                       # kotevní vrátky, čluny
            M.valec((q * 3 - 1.4, D + 3.4, -L / 2 + 17), (q * 3 + 1.4, D + 3.4, -L / 2 + 17), 1.1, 1.1, 8, Mat('#37593f', .6), OCEL, OCEL)
            M.trubka([(q * 13.8, top - 11, h0 + 2), (q * 13.8, top - 10.8, h0 + 3), (q * 13.8, top - 10.8, h0 + 9), (q * 13.8, top - 11, h0 + 10)], [.5, 1.25, 1.25, .5], 6, Mat('#e0601a', .5))
        poziciky(M, 16.05, top + 1.3, h0 + 1.5, .35)
        svetlo(M, (0, D + 3, L / 2 - .3), .35, S_BILE)
    M.box(-B + 1.5, B - 1.5, D, D + 1.1, L / 2 - 1.2, L / 2 - 1, TR.x(1.3), 'b')
    return M


def m_clun(dal=False):
    """Žlutý vodní taxi: katamarán s vyhlídkovou palubou."""
    M = Sit(); ZL = Mat('#f0ad0c', .4); BI = Mat('#ececE6'.lower(), .4); PAL = Mat('#7d8385', .8)
    L = 24.
    z = lambda t, a: -L / 2 + a + t * (L - a)
    T = [0, .05, .15, .3, .6, 1] if not dal else [0, .15, 1]
    H = Sit()
    w = lambda t, e: min(1, (t / .32)) ** e if t < .32 else 1.
    c = 2.75
    for q in (1, -1):
        R = [[V(c + q * 1.15 * w(t, .55), 2.0 + .5 * max(0, 1 - t / .4) ** 1.5, z(t, 0)) for t in T], [V(c + q * 1.05 * w(t, .7), .9, z(t, .5)) for t in T],
             [V(c + q * .9 * w(t, .8), .12, z(t, .9)) for t in T], [V(c + q * .5 * w(t, 1), -.9, z(t, 1.8)) for t in T]]
        g = Sit.sk()
        for k in range(3):
            m = [ZL, ZL, Mat('#1a1c1f', .6)][k]
            H.pas(*((R[k + 1][::-1], R[k][::-1]) if q > 0 else (R[k][::-1], R[k + 1][::-1])), m, g)
            H.quad(*[p for p in ((R[k + 1][-1], R[k][-1], V(c, R[k][-1][1], L / 2), V(c, R[k + 1][-1][1], L / 2)) if q > 0 else
                                 (V(c, R[k + 1][-1][1], L / 2), V(c, R[k][-1][1], L / 2), R[k][-1], R[k + 1][-1]))], m)
        if q > 0:
            RR = R
        else:
            H.pas([p - V(0, .04, 0) for p in R[0]], [p - V(0, .04, 0) for p in RR[0]], PAL)
    H.zrcadli()
    M.pridej(H)
    x = 3.9
    O = [(x, L / 2), (-x, L / 2), (-x, -L / 2 + 6), (-3.2, -L / 2 + 2.2), (-2.75, -L / 2 + .3), (2.75, -L / 2 + .3), (3.2, -L / 2 + 2.2), (x, -L / 2 + 6)]
    M.plast(O, [(1.3, .1, ZL), (2.05, 0, ZL)], PAL, CERNA)
    # šachovnicový pruh
    if not dal:
        n = 40
        for q in (-1, 1):
            for r_ in range(2):
                M.okna(*(((q * x, 1.45 + .26 * r_, 11.9), (q * x, 1.45 + .26 * r_, -5.9))[::q]), .26, n, 0, lambda i, r_=r_: CERNA if (i + r_) % 2 else BI, .02)
    # kabina
    K0 = [(3.45, 8), (-3.45, 8), (-3.45, -5.2), (-2.6, -7.4), (2.6, -7.4), (3.45, -5.2)]
    M.plast(K0, [(2.05, 0, ZL), (2.95, 0, PLAST), (4.05, .12, BI), (4.35, .12, BI)], PAL)
    if dal:
        for q in (-1, 1):
            a = [(q * 3.4, 3., 7.6), (q * 3.4, 3., -5)]
            M.okna(*(a if q > 0 else a[::-1]), 1., 1, 0, S_OKNO, .02, .1)
    else:
        for q in (-1, 1):
            a = [(q * 3.45, 2.98, 7.8), (q * 3.45, 2.98, -5)]
            M.okna(*(a if q > 0 else a[::-1]), 1.02, 11, .14, nahodne(.95), .02, .1)
        M.okna((2.5, 2.98, -7.4), (-2.5, 2.98, -7.4), 1.02, 4, .1, SKLO, .02, .1)
        M.plast([(3.7, 8.4), (-3.7, 8.4), (-3.7, -5.4), (-2.8, -7.8), (2.8, -7.8), (3.7, -5.4)], [(4.3, 0, BI), (4.48, 0, BI)], PAL, BI)
    # kormidelna
    M.plast([(1.7, -1.8), (-1.7, -1.8), (-1.75, -4.6), (-1.1, -5.6), (1.1, -5.6), (1.75, -4.6)], [(4.4, 0, ZL), (5.2, 0, SKLO), (6.2, .18, ZL), (6.45, -.1, BI)], BI)
    if not dal:
        zabradli(M, [(-3.4, 4.48, -1.6), (-3.4, 4.48, 8.1), (3.4, 4.48, 8.1), (3.4, 4.48, -1.6)], krok=1.7, r=.035)
        zabradli(M, [(-3.7, 2.05, 8.4), (-3.7, 2.05, 11.7), (3.7, 2.05, 11.7), (3.7, 2.05, 8.4)], krok=1.5, r=.035)
        zabradli(M, [(-3.4, 2.05, -7), (-2.6, 2.05, -11.2), (2.6, 2.05, -11.2), (3.4, 2.05, -7)], krok=1.5, r=.035)
        for i in range(7):                                     # lavice na horní palubě
            for q in (-1, 1):
                zz = -.8 + i * 1.2
                M.box(q * 1.75 - 1.1, q * 1.75 + 1.1, 4.85, 4.93, zz, zz + .45, Mat('#2c5f91', .5), 'b'); M.quad(V(q * 1.75 + 1.1, 4.9, zz + .45), V(q * 1.75 - 1.1, 4.9, zz + .45), V(q * 1.75 - 1.1, 5.35, zz + .52), V(q * 1.75 + 1.1, 5.35, zz + .52), Mat('#2c5f91', .5))
                M.quad(V(q * 1.75 - 1.1, 4.9, zz + .46), V(q * 1.75 + 1.1, 4.9, zz + .46), V(q * 1.75 + 1.1, 5.35, zz + .53), V(q * 1.75 - 1.1, 5.35, zz + .53), Mat('#2c5f91', .5))
        M.trubka([(0, 6.4, -2.5), (0, 8.9, -2.1)], [.08, .05], 4, BI); M.box(-.9, .9, 7.3, 7.42, -2.45, -2.25, BI)
        M.rbox(-.5, .5, 7.45, 7.65, -2.5, -2.2, .05, BI)
        svetlo(M, (0, 9., -2.1), .12, S_BILE); poziciky(M, 1.85, 5.6, -4.3, .12)
        for q in (-1, 1):
            for zz in (-3, 1.5, 6, 10.5):
                M.valec((q * 3.98, .7, zz), (q * 3.98, 1.5, zz), .17, .17, 6, CERNA, CERNA, CERNA)
            M.quad(*[V(q * 2.75 + a, 1.0, L / 2 + .02) + V(0, b, 0) for a, b in ((-.5, 0), (.5, 0), (.5, .3), (-.5, .3))], PLAST)
    return M


def pruzkum_obr(x, za, zp, k, n=4, e=.75):
    """Půdorys nástavby jachty: rovná záď za, zakulacená příď zp (délka oblouku k)."""
    o = [(x, za), (-x, za)]
    for i in range(n + 1):
        t = i / n
        o.append((-x * (1 - t ** 2.2), zp + k * (1 - math.sin(math.pi / 2 * t)) ** 1.0))
    o += [(-a, b) for a, b in o[-2:1:-1]]
    return o


def m_jachta(dal=False):
    M = Sit(); BI = Mat('#f0f0ee', .22); TE = Mat('#9b7650', .7); SK = Mat('#0c1015', .05)
    L, B = 41., 4.1
    def s(t, e):
        return B * (math.sin(math.pi / 2 * min(1, t / .5)) ** e) * (1 - .1 * max(0, (t - .6) / .4) ** 2)
    z = lambda t, a, b=0: -L / 2 + a + t * (L - a - b)
    y = lambda t: 2.5 + 1.5 * max(0, 1 - t / .85) ** 1.6
    T = [0, .02, .06, .12, .2, .32, .48, .7, .88, .9, 1] if not dal else [0, .05, .2, .48, .88, 1]
    H = Sit()
    snz = lambda t: 0 if t < .885 else -1.1
    U = [lambda t: (s(t, .8), y(t) + .5 + snz(t) * 1.0, z(t, 0)), lambda t: (s(t, .85), y(t) + snz(t) * .9, z(t, .5)), lambda t: (s(t, 1.15) * .97, 1.3, z(t, 3)), lambda t: (s(t, 1.35) * .93, .15, z(t, 4.8)), lambda t: (s(t, 1.6) * .7, -1.2, z(t, 6))]
    mt = [BI, BI, BI, Mat('#1b2a44', .4)]
    if dal: U = [U[0], U[2], U[4]]; mt = [BI, Mat('#1b2a44', .4)]
    R = trup(H, T, U, mt, zad=BI)
    D = vnitrek(R, .45 if not dal else .02, .12)
    paluba(H, D, TE)
    if not dal:
        I = [V(max(0, p[0] - .1), p[1], p[2]) for p in R[0]]
        H.pas(I, R[0], BI); H.pas(D, I, BI)
        for i in range(7):                                # okna v trupu
            t = .28 + i * .075; p = V(*U[2](t)); q = V(*U[1](t)); a = p * .45 + q * .55; b = V(0, 0, .85)
            p2 = V(*U[2](t + .035)); q2 = V(*U[1](t + .035)); a2 = p2 * .45 + q2 * .55
            up = (q - p) / np.linalg.norm(q - p) * .42; o = V(.03, 0, 0)
            H.quad(a2 + o, a + o, a + up + o, a2 + up + o, S_OKNO)
    H.zrcadli(); M.pridej(H)
    n = 5 if not dal else 2
    g = Sit.sk()
    def patro(x, za, zp, k, y0, okno, vys, sk1, prev, m2=SK):
        O = pruzkum_obr(x, za, zp, k, n)
        if dal:
            M.plast(O, [(y0, 0, BI), (y0 + okno, .04, S_OKNO), (y0 + okno + vys, .04 + sk1, BI)], None, g=0)
            M.plast(pruzkum_obr(x, za + prev, zp + sk1, k, n), [(y0 + okno + vys, 0, BI), (y0 + okno + vys + .4, .05, BI)], BI)
            return y0 + okno + vys + .4
        M.plast(O, [(y0, 0, BI), (y0 + okno, .04, SK), (y0 + okno + vys, .04 + sk1, BI), (y0 + okno + vys + .25, .1 + sk1, BI)], BI, g=0)
        # střecha s přesahem dozadu
        O2 = pruzkum_obr(x + .12 - sk1, za + prev, zp + sk1 + .1, k, n)
        M.plast(O2, [(y0 + okno + vys + .1, .1, BI), (y0 + okno + vys + .28, 0, BI), (y0 + okno + vys + .4, .12, BI)], BI, BI.x(.8), g=0)
        if not dal:
            for q in (-1, 1):
                a = [(q * x, y0 + okno + .06, za - .4), (q * x, y0 + okno + .06, zp + k * .95)]
                M.okna(*(a if q > 0 else a[::-1]), vys - .14, max(3, int((za - zp - k) / 1.7)), .16, nahodne(.8, SK), .0, sk1)
            M.okna((-x + .5, y0 + .15, za), (x - .5, y0 + .15, za), okno + vys - .25, 4, .06, S_OKNO, .03, .0)
        return y0 + okno + vys + .4
    a = patro(3.45, 11.5, -9.5, 7., 2.75, .75, 1.15, .25, 4.2)
    b = patro(2.95, 8., -5.0, 5., a - .02, .55, 1.1, .3, 4.5)
    c = patro(2.2, 2.5, -2.2, 2.5, b - .02, .45, .8, .3, 2.5)
    for q in (-1, 1) if not dal else ():                     # sloupky pod přesahy
        for x, y0, y1, zz in ((3.2, 2.2, a - .3, 15.2), (2.7, a, b - .3, 12.), (1.9, b, c - .3, 4.7)):
            M.box(q * x - .07, q * x + .07, y0, y1, zz - .25, zz + .1, BI, 'tb')
    if not dal:
        # radarový oblouk, kopule, vířivka, tender, zábradlí
        for q in (-1, 1):
            M.trubka([(q * 1.6, c - .1, 2.2), (q * 1.2, c + 1.5, 2.9), (0, c + 1.7, 3.0)], [.22, .16, .16], 5, BI)
        M.trubka([(0, c + 1.6, 3), (0, c + 4.2, 3.5)], [.12, .05], 4, BI)
        M.box(-1.1, 1.1, c + 2.3, c + 2.45, 2.9, 3.15, BI)
        for q in (-1, 1):
            M.valec((q * 1.05, c + 1.0, .6), (q * 1.05, c + 1.35, .6), .42, .42, 8, BI, None, None); M.valec((q * 1.05, c + 1.35, .6), (q * 1.05, c + 1.75, .6), .42, .12, 8, BI, None, BI)
            M.valec((q * 1.05, c - .1, .6), (q * 1.05, c + 1., .6), .12, .12, 4, BI)
        svetlo(M, (0, c + 4.3, 3.5), .13, S_BILE); poziciky(M, 2.35, b + .9, -.6, .12)
        M.valec((0, b - .02, 9.2), (0, b + .5, 9.2), 1.15, 1.15, 12, BI, None, Mat('#4fb0c4', .05))
        M.rbox(-1.4, 1.4, a - .02, a + .35, 9.6, 10.6, .08, Mat('#cfc7b8', .8)); M.box(-1.4, 1.4, 2.5, 2.85, 13.2, 14.4, Mat('#cfc7b8', .8), 'b')
        M.trubka([(-.8, 3.95, -13.8), (-.8, 4.15, -12), (-.8, 4.15, -10.4)], [.1, .45, .4], 6, Mat('#d5d8d9', .4))
        zabradli(M, [V(q * 1, 1, 1) * (R[0][k] - V(min(R[0][k][0], .12), 0, 0)) for q, kk in ((-1, range(7, 0, -1)), (1, range(1, 8))) for k in kk], h=.75, krok=2.2, mat=CHROM, r=.025)
        for w, yy, za, zb in ((2.9, a, 8.3, 12.3), (2.1, b, 2.8, 5.9)):
            zabradli(M, [(-w, yy - .02, za), (-w, yy - .02, zb), (w, yy - .02, zb), (w, yy - .02, za)], h=.9, krok=1.6, mat=CHROM, r=.025)
        for x in (-1.6, 1.6):
            M.box(x - .5, x + .5, b - .02, b + .28, 6.1, 7.6, Mat('#d8d3c8', .8), 'b')
    return M


DREVO = Mat('#65452d', .6)
DREVO2 = Mat('#836043', .65)
DREVO3 = Mat('#4a2d1a', .7)


def clovek(M, x, y, z, ry, sat, vys=1.):
    """Sedící postava z několika hranolů."""
    P = Sit()
    P.plast(srazeny(-.21, .21, -.13, .13, .06), [(.0, .02, sat), (.42, 0, sat), (.53, .08, sat)], sat, g=0)
    P.plast(srazeny(-.17, .17, -.5, .02, .04), [(-.02, 0, Mat('#2d333c', .9)), (.14, 0, Mat('#2d333c', .9))], Mat('#2d333c', .9))
    P.valec((0, .53, -.01), (0, .64, -.02), .055, .1, 6, Mat('#8a5b40', .7)); P.valec((0, .64, -.02), (0, .79, -.02), .1, .065, 6, Mat('#2a1d17', .9), None, Mat('#1c1411', .9))
    M.pridej(P, (x, y, z), ry, vys)


def m_abra(dal=False):
    M = Sit(); H = Sit()
    L, B = 10.4, 1.55
    def s(t, e):
        u = abs(2 * t - 1.04) / 1.04
        return max(0., B * (1 - u ** 2.6)) ** e * B ** (1 - e) if u < 1 else 0.
    y = lambda t: .72 + .75 * max(0, (.35 - t) / .35) ** 1.7 + .45 * max(0, (t - .7) / .3) ** 1.7
    T = [0, .05, .14, .28, .5, .72, .86, .95, 1] if not dal else [0, .14, .5, .86, 1]
    z = lambda t, k: (t - .5) * L * k
    U = [lambda t: (s(t, 1), y(t), z(t, 1)), lambda t: (s(t, 1), y(t) - .12, z(t, 1)), lambda t: (s(t, 1.1) * .96, .28, z(t, .94)), lambda t: (s(t, 1.3) * .8, -.4, z(t, .84))]
    R = trup(H, T, U, [Mat('#2f6e8e', .5), DREVO, DREVO3])
    I = [V(max(0, p[0] - .13), p[1], p[2] * .985) for p in R[0]]
    H.pas(I, R[0], DREVO2)
    P = vnitrek(R, lambda i: R[0][i][1] - .42, .12)
    H.pas(P, I, DREVO.x(.8)); paluba(H, P, DREVO2)
    H.zrcadli(); M.pridej(H)
    # střední lavice, strojovna, stříška na sloupcích
    M.box(-.42, .42, .42, .85, -2.7, 2.1, DREVO2, 'b'); 
    M.box(-.5, .5, .85, .9, -2.75, 2.15, Mat('#a37a4c', .6), 'b')
    if not dal:
        M.box(-.035, .035, .9, 1.3, -2.7, 2.1, DREVO, 'b')
        for q in (-1, 1):
            for zz in (-3.1, -1.4, .4, 2.4):
                M.tyc((q * 1.15, .6, zz), (q * 1.12, 2.35, zz), .035, Mat('#dfe3e4', .5), 4)
            for zz in np.arange(-2.4, 2.1, .56):
                if random.random() < .72:
                    clovek(M, q * .28, .9, zz, -q * math.pi / 2, Mat(random.choice(('#d9d9d2', '#33506e', '#7a2f2f', '#4d6b4a', '#c9b27a', '#2b2b2e', '#8a93a0')), .9))
        clovek(M, 0, .9, 2.75, 0, Mat('#e3e3df', .9)); M.box(-.3, .3, .42, .9, 2.55, 3.1, DREVO, 'b')
        for q in (-1, 1):
            for zz in (-2.6, 0, 2.4):
                M.valec((q * 1.68, .2, zz), (q * 1.68, .65, zz), .17, .17, 6, GUMA, GUMA, GUMA)
        svetlo(M, (0, 2.28, -1.4), .08, S_TEPLE); svetlo(M, (0, 2.28, 1.2), .08, S_TEPLE)
        poziciky(M, 1.3, 2.4, -3.2, .06); svetlo(M, (0, 2.75, 2.6), .07, S_BILE)
    if dal: svetlo(M, (0, 2.75, 2.6), .1, S_BILE)
    g = Sit.sk()
    ST = Mat('#d8d2c0', .7)
    X = [-1.32, -.7, 0, .7, 1.32] if not dal else [-1.32, 0, 1.32]
    yy = lambda x: 2.58 - .2 * (x / 1.32) ** 2
    A = [V(x, yy(x), -3.4) for x in X]; Bz = [V(x, yy(x), 2.7) for x in X]
    M.pas(Bz, A, ST, g); M.pas([p - V(0, .06, 0) for p in A], [p - V(0, .06, 0) for p in Bz], ST.x(.7), Sit.sk())
    M.pas(A, [p - V(0, .06, 0) for p in A], DREVO); M.pas([p - V(0, .06, 0) for p in Bz], Bz, DREVO)
    for q in (0, -1):
        c, d = A[q], Bz[q]; dn = V(0, -.16, 0)
        A_ = (c + dn, d + dn, d, c); o = V(.025 if q == 0 else -.025, 0, 0)
        lic, rub = (A_[::-1], A_) if c[0] > 0 else (A_, A_[::-1])
        M.quad(*lic, Mat('#2f6e8e', .6)); M.quad(*[p + o for p in rub], Mat('#2f6e8e', .6))
    return M


def m_dhow(dal=False):
    M = Sit(); H = Sit()
    L, B = 34., 4.6
    def s(t, e):
        if t < .45:
            return B * math.sin(math.pi / 2 * (t / .45)) ** e
        return B * (1 - .38 * max(0, (t - .55) / .45) ** 2)
    y = lambda t: 3.0 + 3.0 * max(0, 1 - t / .45) ** 1.8 + 1.5 * max(0, (t - .6) / .4) ** 1.5
    z = lambda t, a, b: -L / 2 + a + t * (L - a - b)
    T = [0, .02, .06, .13, .22, .34, .5, .68, .84, 1] if not dal else [0, .06, .22, .5, .84, 1]
    ZEB = Mat('#b89a68', .5)
    U = [lambda t: (s(t, .8), y(t), z(t, 0, 0)), lambda t: (s(t, .8), y(t) - .3, z(t, .4, .1)), lambda t: (s(t, .85), y(t) - 1.15, z(t, 1.4, .4)), lambda t: (s(t, .85) * .99, y(t) - 1.35, z(t, 1.6, .5)),
         lambda t: (s(t, 1.1) * .95, .45, z(t, 5., 1.6)), lambda t: (s(t, 1.2) * .9, .05, z(t, 5.6, 1.9)), lambda t: (s(t, 1.4) * .6, -1.3, z(t, 7.5, 3))]
    mt = [ZEB, DREVO, ZEB, DREVO, BILA, Mat('#6a2a22', .7)]
    if dal: U = [U[0], U[1], U[4], U[6]]; mt = [ZEB, DREVO, Mat('#6a2a22', .7)]
    R = trup(H, T, U, mt, zad=mt)
    I = [V(max(0, p[0] - .16), p[1], p[2]) for p in R[0]]
    H.pas(I, R[0], ZEB)
    D = vnitrek(R, .9, .16)
    H.pas(D, I, DREVO2); paluba(H, D, Mat('#a07a50', .7))
    H.zrcadli(); M.pridej(H)
    M.quad(V(2.7, 3.3, 16.42), V(-2.7, 3.3, 16.42), V(-2.75, 4.5, 16.85), V(2.75, 4.5, 16.85), DREVO)
    # hlavní salon s okny a horní paluba pod stříškou
    M.box(-3.9, 3.9, 2.2, 4.75, -6.5, 12.5, DREVO2, 'b')
    M.box(-4.25, 4.25, 4.75, 4.95, -7.3, 13.6, ZEB, '', {'t': Mat('#a07a50', .7)})
    M.box(-3.7, 3.7, 7.35, 7.55, -5.5, 11.5, ZEB, '', {'t': Mat('#cbbf9f', .8), 'b': DREVO})
    M.box(-2.6, 2.6, 4.95, 7.35, 8.5, 12.3, DREVO2, 'b', {'t': Mat('#cbbf9f', .8)})       # kormidelna vzadu
    M.trubka([(0, 3.5, -8.6), (0, 14.5, -9.6)], [.2, .1], 5, DREVO2)
    M.trubka([(0, 4.6, -15.5), (0, 7.4, -20.)], [.2, .1], 5, DREVO2)
    M.trubka([(0, 7.5, 9.6), (0, 11.2, 9.9)], [.12, .08], 4, DREVO2)
    if dal:
        for q in (-1, 1):
            for a in (((q * 3.9, 3.35, 12), (q * 3.9, 3.35, -6)), ((q * 3.7, 7.25, 11.4), (q * 3.7, 7.25, -5.4)), ((q * 4.25, 4.75, 13.5), (q * 4.25, 4.75, -7.2))):
                M.okna(*(a if q > 0 else a[::-1]), 1. if a[0][1] < 4 else .14, 1, 0, S_OKNO if a[0][1] < 4 else S_TEPLE, .04)
        M.okna((-2.6, 5.5, 12.3), (2.6, 5.5, 12.3), 1.2, 1, .2, S_OKNO)
        return M
    for q in (-1, 1):
        a = [(q * 3.9, 3.3, 12), (q * 3.9, 3.3, -6)]
        M.okna(*(a if q > 0 else a[::-1]), 1.1, 13, .3, S_OKNO, .05)
        a = [(q * 2.6, 5.6, 12), (q * 2.6, 5.6, 8.8)]
        M.okna(*(a if q > 0 else a[::-1]), 1.1, 3, .25, S_OKNO, .04)
        for zz in np.linspace(-5.2, 7.6, 7):
            M.box(q * 3.55 - .07, q * 3.55 + .07, 4.95, 7.35, zz - .07, zz + .07, ZEB, 'tb')
        zabradli(M, [(q * 4.1, 4.95, -7.1), (q * 4.1, 4.95, 13.4)], h=.95, krok=1.9, mat=ZEB, r=.05)
        for zz in np.arange(-4, 7.5, 2.1):                    # stoly
            M.box(q * 2.1 - .75, q * 2.1 + .75, 5.65, 5.72, zz, zz + .9, Mat('#e8e4d8', .7), 'b'); M.box(q * 2.1 - .5, q * 2.1 + .5, 4.95, 5.4, zz + 1., zz + 1.35, Mat('#8a2f2a', .8), 'b')
    M.okna((3.7, 3.2, -6.5), (-3.7, 3.2, -6.5), 1.2, 5, .3, S_OKNO, .05); M.okna((-2.5, 5.6, 12.3), (2.5, 5.6, 12.3), 1.2, 3, .3, S_OKNO, .05)
    M.okna((2.5, 5.7, 8.5), (-2.5, 5.7, 8.5), 1.1, 3, .2, S_OKNO, .05)
    zabradli(M, [(-4.1, 4.95, 13.4), (4.1, 4.95, 13.4)], h=.95, krok=1.6, mat=ZEB, r=.05)
    # světelné řetězy
    def zarovka(p):
        p = np.asarray(p, float); r = .075
        A = [p + V(r, -r, 0), p + V(-r * .5, -r, r), p + V(-r * .5, -r, -r)]; T_ = p + V(0, r * 1.2, 0)
        for i in range(3): M.tri(A[(i + 1) % 3], A[i], T_, S_TEPLE)
        M.tri(*A, S_TEPLE)
    def retez(a, b, n, pr):
        a, b = np.asarray(a, float), np.asarray(b, float)
        P = [a + (b - a) * t - V(0, pr * 4 * t * (1 - t), 0) for t in np.linspace(0, 1, n + 1)]
        M.trubka(P[::2] if n > 7 else P, .018, 3, CERNA, konec=False)
        for p in P[1:-1]: zarovka(p - V(0, .1, 0))
    top = (0, 14.4, -9.6)
    retez(top, (0, 7.4, -19.8), 14, .9); retez(top, (0, 11.2, 9.9), 22, 1.6); retez((0, 11.2, 9.9), (0, 5.2, 16.9), 10, .5)
    for q in (-1, 1):
        retez(top, (q * 3.6, 7.6, -5.4), 9, .4)
        for zz in np.linspace(-5.3, 11.3, 15):
            zarovka((q * 3.72, 7.2, zz))
        for zz in np.linspace(-7., 13.4, 13):
            zarovka((q * 4.27, 4.66, zz))
    poziciky(M, 3.8, 7.7, -5.4, .13)
    return M


def m_remorker(dal=False):
    M = Sit(); H = Sit()
    L, B = 28., 4.6
    TR = Mat('#1b1c1e', .55); CV = Mat('#7d2b21', .55); BI = Mat('#dcd8cb', .5); PAL = Mat('#6b3027', .8)
    def s(t, e):
        a = math.sin(math.pi / 2 * min(1, t / .3)) ** e
        return B * a * (1 - .3 * max(0, (t - .75) / .25) ** 2.2)
    y = lambda t: 1.75 + 1.9 * max(0, 1 - t / .7) ** 1.6 + .25 * max(0, (t - .75) / .25)
    z = lambda t, a, b: -L / 2 + a + t * (L - a - b)
    T = [0, .015, .05, .1, .18, .3, .5, .75, .9, 1] if not dal else [0, .05, .18, .5, .8, 1]
    U = [lambda t: (s(t, .6), y(t) + .85, z(t, 0, 0)), lambda t: (s(t, .6), y(t), z(t, .2, 0)), lambda t: (s(t, .6), y(t) - .4, z(t, .3, .1)), lambda t: (s(t, .8) * .97, .3, z(t, 1.6, .9)), lambda t: (s(t, 1.) * .9, -1.2, z(t, 2.5, 2))]
    mt = [TR, CERNA, TR, Mat('#6e1f18', .7)]
    if dal: U = [U[0], U[1], U[3], U[4]]; mt = [TR, TR, Mat('#6e1f18', .7)]
    R = trup(H, T, U, mt, zad=TR)
    I = [V(max(0, p[0] - .14), p[1], p[2] + (.1 if i == 0 else (-.1 if i == len(T) - 1 else 0))) for i, p in enumerate(R[0])]
    D = vnitrek(R, .85)
    H.pas(I, R[0], TR); H.pas(D, I, PAL); paluba(H, D, PAL)
    H.zrcadli(); M.pridej(H)
    M.quad(V(3.1, 1.9, 13.85), V(-3.1, 1.9, 13.85), V(-3.1, 2.85, 13.9), V(3.1, 2.85, 13.9), TR)
    # nástavba
    O = lambda x, a, b, k: [(x, b), (-x, b), (-x, a + k), (-x * .6, a + .3), (-x * .2, a), (x * .2, a), (x * .6, a + .3), (x, a + k)]
    if dal:
        O = lambda x, a, b, k: [(x, b), (-x, b), (-x, a + k), (-x * .4, a), (x * .4, a), (x, a + k)]
        M.plast(O(3.2, -8.6, 4.1, 1.8), [(1.7, 0, CV), (5., 0, CV)], BI.x(.8)); M.plast(O(2.4, -6.6, 1., 1.5), [(5.0, 0, CV), (6.4, 0, CV)], BI.x(.7))
        M.plast(O(2.15, -6.0, -1.2, 1.3), [(6.4, 0, CV), (7.35, 0, SKLO), (8.6, 0, BI)], BI)
        for q in (-1, 1):
            M.box(q * 1.9 - .5, q * 1.9 + .5, 5, 8.3, 1.7, 3.3, CV.x(.6), 'b'); a = [(q * 3.2, 3.1, 3), (q * 3.2, 3.1, -6)]
            M.okna(*(a if q > 0 else a[::-1]), .7, 3, .5, S_OKNO, .04)
        M.trubka([(0, 8.6, -3), (0, 13.6, -2.7)], .15, 3, BI); M.valec((-1.2, 2.7, 6.5), (1.2, 2.7, 6.5), .8, .8, 6, Mat('#8d8a3a', .6), OCEL, OCEL)
        return M
    M.plast(O(3.1, -8.5, 4., 1.8), [(1.7, 0, CV), (4.9, 0, CV)], BI.x(.7))
    M.plast(O(3.35, -8.9, 4.3, 1.9), [(4.85, 0, BI), (5.02, 0, BI)], BI.x(.75), BI)
    M.plast(O(2.4, -6.6, 1., 1.5), [(5.0, 0, CV), (6.4, 0, CV)], BI.x(.7))
    M.plast(O(2.15, -6.0, -1.2, 1.3), [(6.4, 0, CV), (7.35, 0, SKLO), (8.5, .1, CV), (8.7, -.25, BI), (8.85, -.2, BI)], BI)
    for q in (-1, 1):                                        # komíny
        M.plast(srazeny(q * 1.9 - .55, q * 1.9 + .55, 1.6, 3.4, .25), [(5., 0, CV), (7.6, .06, CERNA), (8.3, .1, CERNA)], CERNA)
    for q in (-1, 1):
        a = [(q * 3.1, 3.2, 3.4), (q * 3.1, 3.2, -6.2)]
        M.okna(*(a if q > 0 else a[::-1]), .65, 6, .5, nahodne(.7), .04)
        a = [(q * 2.4, 5.5, .6), (q * 2.4, 5.5, -4.6)]
        M.okna(*(a if q > 0 else a[::-1]), .55, 3, .5, nahodne(.7), .04)
        M.quad(*[V(q * 3.14, yy, zz) for yy, zz in (((1.95, 1.6), (1.95, .8), (3.9, .8), (3.9, 1.6)) if q > 0 else ((1.95, .8), (1.95, 1.6), (3.9, 1.6), (3.9, .8)))], BI)
        for i in range(8):                                     # pneumatiky na bocích
            t = .16 + i * .1; p = V(*U[1](t)); d = V(*U[1](t + .02)) - V(*U[1](t - .02)); d /= np.linalg.norm(d); n = V(d[2], 0, -d[0])
            c = V(p[0] * q, p[1] - .35, p[2]); n = V(n[0] * q, 0, n[2])
            M.valec(c - n * .02, c + n * .3, .55, .5, 8, GUMA, None, None); M.valec(c + n * .3, c + n * .31, .5, .22, 8, GUMA, None, CERNA)
        zabradli(M, [(q * 3.2, 5.02, -6.6), (q * 3.2, 5.02, 4.2)], h=1., krok=1.7, r=.03, mat=BI)
        M.box(q * 1.2 - .12, q * 1.2 + .12, 2.2, 3.1, 11.6, 11.85, CERNA, 'b')
    zabradli(M, [(-3.2, 5.02, 4.2), (3.2, 5.02, 4.2)], h=1., krok=1.6, r=.03, mat=BI)
    # sloupky oken kormidelny
    O_ = O(2.15, -6.0, -1.2, 1.3)
    for j, (x, zz) in enumerate(O_):
        M.tyc((x * 1.01, 7.3, zz * 1.004), (x * .965, 8.55, zz * .985 + (-.08 if j < 2 else .05)), .07, CV)
    # přídový fender, stožár, naviják, hák
    M.trubka([V(q * 1, 1, 1) * (V(*U[1](t)) + V(.05, -.05, -.12)) for q, tt in ((-1, (.12, .05, .015)), (1, (.015, .05, .12))) for t in tt], .34, 6, GUMA)
    M.trubka([(0, 8.8, -3), (0, 14, -2.7)], [.16, .07], 5, BI)
    M.box(-1.2, 1.2, 11, 11.15, -2.95, -2.75, BI); M.box(-.9, .9, 9.8, 10, -3.5, -3.2, BI); M.box(-.1, .1, 9.3, 9.8, -3.4, -3.2, BI)
    for yy in (12, 13, 14.1): svetlo(M, (0, yy, -3.0), .13, S_BILE)
    poziciky(M, 2.35, 8.2, -4.5, .14)
    M.valec((-1.2, 2.8, 6.5), (1.2, 2.8, 6.5), .75, .75, 10, Mat('#8d8a3a', .6), OCEL, OCEL)
    for q in (-1, 1): M.valec((q * 1.2, 2.8, 6.5), (q * 1.4, 2.8, 6.5), 1.05, 1.05, 10, CV, CV, CV); M.box(q * 1.45 - .1, q * 1.45 + .1, 1.7, 3, 5.8, 7.2, CV, 'b')
    for x, zz in ((-3, 5.2), (2.6, -7.2)): M.rbox(x - .35, x + .35, 1.8 if zz > 0 else 5.02, 2.6 if zz > 0 else 5.7, zz - .35, zz + .35, .06, Mat('#c4501c', .6))
    M.trubka([(-1.7, 6.5, 2.2), (1.7, 6.5, 2.2)], .1, 4, CV)
    M.box(.6, 1.4, 6.4, 6.9, -.9, .2, BI, 'b')
    return M


def m_plachetnice(dal=False):
    M = Sit(); H = Sit()
    L, B = 14., 2.1
    BI = Mat('#eeeeea', .25); TE = Mat('#a58055', .7); PL = Mat('#f1eee4', .75)
    def s(t, e):
        return B * math.sin(math.pi / 2 * min(1, t / .58)) ** e * (1 - .12 * max(0, (t - .6) / .4) ** 2)
    y = lambda t: 1.15 + .4 * (1 - t) ** 1.5
    z = lambda t, a, b: -L / 2 + a + t * (L - a - b)
    T = [0, .03, .1, .2, .35, .55, .8, 1] if not dal else [0, .1, .3, .6, 1]
    U = [lambda t: (s(t, .9), y(t), z(t, 0, .3)), lambda t: (s(t, 1.) * .97, .55, z(t, .35, .1)), lambda t: (s(t, 1.1) * .88, .1, z(t, .6, .05)), lambda t: (s(t, 1.3) * .55, -.5, z(t, 1.4, 1.4))]
    R = trup(H, T, U, [BI, BI, Mat('#1e3553', .5)], zad=BI)
    paluba(H, R[0], TE)
    H.zrcadli(); M.pridej(H)
    M.quad(V(-1.6, 1.0, 6.71), V(1.6, 1.0, 6.71), V(1.6, 1.15, 6.72), V(-1.6, 1.15, 6.72), Mat('#1e3553', .5))
    yp = 1.3
    M.plast([(1.15, 1.6), (-1.15, 1.6), (-1.15, -1.6), (-.65, -3.4), (.65, -3.4), (1.15, -1.6)], [(1.2, 0, BI), (1.45, .05, SKLO), (1.68, .14, BI), (1.78, .24, BI)], BI)
    M.quad(V(-.75, 1.21, 5.6), V(.75, 1.21, 5.6), V(.75, 1.21, 2.), V(-.75, 1.21, 2.), Mat('#5f4a34', .8))   # kokpit
    # stožár, ráhno, plachty (oba líce)
    zs = -1.35; hs = 19.2; AL = Mat('#c9cdd0', .35, .7)
    M.trubka([(0, 1.6, zs), (0, hs, zs + .25)], [.1, .07], 5 if not dal else 3, AL)
    M.trubka([(0, 2.75, zs + .1), (0, 2.95, zs + 5.4)], .08, 4 if not dal else 3, AL)
    def plachta(roh, n, m, prohn, strana):
        """roh = f(u, v) -> bod v rovině; vyklenutí do strany"""
        G = [[roh(i / n, j / m) + V(strana * prohn * math.sin(math.pi * (i / n) ** .75) * (1 - .55 * j / m), 0, 0) for i in range(n + 1)] for j in range(m + 1)]
        g, h = Sit.sk(), Sit.sk()
        for j in range(m):
            k = PL.x(.97 if j % 2 else 1.)
            M.pas(G[j + 1], G[j], k, g)
            M.pas([p + V(-.012, 0, 0) for p in G[j]], [p + V(-.012, 0, 0) for p in G[j + 1]], k, h)
    n, m = (4, 5) if not dal else (2, 2)
    A, Bb, C = V(0, 3.0, zs + .15), V(.9, 3.15, zs + 5.2), V(0, hs - .4, zs + .4)
    def hlavni(u, v):
        p = A + (C - A) * v; q = Bb + (C - Bb) * v + V(0, 0, .75 * math.sin(math.pi * v) * 1.)
        return p + (q - p) * u
    plachta(hlavni, n, m, .35, 1)
    P0, P1, P2 = V(0, 1.75, -L / 2 + .25), V(1.0, 2.2, zs + 1.2), V(0, 16.6, zs + .05)
    def kosatka(u, v):
        p = P0 + (P2 - P0) * v; q = P1 + (P2 - P1) * v
        return p + (q - p) * u
    plachta(kosatka, n, m, .4, 1)
    if dal:
        svetlo(M, (0, hs + .1, zs + .25), .12, S_BILE)
        return M
    # lanoví a zábradlí
    K = Mat('#8c9194', .4, .6)
    M.tyc((0, hs - .1, zs + .25), (0, 1.3, 6.6), .018, K); M.tyc((0, 16.7, zs), (0, 1.6, -L / 2 + .15), .02, K)
    for q in (-1, 1):
        M.tyc((q * 1.95, 1.4, zs + .3), (q * .75, 10, zs + .15), .016, K); M.tyc((q * .75, 10, zs + .15), (0, hs - .3, zs + .22), .016, K); M.tyc((0, 10, zs + .12), (q * .75, 10, zs + .15), .025, AL)
        zabradli(M, [V(q * (s(t, .9) - .08), y(t), z(t, 0, .3)) for t in (.06, .2, .4, .6, .8, .97)], h=.62, krok=2.5, mat=CHROM, r=.014, madla=2)
    for a, b in ((V(-.2, 1.5, -L / 2 + .4), V(.2, 1.5, -L / 2 + .4)),): M.trubka([V(-.55, 1.55, -6.1), a + V(0, .6, 0), b + V(0, .6, 0), V(.55, 1.55, -6.1)], .02, 3, CHROM)
    # kormidelní kola, stříška, posádka
    for q in (-1, 1):
        M.valec((q * .8, 1.75, 4.9), (q * .8, 1.75, 4.95), .42, .42, 10, CHROM, CHROM, CHROM); M.box(q * .8 - .1, q * .8 + .1, 1.2, 1.8, 4.95, 5.15, BI, 'b')
    M.plast([(1.05, 2.2), (-1.05, 2.2), (-.95, 1.2), (.95, 1.2)], [(1.7, 0, Mat('#1e3553', .8)), (2.35, .15, Mat('#1e3553', .8))], Mat('#1e3553', .8))
    clovek(M, .9, 1.45, 5.5, 0, Mat('#b03028', .9)); clovek(M, -1.0, 1.4, 3.6, -1.57, Mat('#e8e8e4', .9)); clovek(M, 1.0, 1.4, 3.1, 1.57, Mat('#2f4a6b', .9))
    svetlo(M, (0, hs + .1, zs + .25), .07, S_BILE); poziciky(M, .35, 1.75, -6.4, .06)
    return M


# ------------------------------------------------------------------ střešní a uliční rekvizity


def pata(M, x, z, y, a=.3, mat=None):
    M.box(x - a / 2, x + a / 2, y, y + .06, z - a / 2, z + a / 2, mat or OCEL.x(.7), 'b')


def m_vodojem(dal=False):
    M = Sit(); PR = Mat('#574a3e', .88); OC = Mat('#4d4a47', .7, .3); RZ = Mat('#5b4438', .8, .2)
    r, y0, y1 = 1.95, 2.75, 6.35; n = 22 if not dal else 9
    g = Sit.sk()
    K = [(math.cos(2 * math.pi * i / n), math.sin(2 * math.pi * i / n)) for i in range(n)]
    kr = lambda rr, y: [V(rr * a, y, -rr * b) for a, b in K]
    A, S, Bz = kr(r, y0), kr(r * 1.0, y0 + 1.4), kr(r * .965, y1)
    for i in range(n):                                       # dužiny s různým odstínem
        j = (i + 1) % n
        c = PR.x(random.uniform(.72, 1.25)); d = random.uniform(.5, .8)
        if dal:
            M.quad(A[i], A[j], Bz[j], Bz[i], PR, g)
        else:
            M.quad(A[i], A[j], S[j], S[i], c, g, k=[d, d, 1., 1.]); M.quad(S[i], S[j], Bz[j], Bz[i], c, g, k=[1, 1, 1.12, 1.12])
    M.valec((0, y1 - .02, 0), (0, y1 + 1.15, 0), r * 1.06, .12, n if dal else 16, Mat('#6e675d', .8), Mat('#3a332c', .9), None)
    if not dal:
        for i in range(7):                                   # ocelové obruče, dole hustší
            y = y0 + .14 + 3.25 * (i / 6) ** 1.25
            q = r * (1 - .035 * max(0, (y - y0 - 1.4) / 2.2)) + .025
            M.pas(kr(q, y), kr(q, y + .05), OC, Sit.sk(), True)
        M.valec((0, y1 + 1.1, 0), (0, y1 + 1.35, 0), .16, .16, 6, OC, None, OC)
        a = math.radians(35)
        M.poly([V(math.cos(t) * q, y1 + yy, math.sin(t) * q) for t, q, yy in ((.45, 1.72, .33), (.95, 1.72, .33), (.95, 1.05, .67 - .02), (.45, 1.05, .67 - .02))][::-1], OC)
    # rošt a nohy
    M.valec((0, y0 - .12, 0), (0, y0, 0), r * 1.04, r * 1.04, 12 if not dal else 6, RZ, RZ, RZ)
    if not dal:
        for x in np.linspace(-1.5, 1.5, 5):
            l = math.sqrt(r * r - x * x) + .1
            M.box(x - .07, x + .07, y0 - .34, y0 - .1, -l, l, PR.x(.8), 't')
    for z in (-1.35, 1.35):
        M.box(-1.75, 1.75, y0 - .62, y0 - .32, z - .08, z + .08, RZ)
    q = 1.35
    C = [(-q, -q), (q, -q), (q, q), (-q, q)]
    for x, z in C:
        M.box(x - .09, x + .09, 0, y0 - .6, z - .09, z + .09, RZ, 'tb')
        if not dal: pata(M, x, z, 0, .45, RZ)
    for i in range(4):
        a, b = C[i], C[(i + 1) % 4]
        for p, s in ((a, b), (b, a)):
            M.tyc((p[0], .25, p[1]), (s[0], y0 - .7, s[1]), .035, RZ)
        if not dal: M.tyc((a[0], 1.2, a[1]), (b[0], 1.2, b[1]), .05, RZ)
    M.valec((0, 0, 0), (0, y0 - .1, 0), .16, .16, 6 if not dal else 3, Mat('#8c8b86', .7))
    if not dal:
        zebrik(M, (r + .14, 0, 0), (r + .1, y1 + .25, 0), V(0, 0, 1))
        M.valec((.7, 0, .5), (.7, y0 - .1, .5), .06, .06, 4, OCEL)
    return M


def zebrik(M, a, b, bok, s=.42, krok=.42):
    a, b = np.asarray(a, float), np.asarray(b, float); w = bok * s / 2
    m = Mat('#6b6b69', .6, .4)
    M.tyc(a + w, b + w, .025, m); M.tyc(a - w, b - w, .025, m)
    n = int(np.linalg.norm(b - a) / krok)
    for i in range(1, n):
        p = a + (b - a) * i / n
        M.tyc(p + w, p - w, .014, m)


def ventilator(M, x, y, z, r, h=.25, n=12, lop=5, mat=None):
    """Ventilátor v plášti, osa svisle."""
    mat = mat or ZINEK
    g = Sit.sk()
    M.valec((x, y, z), (x, y + h, z), r * 1.06, r, n, mat, g=g)
    M.valec((x, y + h, z), (x, y + h * .35, z), r, r * .96, n, mat.x(.35))
    # vnitřek otočit dovnitř
    m = len(M.P) - 2 * n
    M.P[m:] = [p[::-1] for p in M.P[m:]]
    M.poly([V(x + r * .97 * math.cos(2 * math.pi * i / n), y + h * .35, z - r * .97 * math.sin(2 * math.pi * i / n)) for i in range(n)], CERNA)
    for i in range(lop):
        t = 2 * math.pi * i / lop
        d = V(math.cos(t), 0, math.sin(t)); e = V(-math.sin(t), 0, math.cos(t)); c = V(x, y + h * .6, z)
        M.quad(c + d * r * .15 - e * r * .1, c + d * r * .15 + e * r * .1 + V(0, h * .12, 0), c + d * r * .9 + e * r * .2 + V(0, h * .12, 0), c + d * r * .9 - e * r * .2, Mat('#4a4e51', .5, .3))
        m = len(M.P) - 2
        if np.cross(M.P[m][1] - M.P[m][0], M.P[m][2] - M.P[m][0])[1] < 0:
            M.P[m:] = [p[::-1] for p in M.P[m:]]
    M.valec((x, y + h * .5, z), (x, y + h * .9, z), r * .16, r * .14, 6, mat.x(.6), None, mat.x(.6))
    for q in (0, 1):                                         # ochranný kříž
        d = V(r, 0, 0) if q else V(0, 0, r)
        c = V(x, y + h, z); M.tyc(c - d, c + d, r * .02 + .008, mat)


def lamely(M, a, b, h, n, mat=None, tma=CERNA):
    """Žaluzie na stěně od a do b (spodní hrana), líc vpravo od a->b."""
    a, b = np.asarray(a, float), np.asarray(b, float); mat = mat or ZINEK
    nn = np.cross(b - a, V(0, 1, 0)); nn /= np.linalg.norm(nn)
    M.quad(a + nn * .01, b + nn * .01, b + nn * .01 + V(0, h, 0), a + nn * .01 + V(0, h, 0), tma)
    for i in range(n):
        y = V(0, h * (i + .15) / n, 0); y2 = V(0, h * (i + .8) / n, 0)
        M.quad(a + nn * .06 + y, b + nn * .06 + y, b + nn * .015 + y2, a + nn * .015 + y2, mat)


def potrubi(M, pts, w, h, mat=None, spoj=1.4):
    """Hranatý vzduchovod po lomené čáře (vodorovně nebo svisle), s přírubami."""
    mat = mat or Mat('#b4b8b9', .42, .55)
    pts = [np.asarray(p, float) for p in pts]
    R = []
    for i, p in enumerate(pts):
        d0 = pts[i] - pts[i - 1] if i else pts[1] - pts[0]
        d1 = pts[i + 1] - pts[i] if i < len(pts) - 1 else d0
        d0 = d0 / np.linalg.norm(d0); d1 = d1 / np.linalg.norm(d1)
        d = d0 + d1; d /= np.linalg.norm(d)
        # vodorovný bok: kolmo na rovinu (d, y) nebo osa z předchozího
        if abs(d0[1]) < .9:
            s0 = np.cross(d0, V(0, 1, 0))
        elif not i:                                          # začíná svisle: podle prvního vodorovného dílku
            s0 = next((np.cross(b - a, V(0, 1, 0)) for a, b in zip(pts, pts[1:]) if np.hypot(b[0] - a[0], b[2] - a[2]) > .01), V(1, 0, 0))
        s0 = s0 / np.linalg.norm(s0)
        u0 = np.cross(s0, d0)
        def prom(q):                                     # průmět rohu na rovinu řezu podél d0
            return p + q - d0 * (np.dot(q, d) / np.dot(d0, d))
        R.append([prom(s0 * a * w / 2 + u0 * b * h / 2) for a, b in ((1, -1), (-1, -1), (-1, 1), (1, 1))])
    for i in range(len(R) - 1):
        M.pas(R[i], R[i + 1], mat, 0, True)
        L = np.linalg.norm(pts[i + 1] - pts[i]); n = int(L / spoj)
        for k in range(1, n + 1):
            f = k / (n + 1); e = (pts[i + 1] - pts[i]) / L * .025; c = pts[i] * (1 - f) + pts[i + 1] * f
            Q = [(a * (1 - f) + b * f - c) * 1.0 for a, b in zip(R[i], R[i + 1])]
            Q = [q * (1 + .06 / np.linalg.norm(q)) + c for q in Q]
            M.pas([q - e for q in Q], [q + e for q in Q], mat.x(.8), 0, True)
            M.poly([q + e for q in Q], mat.x(.8)); M.poly([q - e for q in Q][::-1], mat.x(.8))
    M.poly(R[-1], CERNA); M.poly(R[0][::-1], CERNA)


def m_vzt_a(dal=False):
    """Kompaktní střešní jednotka se vzduchovody."""
    M = Sit(); S = Mat('#a9ada9', .5, .15); S2 = Mat('#8f9491', .55, .2)
    if dal:
        M.box(-2.6, 2.2, 0, 2.15, -1.2, 1.2, S, 'b'); M.box(-3.2, -2.6, .7, 1.7, -.8, .8, S2, 'br'); M.box(2.2, 4.1, .4, 1.3, -.5, .5, Mat('#b4b8b9', .42, .5), 'bl')
        for x in (-.1, 1.4): M.valec((x, 2.1, 0), (x, 2.4, 0), .62, .62, 6, S2, None, CERNA)
        return M
    M.box(-2.7, 2.3, 0, .32, -1.25, 1.25, Mat('#5d5f5e', .8), 'b')
    M.rbox(-2.6, 2.2, .3, 2.15, -1.2, 1.2, .05, S)
    for q in (-1, 1):                                        # panely, spáry a madla
        for x in (-1.7, -.8, .1, 1.15):
            M.box(x - .012, x + .012, .36, 2.05, *sorted((q * 1.2, q * 1.206)), CERNA, 'tb' + ('f' if q > 0 else 'z'))
        for x in (-1.0, -.1):
            M.box(x - .02, x + .02, 1.05, 1.3, *sorted((q * 1.2, q * 1.24)), CERNA)
        a = [(.25, .55, q * 1.2), (1.05, .55, q * 1.2)]; b = [(1.25, .55, q * 1.2), (2.1, .55, q * 1.2)]
        for c in (a, b): lamely(M, *(c[::-1] if q < 0 else c), 1.35, 9, S2)
    lamely(M, (2.2, .55, 1.0), (2.2, .55, -1.0), 1.35, 9, S2)
    ventilator(M, .55, 2.13, 0, .62, .3); ventilator(M, 1.62, 2.13, 0, .5, .3)
    # nasávací kryt
    P = [V(-2.6, .75, z) for z in (.9, -.9)]
    A, Bq, C, D = V(-2.6, 1.8, -.9), V(-2.6, 1.8, .9), V(-3.25, 1.05, .9), V(-3.25, 1.05, -.9)
    M.quad(A, D, C, Bq, S2); M.quad(D, V(-3.25, .8, -.9), V(-3.25, .8, .9), C, S2)
    for z, o in ((-.9, 1), (.9, -1)):
        M.poly([V(-2.6, 1.8, z), V(-2.6, .8, z), V(-3.25, .8, z), V(-3.25, 1.05, z)][::o], S2)
    M.quad(V(-2.6, .82, .9), V(-3.25, .82, .9), V(-3.25, .82, -.9), V(-2.6, .82, -.9), CERNA)
    potrubi(M, [(-1.6, 2.1, .3), (-1.6, 2.75, .3), (-1.6, 2.75, 2.3), (-1.6, 0, 2.3)], .9, .6)
    potrubi(M, [(-.6, 1.4, -1.15), (-.6, 1.4, -2.0), (-.6, 0, -2.0)], .8, .5)
    M.trubka([(2.15, .5, .9), (3.0, .5, .9), (3.0, .5, 2.4), (3.0, 0, 2.4)], .07, 5, Mat('#c98f2e', .5))
    M.trubka([(2.15, .35, .7), (3.3, .35, .7), (3.3, 0, .7)], .035, 4, OCEL)
    M.rbox(2.24, 2.4, .9, 1.5, -.3 + 1.32 - 1.3, .32, .03, ZINEK)
    return M


def m_vzt_b(dal=False):
    """Řada kondenzačních jednotek, vzduchovod a odtahové ventilátory."""
    M = Sit(); S = Mat('#c4c6c2', .5, .1); Z = Mat('#b4b8b9', .42, .5)
    X = (-3.2, -1.7, -.2)
    if dal:
        for x in X: M.box(x - .6, x + .6, .25, 1.6, -1.9, -.8, S, 'b', {'t': S.x(.45)})
        M.box(-4, 3.2, .45, 1.15, .3, 1.2, Z, 'b'); M.box(2.4, 3.2, .45, 2.0, -.6, .3, Z, 'b')
        M.valec((2.1, 0, -1.7), (2.1, 1.1, -1.7), .5, .7, 6, Z, None, Z)
        return M
    M.box(-4, .6, .1, .24, -1.8, -1.68, OCEL.x(.6)); M.box(-4, .6, .1, .24, -1.02, -.9, OCEL.x(.6))
    for x in (-3.9, -1.7, .5):
        for z in (-1.74, -.96): M.box(x - .12, x + .12, 0, .1, z - .12, z + .12, GUMA, 'b')
    for x in X:
        M.rbox(x - .6, x + .6, .24, 1.55, -1.9, -.8, .05, S)
        for a, b in (((x + .5, .36, -1.9), (x - .5, .36, -1.9)), ((x - .5, .36, -.8), (x + .5, .36, -.8))): lamely(M, a, b, 1.05, 7, S.x(.75), Mat('#23262a', .7))
        for a, b in (((x - .6, .36, -1.8), (x - .6, .36, -.9)), ((x + .6, .36, -.9), (x + .6, .36, -1.8))): lamely(M, a, b, 1.05, 7, S.x(.75), Mat('#23262a', .7))
        ventilator(M, x, 1.54, -1.35, .44, .16, 10, 4, S.x(.8))
        M.trubka([(x + .3, .5, -.8), (x + .3, .3, -.45)], .03, 4, CERNA)
    M.trubka([(-3.6, .28, -.42), (1.2, .28, -.42), (1.2, .28, .1)], .05, 4, Mat('#2a2c2e', .8)); M.trubka([(-3.6, .28, -.55), (1.35, .28, -.55), (1.35, 0, -.55)], .035, 4, Mat('#a5a8a8', .5, .4))
    potrubi(M, [(-4.1, .95, .75), (2.8, .95, .75), (2.8, .95, -.75), (2.8, 0, -.75)], .85, .7, Z)
    potrubi(M, [(-1.2, 1.25, .75), (-1.2, 1.75, .75), (-1.2, 1.75, 1.9), (-1.2, 0, 1.9)], .55, .45, Z)
    for x in (-3.5, -2.1, -.4, 1.1): M.box(x - .05, x + .05, 0, .62, .28, 1.22, OCEL.x(.6), 'b')
    for x, z, r in ((2.0, -1.9, .42), (.3, 2.1, .36), (1.8, 2.0, .3)):     # hřibové ventilátory
        M.box(x - r, x + r, 0, .35, z - r, z + r, S.x(.8), 'b'); M.valec((x, .35, z), (x, .62, z), r * .8, r * .8, 10, Z)
        M.valec((x, .62, z), (x, .8, z), r * 1.35, r * 1.3, 12, Z, CERNA, None, g=(g := Sit.sk())); M.valec((x, .8, z), (x, .98, z), r * 1.3, r * .5, 12, Z, None, Z, g=g)
    for x, z, h in ((-3.4, 2.0, 1.1), (-2.7, 2.2, .8)): M.valec((x, 0, z), (x, h, z), .08, .08, 6, Mat('#54575a', .7), None, CERNA)
    return M


def m_vzt_c(dal=False):
    """Dvoubuňková chladicí věž na ocelovém roštu."""
    M = Sit(); S = Mat('#b9bdb6', .55, .1); S2 = Mat('#7e8682', .6, .2); O = Mat('#6a6d6c', .6, .4)
    y0, y1 = 1.1, 4.6
    if dal:
        M.box(-4, 4, y0, y1, -1.9, 1.9, S, 'b', {'f': S2, 'z': S2})
        for x in (-2, 2): M.valec((x, y1, 0), (x, y1 + .9, 0), 1.45, 1.4, 8, S, None, CERNA)
        for x in (-3.7, 3.7): M.box(x - .1, x + .1, 0, y0, -1.7, 1.7, O, 'tb')
        return M
    for z in (-1.7, 1.7):
        M.box(-4.1, 4.1, y0 - .25, y0, z - .1, z + .1, O)
        for x in (-3.8, 0, 3.8): M.box(x - .08, x + .08, 0, y0 - .25, z - .08, z + .08, O, 'tb'); pata(M, x, z, 0, .4)
    M.box(-4, 4, y0, y0 + .65, -1.95, 1.95, S, '', {'t': CERNA})
    for q in (-1, 1):
        cx = q * 2.0
        M.box(cx - 1.97, cx + 1.97, y0 + .65, y1, -1.8, 1.8, S, 'bfz' )
        for z in (-1.8, 1.8):
            c = [(cx - 1.8, y0 + .75, z), (cx + 1.8, y0 + .75, z)]
            lamely(M, *(c if z > 0 else c[::-1]), 2.5, 10, S2, Mat('#15181a', .8))
            o = 'f' if z > 0 else 'z'
            zz = sorted((z, z * 1.03))
            M.box(cx - 1.97, cx + 1.97, y1 - .28, y1 + .02, *zz, S); M.box(cx - .04, cx + .04, y0 + .65, y1 - .28, *zz, S, 'tb')
            for x in (cx - 1.97, cx + 1.8): M.box(x, x + .17, y0 + .65, y1 - .28, *zz, S, 'tb')
        ventilator(M, cx, y1, 0, 1.42, .95, 18, 6, S)
        for zz in (-.9, 0, .9):                                 # svislé žebrování boků
            M.box(q * 3.97 - .0 if q > 0 else -4.0, 4.0 if q > 0 else -3.97, y0 + .7, y1 - .1, zz - .03, zz + .03, S.x(.8), 'tb')
        M.rbox(cx - .35, cx + .35, y1 + .0, y1 + .45, 1.45, 1.78, .04, Mat('#3f5a78', .5))
    for x, m in ((-1.2, Mat('#3b6a4d', .5)), (1.2, Mat('#3b6a4d', .5))):
        M.trubka([(x, y0 + .3, 1.9), (x, y0 + .3, 2.6), (x, .35, 2.6), (x + 2.6, .35, 2.6)], .17, 7, m)
        M.valec((x, .8, 2.6), (x, .86, 2.6), .27, .27, 8, m.x(.7), m, m)
    zabradli(M, [(-3.9, y1 + .02, -1.75), (3.9, y1 + .02, -1.75)], h=1., krok=1.6, mat=O, r=.025); zabradli(M, [(-3.9, y1 + .02, 1.75), (3.9, y1 + .02, 1.75)], h=1., krok=1.6, mat=O, r=.025)
    zebrik(M, (4.14, 0, .5), (4.14, y1 + 1., .5), V(0, 0, 1))
    return M


def m_strojovna(dal=False):
    M = Sit(); C = Mat('#6e4d40', .88); K = Mat('#b3aa9b', .8); ST = Mat('#6f7070', .85)
    X, Z, H = 3., 2.5, 4.
    R = [(-X, Z), (X, Z), (X, -Z), (-X, -Z)]
    for i in range(4):                                       # zdi s nepravidelným zašpiněním
        a, b = R[i], R[(i + 1) % 4]; a = V(a[0], 0, a[1]); b = V(b[0], 0, b[1])
        if dal:
            M.quad(a, b, b + V(0, H, 0), a + V(0, H, 0), C); continue
        n = 5; Y = [0, .35, 2.2, 3.5, H]; T = [[random.uniform(.78, 1.16) * k for _ in range(n + 1)] for k in (.72, 1., 1.05, .95, .68)]
        for j in range(4):
            for u in range(n):
                p, q = a + (b - a) * u / n, a + (b - a) * (u + 1) / n
                M.quad(p + V(0, Y[j], 0), q + V(0, Y[j], 0), q + V(0, Y[j + 1], 0), p + V(0, Y[j + 1], 0), C, k=[T[j][u], T[j][u + 1], T[j + 1][u + 1], T[j + 1][u]])
    M.quad(V(-X, H - .25, Z), V(X, H - .25, Z), V(X, H - .25, -Z), V(-X, H - .25, -Z), ST)
    B = .12
    for x0, x1, z0, z1 in ((-X - B, X + B, -Z - B, -Z + .28), (-X - B, X + B, Z - .28, Z + B), (-X - B, -X + .28, -Z + .28, Z - .28), (X - .28, X + B, -Z + .28, Z - .28)):
        M.box(x0, x1, H - .02, H + .12, z0, z1, K)           # kamenná krycí deska atiky
        if not dal: M.box(max(x0, -X + .02), min(x1, X - .02), H - .3, H, max(z0, -Z + .02), min(z1, Z - .02), C.x(.7), 'tb')
    if dal:
        M.quad(V(-1.6, .1, Z + .02), V(-.6, .1, Z + .02), V(-.6, 2.2, Z + .02), V(-1.6, 2.2, Z + .02), Mat('#4c5452', .6)); return M
    # dveře, překlad, světlo
    M.box(-1.65, -.55, 0, .1, Z, Z + .35, K); M.box(-1.62, -.58, .1, 2.26, Z, Z + .03, Mat('#3b4140', .6), 'b'); M.box(-1.52, -.68, .12, 2.16, Z + .03, Z + .045, Mat('#5e6a63', .55), 'b')
    M.box(-.82, -.76, 1.1, 1.18, Z + .04, Z + .1, CHROM); M.box(-1.75, -.45, 2.26, 2.5, Z, Z + .03, K)
    M.box(-1.2, -1.0, 2.62, 2.8, Z, Z + .14, PLAST, 'b'); M.quad(V(-1.18, 2.62, Z + .02), V(-1.18, 2.62, Z + .13), V(-1.02, 2.62, Z + .13), V(-1.02, 2.62, Z + .02), S_TEPLE)
    M.quad(V(-1.18, 2.64, Z + .145), V(-1.02, 2.64, Z + .145), V(-1.02, 2.76, Z + .145), V(-1.18, 2.76, Z + .145), S_TEPLE)
    lamely(M, (.6, 2.0, Z), (2.2, 2.0, Z), 1.2, 8); lamely(M, (1.2, 2.2, -Z), (-1.2, 2.2, -Z), 1., 7)
    # okénko se sklobetonem
    M.quad(V(X + .02, 1.6, .9), V(X + .02, 1.6, -.7), V(X + .02, 2.7, -.7), V(X + .02, 2.7, .9), S_OKNO); 
    for z in (-.7, -.17, .36, .9): M.box(X, X + .05, 1.6, 2.7, z - .03, z + .03, K, 'lb')
    M.box(X, X + .1, 1.45, 1.6, -.85, 1.05, K, 'l')
    zebrik(M, (-X - .16, .2, -1.2), (-X - .16, H + .9, -1.2), V(0, 0, 1))
    # vršek: odtah, poklop, hromosvod, svody
    M.box(-.4, .5, H - .25, H + .35, -.5, .4, ZINEK, 'b'); M.valec((.05, H + .35, -.05), (.05, H + .8, -.05), .3, .3, 9, ZINEK); M.valec((.05, H + .75, -.05), (.05, H + 1., -.05), .48, .15, 9, ZINEK, CERNA, ZINEK)
    M.rbox(-2.2, -1.2, H - .25, H + .2, .3, 1.4, .06, Mat('#8d9392', .5, .4)); M.valec((2.1, H - .25, 1.4), (2.1, H + .7, 1.4), .06, .06, 5, OCEL, None, CERNA)
    M.tyc((-2.8, H + .1, -2.3), (-2.8, H + 1.9, -2.3), .015, Mat('#6b4a2c', .5, .6)); M.valec((2.8, 0, Z + .07), (2.8, H - .3, Z + .07), .05, .05, 5, Mat('#5b6462', .6, .3))
    M.trubka([(-2.6, 0, Z + .05), (-2.6, 3.2, Z + .05), (-1.1, 3.2, Z + .05), (-1.1, 2.8, Z + .06)], .02, 3, ZINEK)
    return M


def m_anteny(dal=False):
    M = Sit(); O = Mat('#9ea3a5', .5, .5); BI = Mat('#dcdcd6', .5)
    # příhradový stožárek
    def bod(i, y):
        r = .38 * (1 - y / 14); t = 2 * math.pi * i / 3
        return V(r * math.cos(t), y, r * math.sin(t))
    H = 8.5
    for i in range(3): M.tyc(bod(i, 0), bod(i, H), .035, O)
    if not dal:
        for k in range(11):
            y0, y1 = H * k / 11, H * (k + 1) / 11
            for i in range(3):
                a, b = (i, (i + 1) % 3) if k % 2 else ((i + 1) % 3, i)
                M.tyc(bod(a, y0), bod(b, y1), .016, O)
    M.tyc((0, H - .3, 0), (0, H + 3., 0), .035, BI, 3 if dal else 5)
    svetlo(M, (.0, H + 3.12, 0), .13, S_MAJAK)
    # sektorové panely na trubkách
    for q in range(3):
        t = q * 2 * math.pi / 3 + .5; c = V(2.5 * math.cos(t), 0, 2.5 * math.sin(t)); e = V(-math.sin(t), 0, math.cos(t)); d = V(math.cos(t), 0, math.sin(t))
        for w in (-.75, 0, .75):
            p = c + e * w
            if not dal or not w: M.tyc(p, p + V(0, 3.1, 0), .04, O, 3 if dal else 5)
            P = Sit(); P.box(-.15, .15, 1.25, 3.0, -.16, -.02, BI, 'tb' if dal else '')
            M.pridej(P, p + d * .06, math.atan2(-d[0], -d[2]))
            if not dal: M.box(p[0] - .12, p[0] + .12, .9, 1.2, p[2] - .1, p[2] + .1, BI.x(.8))
        if not dal:
            M.tyc(c - e * .85 + V(0, 2.4, 0), c + e * .85 + V(0, 2.4, 0), .03, O, 4); M.tyc(c - e * .85 + V(0, .8, 0), c + e * .85 + V(0, .8, 0), .03, O, 4)
            for w in (-.75, .75): M.tyc(c + e * w + V(0, 2.4, 0), c + e * w * .8 - d * 1.0, .025, O); M.box(*sorted((c[0] + e[0] * w - .2, c[0] + e[0] * w + .2)), 0, .12, *sorted((c[2] + e[2] * w - .2, c[2] + e[2] * w + .2)), Mat('#8f8d88', .9), 'b')
    # paraboly
    for (x, y, z), r, az in (((.55, 5.2, -.2), .6, 1.2), ((-.5, 3.7, .3), .45, 3.9), ((-1.6, 1.3, -1.8), .9, 2.6)):
        d = V(math.sin(az), .12 if r < .8 else .75, math.cos(az)); d /= np.linalg.norm(d); p = V(x, y, z)
        n = 6 if dal else 12
        g = Sit.sk(); M.valec(p, p + d * r * .3, r * .3, r, n, BI, BI, None, g=g)
        M.valec(p + d * r * .3, p + d * r * .12, r * .98, r * .45, n, BI.x(.85), None, None); m = len(M.P) - 2 * n; M.P[m:] = [q[::-1] for q in M.P[m:]]
        u = np.cross(d, V(0, 1, 0)); u /= np.linalg.norm(u); v = np.cross(u, d)
        M.poly([p + d * r * .12 + (u * math.cos(2 * math.pi * i / n) + v * math.sin(2 * math.pi * i / n)) * r * .45 for i in range(n)][::-1], BI.x(.8)); 
        if np.dot(np.cross(M.P[-1][1] - M.P[-1][0], M.P[-1][2] - M.P[-1][0]), d) < 0:
            M.P[-(n - 2):] = [q[::-1] for q in M.P[-(n - 2):]]
        if not dal: M.tyc(p + d * r * .12, p + d * r * .75, .02, O); M.box(*[f for k in range(3) for f in ((p + d * r * .75)[k] - .05, (p + d * r * .75)[k] + .05)], O)
        if r > .8: M.tyc((x, 0, z), p, .06, O, 4)
    if dal: return M
    for x, z, h in ((-2.4, .6, 5.2), (1.9, -1.9, 4.4), (.9, 2.6, 6.)):          # prutové antény
        M.tyc((x, 0, z), (x, h * .45, z), .04, O, 5); M.tyc((x, h * .45, z), (x, h, z), .022, BI, 4); M.box(x - .22, x + .22, 0, .14, z - .22, z + .22, Mat('#8f8d88', .9), 'b')
    M.rbox(.9, 1.7, .12, 1.7, .2, 1.0, .03, Mat('#b7bab4', .5)); M.rbox(1.8, 2.5, .12, 1.4, .25, .95, .03, Mat('#a4a8a3', .5)); M.box(.8, 2.6, 0, .12, .1, 1.1, OCEL.x(.6))
    for a, b in (((0, 8., 0), (-2.9, .05, -2.6)), ((0, 8., 0), (2.9, .05, -2.4)), ((0, 8., 0), (.1, .05, 3.3))): M.tyc(a, b, .01, OCEL)
    M.trubka([(1.3, .3, .6), (1.3, .06, -.1), (.2, .06, -.1)], .05, 3, CERNA)
    return M


def m_helipad(dal=False):
    M = Sit(); D = Mat('#4c5554', .85); BI = Mat('#dedfda', .7); ZL = Mat('#d9b021', .7); O = Mat('#7b8082', .55, .4); SIT = Mat('#5d6163', .8)
    R, y = 10., 1.8
    osm = lambda r: [(r / math.cos(math.pi / 8) * math.cos(math.pi / 8 + math.pi / 4 * i), r / math.cos(math.pi / 8) * math.sin(math.pi / 8 + math.pi / 4 * i)) for i in range(8)]
    M.plast(osm(R), [(y - .35, 0, O), (y, 0, O)], None, SIT)
    # paluba ze sekcí s jemně různým odstínem
    P = osm(R)
    for i in range(8):
        a, b = P[i], P[(i + 1) % 8]; k = 1 if dal else random.uniform(.93, 1.07)
        M.tri(V(0, y, 0), V(b[0], y, b[1]), V(a[0], y, a[1]), D, k=[k, k * .92, k * .92])
    def prstenec(A, B, yy, mat):
        n = len(A)
        for i in range(n):
            j = (i + 1) % n
            M.quad(V(A[i][0], yy, A[i][1]), V(B[i][0], yy, B[i][1]), V(B[j][0], yy, B[j][1]), V(A[j][0], yy, A[j][1]), mat)
        t = M.P[-1]
        if np.cross(t[1] - t[0], t[2] - t[0])[1] < 0:
            M.P[-2 * n:] = [q[::-1] for q in M.P[-2 * n:]]
    kr = lambda r, n: [(r * math.cos(2 * math.pi * i / n), r * math.sin(2 * math.pi * i / n)) for i in range(n)]
    prstenec(osm(R - .35), osm(R - .75), y + .012, BI)
    n = 14 if dal else 36
    prstenec(kr(6.2, n), kr(5.5, n), y + .012, ZL)
    for x0, x1, z0, z1 in ((-1.6, -.95, -2.1, 2.1), (.95, 1.6, -2.1, 2.1), (-.95, .95, -.35, .35)):
        M.quad(V(x0, y + .014, z1), V(x1, y + .014, z1), V(x1, y + .014, z0), V(x0, y + .014, z0), BI)
    M.tri(V(-.5, y + .013, -7.2), V(.5, y + .013, -7.2), V(0, y + .013, -8.4), ZL)
    # záchytná síť po obvodu
    A, B = osm(R), osm(R + 1.4)
    for i in range(8):
        j = (i + 1) % 8
        a, b, c, d = V(A[i][0], y - .15, A[i][1]), V(A[j][0], y - .15, A[j][1]), V(B[j][0], y + .05, B[j][1]), V(B[i][0], y + .05, B[i][1])
        M.quad(a, b, c, d, SIT); M.quad(a - V(0, .02, 0), d - V(0, .02, 0), c - V(0, .02, 0), b - V(0, .02, 0), SIT)
        if not dal:
            M.tyc(d, c, .05, O)
            for f in np.linspace(0, .8, 5): M.tyc(a + (b - a) * f + V(0, .01, 0), d + (c - d) * f + V(0, .01, 0), .03, O)
        for f in ((.5,) if dal else (0, 1 / 3, 2 / 3)):
            p = a + (b - a) * f; p = V(p[0] * .975, y, p[2] * .975)
            if dal: svetlo(M, p + V(0, .1, 0), .13, S_ZEL)
            else: M.valec(p, p + V(0, .09, 0), .12, .1, 6, PLAST); M.valec(p + V(0, .09, 0), p + V(0, .22, 0), .085, .05, 6, S_ZEL, None, S_ZEL)
    if dal:
        for x in (-6, 6): M.box(x - .15, x + .15, 0, y - .3, -6, 6, O, 'tb')
        return M
    for x in (-6.5, 0, 6.5):                                  # nosná konstrukce
        l = 8.6 if x == 0 else 6.5
        M.box(x - .12, x + .12, y - .75, y - .35, -l, l, O, 't')
        for z in (-5.8, 0, 5.8): M.box(x - .13, x + .13, 0, y - .75, z - .13, z + .13, O, 'tb'); pata(M, x, z, 0, .5)
        for z in (-5.8, 0): M.tyc((x, .1, z), (x, y - .8, z + 5.8), .05, O)
    for i in range(7): M.box(9.9 + i * .3 + .1, 10.3 + i * .3, y - .25 - i * .25, y - .2 - i * .25, 1.0, 2.2, O)   # schody
    for z in (1., 2.2): zabradli(M, [(10.2, y, z), (12.2, .15, z)], h=1., krok=1., mat=ZL, r=.03)
    # větrný rukáv
    M.tyc((-9.6, 0, -6.4), (-9.6, 5.2, -6.4), .06, BI, 5); M.valec((-9.55, 5.0, -6.4), (-8.1, 4.75, -5.9), .28, .12, 7, Mat('#d8571c', .8), CERNA, CERNA)
    svetlo(M, (-9.6, 5.4, -6.4), .12, S_CERV)
    return M


def m_lampa(dal=False):
    """Pouliční lampa, rameno míří k -Z."""
    M = Sit(); K = Mat('#7f8688', .5, .4); H = Mat('#9aa0a2', .45, .3)
    n = 4 if dal else 8
    if not dal:
        M.valec((0, 0, 0), (0, .55, 0), .2, .17, 8, K, None, K); M.valec((0, .55, 0), (0, .62, 0), .17, .1, 8, K)
    M.valec((0, 0, 0), (0, 8.2, 0), .11, .065, n, K)
    A = [(0, 8.1, 0), (0, 8.75, -.35), (0, 9.05, -1.1), (0, 9.1, -2.)] if not dal else [(0, 8.15, 0), (0, 9.05, -.9), (0, 9.1, -2.)]
    M.trubka(A, .045, 5 if not dal else 3, K, konec=False)
    if dal:
        M.box(-.14, .14, 9.03, 9.17, -2.75, -1.95, H, 'b'); M.quad(V(-.14, 9.03, -2.7), V(.14, 9.03, -2.7), V(.14, 9.03, -2.0), V(-.14, 9.03, -2.0), S_TEPLE); return M
    g = Sit.sk()                                               # hlava "kobra"
    prof = [(-1.9, .06, 9.07, 9.16), (-2.1, .13, 9.04, 9.2), (-2.4, .17, 9.0, 9.22), (-2.7, .15, 9.0, 9.18), (-2.85, .06, 9.03, 9.1)]
    R = [[V(-w, a + .03, z), V(-w * .6, b, z), V(w * .6, b, z), V(w, a + .03, z)] for z, w, a, b in prof]
    for i in range(4): M.pas(R[i], R[i + 1], H, g)
    M.poly([R[0][k] for k in (3, 2, 1, 0)], H); M.poly([R[4][k] for k in (0, 1, 2, 3)], H)
    B = [[r[0], V(r[0][0] * .7, p[2], p[0]), V(-r[0][0] * .7, p[2], p[0]), r[3]] for r, p in zip(R, prof)]
    for i in range(4): M.pas(B[i + 1], B[i], [H, S_TEPLE if i in (1, 2) else H, H], 0)
    M.valec((0, 9.2, -2.25), (0, 9.29, -2.25), .035, .03, 5, PLAST, None, PLAST)
    M.box(-.04, .04, 1.0, 1.3, -.13, -.1, K.x(.8))
    return M


def m_lampa_dubaj(dal=False):
    """Vysoká dvouramenná lampa, ramena k -Z a +Z."""
    M = Sit(); K = Mat('#c9cdcc', .4, .35); H = Mat('#d3d6d5', .4, .2)
    if not dal:
        M.valec((0, 0, 0), (0, .5, 0), .34, .34, 8, Mat('#b9b2a4', .85), None, Mat('#b9b2a4', .85)); M.valec((0, .5, 0), (0, 1.7, 0), .2, .17, 10, K, None, K)
    M.valec((0, 0, 0), (0, 13.4, 0), .15, .08, 4 if dal else 8, K)
    if not dal:
        M.valec((0, 13.4, 0), (0, 14.1, 0), .08, .02, 6, K); M.valec((0, 12.5, 0), (0, 12.7, 0), .14, .14, 8, K, K, K)
    for q in (-1, 1):
        L = Sit()
        L.trubka([(0, 12.6, 0), (0, 13.3, -.8), (0, 13.75, -1.9), (0, 13.9, -3.0)] if not dal else [(0, 12.6, 0), (0, 13.6, -1.4), (0, 13.9, -3.)], [.06, .055, .05, .045] if not dal else .05, 5 if not dal else 3, K, konec=False)
        if not dal: L.trubka([(0, 11.7, 0), (0, 12.6, -.8), (0, 13.7, -1.75)], .025, 4, K, konec=False)
        if dal: L.box(-.17, .17, 13.83, 13.95, -3.9, -2.9, H, 'b')
        else: L.plast([(-.1, -2.85), (.1, -2.85), (.19, -3.1), (.17, -3.8), (.08, -3.95), (-.08, -3.95), (-.17, -3.8), (-.19, -3.1)], [(13.82, .02, H), (13.88, 0, H), (13.97, .07, H)], H, H, Sit.sk())
        L.quad(V(-.13, 13.815, -3.8), V(.13, 13.815, -3.8), V(.13, 13.815, -3.1), V(-.13, 13.815, -3.1), S_TEPLE)
        M.pridej(L, ry=0 if q < 0 else math.pi)
    return M


def prihrada(M, f, n, r, r2, mat, hrany, diag=True, pric=True):
    """Příhradový nosník: f(t) -> seznam rohů; hrany = dvojice rohů s diagonálami."""
    R = [f(i / n) for i in range(n + 1)]
    m = len(R[0])
    for k in range(m): M.tyc(R[0][k], R[-1][k], r, mat)
    for i in range(n):
        for a, b in hrany:
            if diag: M.tyc(R[i][a] if i % 2 else R[i][b], R[i + 1][b] if i % 2 else R[i + 1][a], r2, mat)
            if pric: M.tyc(R[i][a], R[i][b], r2, mat)


def m_jerab(dal=False):
    """Věžový jeřáb, výložník k -Z."""
    M = Sit(); ZL = Mat('#d9a514', .5, .1); BE = Mat('#a5a29a', .9); SE = Mat('#6e7376', .5, .4)
    yj = 50.; a = .95
    M.box(-3, 3, 0, 1.4, -3, 3, BE, 'b')
    ct = [(0, 1), (1, 2), (2, 3), (3, 0)]
    prihrada(M, lambda t: [V(-a, 1.4 + (yj - 3.4) * t, -a), V(a, 1.4 + (yj - 3.4) * t, -a), V(a, 1.4 + (yj - 3.4) * t, a), V(-a, 1.4 + (yj - 3.4) * t, a)], 18 if not dal else 4, .09, .045 if not dal else .06, ZL, ct, pric=not dal)
    # otoč, kabina, věžička
    M.valec((0, yj - 2., 0), (0, yj - 1.2, 0), 1.35, 1.35, 12 if not dal else 6, SE, SE, SE); M.box(-1.1, 1.1, yj - 1.2, yj + .2, -1.3, 1.3, ZL)
    b = lambda t: [V(-(.9 - .75 * t), yj + 9.4 * t, -(.9 - .75 * t)), V(.9 - .75 * t, yj + 9.4 * t, -(.9 - .75 * t)), V(.9 - .75 * t, yj + 9.4 * t, .9 - .75 * t), V(-(.9 - .75 * t), yj + 9.4 * t, .9 - .75 * t)]
    prihrada(M, b, 5 if not dal else 1, .08, .04, ZL, ct, pric=not dal)
    K = Sit()                                                  # kabina obsluhy
    K.plast([(1.2, .3), (2.5, .3), (2.5, -1.7), (1.2, -1.7)], [(yj - 2.1, .12, BILA), (yj - 1.5, 0, SKLO), (yj - .2, 0, BILA), (yj, .05, BILA)], BILA, BILA)
    if not dal:
        for x, z in ((1.2, -1.7), (2.5, -1.7), (2.5, .3), (1.2, .3)): K.tyc((x, yj - 1.55, z), (x, yj - .15, z), .06, BILA, 4)
    M.pridej(K)
    # výložník: trojúhelníkový průřez
    L = 50.
    prihrada(M, lambda t: [V(-.7, yj, -1.2 - L * t), V(.7, yj, -1.2 - L * t), V(0, yj + 1.35 - .5 * t, -1.2 - L * t)], 22 if not dal else 5, .075, .035 if not dal else .05, ZL, [(0, 2), (2, 1), (0, 1)] if not dal else [(0, 2), (2, 1)], pric=False)
    M.box(-.75, .75, yj - .1, yj + .95, -1.35 - L, -1.2 - L, ZL)
    # protivýložník, závaží, vrátek
    M.box(-.8, .8, yj - .05, yj + .15, 1.2, 15., ZL.x(.9))
    for i in range(3 if not dal else 1): M.box(-1.0, 1.0, yj - 2.4, yj + .9, 12. + i * .95, 12.85 + i * .95 + (1.9 if dal else 0), BE)
    M.box(-.6, .6, yj + .15, yj + 1.2, 7.4, 9.4, SE)
    top = V(0, yj + 9.4, 0)
    for p in ((0, yj + 1.15, -19), (0, yj + .98, -36), (-.7, yj + .1, 13.5), (.7, yj + .1, 13.5)): M.tyc(top, p, .035 if not dal else .05, SE)
    # kočka, lana, hák
    z = -31.
    M.box(-.8, .8, yj - .35, yj - .1, z - .9, z + .9, SE)
    for x, dz in (((-.3, -.5), (.3, -.5), (-.3, .5), (.3, .5)) if not dal else ((0, 0),)): M.tyc((x, yj - .3, z + dz), (x * .5, yj - 21, z + dz * .5), .018 if not dal else .03, CERNA)
    M.box(-.3, .3, yj - 22, yj - 20.8, z - .35, z + .35, ZL)
    # majáky
    for p in (top + V(0, .45, 0), V(0, yj + 1.3, -L - 1.25), V(0, yj + 1.3, 14.6)): svetlo(M, p, .32, S_MAJAK); M.tyc(p - V(0, .7, 0), p - V(0, .2, 0), .04, SE)
    if dal: return M
    M.valec((-.5, yj + .75, 6.6), (.5, yj + .75, 6.6), .45, .45, 10, SE.x(.6), SE, SE)
    for q in (-1, 1): zabradli(M, [(q * .8, yj + .15, 1.4), (q * .8, yj + .15, 11.8)], h=1.05, krok=2.1, mat=ZL, r=.028)
    svetlo(M, (0, yj - .5, -2.2), .2, S_BILE)
    for y in (12.5, 24., 35.5): M.box(-1.02, 1.02, y, y + .06, -1.02, 1.02, SE)
    zebrik(M, (0, 1.4, .8), (0, yj - 2.2, .8), V(1, 0, 0), .45, 1.2)
    M.box(-2.0, -1.2, 0 + 1.4, 2.8, -.5, .7, SE)
    return M


def m_billboard(dal=False):
    """Rám reklamní plochy 12×6 m, líc k -Z; plocha má alfa 0 a UV 0–1."""
    M = Sit(); O = Mat('#5b6063', .6, .4); R = Mat('#2b2e30', .6, .2); y0, y1 = 2.2, 8.2; X = 6.
    P = Mat('#d8d8d4', .5, 0, 0)
    M.quad(V(X, y0, -.16), V(-X, y0, -.16), V(-X, y1, -.16), V(X, y1, -.16), P, uv=[(0, 1), (1, 1), (1, 0), (0, 0)])
    M.box(-X, X, y0, y1, -.13, .05, R, 'f', {'z': Mat('#6d7376', .6, .3)})
    f = .14
    for a in ((-X - f, X + f, y0 - f, y0, -.22, .07), (-X - f, X + f, y1, y1 + f, -.22, .07), (-X - f, -X, y0, y1, -.22, .07), (X, X + f, y0, y1, -.22, .07)): M.box(*a, R)
    N = (-4.8, -1.6, 1.6, 4.8) if not dal else (-4.8, 4.8)
    for x in N:
        M.box(x - .1, x + .1, 0, y1 - .1, .07, .3, O, 'b'); M.tyc((x, .1, 3.2), (x, y1 - .8, .3), .08, O, 4 if not dal else 3)
        if dal: continue
        M.tyc((x, .1, 3.2), (x, 3.4, .3), .05, O); M.tyc((x, 4.2, 1.75), (x, 5.8, .3), .04, O); M.tyc((x, .1, .2), (x, .1, 3.3), .07, O, 4)
        M.box(x - .3, x + .3, 0, .1, 2.95, 3.45, O, 'b'); M.box(x - .3, x + .3, 0, .1, -.05, .45, O, 'b')
    if not dal:
        for y in (3.2, 5.2, 7.2): M.box(-X, X, y - .06, y + .06, .05, .17, O, 'f')
        for a, b in ((-4.8, -1.6), (1.6, 4.8)): M.tyc((a, .3, .35), (b, 6.8, .35), .035, O); M.tyc((b, .3, .35), (a, 6.8, .35), .035, O)
        M.box(-X, X, y0 - .32, y0 - .26, -1.15, -.2, O.x(1.2)); zabradli(M, [(X, y0 - .28, -1.12), (-X, y0 - .28, -1.12)], h=.9, krok=2.4, mat=O, r=.025)
        for x in N: M.tyc((x, y0 - .9, .1), (x, y0 - .32, -1.05), .04, O)
        zebrik(M, (5.4, 0, .5), (5.4, y1, .5), V(1, 0, 0), .4, .5)
    for x in ((-4.5, -1.5, 1.5, 4.5) if not dal else (-3, 3)):                  # osvětlení na výložnících
        M.trubka([(x, y1 + .1, 0), (x, y1 + .55, -.5), (x, y1 + .5, -1.45)], .03, 3, O, konec=False)
        M.box(x - .32, x + .32, y1 + .34, y1 + .5, -1.65, -1.35, R, 'b'); M.quad(V(x - .3, y1 + .335, -1.63), V(x + .3, y1 + .335, -1.63), V(x + .3, y1 + .335, -1.37), V(x - .3, y1 + .335, -1.37), S_TEPLE)
    return M


def m_semafor(dal=False):
    """Newyorský semafor: sloup v počátku, rameno k +X, návěstidla k -Z (a k +Z); příčná ulice k +X zelená."""
    M = Sit(); K = Mat('#6f7679', .5, .45); ZL = Mat('#e0a80c', .45); T = Mat('#1b1d1e', .6)
    CE, OR, ZE = Mat('#5a1414', 3), Mat('#4a3510', .3), Mat('#0f3322', .3)
    M.valec((0, 0, 0), (0, 5.9, 0), .11, .085, 4 if dal else 8, K, None, K)
    M.trubka([(0, 5.1, 0), (1.5, 5.55, 0), (6.6, 5.75, 0)], [.07, .06, .045] if not dal else .06, 3 if dal else 6, K)
    if not dal:
        M.valec((0, 0, 0), (0, .7, 0), .24, .18, 8, K, None, K); M.valec((0, .7, 0), (0, .8, 0), .18, .11, 8, K)
        M.tyc((0, 5.85, 0), (3.6, 5.66, 0), .02, K, 4); M.valec((0, 5.9, 0), (0, 6.02, 0), .12, .03, 8, K)
    def hlava(p, ry, zel=False):
        H = Sit()
        H.box(-.18, .18, -.55, .55, -.12, .12, ZL, '')
        for i, m in enumerate(((CE if not zel else Mat('#3a0f0f', .3)), OR, (ZE if not zel else Mat('#1d8a4b', 6)))):
            y = .36 - .36 * i; n = 6 if dal else 10
            H.poly([V(-.125 * math.cos(2 * math.pi * k / n), y + .125 * math.sin(2 * math.pi * k / n), -.13) for k in range(n)], m)
            if not dal:                                          # stínítko
                S = [(.15 * math.cos(t), .15 * math.sin(t)) for t in np.linspace(-.35, math.pi + .35, 7)]
                A = [V(-a, y + b, -.12) for a, b in S]; Bq = [V(-a, y + b - .02, -.36) for a, b in S]
                H.pas(A, Bq, ZL, Sit.sk()); H.pas([v * V(.96, 1, 1) for v in Bq], [v * V(.96, 1, 1) for v in A], T)
        M.pridej(H, p, ry)
    for x, z, ry in ((6.3, -.16, 0), (6.3, .16, math.pi), (3.4, -.16, 0)):
        hlava((x, 5.5 if x > 5 else 5.45, z), ry)
    hlava((.3, 3.6, 0), -math.pi / 2, True)
    if not dal:
        for x in (6.3, 3.4): M.box(x - .05, x + .05, 5.6, 6.12, -.06, .06, K)
        for x in (6.3,): M.box(x - .19, x + .19, 6.04, 6.08, -.3, .3, K)
        M.box(.08, .2, 3.9, 3.95, -.03, .03, K); M.box(.08, .2, 3.2, 3.25, -.03, .03, K)
        # chodecká návěst, tabulky ulic (bez textu), skříňka
        M.box(-.2, .2, 2.5, 2.92, -.32, -.14, T); M.quad(V(.14, 2.57, -.325), V(-.14, 2.57, -.325), V(-.14, 2.85, -.325), V(.14, 2.85, -.325), Mat('#6b3a18', 3))
        Z = Mat('#1e5b3a', .5)
        M.box(1.3, 2.5, 5.15, 5.45, -.02, .02, Z); M.box(1.36, 2.44, 5.265, 5.335, -.026, .026, Mat('#cfd6cf', .5), 'tblr')
        M.box(-.02, .02, 4.4, 4.65, .1, 1.1, Z); M.box(-.026, .026, 4.49, 4.56, .16, 1.04, Mat('#cfd6cf', .5), 'tbfz')
        M.rbox(-.17, .17, 1.2, 1.75, .09, .3, .03, K)
    else:
        M.box(1.3, 2.5, 5.15, 5.45, -.02, .02, Mat('#1e5b3a', .5), 'tb')
    return M


def m_palma(dal=False):
    """Datlovník; listy jsou řezaná oboustranná geometrie."""
    M = Sit(); K = Mat('#665848', .92); L1 = Mat('#4d5f3a', .6)
    H = 7.6; n = 6 if not dal else 4; m = 8 if not dal else 2
    osa = lambda t: V(.35 * math.sin(t * 1.6) - .0, H * t, .18 * t * t)
    g = Sit.sk(); R = []
    for i in range(m + 1):
        t = i / m; r = (.27 - .06 * t + (.07 * (1 - t * 5) if t < .2 else 0)) * (1 + (.09 if i % 2 else -.03) * (not dal)) + (.07 if i == m else 0)
        R.append([osa(t) + V(r * math.cos(2 * math.pi * (k + .5 * (i % 2)) / n), 0, -r * math.sin(2 * math.pi * (k + .5 * (i % 2)) / n)) for k in range(n)])
    for i in range(m):
        for k in range(n):
            j = (k + 1) % n
            a, b = (.72, 1.08) if i % 2 else (1.08, .72)
            if i % 2 == 0: M.tri(R[i][k], R[i][j], R[i + 1][k], K, g, k=[a, a, b]); M.tri(R[i][j], R[i + 1][j], R[i + 1][k], K, g, k=[a, b, b])
            else: M.tri(R[i][k], R[i][j], R[i + 1][j], K, g, k=[a, a, b]); M.tri(R[i][k], R[i + 1][j], R[i + 1][k], K, g, k=[a, b, b])
    top = osa(1.) + V(0, .1, 0)
    if not dal:                                                # věnec řapíků, trsy datlí
        M.valec(top - V(0, .35, 0), top + V(0, .45, 0), .3, .1, 6, Mat('#6f6a3c', .85))
        for t in (.6, 2.4, 4.3):
            p = top + V(.62 * math.cos(t), -.55, .62 * math.sin(t))
            M.valec(p + V(0, .35, 0), p - V(0, .45, 0), .06, .19, 4, Mat('#a5642a', .7), None, Mat('#a5642a', .7))
    # listy
    def list_(az, el, dl, sucho, ns, sirka):
        d = V(math.cos(az), 0, math.sin(az)); s = V(-math.sin(az), 0, math.cos(az))
        P = [top + d * .15]; u = el; k = dl / ns
        for i in range(ns):
            P.append(P[-1] + (d * math.cos(u) + V(0, math.sin(u), 0)) * k); u -= (1.35 if not sucho else .9) / ns * (.55 + .9 * i / ns)
        base = Mat('#8a7b50', .8) if sucho else Mat(L1.c * random.uniform(.8, 1.2) * np.array([random.uniform(.92, 1.12), 1, random.uniform(.85, 1.1)]), .55)
        sk = random.uniform(-.25, .25)
        for i in range(ns):
            t = (i + .5) / ns
            a, b = P[i], P[i] * .2 + P[i + 1] * .8; e = (b - a) / np.linalg.norm(b - a); up = np.cross(s, e); up = up if up[1] > 0 else -up
            w = sirka * (math.sin(math.pi * min(1, t * .86 + .12)) ** .7)
            if i == 0 and not dal: 
                w *= .55
            for q in (-1, 1):
                tip = (a + b) / 2 + e * (w * .85 + k * .3) + (s * q + s * sk * .3) * w + up * (w * (.5 - .8 * t)) - V(0, w * .22, 0)
                N = lambda v, o: (V(0, .75, 0) + d * .35 + s * q * .35 * o + up * .4)
                pts = [a, b + e * .02, tip]; nn = [N(0, .3), N(0, .3), N(0, 1)]; kk = [.62, .72, 1.22]
                if np.dot(np.cross(pts[1] - pts[0], pts[2] - pts[0]), up) < 0: pts = [pts[1], pts[0], pts[2]]; kk = [kk[1], kk[0], kk[2]]
                M.tri(*pts, base, 0, n=nn, k=kk)
        if not dal:                                            # řapík
            w0 = s * .035
            M.tri(P[0] - w0, P[0] + w0, P[ns // 2] + V(0, .015, 0), Mat('#a0a05e', .6), 0, n=[V(0, 1, 0)] * 3)
    if dal:
        for i in range(12): list_(i * 2.399, 1.0 - 1.15 * i / 12, 3.5, False, 4, .85)
    else:
        for i in range(30):
            list_(i * 2.39996, 1.32 - 1.75 * (i / 30) ** .9 + random.uniform(-.08, .08), random.uniform(3.1, 3.9) * (.85 if i < 5 else 1), i >= 28, 9 if i < 28 else 5, random.uniform(.6, .75))
    return M


# ------------------------------------------------------------------ výroba

# jméno: (druh, funkce, funkce zjednodušení nebo 'auto', nastavení)
VECI = {}


def zaves(druh, **f):
    for k, v in f.items():
        a, b = (v if isinstance(v, tuple) else (v, None))[:2]
        VECI[k] = (druh, a, b, v[2] if isinstance(v, tuple) and len(v) > 2 else {})


zaves('vozidlo', sedan=(m_sedan, 'auto'), suv=(m_suv, 'auto'), dodavka=(m_dodavka, 'auto'), taxi_ny=(m_taxi_ny, 'auto'),
      taxi_dubaj=(m_taxi_dubaj, 'auto'), pickup=(m_pickup, 'auto'), sport=(m_sport, 'auto'), autobus_ny=(m_autobus, d_autobus), nakladak=(m_nakladak, d_nakladak))
for _k, _f in dict(trajekt=m_trajekt, kontejnerova_lod=m_kontejnerova, clun=m_clun, jachta=m_jachta, abra=m_abra, dhow=m_dhow, remorker=m_remorker, plachetnice=m_plachetnice).items():
    zaves('lod', **{_k: (_f, lambda f=_f: f(True), dict(ao={'trajekt': 5, 'kontejnerova_lod': 8, 'jachta': 2.5}.get(_k, 2.), zem=False))})
for _d, _t in dict(strecha=dict(vodojem=m_vodojem, vzt_a=m_vzt_a, vzt_b=m_vzt_b, vzt_c=m_vzt_c, strojovna=m_strojovna, anteny=m_anteny, helipad=m_helipad, billboard=m_billboard),
                   ulice=dict(lampa=m_lampa, lampa_dubaj=m_lampa_dubaj, semafor=m_semafor), stavba=dict(jerab=m_jerab), strom=dict(palma=m_palma)).items():
    for _k, _f in _t.items():
        zaves(_d, **{_k: (_f, lambda f=_f: f(True), dict(ao=2., obe=True, sila=.45) if _k == 'palma' else dict(ao=1.6, sila=.65))})



def vyrob(jmena):
    os.makedirs(KAM, exist_ok=True)
    cj = os.path.join(KAM, 'veci.json')
    J = json.load(open(cj)) if os.path.exists(cj) else {}
    for j in jmena or VECI:
        druh, f, fd, o = VECI[j]
        random.seed(j)
        M = f()
        ao = {k: o[k] for k in ('ao', 'sila', 'zem', 'uhel') if k in o}
        obe = o.get('obe', False)
        t, r = zapis_glb(os.path.join(KAM, j + '.glb'), M.hotovo(**ao), obe)
        z = dict(size=[round(float(x), 2) for x in r], tris=t, tris_dal=None, kind=druh)
        if fd:
            random.seed(j)
            D = auto_dal(M) if fd == 'auto' else fd()
            z['tris_dal'], _ = zapis_glb(os.path.join(KAM, j + '_dal.glb'), D.hotovo(**{**ao, 'sila': ao.get('sila', .75) * .7}), obe)
        if obe:
            z['oboustranne'] = True
        J[j] = z
        print(j, z, flush=True)
    J = {k: J[k] for k in VECI if k in J}
    with open(cj, 'w') as f:
        f.write('{\n' + ',\n'.join(f' {json.dumps(k)}: {json.dumps(v)}' for k, v in J.items()) + '\n}\n')


def nahled(kam, *jm):
    """kam.png [noc] [az=] [el=] [dist=] [cols=] [lak=1] jména … (jméno_dal pro dálkovou verzi)"""
    import bpy
    from mathutils import Vector
    o = dict(az=215., el=28., k=1., cols=0, w=1400, h=900, s=24, fov=35., noc=0, lic=0)
    jj = []
    for a in jm:
        if '=' in a:
            k, v = a.split('='); o[k] = type(o[k])(float(v))
        else:
            jj.append(a)
    bpy.ops.wm.read_factory_settings(use_empty=True)
    sc = bpy.context.scene
    BARVY = ['#8b1a1a', '#e4e5e6', '#1d2f4a', '#2a2c2e', '#9da2a6', '#3b4a3f']
    R = []
    for n, j in enumerate(jj):
        bpy.ops.import_scene.gltf(filepath=os.path.join(KAM, j + '.glb'))
        ob = [x for x in bpy.context.selected_objects if x.type == 'MESH'][0]
        m = bpy.data.materials.new(j); m.use_nodes = True
        N = m.node_tree.nodes; K = m.node_tree.links; N.clear()
        out = N.new('ShaderNodeOutputMaterial'); b = N.new('ShaderNodeBsdfPrincipled')
        c = N.new('ShaderNodeVertexColor'); c.layer_name = ob.data.color_attributes[0].name
        uv = N.new('ShaderNodeUVMap'); uv.uv_map = ob.data.uv_layers[1].name
        sp = N.new('ShaderNodeSeparateXYZ'); K.new(uv.outputs[0], sp.inputs[0])
        mx = N.new('ShaderNodeMix'); mx.data_type = 'RGBA'; mx.blend_type = 'MULTIPLY'
        inv = N.new('ShaderNodeMath'); inv.operation = 'SUBTRACT'; inv.inputs[0].default_value = 1
        K.new(c.outputs['Alpha'], inv.inputs[1]); K.new(inv.outputs[0], mx.inputs[0])
        K.new(c.outputs['Color'], mx.inputs[6]); mx.inputs[7].default_value = (*lin(BARVY[n % 6]), 1)
        K.new(mx.outputs[2], b.inputs['Base Color'])
        # drsnost a kov (glTF dovoz obrací V: v = 1 - kovovost)
        cl = N.new('ShaderNodeMath'); cl.operation = 'GREATER_THAN'; cl.inputs[1].default_value = 1.5; K.new(sp.outputs[0], cl.inputs[0])
        ro = N.new('ShaderNodeMix'); K.new(cl.outputs[0], ro.inputs[0]); K.new(sp.outputs[0], ro.inputs[2]); ro.inputs[3].default_value = .15
        K.new(ro.outputs[0], b.inputs['Roughness'])
        me = N.new('ShaderNodeMath'); me.operation = 'SUBTRACT'; me.inputs[0].default_value = 1; K.new(sp.outputs[1], me.inputs[1])
        K.new(me.outputs[0], b.inputs['Metallic'])
        rp = N.new('ShaderNodeValToRGB'); rp.color_ramp.interpolation = 'CONSTANT'
        dv = N.new('ShaderNodeMath'); dv.operation = 'DIVIDE'; dv.inputs[1].default_value = 7; K.new(sp.outputs[0], dv.inputs[0]); K.new(dv.outputs[0], rp.inputs[0])
        el = rp.color_ramp.elements
        el[0].color = (0, 0, 0, 1); el[1].position = 1.7 / 7; el[1].color = (.9, .95, 1, 1)
        for q, cc in ((2.7, (1, .03, .02, 1)), (3.7, (1, .62, .3, 1)), (4.7, (1, .02, .01, 1)), (5.7, (.05, 1, .3, 1))):
            e = el.new(q / 7); e.color = cc
        K.new(rp.outputs[0], b.inputs['Emission Color']); b.inputs['Emission Strength'].default_value = 5 if o['noc'] else 0
        if o['lic']:
            ge = N.new('ShaderNodeNewGeometry'); em = N.new('ShaderNodeEmission'); em.inputs[0].default_value = (1, 0, 1, 1); em.inputs[1].default_value = 3
            ms = N.new('ShaderNodeMixShader'); K.new(ge.outputs['Backfacing'], ms.inputs[0]); K.new(b.outputs[0], ms.inputs[1]); K.new(em.outputs[0], ms.inputs[2]); K.new(ms.outputs[0], out.inputs[0])
        else:
            K.new(b.outputs[0], out.inputs[0])
        ob.data.materials.clear(); ob.data.materials.append(m)
        bb = [Vector(q) for q in ob.bound_box]
        R.append((ob, max(q.x for q in bb) - min(q.x for q in bb), max(q.y for q in bb) - min(q.y for q in bb), max(q.z for q in bb), min(q.z for q in bb)))
    cols = o['cols'] or max(1, round(math.sqrt(len(R))))
    # rozmístění
    y = 0.; pts = []
    for i in range(0, len(R), cols):
        rada = R[i:i + cols]; x = 0.; h = max(q[2] for q in rada)
        for ob, w, d, t, bt in rada:
            p = ob
            while p.parent: p = p.parent
            p.location = (x + w / 2, y - h / 2, 0)
            pts += [Vector((x + a * w, y - h / 2 + b_ * d / 2, z)) for a in (0, 1) for b_ in (-1, 1) for z in (max(bt, 0), t)]
            x += w + max(1., w * .35)
        y -= h * 1.25 + .6
    bpy.ops.mesh.primitive_plane_add(size=6000, location=(0, 0, -.002)); pl = bpy.context.object
    gm = bpy.data.materials.new('zem'); gm.use_nodes = True; q = gm.node_tree.nodes['Principled BSDF']
    q.inputs['Base Color'].default_value = (.09, .09, .092, 1); q.inputs['Roughness'].default_value = .85; pl.data.materials.append(gm)
    w = bpy.data.worlds.new('w'); sc.world = w; w.use_nodes = True
    nb = w.node_tree.nodes['Background']
    if o['noc']:
        nb.inputs[0].default_value = (.02, .025, .05, 1); nb.inputs[1].default_value = .6
    else:
        sk = w.node_tree.nodes.new('ShaderNodeTexSky'); sk.sun_elevation = math.radians(42); sk.sun_rotation = math.radians(o['az'] - 60 + 180)
        sk.sun_disc = False
        w.node_tree.links.new(sk.outputs[0], nb.inputs[0]); nb.inputs[1].default_value = .12
        su = bpy.data.lights.new('s', 'SUN'); su.energy = 5.; su.angle = .01; su.color = (1, .95, .87)
        so = bpy.data.objects.new('s', su); sc.collection.objects.link(so)
        so.rotation_euler = (math.radians(48), 0, math.radians(o['az'] + 40))
    cam = bpy.data.cameras.new('c'); cam.lens_unit = 'FOV'; cam.angle = math.radians(o['fov']); cam.clip_end = 5000
    co = bpy.data.objects.new('c', cam); sc.collection.objects.link(co); sc.camera = co
    a, e = math.radians(o['az']), math.radians(o['el'])
    d = Vector((math.sin(a) * math.cos(e), -math.cos(a) * math.cos(e), math.sin(e)))
    co.rotation_euler = d.to_track_quat('Z', 'Y').to_euler()
    bpy.context.view_layer.update()
    sc.render.resolution_x, sc.render.resolution_y = o['w'], o['h']
    dg = bpy.context.evaluated_depsgraph_get()
    loc, _ = co.camera_fit_coords(dg, [v for p in pts for v in p])
    stred = sum(pts, Vector()) / len(pts)
    co.location = stred + (loc - stred) * o['k'] if o['k'] != 1 else loc
    sc.render.engine = 'CYCLES'; sc.cycles.samples = o['s']; sc.cycles.use_denoising = True; sc.cycles.max_bounces = 4
    sc.render.threads_mode = 'FIXED'; sc.render.threads = 2
    sc.view_settings.view_transform = 'AgX'; sc.view_settings.look = 'AgX - Medium High Contrast'
    sc.render.filepath = os.path.abspath(kam); bpy.ops.render.render(write_still=True)


if __name__ == '__main__':
    if len(sys.argv) > 1 and sys.argv[1] == '--nahled':
        nahled(*sys.argv[2:])
    else:
        vyrob(sys.argv[1:])
