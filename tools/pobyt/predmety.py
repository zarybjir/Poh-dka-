"""Předměty na zemi, nářadí a ohniště z Poly Haven (CC0) pro pobyt na břehu: zjednoduší sítě, zmenší textury a uloží je do predmety.glb.
usage: python predmety.py <složka se staženými modely Poly Haven> <game/models/pobyt>   (potřebuje bpy a Pillow)"""
import bpy, sys, os, glob, tempfile
from mathutils import Matrix
from PIL import Image
SRC, OUT = sys.argv[-2:]; T = tempfile.mkdtemp()
#    zdroj, díl (nebo None = vše dohromady), jméno, zvětšení, počet trojúhelníků, velikost textury, střed na zem
L = [("dry_branches_medium_01", "dry_branches_medium_01_b", "klacek_a", .85, 900, 512, 1), ("dry_branches_medium_01", "dry_branches_medium_01_c", "klacek_b", .9, 900, 512, 1),
     ("rock_moss_set_01", "rock_moss_set_01_rock03", "kamen_a", .085, 500, 1024, 1), ("rock_moss_set_01", "rock_moss_set_01_rock05", "kamen_b", .07, 500, 1024, 1),
     ("rock_moss_set_01", "rock_moss_set_01_rock01", "balvan_a", 1., 3500, 1024, 1), ("rock_moss_set_01", "rock_moss_set_01_rock04", "balvan_b", 1., 3500, 1024, 1),
     ("stone_fire_pit", None, "ohniste", .72, 3887, 1024, 1), ("wooden_axe_03", None, "sekera", 1., 3886, 1024, 0), ("fish_knife", None, "nuz", 1., 2736, 512, 0),
     ("brass_pan_01", None, "panev", 1., 3000, 512, 1), ("tree_stump_01", None, "parez", .55, 3500, 1024, 1), ("dead_tree_trunk", None, "kmen_lezici", 1.5, 4500, 1024, 1)]
bpy.ops.wm.read_factory_settings(use_empty=True); mats = {}; nech = []
def tex(a, k, n):
    f = glob.glob(f"{SRC}/{a}/textures/*{k}*_1k.jpg"); p = f"{T}/{a}_{k.strip('_')}.png"
    if not f: return None
    if not os.path.exists(p): Image.open(sorted(f)[0]).convert("RGB").resize((n, n), Image.LANCZOS).point(lambda v: v*(.5 if (a, k.strip("_")) == ("stone_fire_pit", "diff") else 1)).save(p)  # ohniště je začouzené
    return bpy.data.images.load(p)
def mat(a, n):
    if a in mats: return mats[a]
    m = bpy.data.materials.new(a); m.use_nodes = True; t = m.node_tree; b = t.nodes["Principled BSDF"]
    def im(k, nc):
        i = tex(a, k, n)
        if i is None: return None
        x = t.nodes.new("ShaderNodeTexImage"); x.image = i; i.colorspace_settings.name = "Non-Color" if nc else "sRGB"; return x
    c = im("_diff", False); t.links.new(c.outputs[0], b.inputs["Base Color"])
    o = im("_arm", True)
    if o: s = t.nodes.new("ShaderNodeSeparateColor"); t.links.new(o.outputs[0], s.inputs[0]); t.links.new(s.outputs[1], b.inputs["Roughness"]); t.links.new(s.outputs[2], b.inputs["Metallic"])
    r = im("_nor_gl", True); q = t.nodes.new("ShaderNodeNormalMap"); t.links.new(r.outputs[0], q.inputs["Color"]); t.links.new(q.outputs[0], b.inputs["Normal"])
    mats[a] = m; return m
for a in dict.fromkeys(x[0] for x in L):
    pred = set(bpy.data.objects); bpy.ops.import_scene.gltf(filepath=glob.glob(f"{SRC}/{a}/*.gltf")[0]); nove = [o for o in bpy.data.objects if o not in pred]
    for z, dil, jm, k, n, tx, zem in [x for x in L if x[0] == a]:
        cs = []
        for o in nove:
            if o.type != "MESH" or dil and o.name.split(".")[0] != dil: continue
            c = o.copy(); c.data = o.data.copy(); w = o.matrix_world.copy(); c.parent = None; c.matrix_world = Matrix(); c.data.transform(w); bpy.context.scene.collection.objects.link(c); cs.append(c)
        assert cs, (a, dil, [o.name for o in nove])
        bpy.ops.object.select_all(action="DESELECT")
        for c in cs: c.select_set(True)
        bpy.context.view_layer.objects.active = cs[0]
        if len(cs) > 1: bpy.ops.object.join()
        o = bpy.context.view_layer.objects.active; V = o.data.vertices
        lo = [min(v.co[i] for v in V) for i in range(3)]; hi = [max(v.co[i] for v in V) for i in range(3)]
        s = [(lo[0]+hi[0])/2, (lo[1]+hi[1])/2, lo[2] if zem else (lo[2]+hi[2])/2]
        for v in V: v.co = [(v.co[i]-s[i])*k for i in range(3)]
        pol = len(o.data.polygons)
        if pol > n:
            d = o.modifiers.new("d", "DECIMATE"); d.ratio = n/pol; bpy.ops.object.modifier_apply(modifier="d")
        o.data.materials.clear(); o.data.materials.append(mat(a, tx)); o.name = o.data.name = jm; nech.append(o)
        print(jm, len(o.data.polygons), [round((hi[i]-lo[i])*k, 2) for i in range(3)])
for o in list(bpy.data.objects):
    if o not in nech: bpy.data.objects.remove(o)
os.makedirs(OUT, exist_ok=True)
bpy.ops.export_scene.gltf(filepath=f"{OUT}/predmety.glb", export_animations=False, export_image_format="WEBP", export_image_quality=86)
print(os.path.getsize(f"{OUT}/predmety.glb")//1024, "KB")
