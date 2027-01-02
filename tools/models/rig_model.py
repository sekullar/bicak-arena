"""Turns a raw image-to-3D model into a light, textured and skinned character.
blender -b -P rig_model.py -- NAME RAW.glb OUT.glb [--check] ; the numbers of a character are in NAME.py beside this file.

Model space of the numbers: height 1, centre 0, Blender axes, face towards -Y, +X is the left side of the character.
The bones only carry joint positions; skinned_body.gd binds them to the joints of the game model."""
import bpy, sys, os, math, importlib.util, numpy as np

here = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, here)
args = sys.argv[sys.argv.index('--') + 1:]
name, raw, out = args[:3]
check = '--check' in args
spec = importlib.util.spec_from_file_location(name, os.path.join(here, name + '.py')); C = importlib.util.module_from_spec(spec); spec.loader.exec_module(C)
J = C.JOINTS
CAPE = getattr(C, 'CAPE', None)
# Points along a tail with signed x, and the place where cloth hangs from the belt in front.
TAIL = getattr(C, 'TAIL', None)
APRON = getattr(C, 'APRON', None)
work = os.path.dirname(os.path.abspath(raw))


def smooth(a, b, v):
    t = np.clip((v - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


def table(points, v):
    points = sorted(points)
    return np.interp(v, [p[0] for p in points], [p[1] for p in points])


def closed_skin(o, step):
    """The raw surface consists of loose splinters with gaps. Fills everything that cannot be reached from outside
    and returns one closed skin around it."""
    import openvdb
    m = o.data; count = len(m.vertices); v = np.empty(count * 3); m.vertices.foreach_get('co', v); v = v.reshape(-1, 3)
    m.calc_loop_triangles(); t = np.empty(len(m.loop_triangles) * 3, int); m.loop_triangles.foreach_get('vertices', t); t = v[t.reshape(-1, 3)]
    longest = np.max(np.linalg.norm(t - np.roll(t, 1, 1), axis=2), 1); points = [v]
    for parts in (2, 4, 8, 16, 32):
        some = t[(longest > step * parts / 4) & (longest <= step * parts / 2)] if parts < 32 else t[longest > step * 4]
        for i in range(parts + 1):
            for j in range(parts + 1 - i):
                points.append(some[:, 0] + (some[:, 1] - some[:, 0]) * i / parts + (some[:, 2] - some[:, 0]) * j / parts)
    points = np.concatenate(points); start = points.min(0) - step * 8
    shape = np.ceil((points.max(0) - start) / step).astype(int) + 9
    wall = np.zeros(shape, bool); k = np.round((points - start) / step).astype(int); wall[k[:, 0], k[:, 1], k[:, 2]] = True

    def grow(g):
        r = g.copy()
        for axis in range(3):
            q = np.moveaxis(g, axis, 0); w = np.moveaxis(r, axis, 0); w[1:] |= q[:-1]; w[:-1] |= q[1:]
        return r

    thick = wall
    for _ in range(C.GAP): thick = grow(thick)
    free = ~thick; outside = np.zeros_like(free); outside[0] = True; before = -1
    while outside.sum() != before:
        before = outside.sum()
        for axis in range(3):
            q, f = np.moveaxis(outside, axis, 0), np.moveaxis(free, axis, 0)
            for i in range(1, q.shape[0]): q[i] |= q[i - 1] & f[i]
            for i in range(q.shape[0] - 2, -1, -1): q[i] |= q[i + 1] & f[i]
    for _ in range(C.GAP): outside = grow(outside)
    solid = ((~outside) | wall).astype(np.float32)
    for _ in range(2):
        for axis in range(3):
            solid = (np.roll(solid, 1, axis) + 2 * solid + np.roll(solid, -1, axis)) / 4
    grid = openvdb.FloatGrid(); grid.copyFromArray(-solid); verts, quads = grid.convertToQuads(-0.42)
    skin = bpy.data.meshes.new('Body'); skin.from_pydata((verts * step + start).tolist(), [], quads[:, ::1].tolist()); skin.update()
    return skin


bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=raw)
high = [o for o in bpy.data.objects if o.type == 'MESH'][0]
bpy.context.view_layer.objects.active = high; high.select_set(True)
bpy.ops.object.parent_clear(type='CLEAR_KEEP_TRANSFORM')
bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)

