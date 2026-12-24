"""Shared Blender helpers: clean scenes, alpha-card materials, multi-pass orthographic bakes, preview renders."""
import bpy, os, math, numpy as np, OpenEXR
from mathutils import Matrix, Vector
S = os.environ.get('ENV_SCRATCH', '/tmp/claude-0/s/607502375828/scratchpad/env')
def reset():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    sc = bpy.context.scene; sc.render.engine = 'CYCLES'; sc.cycles.device = 'CPU'
    sc.render.threads_mode = 'FIXED'; sc.render.threads = 2; sc.cycles.use_denoising = False
    sc.cycles.max_bounces = 4; sc.cycles.transparent_max_bounces = 48; sc.view_settings.view_transform = 'Standard'
    sc.render.film_transparent = True; sc.world = bpy.data.worlds.new('w'); return sc
def img(path, cs='sRGB'):
    i = bpy.data.images.load(path, check_existing=True)
    try: i.colorspace_settings.name = cs
    except TypeError: pass
    return i
def mat(name, diff=None, alpha=None, nor=None, rough=None, color=(.5, .5, .5), r=.8, tint=None, metal=0, emit=None, uvscale=None, alpha_from_diff=False, sat=None):
    m = bpy.data.materials.new(name); m.use_nodes = True; nt = m.node_tree; nt.nodes.clear(); N = nt.nodes.new; L = nt.links.new
    out = N('ShaderNodeOutputMaterial'); b = N('ShaderNodeBsdfPrincipled'); b.inputs['Roughness'].default_value = r; b.inputs['Metallic'].default_value = metal
    b.inputs['Base Color'].default_value = (*color, 1); last = b.outputs[0]
    vec = None
    if uvscale:
        uv = N('ShaderNodeUVMap'); mp = N('ShaderNodeMapping'); mp.inputs['Scale'].default_value = (uvscale, uvscale, 1); L(uv.outputs[0], mp.inputs[0]); vec = mp.outputs[0]
    def T(p, cs):
        t = N('ShaderNodeTexImage'); t.image = img(p, cs)
        if vec: L(vec, t.inputs[0])
        return t
    if diff:
        t = T(diff, 'sRGB'); c = t.outputs[0]
        if sat is not None:
            h = N('ShaderNodeHueSaturation'); h.inputs['Hue'].default_value, h.inputs['Saturation'].default_value, h.inputs['Value'].default_value = sat; L(c, h.inputs['Color']); c = h.outputs[0]
        if tint:
            x = N('ShaderNodeMix'); x.data_type = 'RGBA'; x.blend_type = 'MULTIPLY'; x.inputs[0].default_value = 1
            L(c, x.inputs[6]); x.inputs[7].default_value = (*tint, 1); c = x.outputs[2]
        L(c, b.inputs['Base Color'])
        if alpha_from_diff: L(t.outputs[1], b.inputs['Alpha'])
    if rough: L(T(rough, 'Non-Color').outputs[0], b.inputs['Roughness'])
    if nor:
        nm = N('ShaderNodeNormalMap'); L(T(nor, 'Non-Color').outputs[0], nm.inputs['Color']); L(nm.outputs[0], b.inputs['Normal'])
    if alpha: L(T(alpha, 'Non-Color').outputs[0], b.inputs['Alpha'])
    if emit: b.inputs['Emission Color'].default_value = (*emit[:3], 1); b.inputs['Emission Strength'].default_value = emit[3]
    L(last, out.inputs[0]); return m
def append(path, names):
    with bpy.data.libraries.load(path) as (a, b): b.objects = [n for n in a.objects if n in names]
    return {o.name: o for o in b.objects if o}
def obj(name, mesh, M=None, coll=None):
    o = bpy.data.objects.new(name, mesh); (coll or bpy.context.scene.collection).objects.link(o)
    if M is not None: o.matrix_world = M
    return o
def cam_ortho(pos, target, w, h, res, up=(0, 0, 1)):
    sc = bpy.context.scene; cd = bpy.data.cameras.get('bk') or bpy.data.cameras.new('bk'); c = bpy.data.objects.get('bkcam')
    if not c: c = bpy.data.objects.new('bkcam', cd); sc.collection.objects.link(c)
    cd.type = 'ORTHO'; cd.ortho_scale = max(w, h); cd.clip_end = 1000; cd.clip_start = .01
    f = (Vector(target)-Vector(pos)).normalized(); r = f.cross(Vector(up)).normalized(); u = r.cross(f)
    c.matrix_world = Matrix(((r.x, u.x, -f.x, pos[0]), (r.y, u.y, -f.y, pos[1]), (r.z, u.z, -f.z, pos[2]), (0, 0, 0, 1)))
    sc.camera = c; k = res/max(w, h); sc.render.resolution_x = round(w*k); sc.render.resolution_y = round(h*k); sc.render.resolution_percentage = 100
