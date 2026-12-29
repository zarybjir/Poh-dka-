"""Truhly, bedny, lucerna, lopata, kotlík a starožitnosti z Poly Haven (CC0) pro jeskyně a tajemství: spojí díly, zjednoduší sítě a zmenší textury.
usage: python nalezy.py <složka se staženými modely Poly Haven> <game/models/pobyt/nalezy.glb>   (potřebuje bpy a Pillow)"""
import bpy, sys, os, glob, tempfile
from mathutils import Matrix
from PIL import Image
SRC, OUT = sys.argv[-2:]; T = tempfile.mkdtemp()
# zdroj, díly podle začátku jména (None = vše), vynechat, jméno, zvětšení, trojúhelníků, textura, střed: 1 na zem, 0 do těžiště, 2 bez posunu
L = [("treasure_chest", ["treasure_chest_bottom", "treasure_chest_handle"], [], "truhla", 1., 4500, 1024, 2), ("treasure_chest", ["treasure_chest_lid", "treasure_chest_lock"], [], "truhla_viko", 1., 3200, 1024, 2),
     ("Lantern_01", ["Lantern_01"], ["glass"], "lucerna", 1., 4500, 512, 1), ("rusted_spade_01", None, [], "lopata", 1., 3500, 512, 0), ("brass_pot_01", None, [], "kotlik", .85, 2600, 512, 1),
     ("seadogs_compass", None, [], "kompas", 1., 4000, 512, 0), ("wooden_crate_02", None, [], "bedna", .75, 3500, 1024, 1), ("old_military_crate", ["old_military_crate_lid_a", "old_military_crate_loop_a", "old_military_crate_latch_a", "old_military_crate_a"], [], "zasilka", 1., 3500, 1024, 1),
     ("vintage_suitcase", ["vintage_suitcase_01"], [], "kufr", .9, 3500, 512, 1), ("wine_bottles_01", ["wine_bottles_01_alsace"], [], "lahev", 1., 1800, 512, 0), ("wooden_bucket_01", None, [], "vedro", 1., 3000, 512, 1), ("medical_box", None, [], "lekarna", .8, 2500, 512, 1), ("moon_rock_01", ["moon_rock_01_LOD0"], [], "meteorit", 1.6, 3000, 512, 0),
     ("ornate_medieval_dagger", ["ornate_medieval_dagger"], ["scabbard"], "a_dyka", 1., 3000, 512, 0), ("ornate_medieval_mace", None, [], "a_palcat", 1., 3500, 512, 0), ("ornate_war_hammer", None, [], "a_kladivo", 1., 3000, 512, 0), ("antique_estoc", None, [], "a_mec", 1., 3500, 512, 0),
     ("kite_shield", None, [], "a_stit", .8, 3500, 512, 0), ("brass_goblets", ["brass_goblet_01"], [], "a_pohar", 1., 3200, 512, 0), ("brass_vase_03", None, [], "a_vaza", 1., 2616, 512, 0), ("brass_diya_lantern", None, ["glass", "flame"], "a_lampa", 1., 4000, 512, 0),
     ("lion_head", None, [], "a_lev", .8, 5000, 512, 0), ("horse_statue_01", None, [], "a_kun", 1., 4500, 512, 0), ("carved_wooden_elephant", None, [], "a_slon", 1.3, 2752, 512, 0), ("marble_bust_01", None, [], "a_busta", .8, 5000, 512, 0), ("bull_head", None, [], "a_byk", .8, 5000, 512, 0)]
bpy.ops.wm.read_factory_settings(use_empty=True); nech = []; hotove = {}
def zmensi(im, n):
    c = im.name
    if (c, n) in hotove: return hotove[c, n]
    p = bpy.path.abspath(im.filepath); q = f"{T}/{os.path.basename(p).rsplit('.', 1)[0]}_{n}.png"; Image.open(p).convert("RGB").resize((n, n), Image.LANCZOS).save(q)
    x = bpy.data.images.load(q); x.colorspace_settings.name = im.colorspace_settings.name; x.name = os.path.basename(q)[:-4].replace("_1k", ""); hotove[c, n] = x; return x
for a in dict.fromkeys(x[0] for x in L):
    pred = set(bpy.data.objects); bpy.ops.import_scene.gltf(filepath=glob.glob(f"{SRC}/{a}/*.gltf")[0]); nove = [o for o in bpy.data.objects if o not in pred]
    for z, dily, bez, jm, k, n, tx, stred in [x for x in L if x[0] == a]:
        cs = []
        for o in nove:
            if o.type != "MESH" or dily and not any(o.name == d or o.name.startswith(d+"_") or o.name.startswith(d+".") for d in dily) or any(b in o.name for b in bez): continue
            c = o.copy(); c.data = o.data.copy(); w = o.matrix_world.copy(); c.parent = None; c.matrix_world = Matrix(); c.data.transform(w); bpy.context.scene.collection.objects.link(c); cs.append(c)
        assert cs, (a, dily, [o.name for o in nove])
        bpy.ops.object.select_all(action="DESELECT")
        for c in cs: c.select_set(True)
        bpy.context.view_layer.objects.active = cs[0]
        if len(cs) > 1: bpy.ops.object.join()
        o = bpy.context.view_layer.objects.active; V = o.data.vertices; lo = [min(v.co[i] for v in V) for i in range(3)]; hi = [max(v.co[i] for v in V) for i in range(3)]
        s = [0, 0, 0] if stred == 2 else [(lo[0]+hi[0])/2, (lo[1]+hi[1])/2, lo[2] if stred else (lo[2]+hi[2])/2]
        for v in V: v.co = [(v.co[i]-s[i])*k for i in range(3)]
        if o.data.shape_keys: o.shape_key_clear()
        pol = sum(len(p.vertices)-2 for p in o.data.polygons)
        if pol > n: d = o.modifiers.new("d", "DECIMATE"); d.ratio = n/pol; bpy.ops.object.modifier_apply(modifier="d")
        for m in o.data.materials:
            m.blend_method = "OPAQUE"
            for t in m.node_tree.nodes:
                if t.type == "TEX_IMAGE" and t.image and not t.image.filepath.startswith(T): t.image = zmensi(t.image, tx)
            b = next((x for x in m.node_tree.nodes if x.type == "BSDF_PRINCIPLED"), None)
            if b:
                for l in list(b.inputs["Alpha"].links): m.node_tree.links.remove(l)
                b.inputs["Alpha"].default_value = 1.
        o.name = o.data.name = jm; nech.append(o); print(jm, len(o.data.polygons), [round((hi[i]-lo[i])*k, 2) for i in range(3)], len(o.data.materials))
for o in list(bpy.data.objects):
    if o not in nech: bpy.data.objects.remove(o)
bpy.ops.export_scene.gltf(filepath=OUT, export_animations=False, export_image_format="WEBP", export_image_quality=84); print(os.path.getsize(OUT)//1024, "KB")
