"""Moves ready-made animation onto the horror models.

Every target bone is turned, frame by frame, to point the way the matching stretch of the source
skeleton points, so the two skeletons need share neither bone names nor rest pose. The hips follow
the source bob, scaled to the target legs, and the whole clip is set on the ground.

    blender -b --factory-startup -P retarget.py -- human SOURCE.fbx MODEL.glb OUT.glb
    blender -b --factory-startup -P retarget.py -- wolf  SOURCE.gltf MODEL.glb OUT.glb

Sources (both CC0, by Quaternius): Universal Animation Library for people, Ultimate Animated
Animals (Wolf) for the werewolf.

    blender -b --factory-startup -P retarget.py -- mutant FOLDER kurt.glb OUT.glb

takes a folder of Mixamo FBX files (one clip each, named by file). Neither those files nor OUT.glb
belong in the public repository.
"""

import os
import sys

import bpy
from mathutils import Matrix, Vector

FPS = 30


def side(pairs):
    """Expands {L} / {l} into both sides."""
    out = {}
    for name, ends in pairs.items():
        for upper, lower, word in (("L", "l", "Left"), ("R", "r", "Right")):
            out[name.format(L=upper)] = tuple(e.format(L=upper, l=lower, S=word) for e in ends)
    return out


# target bone -> (source joint it starts at, source joint it points to). "^" means the bone's tail.
HUMAN = {
    "hips": ("spine_01", "spine_02"),
    "spine": ("spine_02", "spine_03"),
    "chest": ("spine_03", "neck_01"),
    "neck": ("neck_01", "Head"),
    "head": ("Head", "Head^"),
    **side({
        "upper_arm_{L}": ("upperarm_{l}", "lowerarm_{l}"),
        "forearm_{L}": ("lowerarm_{l}", "hand_{l}"),
        "hand_{L}": ("hand_{l}", "hand_{l}^"),
        "thigh_{L}": ("thigh_{l}", "calf_{l}"),
        "shin_{L}": ("calf_{l}", "foot_{l}"),
        "foot_{L}": ("foot_{l}", "ball_{l}"),
    }),
}
# A galloping wolf onto a werewolf on all fours: front legs are its arms.
WOLF = {
    "hips": ("Back", "Torso"),
    "spine": ("Torso", "Torso3"),
    "chest": ("Torso3", "Neck1"),
    "neck": ("Neck1", "Head"),
    "head": ("Head", "Head^"),
    **side({
        "upper_arm_{L}": ("FrontUpperLeg.{L}", "FrontLowerLeg.{L}"),
        "forearm_{L}": ("FrontLowerLeg.{L}", "IKFrontLeg.{L}"),
        "hand_{L}": ("IKFrontLeg.{L}", "FF.{L}^"),
        "thigh_{L}": ("BackLeg.{L}", "BackUpperLeg.{L}"),
        "shin_{L}": ("BackUpperLeg.{L}", "BackLowerLeg.{L}"),
        "foot_{L}": ("BackLowerLeg.{L}", "IKBackLeg.{L}"),
        "toe_{L}": ("IKBackLeg.{L}", "FFB.{L}^"),
    }),
}
# Mixamo's upright creature onto the werewolf.
MUTANT = {
    "hips": ("Hips", "Spine"),
    "spine": ("Spine", "Spine2"),
    "chest": ("Spine2", "Neck"),
    "neck": ("Neck", "Head"),
    "head": ("Head", "HeadTop_End"),
    **side({
        "upper_arm_{L}": ("{S}Arm", "{S}ForeArm"),
        "forearm_{L}": ("{S}ForeArm", "{S}Hand"),
        "hand_{L}": ("{S}Hand", "{S}HandMiddle1"),
        "thigh_{L}": ("{S}UpLeg", "{S}Leg"),
        "shin_{L}": ("{S}Leg", "{S}Foot"),
        "foot_{L}": ("{S}Foot", "{S}ToeBase"),
        "toe_{L}": ("{S}ToeBase", "{S}Toe_End"),
    }),
}
KINDS = {
    "mutant": {
        "bones": {name: tuple("mixamorig:" + e for e in ends) for name, ends in MUTANT.items()},
        "hips": "mixamorig:Hips",
        "twist": {},
        "turn": False,
        # These keep the wolf's own hunch and bent legs: only the change from the rest pose is taken.
        "delta": ("hips", "spine", "chest", "neck", "head", "thigh_L", "thigh_R", "shin_L", "shin_R",
                  "foot_L", "foot_R", "toe_L", "toe_R"),
        "clips": {"mutant swiping": "swipe", "mutant jump attack": "pounce", "jump attack": "slam",
                  "mutant punch": "punch", "mutant roaring": "roar", "mutant flexing muscles": "flex",
                  "mutant breathing idle": "idle", "mutant idle": "look", "mutant walking": "walk",
                  "mutant run": "run", "mutant dying": "death", "mutant jumping": "jump"},
    },
    # Mixamo's reactions onto the survivor: whole poses, the figure stays where the game puts it.
    "victim": {
        "bones": {name: tuple("mixamorig:" + e for e in ends) for name, ends in MUTANT.items() if not name.startswith("toe")},
        "hips": "mixamorig:Hips",
        "twist": {"hips": ("mixamorig:RightUpLeg", "mixamorig:LeftUpLeg"), "chest": ("mixamorig:RightArm", "mixamorig:LeftArm")},
        "turn": False,
        "still": True,
        "clips": {"Standing React Large From Front": "hit", "standing react large gut": "hit_gut",
                  "Standing React Death Backward": "death", "unarmed idle looking ver. 1": "look"},
    },
    # The same creature set onto the upright monsters: whole poses again. The witch has no legs to move.
    **{kind: {
        "bones": {name: tuple("mixamorig:" + e for e in ends) for name, ends in MUTANT.items()
                  if not name.startswith("toe") and not (kind == "witch" and name[:-2] in ("thigh", "shin", "foot"))},
        "hips": "mixamorig:Hips",
        "twist": {"hips": ("mixamorig:RightUpLeg", "mixamorig:LeftUpLeg"), "chest": ("mixamorig:RightArm", "mixamorig:LeftArm")},
        "turn": False,
        "still": True,
        "clips": {"mutant swiping": "swipe", "mutant jump attack": "pounce", "mutant punch": "punch",
                  "mutant roaring": "roar", "mutant breathing idle": "idle", "mutant walking": "walk", "mutant run": "run"},
    } for kind in ("beast", "witch")},
    "human": {
        "bones": HUMAN,
        "hips": "pelvis",
        # Bones whose turn about the up axis is read from a pair of joints across the body.
        "twist": {"hips": ("thigh_r", "thigh_l"), "chest": ("upperarm_r", "upperarm_l")},
        # The library faces the other way than the models do.
        "turn": True,
        "clips": {"Idle_Loop": "idle", "Walk_Loop": "walk", "Jog_Fwd_Loop": "jog", "Sprint_Loop": "sprint",
                  "Crouch_Idle_Loop": "crouch_idle", "Crouch_Fwd_Loop": "crouch_walk", "Hit_Chest": "hit",
                  "Death01": "death"},
    },
    "wolf": {
        "bones": WOLF,
        "hips": "Back",
        "twist": {},
        "turn": False,
        "clips": {"Idle": "idle", "Walk": "walk", "Gallop": "gallop", "Gallop_Jump": "leap", "Attack": "attack",
                  "Eating": "eat"},
    },
}

