"""Zion, step 0: list the USGS 3DEP 1 m tiles (public bucket prd-tnm) of the projects around the region -> usgs_tiles.json"""
import re
from common import *
HOST = 'https://prd-tnm.s3.amazonaws.com/'
PROJ_YOS = ['CA_YosemiteNP_2019_D19']
PROJ = ['UT_ZionNP_QL1_2016', 'UT_ZionNP_QL2_2016', 'UT_WashingtonCo_2016', 'UT_StatewideSouth_2020_A20', 'UT_StatewideKane_2020_A20']
def ls(prefix):
    out, tok = [], ''
    while True:
        r = requests.get(HOST, params={'list-type': 2, 'prefix': prefix, **({'continuation-token': tok} if tok else {})}, timeout=60); r.raise_for_status(); t = r.text
        out += [(k, int(s)) for k, s in re.findall(r'<Key>([^<]+)</Key>.*?<Size>(\d+)</Size>', t, re.S)]
        m = re.search(r'<NextContinuationToken>([^<]+)<', t)
        if not m: return out
        tok = m.group(1)
if __name__ == '__main__':
    rid = sys.argv[1] if len(sys.argv) > 1 else 'zion'; PROJ = PROJ_YOS if rid == 'yosemite' else PROJ
    d = {p: [k for k in ls(f'StagedProducts/Elevation/1m/Projects/{p}/TIFF/') if k[0].endswith('.tif')] for p in PROJ}
    os.makedirs(os.path.join(WORK, rid), exist_ok=True); json.dump(d, open(os.path.join(WORK, rid, 'usgs_tiles.json'), 'w'))
    for p, v in d.items(): print(p, len(v), v[:2])
