"""Step 1: download terrarium tiles and resample them into the local metric grids (raw_near, raw_far)."""
import cv2
from common import *

def mosaic(reg, z, half):
    w, s, e, n = reg.bbox_ll(half)
    T = 256 * 2 ** z
    px = lambda lon: (lon + 180) / 360 * T
    py = lambda lat: (1 - np.arcsinh(np.tan(np.radians(lat))) / np.pi) / 2 * T
    x0, x1 = int(px(w)) // 256, int(px(e)) // 256
    y0, y1 = int(py(n)) // 256, int(py(s)) // 256
    H = np.zeros(((y1 - y0 + 1) * 256, (x1 - x0 + 1) * 256), np.float32)
    def one(k):
        tx, ty = k
        b = fetch(f'https://elevation-tiles-prod.s3.amazonaws.com/terrarium/{z}/{tx}/{ty}.png')
        a = cv2.imdecode(np.frombuffer(b, np.uint8), cv2.IMREAD_COLOR).astype(np.float32)
        H[(ty - y0) * 256:(ty - y0 + 1) * 256, (tx - x0) * 256:(tx - x0 + 1) * 256] = a[..., 2] * 256 + a[..., 1] + a[..., 0] / 256 - 32768
    with ThreadPoolExecutor(12) as ex: list(ex.map(one, [(x, y) for y in range(y0, y1 + 1) for x in range(x0, x1 + 1)]))
    return H, px, py, x0 * 256, y0 * 256

def resample(reg, z, n, size, pad=0):
    """Lanczos resample; pre-filters when the target is coarser than the tiles. pad = extra pixels on every side."""
    step = size / n
    H, px, py, ox, oy = mosaic(reg, z, size / 2 + pad * step + 200)
    res = 40075016.7 * math.cos(math.radians(reg.lat)) / 2 ** z / 256
    if step > res * 1.2: H = cv2.GaussianBlur(H, (0, 0), 0.45 * step / res)
    c = (np.arange(-pad, n + pad) + 0.5) * step - size / 2
    out = np.empty((len(c), len(c)), np.float32)
    for i in range(0, len(c), 512):
        X, Z = np.meshgrid(c, c[i:i + 512])
        lon, lat = reg.to_ll(X, Z)
        out[i:i + 512] = cv2.remap(H, (px(lon) - ox - .5).astype(np.float32), (py(lat) - oy - .5).astype(np.float32), cv2.INTER_LANCZOS4, borderMode=cv2.BORDER_REPLICATE)
    return out

if __name__ == '__main__':
    for rid in sys.argv[1:] or REGIONS:
        r = Region(rid)
        a = resample(r, 14, NEAR_N, NEAR_SIZE, pad=128); r.save('raw_near', a)   # 4352²
        b = resample(r, 12, FAR_N, FAR_SIZE); r.save('raw_far', b)
        print(rid, r.bbox_ll(NEAR_SIZE/2), a.shape, a.min(), a.max(), b.min(), b.max(), flush=True)
