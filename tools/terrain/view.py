"""Preview helpers: hillshade, lit albedo, perspective raycaster."""
import cv2
from common import *
VIEW = os.path.join(WORK, 'view'); os.makedirs(VIEW, exist_ok=True)

def shade(h, step, az=315, alt=40, ex=1.0):
    gy, gx = np.gradient(h.astype(np.float32) * ex, step)
    a, e = math.radians(az), math.radians(alt)
    lx, lz, ly = math.sin(a) * math.cos(e), -math.cos(a) * math.cos(e), math.sin(e)
    return np.clip((-gx * lx - gy * lz + ly) / np.sqrt(gx * gx + gy * gy + 1), 0, 1)

def save(name, a, maxs=1400):
    a = np.clip(a, 0, 255).astype(np.uint8)
    if max(a.shape[:2]) > maxs:
        k = maxs / max(a.shape[:2]); a = cv2.resize(a, None, fx=k, fy=k, interpolation=cv2.INTER_AREA)
    if a.ndim == 3: a = a[..., ::-1]
    cv2.imwrite(os.path.join(VIEW, name), a, [cv2.IMWRITE_JPEG_QUALITY, 92])