# Further blows of the werewolf, in a file of their own next to the first set.
KINDS["mutant_blows"] = {**KINDS["mutant"], "clips": {"Zombie Attack": "slash", "Zombie Attack left": "slash_left"},
                         "mirror": ("slash_left",)}
FLIP = Matrix(((-1.0, 0.0, 0.0), (0.0, 1.0, 0.0), (0.0, 0.0, 1.0)))


def other_side(name):
    return name.replace("Left", "\0").replace("Right", "Left").replace("\0", "Right")


def load(path):
    before = set(bpy.data.objects)
    actions = set(bpy.data.actions)
    if path.lower().endswith(".fbx"):
        bpy.ops.import_scene.fbx(filepath=path)
    else:
        bpy.ops.import_scene.gltf(filepath=path)
    new = [o for o in bpy.data.objects if o not in before]
    return next(o for o in new if o.type == "ARMATURE"), [a for a in bpy.data.actions if a not in actions]


def joint(source, name, turn, mirror=False):
    bone = source.pose.bones[(other_side(name) if mirror else name).rstrip("^")]
    at = source.matrix_world @ (bone.tail if name.endswith("^") else bone.head)
    return FLIP @ turn @ at if mirror else turn @ at


def play(armature, action):
    data = armature.animation_data or armature.animation_data_create()
    data.action = action
    if action.slots:
        data.action_slot = action.slots[0]


