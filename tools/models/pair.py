"""Two bodies solved together in one space, for the scenes in which a hunter has its prey: what those scripts share.

The space: metres, the prey was standing at the origin and looks towards +y, where the hunter comes from; over
backwards its head falls towards -y.
"""

import os

import bpy
import numpy as np
from mathutils import Matrix

FPS = 30
UP = np.array([0.0, 0.0, 1.0])
X, Y = np.array([1.0, 0.0, 0.0]), np.array([0.0, 1.0, 0.0])
# In the game the prey keeps facing the hunter: the other way about.
HALF = np.diag([-1.0, -1.0, 1.0])


def along(keys, t):
    """Smooth through the keys without overshooting them (Fritsch-Carlson)."""
    at = np.array([k[0] for k in keys], float)
    v = np.array([np.atleast_1d(np.array(k[1], float)) for k in keys])
    t = min(max(t, at[0]), at[-1])
    i = min(max(int(np.searchsorted(at, t, side="right")) - 1, 0), len(at) - 2)
    h = np.diff(at)[:, None]
    slope = np.diff(v, axis=0) / h
    m = np.zeros_like(v)
    a, b, ha, hb = slope[:-1], slope[1:], h[:-1], h[1:]
    same = a * b > 0
    w1, w2 = 2 * hb + ha, hb + 2 * ha
    m[1:-1] = np.where(same, (w1 + w2) / np.where(same, w1 / np.where(a == 0, 1, a) + w2 / np.where(b == 0, 1, b), 1), 0)
    u = (t - at[i]) / h[i, 0]
    out = ((1 + 2 * u) * (1 - u) ** 2 * v[i] + u * (1 - u) ** 2 * h[i] * m[i] + u * u * (3 - 2 * u) * v[i + 1] + u * u * (u - 1) * h[i] * m[i + 1])
    return out if len(out) > 1 else float(out[0])


def unit(v):
    n = np.linalg.norm(v)
    return v / n if n > 1e-9 else np.array([0.0, 0.0, 1.0])


def turn(axis, angle):
    a = unit(axis)
    k = np.array([[0, -a[2], a[1]], [a[2], 0, -a[0]], [-a[1], a[0], 0]])
    return np.eye(3) + np.sin(angle) * k + (1 - np.cos(angle)) * k @ k


def between(a, b, weight=1.0):
    a, b = unit(a), unit(b)
    axis = np.cross(a, b)
    s = np.linalg.norm(axis)
    if s < 1e-7:
        return np.eye(3)
    return turn(axis, np.arctan2(s, a @ b) * weight)


def angle_of(r):
    return np.arccos(np.clip((np.trace(r) - 1) / 2, -1, 1))


def part_of(r, weight):
    """`weight` of a rotation."""
    angle = angle_of(r)
    axis = np.array([r[2, 1] - r[1, 2], r[0, 2] - r[2, 0], r[1, 0] - r[0, 1]])
    return np.eye(3) if angle < 1e-6 or np.linalg.norm(axis) < 1e-9 else turn(axis, angle * weight)


def mix(a, b, weight):
    return part_of(b @ a.T, weight) @ a


def frame(way, across):
    w = unit(way)
    a = unit(across - w * (across @ w))
    return np.stack([a, w, np.cross(a, w)], axis=1)