if hasattr(C, 'CENTRE'):
    # A tail moves the middle of the picture away from the body.
    import mathutils
    high.data.transform(mathutils.Matrix.Translation([-v for v in C.CENTRE])); high.data.update()

# Light copy.
bpy.ops.object.duplicate(); low = bpy.context.active_object; low.name = 'Body'
bpy.ops.object.mode_set(mode='EDIT'); bpy.ops.mesh.select_all(action='SELECT')
bpy.ops.mesh.remove_doubles(threshold=0.00002); bpy.ops.object.mode_set(mode='OBJECT')
store = os.path.join(work, 'light_%s.npz' % '_'.join(str(v) for v in (C.VOXEL, C.GAP, C.TRIANGLES, int(os.path.getmtime(raw)))))
if os.path.exists(store):
    kept = np.load(store); low.data = bpy.data.meshes.new('Body')
    low.data.from_pydata(kept['v'].tolist(), [], kept['f'].tolist()); low.data.update()
else:
    low.data = closed_skin(low, C.VOXEL)
    print('SKIN', len(low.data.polygons))
    mod = low.modifiers.new('w', 'SHRINKWRAP'); mod.target = high; mod.wrap_method = 'NEAREST_SURFACEPOINT'; bpy.ops.object.modifier_apply(modifier='w')
    mod = low.modifiers.new('s', 'SMOOTH'); mod.factor = 0.5; mod.iterations = 3; bpy.ops.object.modifier_apply(modifier='s')
    mod = low.modifiers.new('t', 'TRIANGULATE'); bpy.ops.object.modifier_apply(modifier='t')
    mod = low.modifiers.new('d', 'DECIMATE'); mod.ratio = min(1.0, C.TRIANGLES / len(low.data.polygons)); bpy.ops.object.modifier_apply(modifier='d')
    np.savez(store, v=np.array([v.co for v in low.data.vertices]), f=np.array([list(f.vertices) for f in low.data.polygons]))
bpy.ops.object.mode_set(mode='EDIT'); bpy.ops.mesh.select_all(action='SELECT')
bpy.ops.mesh.delete_loose(); bpy.ops.mesh.select_all(action='SELECT')
bpy.ops.mesh.normals_make_consistent(inside=False)
bpy.ops.object.mode_set(mode='OBJECT'); bpy.ops.object.shade_smooth()
me = low.data
print('LOW', len(me.vertices), 'vertices', len(me.polygons), 'faces')
n = len(me.vertices); co = np.empty(n * 3); me.vertices.foreach_get('co', co); co = co.reshape(-1, 3)

# Colour of every point, taken from the nearest point of the raw model.
from mathutils.kdtree import KDTree
hm = high.data; hn = len(hm.vertices); hco = np.empty(hn * 3); hm.vertices.foreach_get('co', hco); hco = hco.reshape(-1, 3)
kd = KDTree(hn)
for i, p in enumerate(hco): kd.insert(p, i)
kd.balance()
loop_vertex = np.empty(len(hm.loops), int); hm.loops.foreach_get('vertex_index', loop_vertex)
uv = np.empty(len(hm.loops) * 2); hm.uv_layers[0].data.foreach_get('uv', uv); uv = uv.reshape(-1, 2)
vertex_uv = np.zeros((hn, 2)); vertex_uv[loop_vertex] = uv
base = next(k for k in high.data.materials[0].node_tree.nodes if k.type == 'BSDF_PRINCIPLED').inputs['Base Color'].links[0].from_node.image
iw, ih = base.size; pixels = np.empty(iw * ih * 4, np.float32); base.pixels.foreach_get(pixels); pixels = pixels.reshape(ih, iw, 4)
near = vertex_uv[[kd.find(p)[1] for p in co]]
tint = pixels[(near[:, 1] % 1 * (ih - 1)).astype(int), (near[:, 0] % 1 * (iw - 1)).astype(int), :3]

# Weights.
def hung(c, cz):
    """Place of a cape point: flat behind the back, or around the body for a skirt."""
    wide, deep = float(table(CAPE['spread'], cz)), float(table(CAPE['depth'], cz))
    if 'middle' in CAPE:
        turn = math.radians(CAPE['columns'][c]); return (math.sin(turn) * wide, CAPE['middle'] + math.cos(turn) * deep, cz)
    return (CAPE['columns'][c] * wide, deep, cz)


