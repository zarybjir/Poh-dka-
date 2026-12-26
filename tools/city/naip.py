"""Mesta: stazeni leteckych snimku USDA NAIP (USGS The National Map, volne dilo) pro New York do WORK/naip.
Server casto vraci 504, skript se proto pousti opakovane; hotove dily preskoci."""
import sys, os; sys.path.insert(0, os.path.join(os.path.dirname(__file__), '..', 'terrain'))
from common import *
from PIL import Image
D = WORK + '/naip/'; os.makedirs(D, exist_ok=True); N, P = 20, 850
r = Region('newyork'); T = Transformer.from_crs('EPSG:4326', 'EPSG:3857', always_xy=True)
w, s, e, n = map(float, r.bbox_ll(12300.)); x0, y0 = T.transform(w, s); x1, y1 = T.transform(e, n)
json.dump([x0, y0, x1, y1, N, P], open(D + 'meta.json', 'w'))
def one(k):
    i, j = k; o = f'{D}{i}_{j}.tif'
    if os.path.exists(o): return
    a, b = (x0 + (x1 - x0) * (i + q) / N for q in (0, 1)); d, c = (y1 - (y1 - y0) * (j + q) / N for q in (0, 1))
    u = f'https://imagery.nationalmap.gov/arcgis/rest/services/USGSNAIPPlus/ImageServer/exportImage?bbox={a},{c},{b},{d}&bboxSR=3857&imageSR=3857&size={P},{P}&format=tiff&compression=LZW&f=image&bandIds=0,1,2,3&interpolation=RSP_BilinearInterpolation'
    try:
        z = requests.get(u, timeout=120); z.raise_for_status(); im = Image.open(io.BytesIO(z.content)); assert im.size == (P, P); im.load(); open(o, 'wb').write(z.content)
    except Exception as ex: print('x', i, j, repr(ex)[:120], flush=True); time.sleep(5)
with ThreadPoolExecutor(3) as ex: list(ex.map(one, [(i, j) for j in range(N) for i in range(N)]))