class Body:
    """A skeleton in metres. `d` holds how far each bone is turned from its rest, in the world."""

    def __init__(self, path, size):
        before = set(bpy.data.objects)
        bpy.ops.import_scene.gltf(filepath=path)
        self.new = [o for o in bpy.data.objects if o not in before]
        self.object = next(o for o in self.new if o.type == "ARMATURE")
        self.size = size
        self.order = []

        def walk(bone):
            self.order.append(bone.name)
            for child in bone.children:
                walk(child)

        for bone in self.object.data.bones:
            if bone.parent is None:
                walk(bone)
        bones = self.object.data.bones
        self.parent = {n: bones[n].parent.name if bones[n].parent else None for n in self.order}
        lift = np.array([0.0, 0.0, 0.5])
        self.head = {n: (np.array(bones[n].head_local) + lift) * size for n in self.order}
        self.tail = {n: (np.array(bones[n].tail_local) + lift) * size for n in self.order}
        self.d, self.at = {}, {}

    def way(self, bone, child=None):
        return (self.head[child] if child else self.tail[bone]) - self.head[bone]

    def lay(self, hips, turns):
        """Every bone not named goes along with its parent."""
        self.turns = dict(turns)
        self.root = np.array(hips, float)
        self.update()

    def update(self):
        for n in self.order:
            p = self.parent[n]
            if p is None:
                self.at[n] = self.root.copy()
                self.d[n] = self.turns.get(n, np.eye(3))
            else:
                self.at[n] = self.at[p] + self.d[p] @ (self.head[n] - self.head[p])
                self.d[n] = self.turns[n] if n in self.turns else self.d[p]

    def point(self, bone, rest):
        """Where a place of the resting body is now, going along with `bone`."""
        return self.at[bone] + self.d[bone] @ (rest - self.head[bone])

    def aim(self, bone, way, child=None, weight=1.0):
        p = self.parent[bone]
        now = self.turns.get(bone, self.d[p])
        self.turns[bone] = between(now @ self.way(bone, child), way, weight) @ now
        self.update()

    def swing(self, bone, by):
        """Turns a bone and all that hangs on it."""
        inside = {bone}
        for n in self.order:
            if self.parent[n] in inside:
                inside.add(n)
        self.turns.setdefault(bone, self.d[bone])
        for n in inside:
            if n in self.turns:
                self.turns[n] = by @ self.turns[n]
        self.update()

    def pull(self, chain, end, target, rounds=6):
        """Bends the chain until `end()` is at `target`: [(bone, how willingly)], from the root on."""
        for _ in range(rounds):
            for bone, weight in reversed(chain):
                a, b = end() - self.at[bone], target - self.at[bone]
                if np.linalg.norm(a) > 0.02:
                    self.swing(bone, between(a, b, weight))

    def reach(self, upper, lower, end, target, pole, weight=1.0):
        a, b = np.linalg.norm(self.way(upper, lower)), np.linalg.norm(self.way(lower, end))
        for bone in (upper, lower, end):
            self.turns.pop(bone, None)
        self.update()
        start = self.at[upper]
        way = target - start
        far = min(max(np.linalg.norm(way), abs(a - b) + 0.01), (a + b) * 0.995)
        way = unit(way)
        side = unit(pole - way * (pole @ way))
        near = (a * a + far * far - b * b) / (2 * far)
        joint = start + way * near + side * np.sqrt(max(a * a - near * near, 0.0))
        self.aim(upper, joint - start, lower)
        self.aim(lower, start + way * far - self.at[lower], end)

    def keep(self):
        return {n: self.d[n].copy() for n in self.order}, {n: self.at[n].copy() for n in self.order}


def load_clip(path):
    before = set(bpy.data.objects)
    bpy.ops.import_scene.fbx(filepath=path)
    new = [o for o in bpy.data.objects if o not in before]
    rig = next(o for o in new if o.type == "ARMATURE")
    first, last = (int(round(v)) for v in rig.animation_data.action.frame_range)
    frames = []
    for i in range(first, last + 1):
        bpy.context.scene.frame_set(i)
        frames.append({b.name.split(":")[-1]: np.array(rig.matrix_world @ b.head) for b in rig.pose.bones})
    for o in new:
        bpy.data.objects.remove(o, do_unlink=True)
    return frames


def at_frame(frames, t):
    """There and back again: no seam where the clip ends."""
    n = len(frames) - 1
    u = (t * FPS) % (2 * n)
    u = 2 * n - u if u > n else u
    i = min(int(u), n - 1)
    return {k: frames[i][k] * (1 - (u - i)) + frames[i + 1][k] * (u - i) for k in frames[i]}


LIMBS = {
    "upper_arm_{L}": ("{S}Arm", "{S}ForeArm"), "forearm_{L}": ("{S}ForeArm", "{S}Hand"), "hand_{L}": ("{S}Hand", "{S}HandMiddle1"),
    "thigh_{L}": ("{S}UpLeg", "{S}Leg"), "shin_{L}": ("{S}Leg", "{S}Foot"), "foot_{L}": ("{S}Foot", "{S}ToeBase"),
}
SIDES = (("L", "Left"), ("R", "Right"))


