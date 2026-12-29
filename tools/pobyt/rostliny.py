"""Rostliny u země z Poly Haven (CC0) pro chůzi po břehu: spojí vybrané díly do rostliny.glb a zabalí textury s průhledností.
usage: python rostliny.py <složka se staženými modely Poly Haven> <game/models/pobyt>   (potřebuje bpy a Pillow)"""
import bpy, sys, os, glob
from PIL import Image
SRC, OUT = sys.argv[-2:]
#        zdroj, díl, jméno, zvětšení, podíl trojúhelníků
L = [("fern_02", "fern_02_a", "kapradi_a", 1.0, 1), ("fern_02", "fern_02_b", "kapradi_b", 1.0, .36), ("fern_02", "fern_02_d", "kapradi_c", 1.0, 1),
     ("shrub_sorrel_01", "shrub_sorrel_01_d", "stavel_a", 2.2, .2), ("shrub_sorrel_01", "shrub_sorrel_01_e", "stavel_b", 2.2, .32),
     ("weed_plant_02", "weed_plant_02_a_LOD0", "plevel_a", 1.0, .17), ("weed_plant_02", "weed_plant_02_c_LOD0", "plevel_b", 1.2, .25),
     ("nettle_plant", "nettle_plant_tall_a_LOD0", "kopriva_a", 2.6, .10), ("nettle_plant", "nettle_plant_medium_a_LOD0", "kopriva_b", 3.0, .10)]
bpy.ops.wm.read_factory_settings(use_empty=True)
for a in dict.fromkeys(x[0] for x in L): bpy.ops.import_scene.gltf(filepath=glob.glob(f"{SRC}/{a}/*.gltf")[0])
nech = []
for a, dil, jm, k, r in L:
    o = bpy.data.objects[dil]; bpy.context.view_layer.objects.active = o
    m = o.matrix_world.copy(); o.parent = None; o.data = o.data.copy(); o.data.transform(m); o.matrix_world.identity()
    V = o.data.vertices; z = min(v.co.z for v in V); nizko = [v.co for v in V if v.co.z < z + .04]
    cx = sum(c.x for c in nizko)/len(nizko); cy = sum(c.y for c in nizko)/len(nizko)
    for v in V: v.co = ((v.co.x-cx)*k, (v.co.y-cy)*k, v.co.z*k)
    if r < 1:
        d = o.modifiers.new("d", "DECIMATE"); d.ratio = r; o.select_set(True); bpy.ops.object.modifier_apply(modifier="d")
    o.data.materials.clear(); o.name = o.data.name = jm; nech.append(o); print(jm, len(o.data.polygons), [round(x, 2) for x in o.dimensions])
for o in list(bpy.data.objects):
    if o not in nech: bpy.data.objects.remove(o)
os.makedirs(OUT, exist_ok=True)
bpy.ops.export_scene.gltf(filepath=f"{OUT}/rostliny.glb", export_materials="NONE", export_animations=False)
for a, jm in (("fern_02", "kapradi"), ("shrub_sorrel_01", "stavel"), ("weed_plant_02", "plevel"), ("nettle_plant", "kopriva")):
    c = Image.open(glob.glob(f"{SRC}/{a}/textures/*_diff_1k.jpg")[0]).convert("RGB"); al = Image.open(f"{SRC}/{a}/alfa.png").convert("L").resize(c.size)
    c.putalpha(al); c.save(f"{OUT}/{jm}_col.webp", quality=88, exact=True)
    Image.open(glob.glob(f"{SRC}/{a}/textures/*_nor_gl_1k.jpg")[0]).convert("RGB").resize((512, 512)).save(f"{OUT}/{jm}_nrm.webp", quality=90)
