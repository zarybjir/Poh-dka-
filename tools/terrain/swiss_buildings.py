"""Swiss region: building heights measured from swissSURFACE3D minus swissALTI3D inside each footprint -> buildings.npy column 5."""
from common import *
from swiss_fetch import Grid
if __name__ == '__main__':
    r = Region(sys.argv[1]); g = Grid(r); B = r.load('buildings').astype(np.float64); D = np.load(g.dir + '/dem.npy', mmap_mode='r'); S = np.load(g.dir + '/dsm.npy', mmap_mode='r')
    q = np.linspace(-.42, .42, 7); A, C = np.meshgrid(q, q); c, s = np.cos(B[:, 4]), np.sin(B[:, 4]); u = B[:, 2, None] * A.ravel(); v = B[:, 3, None] * C.ravel()
    x = B[:, 0, None] + u * c[:, None] + v * s[:, None]; z = B[:, 1, None] - u * s[:, None] + v * c[:, None]; U, V = g.uv(x, z); i, j = np.round(U).astype(int), np.round(V).astype(int)
    h = np.percentile(np.nan_to_num(np.asarray(S)[j, i] - np.asarray(D)[j, i]), 75, axis=1); ok = (h > 2.2) & (h < 60); old = B[:, 5].copy(); lo = np.where(np.isin(B[:, 6], (0, 2)) & (B[:, 2] * B[:, 3] > 75), 4.5, 2.6)
    B[:, 5] = np.where(ok, np.clip(h, lo, 45), np.minimum(old, 6)); r.save('buildings', B.astype(np.float32)); print('measured %.3f' % ok.mean(), 'height before', np.percentile(old, [5, 50, 95]).round(1), 'after', np.percentile(B[:, 5], [5, 50, 95]).round(1))