def write(body, track, name, path, facing):
    armature = body.object
    bones = armature.data.bones
    rest = {n: bones[n].matrix_local.copy() for n in body.order}
    clip = bpy.data.actions.new(name)
    data = armature.animation_data or armature.animation_data_create()
    data.action = clip
    for index, (d, at) in enumerate(track):
        posed = {}
        for n in body.order:
            spin = Matrix((facing @ d[n]).tolist()) @ rest[n].to_3x3()
            place = facing @ at[n] / body.size - np.array([0.0, 0.0, 0.5])
            posed[n] = Matrix.Translation(place.tolist()) @ spin.to_4x4()
        for n in body.order:
            if n.startswith("finger"):
                continue
            p = body.parent[n]
            basis = ((posed[p] @ rest[p].inverted() @ rest[n]) if p else rest[n]).inverted() @ posed[n]
            pose = armature.pose.bones[n]
            pose.rotation_mode = "QUATERNION"
            quat = basis.to_quaternion()
            if index:
                quat.make_compatible(pose.rotation_quaternion)
            pose.rotation_quaternion = quat
            pose.keyframe_insert("rotation_quaternion", frame=index)
            if p is None:
                pose.location = basis.translation
                pose.keyframe_insert("location", frame=index)
    # The exporter names a clip after its action only when it writes all of them: this is the only one.
    for o in bpy.data.objects:
        o.select_set(o == armature)
    bpy.context.view_layer.objects.active = armature
    for other in [a for a in bpy.data.actions if a != clip]:
        bpy.data.actions.remove(other)
    bpy.ops.export_scene.gltf(filepath=path, export_format="GLB", use_selection=True, export_animation_mode="ACTIONS",
                              export_force_sampling=True)
    armature.animation_data.action = None
    bpy.data.actions.remove(clip)


def empty_scene():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.context.scene.render.fps = FPS


def load_clips(folder, *names):
    clips = [load_clip(os.path.join(folder, name + ".fbx")) for name in names]
    for action in list(bpy.data.actions):
        bpy.data.actions.remove(action)
    return clips


def sticks(track, body):
    bones = {n: body.parent[n] for n in body.order if not n.startswith("finger")}
    return {"parents": bones, "frames": [{n: [round(float(v), 3) for v in at[n]] for n in bones} for _, at in track],
            "tips": [{n: [round(float(v), 3) for v in at[n] + d[n] @ body.way(n)] for n in bones} for d, at in track]}


def level(t, *edges):
    """0..1 through smooth edges: (t, up_from, up_to[, down_from, down_to])."""
    def edge(a, b):
        u = min(max((t - a) / (b - a), 0.0), 1.0)
        return u * u * (3 - 2 * u)
    out = edge(edges[0], edges[1])
    return out * (1 - edge(edges[2], edges[3])) if len(edges) > 2 else out


def shape_of_hand(body, side):
    """How the hand lies at rest: which way it points, and which way its fingers close."""
    hand = "hand_" + side
    roots = [n for n in body.order if n.startswith("finger") and n.endswith("a_" + side)]
    if not roots:
        return unit(body.way(hand)), unit(np.array([-0.9 if side == "L" else 0.9, 0.0, -0.3]))
    base = np.mean([body.head[n] for n in roots], axis=0)
    tips = np.mean([body.tail[n[:-3] + "b_" + side] for n in roots], axis=0)
    way = unit(base - body.head[hand])
    shut = tips - base
    return way, unit(shut - way * (shut @ way))


def turn_hand(body, side, way, palm, weight=1.0):
    """The hand pointing along `way`, its palm towards `palm`."""
    rest = shape_of_hand(body, side)
    full = frame(way, palm) @ frame(*rest).T
    hand = "hand_" + side
    now = body.d[body.parent[hand]]
    body.turns[hand] = full if weight >= 1.0 else mix(now, full, weight)
    body.update()


class Spring:
    """Follows what it is given, late and past it."""

    def __init__(self, stiff, damp, size=3):
        self.stiff, self.damp = stiff, damp
        self.at, self.speed = np.zeros(size), np.zeros(size)

    def step(self, goal, push=0.0):
        for _ in range(8):
            self.speed = self.speed + ((goal - self.at) * self.stiff - self.speed * self.damp + push) / FPS / 8
            self.at = self.at + self.speed / FPS / 8
        return self.at


def look_of(frames, pairs):
    """The mean way of each pair of joints over a whole clip."""
    return {k: np.mean([unit(f[q] - f[p]) for f in frames], axis=0) for k, (p, q) in pairs.items()}


# The arms and legs of a person, as (bone, first joint, second joint, child).
LEG = (("thigh_{L}", "{S}UpLeg", "{S}Leg", "shin_{L}"), ("shin_{L}", "{S}Leg", "{S}Foot", "foot_{L}"), ("foot_{L}", "{S}Foot", "{S}ToeBase", None))
