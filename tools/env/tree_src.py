"""extract Poly Haven vegetation into scratch/src/*.npz"""
import sys, os; sys.path.insert(0, os.path.dirname(__file__)); import ph, extract
os.makedirs(ph.S+'/src', exist_ok=True); f = lambda a: f'{ph.RAW}/blend/{a}_2k/{a}_2k.blend'
J = [('fir_tree_01', lambda n: 'LOD1' in n or 'dead_branch' in n or n.endswith(('trunk_a', 'trunk_b')) or 'LOD0' in n and 'twig' in n), ('pine_tree_01', lambda n: n.endswith('_LOD2') or 'branch' in n and 'dead' not in n),
     ('tree_small_02', lambda n: True), ('grass_medium_01', lambda n: 'LOD1' in n and 'geonodes' not in n), ('grass_medium_02', lambda n: 'LOD1' in n and 'geonodes' not in n), ('dandelion_01', lambda n: 'LOD1' in n and 'geonodes' not in n), ('celandine_01', lambda n: 'LOD1' in n and 'geonodes' not in n), ('jacaranda_tree', lambda n: 'LOD1' in n)]
for a, q in J:
    d = extract.blend_objs(f(a), q, f'{ph.S}/src/{a}.npz'); print(a, {k: (len(v['V']), v['mats']) for k, v in list(d.items())[:14]})