def bake(spp=24, ao_dist=0, tag='b'):
    """render passes -> dict(alpha, diff, normal(world), pos, ao)"""
    sc = bpy.context.scene; vl = sc.view_layers[0]; vl.use_pass_normal = True; vl.use_pass_position = True; vl.use_pass_diffuse_color = True
    vl.use_pass_ambient_occlusion = ao_dist > 0; sc.world.light_settings.distance = ao_dist or 1; vl.pass_alpha_threshold = 0
    sc.cycles.samples = spp; sc.cycles.use_adaptive_sampling = False; sc.cycles.max_bounces = 0
    sc.render.image_settings.media_type = 'MULTI_LAYER_IMAGE'
    sc.render.image_settings.file_format = 'OPEN_EXR_MULTILAYER'; sc.render.image_settings.color_depth = '32'; sc.render.image_settings.exr_codec = 'ZIP'
    p = f'{S}/_{tag}_{os.getpid()}.exr'; sc.render.filepath = p; bpy.ops.render.render(write_still=True)
    ch = OpenEXR.File(p, separate_channels=True).channels(); g = lambda n: ch[n].pixels.astype(np.float32)
    k = {}
    for n in ch: k[n.split('.', 1)[1] if n.count('.') > 1 else n] = n
    def V(pre, cs):
        for q in k:
            if q.startswith(pre+'.'): break
        else: raise KeyError((pre, list(k)))
        return np.dstack([g(k[f'{pre}.{c}']) for c in cs])
    A = V('Combined', 'A')[..., 0]; d = {'alpha': A, 'normal': V('Normal', 'XYZ'), 'pos': V('Position', 'XYZ')}
    d['diff'] = V('Diffuse Color', 'RGB') if any(q.startswith('Diffuse Color.') for q in k) else V('DiffCol', 'RGB')
    if ao_dist > 0:
        n = 'Ambient Occlusion' if any(q.startswith('Ambient Occlusion.') for q in k) else 'AO'; d['ao'] = V(n, 'RGB').mean(-1)
    os.remove(p); return d
def sky(sun=(50, 35), strength=4., sky_col=(.45, .62, .95), sky_k=.9):
    sc = bpy.context.scene; w = sc.world; w.use_nodes = True; bg = w.node_tree.nodes.get('Background') or w.node_tree.nodes.new('ShaderNodeBackground')
    o = w.node_tree.nodes.get('World Output') or w.node_tree.nodes.new('ShaderNodeOutputWorld'); w.node_tree.links.new(bg.outputs[0], o.inputs[0])
    bg.inputs[0].default_value = (*sky_col, 1); bg.inputs[1].default_value = sky_k
    l = bpy.data.lights.new('sun', 'SUN'); l.energy = strength; l.angle = .01; l.color = (1, .95, .87); s = bpy.data.objects.new('sun', l); sc.collection.objects.link(s)
    s.rotation_euler = (math.radians(90-sun[0]), 0, math.radians(sun[1])); return s
def preview(path, cam, target, res=(1200, 800), lens=50, spp=32, transparent=False, exposure=0):
    sc = bpy.context.scene; cd = bpy.data.cameras.get('pv') or bpy.data.cameras.new('pv'); c = bpy.data.objects.get('pvcam')
    if not c: c = bpy.data.objects.new('pvcam', cd); sc.collection.objects.link(c)
    cd.lens = lens; cd.clip_end = 5000; c.location = cam; c.rotation_euler = (Vector(target)-Vector(cam)).to_track_quat('-Z', 'Y').to_euler(); sc.camera = c
    sc.render.film_transparent = transparent; sc.cycles.samples = spp; sc.cycles.use_denoising = True; sc.cycles.max_bounces = 4
    sc.render.resolution_x, sc.render.resolution_y = res; sc.view_settings.view_transform = 'AgX'; sc.view_settings.exposure = exposure
    sc.render.image_settings.media_type = 'IMAGE'; sc.render.image_settings.file_format = 'JPEG'; sc.render.image_settings.quality = 90; sc.render.filepath = path; bpy.ops.render.render(write_still=True)
    sc.view_settings.view_transform = 'Standard'; sc.render.film_transparent = True; sc.cycles.use_denoising = False