bones = ['hips', 'torso', 'head'] + [b + s for s in ('_l', '_r') for b in ('arm', 'forearm', 'hand', 'leg', 'shin', 'foot')]
if CAPE:
    bones += ['cape_%d_%d' % (c, r) for c in range(len(CAPE['columns'])) for r in range(len(CAPE['rows']) - 1)]
if TAIL: bones += ['tail_%d' % i for i in range(len(TAIL) - 1)]
if APRON: bones.append('apron')
# Such cloth hangs from the hips.
BELT = bool(CAPE) and CAPE['held'] < J['waist'][2]
at = {b: i for i, b in enumerate(bones)}
W = np.zeros((n, len(bones)))
x, y, z = co.T; ax = np.abs(x)
left = x > 0


def along(a, b):
    a, b = np.array(J[a]), np.array(J[b]); d = b - a
    p = np.stack([ax, y, z], 1) - a
    return (p @ d) / (d @ d)


cape = C.is_cape(ax, y, z, tint) if CAPE else np.zeros(n, bool)
tail = C.is_tail(x, y, z, tint) if TAIL else np.zeros(n, bool)
apron = C.is_apron(ax, y, z, tint) if APRON else np.zeros(n, bool)
edges = np.empty(len(me.edges) * 2, int); me.edges.foreach_get('vertices', edges); edges = edges.reshape(-1, 2)
def settled(mask):
    """Single points follow what surrounds them."""
    for _ in range(4):
        total = np.zeros(n); amount = np.zeros(n)
        for a, b in ((0, 1), (1, 0)):
            np.add.at(total, edges[:, a], mask[edges[:, b]]); np.add.at(amount, edges[:, a], 1)
        share = total / np.maximum(amount, 1); mask = np.where(share > 0.6, True, np.where(share < 0.4, False, mask))
    return mask


if TAIL: tail = settled(tail)
if APRON: apron = settled(apron & ~tail)
if CAPE: cape = settled(cape & ~tail & ~apron)
body = ~(cape | tail | apron)
soft = C.SOFT
arm = smooth(-soft['shoulder'], soft['shoulder'], ax - table(C.ARM_LINE, z)) * (z > C.ARM_FLOOR) * (z < C.ARM_CEILING) * body
arm = np.where(z < C.ARMPIT, (arm > 0.5) * 1.0, arm)
# Where arm and chest are one surface, a hard border between them tears a web under the raised arm. Around the
# shoulder the share of the arm spreads out, so that many faces take the stretch instead of a few.
if getattr(C, 'ARM_SPREAD', None):
    reach, rounds = C.ARM_SPREAD
    far = np.linalg.norm(np.stack([ax, y, z], 1) - np.array(J['shoulder']), axis=1)
    near = smooth(reach, reach * 0.6, far)
    links = np.empty(len(me.edges) * 2, int); me.edges.foreach_get('vertices', links); links = links.reshape(-1, 2)
    for _ in range(rounds):
        total = np.zeros(n); amount = np.zeros(n)
        for a, b in ((0, 1), (1, 0)):
            np.add.at(total, links[:, a], arm[links[:, b]]); np.add.at(amount, links[:, a], 1)
        arm = arm + (total / np.maximum(amount, 1) - arm) * near * body
wide = C.HEAD_WIDTH(ax, y, z) if callable(C.HEAD_WIDTH) else C.HEAD_WIDTH
head = np.where(ax < wide, smooth(J['neck'][2] - soft['neck'], J['neck'][2] + soft['neck'], z + getattr(C, 'head_shift', lambda *a: 0.0)(ax, y, z)), (z >= C.ARM_CEILING) * 1.0) * body
arm = arm * (1 - head)
fore = smooth(1 - soft['elbow'], 1 + soft['elbow'], along('shoulder', 'elbow')) * arm
hand = smooth(1 - soft['wrist'], 1 + soft['wrist'], along('elbow', 'wrist')) * fore
trunk = (1 - arm - head) * body
torso = smooth(J['waist'][2] - soft['waist'], J['waist'][2] + soft['waist'], z) * trunk
legs = smooth(C.LEG_TOP, C.LEG_FULL, z) * smooth(0.0, C.LEG_GAP, ax) * (trunk - torso)
legs = np.where(z < C.CROTCH, trunk - torso, legs)
shin = smooth(J['knee'][2] + soft['knee'], J['knee'][2] - soft['knee'], z) * legs
foot = smooth(J['ankle'][2] + soft['ankle'], J['ankle'][2] - soft['ankle'], z) * shin
W[:, at['head']] = head; W[:, at['torso']] = torso; W[:, at['hips']] = trunk - torso - legs
for s, on in (('_l', left), ('_r', ~left)):
    W[:, at['arm' + s]] = (arm - fore) * on; W[:, at['forearm' + s]] = (fore - hand) * on; W[:, at['hand' + s]] = hand * on
    W[:, at['leg' + s]] = (legs - shin) * on; W[:, at['shin' + s]] = (shin - foot) * on; W[:, at['foot' + s]] = foot * on