def main():
    kind_name, source_path, model_path, out_path = sys.argv[sys.argv.index("--") + 1:]
    kind = KINDS[kind_name]
    bpy.ops.wm.read_factory_settings(use_empty=True)
    scene = bpy.context.scene
    scene.render.fps = FPS
    sources = []
    if os.path.isdir(source_path):
        for file in sorted(os.listdir(source_path)):
            stem, ext = os.path.splitext(file)
            if ext.lower() == ".fbx" and stem in kind["clips"]:
                armature, found = load(os.path.join(source_path, file))
                sources.append((armature, found[0], kind["clips"][stem]))
    else:
        armature, found = load(source_path)
        for action in found:
            short = action.name.split("|")[-1]
            if short in kind["clips"]:
                sources.append((armature, action, kind["clips"][short]))
    source = sources[0][0]
    borrowed = list(bpy.data.objects)
    used = list(bpy.data.actions)
    target, _ = load(model_path)
    turn = Matrix.Rotation(3.141592653589793, 3, "Z") if kind["turn"] else Matrix.Identity(3)

    bones = target.data.bones
    order = []

    def walk(bone):
        order.append(bone)
        for child in bone.children:
            walk(child)

    for bone in bones:
        if bone.parent is None:
            walk(bone)
    rest = {b.name: b.matrix_local.copy() for b in bones}
    pointing = {b.name: (b.tail_local - b.head_local).normalized() for b in bones}

    def rest_of(name):
        bone = source.data.bones[name]
        return turn @ (source.matrix_world @ bone.head_local)

    # How much smaller the target is, by leg length.
    mapping = kind["bones"]

    def leg(point):
        a, b, c = (point(n) for n in (mapping["thigh_L"][0], mapping["shin_L"][0], mapping["foot_L"][0]))
        return (b - a).length + (c - b).length

    if "thigh_L" in mapping:
        scale = (bones["thigh_L"].length + bones["shin_L"].length) / leg(rest_of)
    else:
        trunk = [rest_of(mapping[n][0]) for n in ("spine", "neck")]
        scale = (bones["neck"].head_local - bones["spine"].head_local).length / (trunk[1] - trunk[0]).length
    feet = [n for n in ("hand_L", "hand_R", "toe_L", "toe_R", "foot_L", "foot_R") if n in bones]
    if kind_name.startswith("mutant"):
        feet = ["toe_L", "toe_R", "foot_L", "foot_R"]
    if kind_name in ("human", "victim"):
        feet = ["foot_L", "foot_R"]
    if kind_name == "beast":
        feet = ["foot_L", "foot_R"]
    if kind_name == "witch":
        feet = ["robe3"]
    ground = min(min(bones[n].head_local.z, bones[n].tail_local.z) for n in feet)

    made = []
    delta = kind.get("delta", ())

    for source, action, wanted in sources:
        play(source, action)
        mirror = wanted in kind.get("mirror", ())
        first, last = (int(round(v)) for v in action.frame_range)
        poses = []
        hips_at = []
        for frame in range(first, last + 1):
            scene.frame_set(frame)
            bpy.context.view_layer.update()
            hips_at.append(joint(source, kind["hips"], turn, mirror))
            want = {}
            for name, (a, b) in mapping.items():
                want[name] = (joint(source, b, turn, mirror) - joint(source, a, turn, mirror)).normalized()
            across = {name: joint(source, b, turn) - joint(source, a, turn) for name, (a, b) in kind["twist"].items()}
            turned = {}
            for name in delta:
                a = other_side(mapping[name][0]) if mirror else mapping[name][0]
                now = (source.matrix_world @ source.pose.bones[a].matrix).to_3x3().normalized()
                still = (source.matrix_world @ source.data.bones[a].matrix_local).to_3x3().normalized()
                turned[name] = turn @ now @ still.inverted() @ turn.inverted()
                if mirror:
                    turned[name] = FLIP @ turned[name] @ FLIP
            poses.append((want, across, turned))

        if delta or kind.get("still"):
            # The game moves the body itself: travel across the ground is taken out.
            travel = hips_at[-1] - hips_at[0]
            travel.z = 0.0
            hips_at = [at - travel * (i / max(1, len(hips_at) - 1)) for i, at in enumerate(hips_at)]
        mean = sum(hips_at, Vector()) / len(hips_at)
        start = bones["hips"].head_local
        frames = []
        lowest = []
        reaching = []
        for (want, across, turned), at in zip(poses, hips_at):
            posed = {}
            for bone in order:
                name = bone.name
                if bone.parent:
                    free = posed[bone.parent.name] @ rest[bone.parent.name].inverted() @ rest[name]
                else:
                    free = rest[name].copy()
                    bob = (at - mean) * scale
                    free.translation = start + bob
                head = free.translation.copy()
                spin = free.to_3x3()
                if name in turned:
                    spin = turned[name] @ rest[name].to_3x3()
                elif name in want:
                    now = spin @ rest[name].to_3x3().inverted() @ pointing[name]
                    spin = now.rotation_difference(want[name]).to_matrix() @ spin
                if name in across:
                    # Twist about the bone's own new direction, to line the body's width up.
                    axis = want[name]
                    wide = spin @ rest[name].to_3x3().inverted() @ Vector((1.0, 0.0, 0.0))
                    a = (wide - axis * wide.dot(axis)).normalized()
                    b = (across[name] - axis * across[name].dot(axis)).normalized()
                    if a.length > 0.5 and b.length > 0.5:
                        angle = a.angle(b)
                        if a.cross(b).dot(axis) < 0.0:
                            angle = -angle
                        spin = Matrix.Rotation(angle, 3, axis) @ spin
                posed[name] = Matrix.Translation(head) @ spin.to_4x4()
            frames.append(posed)

            def under(names):
                low = 1e9
                for name in names:
                    head = posed[name].translation
                    tail = head + posed[name].to_3x3() @ rest[name].to_3x3().inverted() @ pointing[name] * bones[name].length
                    low = min(low, head.z, tail.z)
                return low

            lowest.append(under(feet))
            reaching.append(under(("hand_L", "hand_R", "toe_L", "toe_R")) if delta else 1e9)

        # One lift for the whole clip, so that the bob and the airtime stay.
        lift = ground - min(lowest)
        clip = bpy.data.actions.new(wanted)
        data = target.animation_data or target.animation_data_create()
        data.action = clip
        for index, posed in enumerate(frames):
            for bone in order:
                name = bone.name
                # A paw never goes through the floor: that frame alone is lifted further.
                up = max(lift, ground - reaching[index])
                matrix = posed[name].copy()
                matrix.translation.z += up
                if bone.parent:
                    above = posed[bone.parent.name].copy()
                    above.translation.z += up
                    basis = (above @ rest[bone.parent.name].inverted() @ rest[name]).inverted() @ matrix
                else:
                    basis = rest[name].inverted() @ matrix
                pose = target.pose.bones[name]
                pose.rotation_mode = "QUATERNION"
                quat = basis.to_quaternion()
                if index:
                    quat.make_compatible(pose.rotation_quaternion)
                pose.rotation_quaternion = quat
                pose.keyframe_insert("rotation_quaternion", frame=index)
                if bone.parent is None:
                    pose.location = basis.translation
                    pose.keyframe_insert("location", frame=index)
        made.append((clip.name, len(frames)))

    # Only the target and its new clips leave the file.
    for obj in borrowed:
        bpy.data.objects.remove(obj, do_unlink=True)
    for action in used:
        bpy.data.actions.remove(action)
    # Clips only: the game already has the model.
    for obj in list(bpy.data.objects):
        if obj != target:
            bpy.data.objects.remove(obj, do_unlink=True)
    bpy.ops.export_scene.gltf(filepath=out_path, export_format="GLB", export_animation_mode="ACTIONS",
                              export_force_sampling=True)
    print("CLIPS", made, "scale", round(scale, 3))


main()