if CAPE:
    rows, columns = CAPE['rows'], np.array(CAPE['columns'])
    spread = table(CAPE['spread'], z)
    u = np.degrees(np.arctan2(x / spread, (y - CAPE['middle']) / table(CAPE['depth'], z))) if 'middle' in CAPE else x / spread
    u = np.clip(u, columns[0], columns[-1])
    v = np.clip(np.interp(-z, [-r for r in rows], range(len(rows))) - 0.5, 0, len(rows) - 2)
    hang = smooth(CAPE['held'], CAPE['held'] - 0.06, z)
    W[:, at['hips' if BELT else 'torso']] += cape * (1 - hang)
    for c in range(len(columns)):
        across = np.clip(1 - np.abs(u - columns[c]) / (columns[1] - columns[0]), 0, 1)
        for r in range(len(rows) - 1):
            W[:, at['cape_%d_%d' % (c, r)]] += cape * hang * across * np.clip(1 - np.abs(v - r), 0, 1)
if TAIL:
    # Place along the line of the tail: 1.0 is its second point.
    line = np.array(TAIL, float); spot = np.stack([x, y, z], 1); best = np.full(n, 9.0); along_tail = np.zeros(n)
    for i in range(len(line) - 1):
        d = line[i + 1] - line[i]; t = np.clip((spot - line[i]) @ d / (d @ d), 0, 1)
        far = np.linalg.norm(spot - line[i] - t[:, None] * d, axis=1); nearer = far < best
        best = np.where(nearer, far, best); along_tail = np.where(nearer, i + t, along_tail)
    place = np.clip(along_tail - 0.5, -0.5, len(line) - 2)
    root = smooth(-0.5, 0.0, place); W[:, at['hips']] += tail * (1 - root)
    for i in range(len(line) - 1):
        W[:, at['tail_%d' % i]] += tail * root * np.clip(1 - np.abs(np.maximum(place, 0) - i), 0, 1)
if APRON:
    hang = smooth(APRON[2] + 0.01, APRON[2] - 0.05, z); W[:, at['hips']] += apron * (1 - hang); W[:, at['apron']] += apron * hang
W = np.clip(W, 0, 1)
fourth = np.sort(W, 1)[:, -4][:, None]
W = np.where(W >= fourth, W, 0); W /= W.sum(1, keepdims=True)
# Cloth, tail and body are separate where they hang: a face between them belongs to one side only and gets its own corners.
kind = np.where(cape, 1, np.where(tail, 2, np.where(apron, 3, 0)))
if CAPE and getattr(C, 'CUT_ARMS', True): kind = np.where((kind == 0) & (arm > 0.5), 4, kind)
hangs = ((kind == 1) & (z < getattr(C, 'CAPE_FREE', 9))) | ((kind == 2) & (along_tail > getattr(C, 'TAIL_FREE', 0.4)) if TAIL else False) | ((kind == 3) & (z < APRON[2] - 0.02) if APRON else False)
faces = np.array([list(f.vertices) for f in me.polygons]); spots = list(co); source = list(range(n)); weights = list(W); twin = {}; split = 0
for f in faces:
    k = kind[f]
    if len(set(k)) == 1 or not (hangs[f].any() or (4 in k and (1 in k and z[f].min() < getattr(C, 'CUT_BELOW', 9) or (z[f] < C.ARMPIT - 0.02).all()))): continue
    own = next((v for v in (1, 2, 3, 0, 4) if (k == v).sum() >= 2), k.max()); mates = [v for v in f if kind[v] == own]; split += 1
    for c in range(3):
        v = f[c]
        if kind[v] == own: continue
        if (v, own) not in twin:
            twin[(v, own)] = len(source); source.append(v); weights.append(np.mean([W[q] for q in mates], 0))
            # What joined a sleeve with something else shrinks to a narrow seam.
            seam = 4 in (kind[v], own); middle = np.mean([co[q] for q in mates], 0); spots.append(co[v] * 0.15 + middle * 0.85 if seam else co[v])
        f[c] = twin[(v, own)]
source = np.array(source); W = np.array(weights); W = np.where(W >= np.sort(W, 1)[:, -4][:, None], W, 0); W /= W.sum(1, keepdims=True)
co = np.array(spots); x, y, z = co.T; ax = np.abs(x); left = left[source]; head = head[source]; hand = hand[source]; n = len(source)
low.data = bpy.data.meshes.new('Body'); low.data.from_pydata(co.tolist(), [], faces.tolist()); low.data.update(); me = low.data
bpy.ops.object.shade_smooth(); print('SPLIT', split, 'faces', n, 'vertices')
for i, b in enumerate(bones):
    g = low.vertex_groups.new(name=b)
    for value in np.unique(np.round(W[:, i], 3)):
        if value > 0.004:
            g.add(np.nonzero(np.round(W[:, i], 3) == value)[0].tolist(), float(value), 'REPLACE')


if check:
    # Colour by bone, straight pictures.
    import colorsys
    tone = np.array([colorsys.hsv_to_rgb((i * 0.381) % 1, 0.75 if i % 2 else 0.45, 1) for i in range(len(bones))])
    paint = np.concatenate([W @ tone, np.ones((n, 1))], 1).astype(np.float32)
    layer = me.color_attributes.new('bones', 'FLOAT_COLOR', 'POINT'); layer.data.foreach_set('color', paint.ravel()); me.color_attributes.active_color = layer
    high.hide_render = True
    s = bpy.context.scene; s.render.engine = 'BLENDER_WORKBENCH'; s.display.shading.light = 'STUDIO'; s.display.shading.color_type = 'VERTEX'
    s.render.resolution_x = 900; s.render.resolution_y = 1100
    cam = bpy.data.objects.new('c', bpy.data.cameras.new('c')); s.collection.objects.link(cam); s.camera = cam; cam.data.type = 'ORTHO'; cam.data.ortho_scale = 1.1
    for label, a in (('front', 0), ('side', 90), ('back', 180), ('quarter', 215)):
        r = math.radians(a); cam.location = (math.sin(r) * 3, -math.cos(r) * 3, 0); cam.rotation_euler = (math.pi / 2, 0, r)
        s.render.filepath = f'{work}/bones_{label}.png'; bpy.ops.render.render(write_still=True)
    sys.exit(0)

# Texture space.
bpy.ops.object.select_all(action='DESELECT'); low.select_set(True); bpy.context.view_layer.objects.active = low
while me.uv_layers: me.uv_layers.remove(me.uv_layers[0])
me.uv_layers.new(name='UVMap')
bpy.ops.object.mode_set(mode='EDIT'); bpy.ops.mesh.select_all(action='SELECT')
bpy.ops.uv.smart_project(angle_limit=math.radians(62), island_margin=0.0, area_weight=0.3)
bpy.ops.object.mode_set(mode='OBJECT')
# The face is looked at most, the inside of clothes least.
layer = me.uv_layers[0].data; flat = np.empty(len(layer) * 2); layer.foreach_get('uv', flat); flat = flat.reshape(-1, 2)
owner = np.empty(len(me.loops), int); me.loops.foreach_get('vertex_index', owner)
sharp = np.where(head[owner] > 0.5, C.HEAD_DETAIL, 1.0)
for f in me.polygons:
    sharp[f.loop_start:f.loop_start + f.loop_total] = sharp[f.loop_start:f.loop_start + f.loop_total].min()
layer.foreach_set('uv', (flat * sharp[:, None]).ravel())
bpy.ops.object.mode_set(mode='EDIT'); bpy.ops.mesh.select_all(action='SELECT'); bpy.ops.uv.select_all(action='SELECT')
bpy.ops.uv.pack_islands(rotate=True, rotate_method='CARDINAL', scale=True, margin_method='FRACTION', margin=0.0012, shape_method='AABB')
bpy.ops.object.mode_set(mode='OBJECT')

# Colour, relief and [glow, roughness, metal] from the heavy model.
src = high.data.materials[0]; nodes, links = src.node_tree.nodes, src.node_tree.links
bsdf = next(k for k in nodes if k.type == 'BSDF_PRINCIPLED'); target_out = next(k for k in nodes if k.type == 'OUTPUT_MATERIAL')
colour = bsdf.inputs['Base Color'].links[0].from_socket
rough = bsdf.inputs['Roughness'].links[0].from_socket if bsdf.inputs['Roughness'].links else None
metal = bsdf.inputs['Metallic'].links[0].from_socket if bsdf.inputs['Metallic'].links else None
emit = nodes.new('ShaderNodeEmission')
pack = nodes.new('ShaderNodeCombineColor')
if rough: links.new(rough, pack.inputs[1])
else: pack.inputs[1].default_value = 0.7
if metal: links.new(metal, pack.inputs[2])
else: pack.inputs[2].default_value = 0.0
place = nodes.new('ShaderNodeNewGeometry'); glow = None
for centre, size in getattr(C, 'GLOW', []):
    for side in (1, -1):
        off = nodes.new('ShaderNodeVectorMath'); off.operation = 'SUBTRACT'; off.inputs[1].default_value = (centre[0] * side, centre[1], centre[2]); links.new(place.outputs['Position'], off.inputs[0])
        div = nodes.new('ShaderNodeVectorMath'); div.operation = 'DIVIDE'; div.inputs[1].default_value = size; links.new(off.outputs[0], div.inputs[0])
        far = nodes.new('ShaderNodeVectorMath'); far.operation = 'LENGTH'; links.new(div.outputs[0], far.inputs[0])
        ramp = nodes.new('ShaderNodeMapRange'); ramp.inputs[1].default_value = 1.0; ramp.inputs[2].default_value = 0.7; links.new(far.outputs['Value'], ramp.inputs[0])
        if glow is None: glow = ramp.outputs[0]
        else:
            top = nodes.new('ShaderNodeMath'); top.operation = 'MAXIMUM'; links.new(glow, top.inputs[0]); links.new(ramp.outputs[0], top.inputs[1]); glow = top.outputs[0]
if glow is not None: links.new(glow, pack.inputs[0])
else: pack.inputs[0].default_value = 0.0

spot = nodes.new('ShaderNodeVectorMath'); spot.operation = 'ADD'; spot.inputs[1].default_value = (1, 1, 1); links.new(place.outputs['Position'], spot.inputs[0])
mat = bpy.data.materials.new('Body'); mat.use_nodes = True; low.data.materials.clear(); low.data.materials.append(mat)
images = {}
kinds = [('color', False), ('normal', True), ('grm', True)]
# What glows by its colour, or gets another one, needs to know where it is.
if hasattr(C, 'glows') or hasattr(C, 'repaint'): kinds.append(('place', True))
for key, plain in kinds:
    img = bpy.data.images.new(key, C.TEXTURE, C.TEXTURE, float_buffer=key == 'place')
    if plain: img.colorspace_settings.name = 'Non-Color'
    k = mat.node_tree.nodes.new('ShaderNodeTexImage'); k.image = img; images[key] = (img, k)
s = bpy.context.scene; s.render.engine = 'CYCLES'; s.cycles.samples = 1; s.cycles.device = 'CPU'
s.render.threads_mode = 'FIXED'; s.render.threads = max(2, (os.cpu_count() or 8) // 2)
s.render.bake.use_selected_to_active = True; s.render.bake.cage_extrusion = 0.006; s.render.bake.max_ray_distance = 0.014; s.render.bake.margin = 6
high.select_set(True); low.select_set(True); bpy.context.view_layer.objects.active = low
for key, (img, k) in images.items():
    mat.node_tree.nodes.active = k
    if key == 'normal':
        links.new(bsdf.outputs[0], target_out.inputs[0]); bpy.ops.object.bake(type='NORMAL')
    else:
        links.new({'color': colour, 'grm': pack.outputs[0], 'place': spot.outputs[0]}[key], emit.inputs[0]); links.new(emit.outputs[0], target_out.inputs[0]); bpy.ops.object.bake(type='EMIT')
    folder = os.path.splitext(out)[0]
    if key == 'place': break
    img.filepath_raw = f'{folder}_{key}.png'; img.file_format = 'PNG'; img.save()
    print('BAKED', key)

def texels(key):
    img = images[key][0]; v = np.empty(C.TEXTURE ** 2 * 4, np.float32); img.pixels.foreach_get(v); return v.reshape(C.TEXTURE, C.TEXTURE, 4)


def keep(key, v):
    images[key][0].pixels.foreach_set(v.ravel()); images[key][0].save()


# Armpits and other places that the raw model does not have: the colour of what is nearest, rough and flat.
bare = me.color_attributes.new('bare', 'FLOAT_COLOR', 'POINT'); near_tint = np.clip(tint[source], 0, 1)
near_tint = np.where(near_tint <= 0.04045, near_tint / 12.92, ((near_tint + 0.055) / 1.055) ** 2.4)
bare.data.foreach_set('color', np.concatenate([near_tint, np.ones((n, 1))], 1).astype(np.float32).ravel())
img = bpy.data.images.new('bare', C.TEXTURE, C.TEXTURE); tree = mat.node_tree
k = tree.nodes.new('ShaderNodeTexImage'); k.image = img; tree.nodes.active = k; images['bare'] = (img, k)
own_out = next(o for o in tree.nodes if o.type == 'OUTPUT_MATERIAL'); own = tree.nodes.new('ShaderNodeEmission'); from_point = tree.nodes.new('ShaderNodeAttribute'); from_point.attribute_name = 'bare'
tree.links.new(from_point.outputs['Color'], own.inputs[0]); tree.links.new(own.outputs[0], own_out.inputs[0])
s.render.bake.use_selected_to_active = False; high.select_set(False); bpy.ops.object.bake(type='EMIT')
# Thin cloth is marked in the lower part of the glow: its inside is not drawn, or it would show through.
cloth = W[:, [i for i, b in enumerate(bones) if b.startswith('cape') or b == 'apron']].sum(1) > 0.5
mask = bpy.data.images.new('cloth', C.TEXTURE, C.TEXTURE); mask.colorspace_settings.name = 'Non-Color'; k.image = mask; images['cloth'] = (mask, k)
bare.data.foreach_set('color', np.repeat(cloth.astype(np.float32)[:, None], 4, 1).ravel()); me.update(); bpy.ops.object.bake(type='EMIT')
missed = (texels('color')[..., :3].max(-1) == 0) & (texels('grm')[..., 1] == 0)
for key, value in (('color', texels('bare')[..., :3]), ('grm', (0, 0.8, 0)), ('normal', (0.5, 0.5, 1))):
    v = texels(key).copy(); v[..., :3] = np.where(missed[..., None], value, v[..., :3])
    if key == 'grm': v[..., 0] = np.maximum(v[..., 0], (texels('cloth')[..., 0] > 0.5) * 0.25)
    keep(key, v)
me.color_attributes.remove(me.color_attributes['bare']); print('FILLED', round(float((missed & (texels('bare')[..., :3].max(-1) > 0)).mean()) * 100, 1), '%')


def photo(x, z):
    """Colour of the front picture in NAME/front.webp at places of the model."""
    img = bpy.data.images.load(os.path.join(work, 'front.webp')); w, h = img.size
    v = np.empty(w * h * 4, np.float32); img.pixels.foreach_get(v); v = v.reshape(h, w, 4)
    r, c = np.nonzero(v[..., 3] > 0.5); scale = (r.max() - r.min()) / float(hco[:, 2].max() - hco[:, 2].min())
    wide = (c.max() - c.min()) / float(hco[:, 0].max() - hco[:, 0].min())
    col = c.min() + (x - hco[:, 0].min()) * wide; row = r.min() + (z - hco[:, 2].min()) * scale
    if hasattr(C, 'PHOTO_X'): col = C.PHOTO_X[0] + x * C.PHOTO_X[1]
    print('PHOTO', w, h, round(scale), round(wide))
    return v[np.clip(row, 0, h - 1).astype(int), np.clip(col, 0, w - 1).astype(int)]


if hasattr(C, 'glows'):
    where = texels('place')[..., :3] - 1; there = where[..., 2] > -0.6; skin_colour = texels('color').copy()
    if hasattr(C, 'repaint'): skin_colour[..., :3] = np.where(there[..., None], C.repaint(skin_colour[..., :3], where), skin_colour[..., :3])
    if getattr(C, 'PHOTO', False):
        seen = photo(where[..., 0], where[..., 2]); light = C.glows(skin_colour[..., :3], where, seen[..., :3]).astype(np.float32) * there * (seen[..., 3] > 0.5)
        if hasattr(C, 'is_flame'): light *= ~C.is_flame(where)
        skin_colour[..., :3] = np.where(light[..., None] > 0.5, seen[..., :3], skin_colour[..., :3])
        if hasattr(C, 'is_flame'): light = np.maximum(light, C.is_flame(where) * there * 1.0).astype(np.float32)
    else: light = C.glows(skin_colour[..., :3], where).astype(np.float32) * there
    # A character may draw over what came from the picture.
    if hasattr(C, 'finish'): skin_colour[..., :3], light = C.finish(skin_colour[..., :3], light, where, there)
    for axis in (0, 1): light = (np.roll(light, 1, axis) + 2 * light + np.roll(light, -1, axis)) / 4
    grm = texels('grm').copy(); grm[..., 0] = np.maximum(grm[..., 0], light); keep('grm', grm); keep('color', skin_colour); print('GLOW', round(float(light.mean()) * 100, 2), '%')
if hasattr(C, 'repaint') and not hasattr(C, 'glows'):
    where = texels('place')[..., :3] - 1; there = where[..., 2] > -0.6; skin_colour = texels('color').copy()
    skin_colour[..., :3] = np.where(there[..., None], C.repaint(skin_colour[..., :3], where), skin_colour[..., :3]); keep('color', skin_colour)
if hasattr(C, 'GAMMA'):
    lifted = texels('color').copy(); lifted[..., :3] = np.clip(lifted[..., :3], 0, 1) ** C.GAMMA; keep('color', lifted)

# Closes the hands after baking, so that the light copy still matched the heavy one.
if hasattr(C, 'close_hand'):
    p = np.stack([ax, y, z], 1); hold = hand > 0.5
    moved = C.close_hand(p.copy()); p[hold] = moved[hold]
    co = np.stack([p[:, 0] * np.where(left, 1, -1), p[:, 1], p[:, 2]], 1)

if hasattr(C, 'reshape'):
    co = C.reshape(co)

# Metres, feet on the ground, face towards -Z of the game.
size = C.HEIGHT; ground = -float(np.min(z))
def world(p):
    p = np.asarray(p, float); return np.stack([-p[..., 0], -p[..., 1], p[..., 2] + ground], -1) * size
me.vertices.foreach_set('co', world(co).ravel()); me.update()

heads = {'hips': J['hips'], 'torso': J['waist'], 'head': J['neck']}
for sd, sign in (('_l', 1), ('_r', -1)):
    for b, j in (('arm', 'shoulder'), ('forearm', 'elbow'), ('hand', 'grip'), ('leg', 'hip'), ('shin', 'knee'), ('foot', 'ankle')):
        heads[b + sd] = (J[j][0] * sign, J[j][1], J[j][2])
if CAPE:
    for c, cu in enumerate(CAPE['columns']):
        for r, cz in enumerate(CAPE['rows'][:-1]):
            heads['cape_%d_%d' % (c, r)] = hung(c, cz)
        heads['capeend_%d' % c] = hung(c, CAPE['rows'][-1])
if BELT: heads['belt'] = J['hips']
if CAPE and 'middle' in CAPE: heads['skirt'] = (0, CAPE['middle'], CAPE['rows'][0])
if TAIL:
    for i, q in enumerate(TAIL[:-1]): heads['tail_%d' % i] = q
if APRON: heads['apron'] = APRON
for sd, sign in (('_l', 1), ('_r', -1)): heads['wrist' + sd] = (J['wrist'][0] * sign, J['wrist'][1], J['wrist'][2])
arm_data = bpy.data.armatures.new('Rig'); rig = bpy.data.objects.new('Rig', arm_data); s.collection.objects.link(rig)
bpy.ops.object.select_all(action='DESELECT'); rig.select_set(True); bpy.context.view_layer.objects.active = rig
bpy.ops.object.mode_set(mode='EDIT')
for b, p in heads.items():
    e = arm_data.edit_bones.new(b); e.head = world(p).tolist(); e.tail = (np.array(e.head) + (0, 0, 0.05)).tolist()
bpy.ops.object.mode_set(mode='OBJECT')
low.parent = rig; m = low.modifiers.new('Armature', 'ARMATURE'); m.object = rig
bpy.data.objects.remove(high)
mat.node_tree.nodes.clear(); mat.node_tree.nodes.new('ShaderNodeOutputMaterial')
rig.select_set(True); low.select_set(True)
bpy.ops.export_scene.gltf(filepath=out, use_selection=True, export_materials='NONE', export_animations=False, export_tangents=True, export_all_influences=False, export_yup=True)
print('DONE', os.path.getsize(out) // 1024, 'KB')
