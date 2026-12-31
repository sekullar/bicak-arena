"""The wolf tearing at its prey: both bodies solved together, second by second, in one space.

    blender -b --factory-startup -P takedown.py -- CLIPS kurt.glb kacan.glb WOLF_OUT.glb PREY_OUT.glb [STICKS.json]

CLIPS is a folder of Mixamo files ("Zombie Biting", "Writhing In Pain", "Hold Off Assailant"): people who really bent over
somebody, really writhed, really pushed somebody off. They give the unrest of the bodies; the course of the
scene is keyed below. While the teeth hold, the mouth sits exactly on the shoulder and drags the prey about; hands
that hold something stay on it. Neither the clips nor the results belong in the public repository.
"""

import json
import os
import sys

import numpy as np

sys.dont_write_bytecode = True
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from pair import *  # noqa: E402,F403

SECONDS = 5.4
WOLF_SIZE, PREY_SIZE = 2.1, 1.75

# The course of the scene, in seconds.
FLOOR = 0.3
BITE, SHAKE, RIP, LOOSE, SLAM, THROAT = 1.45, 1.75, 2.92, 3.1, 4.17, 4.62

# --- the wolf -------------------------------------------------------------------------------------------
HIPS = [[0.0, (0, 0.75, 1.25)], [0.16, (0, 0.2, 1.05)], [0.34, (0, -0.2, 0.74)], [0.55, (0, -0.14, 0.86)], [0.95, (0, -0.2, 0.84)],
        [1.22, (0, -0.02, 0.94)], [1.45, (0, -0.42, 0.74)], [1.75, (0, -0.4, 0.7)], [2.4, (0, -0.36, 0.72)], [2.85, (0, -0.46, 0.62)],
        [3.1, (0, -0.06, 0.92)], [3.35, (0, -0.1, 0.98)], [3.85, (0, -0.14, 0.93)], [4.02, (0, -0.06, 1.0)], [4.19, (0, -0.3, 0.76)],
        [4.42, (0, -0.2, 0.84)], [4.62, (0, -0.52, 0.66)], [5.4, (0, -0.5, 0.64)]]
# How far the trunk tips forward, over the crouch it stands in at rest.
LEAN = [[0.0, 0.75], [0.3, 0.95], [0.55, 0.62], [0.95, 0.72], [1.22, 0.36], [1.45, 1.02], [1.8, 1.1], [2.8, 1.12], [3.1, 0.2], [3.35, 0.02],
        [3.85, 0.18], [4.02, 0.0], [4.19, 0.74], [4.42, 0.45], [4.62, 1.12], [5.4, 1.14]]
# Shoulders turned: with each blow and each wrench.
WRING = [[0.0, 0.0], [0.6, 0.12], [1.22, -0.25], [1.45, 0.12], [2.9, 0.1], [3.1, 0.32], [3.7, 0.15], [4.02, -0.55], [4.19, 0.5], [4.45, 0.2], [4.62, 0.0], [5.4, 0.0]]
# Where the open mouth is while it holds nothing.
MOUTH = [[0.0, (0, -0.25, 1.55)], [0.3, (0.0, -1.0, 0.85)], [0.55, (0.02, -1.2, 0.72)], [0.72, (0.0, -1.3, 0.55)], [0.8, (0.03, -1.2, 0.68)], [0.97, (-0.03, -1.34, 0.52)],
         [1.05, (0.0, -1.2, 0.72)], [1.24, (0.12, -0.86, 1.2)], [1.45, (0.12, -1.4, 0.3)], [2.9, (0.12, -1.4, 0.4)], [3.1, (0.18, -0.85, 1.3)],
         [3.3, (0.1, -0.68, 1.72)], [3.55, (0.02, -0.72, 1.62)], [3.72, (0.0, -0.92, 1.36)], [3.92, (0.0, -0.93, 1.33)], [4.04, (0.04, -0.78, 1.5)], [4.2, (0.05, -1.08, 0.95)],
         [4.42, (0.02, -1.0, 1.1)], [4.62, (0.0, -1.42, 0.3)], [5.4, (0.0, -1.42, 0.3)]]
# Which way the muzzle points: down on the prey, thrown back to swallow.
NOSE = [[0.0, (0, -1, -0.5)], [0.35, (0, -0.75, -0.9)], [1.05, (0, -0.7, -0.9)], [1.24, (0.1, -1, -0.35)], [1.45, (0.05, -0.6, -1)], [2.9, (0.0, -0.6, -1)],
        [3.12, (0.25, -1, 0.15)], [3.32, (0.1, -0.8, 0.75)], [3.52, (0, -1, 0.35)], [3.72, (0, -0.75, -0.75)], [4.42, (0, -0.75, -0.75)], [4.62, (0, -0.55, -1)], [5.4, (0, -0.55, -1)]]
ROLL = [[0.0, 0.0], [0.6, 0.12], [0.95, -0.14], [1.24, 0.1], [1.45, -0.5], [1.75, -0.45], [2.95, -0.3], [3.15, 0.35], [3.35, -0.22], [3.5, 0.2], [3.75, 0.34], [4.0, 0.28],
        [4.2, 0.0], [4.62, 0.45], [5.4, 0.35]]
JAW = [[0.0, 0.5], [0.3, 0.55], [0.5, 0.18], [0.68, 0.6], [0.73, 0.04], [0.9, 0.62], [0.97, 0.04], [1.24, 0.72], [1.42, 0.66], [1.5, 0.14], [1.75, 0.1], [2.9, 0.08], [3.08, 0.12], [3.2, 0.5],
       [3.3, 0.1], [3.4, 0.46], [3.5, 0.08], [3.6, 0.36], [3.7, 0.1], [4.02, 0.42], [4.2, 0.6], [4.45, 0.72], [4.6, 0.66], [4.67, 0.12], [4.85, 0.22], [4.95, 0.1], [5.4, 0.12]]
# How far each paw is off the prey, and where it is then. Its right is at -x.
FREE_L = [[0.0, 0.0], [2.96, 0.0], [3.12, 0.55], [3.45, 0.0], [5.4, 0.0]]
OFF_L = [[0.0, (0.5, -1.1, 0.7)], [5.4, (0.5, -1.1, 0.7)]]
FREE_R = [[0.0, 0.0], [1.02, 0.0], [1.2, 1.0], [1.36, 1.0], [1.48, 0.0], [2.92, 0.0], [3.08, 1.0], [4.1, 1.0], [4.17, 0.0], [4.26, 0.0], [4.36, 1.0], [4.5, 1.0], [4.64, 0.0], [5.4, 0.0]]
OFF_R = [[0.0, (-0.6, -0.9, 0.9)], [1.2, (-0.72, -0.8, 1.15)], [1.36, (-0.5, -1.2, 0.6)], [3.08, (-0.7, -0.7, 0.9)], [3.4, (-0.78, -0.72, 1.02)], [3.8, (-0.72, -0.72, 1.05)], [4.03, (-0.82, -0.42, 1.86)], [4.12, (-0.45, -0.95, 1.0)],
         [4.3, (0.42, -1.02, 0.36)], [4.42, (0.1, -0.98, 0.62)], [4.5, (-0.3, -1.1, 0.5)], [5.4, (-0.3, -1.2, 0.3)]]
# The slash runs across the chest while it is on it.
ACROSS = [[0.0, 0.0], [4.1, -0.05], [4.17, 0.0], [4.28, 0.3], [4.5, 0.0], [5.4, 0.0]]

# --- the prey -------------------------------------------------------------------------------------------
# How far the body is still from lying, as an angle over the floor.
FALL = [[0.0, 1.2], [0.1, 1.05], [0.2, 0.62], [FLOOR, 0.0], [0.38, 0.09], [0.47, 0.0], [5.4, 0.0]]
# Where the grip hauls the shoulder, away from where it lies.
HAUL = [[0.0, (0, 0, 0)], [1.45, (0, 0, 0)], [1.52, (0, 0, -0.03)], [1.66, (0.02, 0.05, 0.06)], [1.8, (0.05, 0.02, 0.05)], [2.85, (0.0, 0.0, 0.05)], [2.96, (0.0, 0.1, 0.16)],
        [3.1, (0.04, 0.24, 0.36)], [3.11, (0, 0, 0)], [4.6, (0, 0, 0)], [4.8, (0, 0.04, 0.06)], [4.95, (0, 0, 0.02)], [5.1, (0, 0.03, 0.05)], [5.4, (0, 0, 0.02)]]
GRIP = [[0.0, 0.0], [1.4, 0.0], [1.47, 1.0], [LOOSE - 0.02, 1.0], [LOOSE + 0.05, 0.0], [4.55, 0.0], [4.64, 1.0], [5.4, 1.0]]
# How much fight is left in it.
FIGHT = [[0.0, 0.6], [0.35, 1.0], [1.5, 1.25], [2.9, 1.0], [3.15, 0.75], [3.4, 0.3], [4.1, 0.2], [4.2, 0.75], [4.5, 0.25], [4.7, 0.5], [5.1, 0.05], [5.4, 0.0]]
# The hands: at the throat of the wolf, on its head, or fallen.
HOLD = [[0.0, 0.0], [0.28, 0.2], [0.42, 1.0], [1.12, 1.0], [1.24, 0.25], [1.4, 0.7], [1.6, 1.0], [2.95, 1.0], [3.12, 0.0], [5.4, 0.0]]
LIMP_L = [[0.0, 0.0], [3.05, 0.0], [3.25, 0.7], [3.5, 0.15], [3.9, 0.0], [4.12, 0.0], [4.24, 1.0], [5.4, 1.0]]
LIMP_R = [[0.0, 0.0], [3.05, 0.0], [3.3, 1.0], [5.4, 1.0]]


def main():
    clips, wolf_path, prey_path, wolf_out, prey_out = sys.argv[sys.argv.index("--") + 1:][:5]
    extra = sys.argv[sys.argv.index("--") + 6:]
    empty_scene()
    biting, writhing, holding = load_clips(clips, "Zombie Biting", "Writhing In Pain", "Hold Off Assailant")
    wolf, prey = Body(wolf_path, WOLF_SIZE), Body(prey_path, PREY_SIZE)

    # How the one who bit stirred about their own mean.
    trunk = {"hips": ("Hips", "Spine"), "spine": ("Spine", "Spine2"), "chest": ("Spine2", "Neck"), "neck": ("Neck", "Head")}
    mean = {b: np.mean([unit(f[q] - f[p]) for f in biting], axis=0) for b, (p, q) in trunk.items()}
    lie = np.mean([f["Hips"] for f in writhing], axis=0)

    bite_rest = np.array([-0.075, 0.005, 0.318 + 0.5]) * PREY_SIZE
    throat_rest = np.array([0.0, -0.03, 0.335 + 0.5]) * PREY_SIZE
    mouth_rest = np.array([0.0, -0.245, 0.322 + 0.5]) * WOLF_SIZE
    nose_rest = np.array([0.0, -0.9, -0.42])

    prey_track, wolf_track, facts = [], [], []
    # What swings behind: head and hips of the prey, as springs [place, speed].
    whip, sway = np.zeros((2, 3)), np.zeros((2, 3))
    last_anchor, last_speed = None, np.zeros(3)
    count = int(SECONDS * FPS) + 1

    for i in range(count):
        t = i / FPS
        fight = along(FIGHT, t)
        shaking = np.clip((t - SHAKE) / 0.25, 0, 1) * np.clip((RIP - t) / 0.12, 0, 1)
        # Slow and heavy first, then faster: a dog killing a rat.
        beat = 2 * np.pi * (2.1 * (t - SHAKE) + 0.45 * (t - SHAKE) ** 2)
        throw = np.sin(beat) * shaking * (0.7 + 0.5 * (t - SHAKE))

        # --- the prey's trunk
        pose = at_frame(writhing, t * 1.45)
        j = {k: HALF @ (v - lie) for k, v in pose.items()}
        calm = min(fight, 1.0)
        turns = {}
        flat = {"hips": turn(X, np.pi / 2), "chest": turn(X, np.pi / 2)}
        # Standing it looks at the wolf, towards +y; over backwards, the head goes to -y.
        stand = turn(UP, np.pi)
        for bone, a, b, side in (("hips", "Hips", "Spine", "UpLeg"), ("chest", "Spine2", "Neck", "Arm")):
            rest = frame(prey.way("hips", "spine") if bone == "hips" else prey.way("chest", "neck"), X)
            now = frame(j[b] - j[a], j["Left" + side] - j["Right" + side])
            real = now @ rest.T
            level = turn(X, np.pi / 2) @ stand
            turns[bone] = mix(level, real, 0.35 + 0.65 * calm)
        turns["spine"] = mix(turns["hips"], turns["chest"], 0.5)
        bob = (j["Hips"]) * PREY_SIZE / 1.8
        root = np.array([0.0, -0.8, 0.14]) + bob * 0.8 * calm
        prey.lay(root, turns)

        # The grip hauls the shoulder; the hips come after.
        haul = along(HAUL, t) + np.array([throw * 0.17, 0.0, abs(throw) * 0.05])
        jolt = np.exp(-max(t - SLAM, 0) * 9) * (t >= SLAM) * 0.05
        haul = haul + np.array([jolt * 0.8, 0.0, -jolt])
        # Let go, it drops back, not at once.
        if t > LOOSE and t < 4.55:
            gone = t - LOOSE
            top = np.array([0.04, 0.24, 0.36])
            haul = haul + top * max(1.0 - (gone / 0.2) ** 2, 0.0) + np.array([0, 0, 0.03]) * max(np.sin((gone - 0.2) / 0.14 * np.pi), 0) * (0.2 < gone < 0.34)
        for _ in range(8):
            sway[1] += ((haul * 0.42 - sway[0]) * 130.0 - sway[1] * 13.0) / FPS / 8
            sway[0] += sway[1] / FPS / 8
        prey.root = prey.root + sway[0] * np.array([1.0, 0.8, 0.35])
        prey.update()
        hold_on = throat_rest if t > 4.3 else bite_rest
        anchor = lambda: prey.point("chest", hold_on)
        if np.linalg.norm(haul) > 1e-4:
            prey.pull([("hips", 0.12), ("spine", 0.45), ("chest", 0.6)], anchor, anchor() - sway[0] * np.array([1.0, 0.8, 0.35]) + haul)
        # Nobody's back sinks through the floor.
        low = min(prey.at["hips"][2] - 0.115, prey.at["chest"][2] - 0.12, prey.at["neck"][2] - 0.09)
        if low < 0:
            prey.root[2] -= low
            prey.update()

        # The head is thrown about by what the shoulders do.
        place = prey.at["neck"].copy()
        speed = (place - last_anchor) * FPS if last_anchor is not None else np.zeros(3)
        push = np.clip((speed - last_speed) * FPS, -90, 90) if i > 1 else np.zeros(3)
        last_anchor, last_speed = place, speed
        for _ in range(8):
            whip[1] += (-push * 0.055 * 9.0 - whip[0] * 210.0 - whip[1] * 15.0) / FPS / 8
            whip[0] += whip[1] / FPS / 8
        nod = np.clip(whip[0] * 3.2, -0.8, 0.8)
        face = turns_of = prey.d["chest"]
        # Chin up and away from the teeth.
        away = -0.42 * along(GRIP, t) * (t < 4) - 0.12 * np.sin(t * 5.1) * calm
        skull = turn(Y, nod[0] * 0.9) @ turn(X, -nod[2] * 0.6 - 0.22 * calm + 0.25 * (t > LOOSE) * np.clip((t - LOOSE) / 0.4, 0, 1) * (t < SLAM)) @ turn(UP, away) @ face
        prey.turns["neck"] = mix(face, skull, 0.5)
        prey.turns["head"] = skull
        prey.update()

        # The legs of the one who writhed, wilder; heels dig in when it hurts.
        for side, word in SIDES:
            for name in ("thigh_{L}", "shin_{L}", "foot_{L}"):
                a, b = (s.format(S=word) for s in LIMBS[name])
                bone = name.format(L=side)
                way = unit(j[b] - j[a])
                child = {"thigh": "shin_" + side, "shin": "foot_" + side}.get(bone[:-2])
                kick = np.sin(t * (9.5 if t < 3 else 5.0) + (0 if side == "L" else 2.4)) * np.clip(fight - 0.35, 0, 1)
                if bone.startswith("thigh"):
                    way = unit(way + UP * kick * 0.45 + X * (0.16 if side == "R" else -0.16))
                if bone.startswith("shin"):
                    way = unit(way + Y * max(-kick, 0) * 0.9 + UP * max(-kick, 0) * 0.35)
                prey.aim(bone, way, child)
            ankle = prey.at["foot_" + side].copy()
            if ankle[2] < 0.09:
                ankle[2] = 0.09
                knee = unit(prey.at["shin_" + side] - prey.at["thigh_" + side])
                prey.reach("thigh_" + side, "shin_" + side, "foot_" + side, ankle, UP + knee * 0.3)
                prey.aim("foot_" + side, unit(np.array([0.25 if side == "R" else -0.25, 0.5, 0.75])))

        # Thrown over backwards at first: the whole figure turns about its heels.
        over = along(FALL, t)
        if over > 1e-3:
            by = turn(X, -over)
            heel = np.array([0.0, -0.05, 0.05])
            prey.root = heel + by @ (prey.root - heel)
            prey.turns = {n: by @ r for n, r in prey.turns.items()}
            prey.update()

        # --- the wolf's trunk
        lean, wring = along(LEAN, t), along(WRING, t)
        pulse = at_frame(biting, t * 1.25)
        stir = {b: between(mean[b], pulse[q] - pulse[p]) for b, (p, q) in trunk.items()}
        much = 0.55 if t > 0.4 else 0.55 * t / 0.4
        hips = along(HIPS, t) + np.array([-throw * 0.07 + 0.02 * np.sin(t * 2.3), 0, 0.012 * np.sin(t * 6.0)])
        counter = turn(UP, -throw * 0.16)
        turns = {
            "hips": counter @ part_of(stir["hips"], much * 0.5) @ turn(X, lean * 0.62),
            "spine": part_of(stir["spine"], much) @ turn(UP, wring * 0.4) @ turn(X, lean * 0.86),
            "chest": turn(UP, throw * 0.12) @ part_of(stir["chest"], much) @ turn(UP, wring) @ turn(Y, throw * 0.1) @ turn(X, lean),
        }
        wolf.lay(hips, turns)
        # The head: muzzle along its way, then the neck and shoulders carry the mouth to its place.
        grip = along(GRIP, t)
        hold = anchor()
        goal = along(MOUTH, t) * (1 - grip) + hold * grip
        nose = unit(along(NOSE, t))
        chew = np.sin(t * 2 * np.pi * 4.4) * 0.07 * grip * (1 - shaking)
        roll = along(ROLL, t) + throw * 0.62 + chew
        mouth = lambda: wolf.point("head", mouth_rest)
        for _ in range(3):
            wolf.pull([("hips", 0.05), ("spine", 0.14), ("chest", 0.22), ("neck", 0.75)], mouth, goal, 3)
            skull = turn(nose, roll) @ turn(UP, -throw * 0.3) @ between(nose_rest, nose)
            wolf.turns["neck"] = wolf.turns.get("neck", wolf.d["neck"])
            wolf.turns["head"] = skull
            wolf.update()
        # The last bit is the whole body's.
        wolf.root = wolf.root + (goal - mouth()) * (0.75 + 0.25 * grip)
        wolf.update()
        wolf.turns["jaw"] = wolf.d["head"] @ turn(X, along(JAW, t) + max(chew, 0) * 0.8)
        wolf.update()

        # Hind paws stay where they stand; the hocks fold over them.
        for side in ("L", "R"):
            s = 1.0 if side == "L" else -1.0
            step = np.clip(t / 0.34, 0, 1)
            toe = np.array([s * (0.36 + 0.16 * step), 0.95 - 0.98 * step - (0.1 if side == "L" else 0.0), 0.05 + 0.3 * np.sin(step * np.pi)])
            hock = toe + np.array([0.0, 0.27, 0.36])
            wolf.reach("thigh_" + side, "shin_" + side, "foot_" + side, hock, np.array([s * 0.75, -1.0, 0.15]))
            wolf.aim("foot_" + side, toe - wolf.at["foot_" + side], "toe_" + side)
            wolf.aim("toe_" + side, np.array([s * 0.12, -1.0, -0.22]))

        # Forepaws on the prey hold it down; off it, they are weapons.
        for side in ("L", "R"):
            s = 1.0 if side == "L" else -1.0
            spot = np.array([-s * 0.115, -0.055, 0.262 + 0.5]) * PREY_SIZE
            on = prey.point("chest", spot) + np.array([s * 0.03, 0.05, 0.1])
            if side == "R":
                on = on + np.array([along(ACROSS, t), 0.0, 0.0])
            free = along(FREE_L if side == "L" else FREE_R, t)
            off = along(OFF_L if side == "L" else OFF_R, t)
            hand = on * (1 - free) + off * free
            wolf.reach("upper_arm_" + side, "forearm_" + side, "hand_" + side, hand, np.array([s * 1.0, 0.75, 0.55]))
            down = np.array([-s * 0.18, -0.62, -0.78])
            lifted = np.array([-s * 0.25, -0.9, 0.35 if t < 4.05 else -0.5])
            wolf.aim("hand_" + side, unit(down) * (1 - free) + unit(lifted) * free)

        # --- the prey's arms, last: they answer the wolf
        push_off = at_frame(holding, t * 1.6)
        upright = frame(push_off["Neck"] - push_off["Spine2"], push_off["LeftArm"] - push_off["RightArm"])
        own = frame(prey.d["chest"] @ prey.way("chest", "neck"), prey.d["chest"] @ X)
        for side, word in SIDES:
            s = 1.0 if side == "L" else -1.0
            limp = along(LIMP_L if side == "L" else LIMP_R, t)
            seen = {}
            for name in ("upper_arm_{L}", "forearm_{L}", "hand_{L}"):
                a, b = (v.format(S=word) for v in LIMBS[name])
                seen[name] = own @ upright.T @ unit(push_off[b] - push_off[a])
            upper, lower, hand_bone = (n.format(L=side) for n in ("upper_arm_{L}", "forearm_{L}", "hand_{L}"))
            prey.aim(upper, seen["upper_arm_{L}"], lower)
            prey.aim(lower, seen["forearm_{L}"], hand_bone)
            wrist = prey.at[hand_bone].copy()
            shoulder = prey.at[upper]
            # Lying, the prey's left is at -x: over there it takes hold of the wolf.
            x = -s
            if t < 1.3:
                hold_at = wolf.at["neck"] * 0.45 + wolf.at["head"] * 0.55 + np.array([x * 0.13, -0.02, -0.1])
            elif side == "R":
                hold_at = wolf.at["head"] + wolf.d["head"] @ np.array([0.16, 0.06, 0.05])
            else:
                hold_at = wolf.at["neck"] + np.array([-0.17, -0.06, -0.06 + 0.05 * np.sin(t * 13)])
            strain = np.array([np.sin(t * 41 + s), np.sin(t * 37), np.sin(t * 33 + 1)]) * 0.008 * fight
            grab = along(HOLD, t)
            target = wrist * (1 - grab) + (hold_at + strain) * grab
            if side == "L" and 3.2 < t < 4.3:
                # What is left of its strength: one hand, towards the face over it.
                rise = np.clip((t - 3.3) / 0.45, 0, 1)
                plea = shoulder + np.array([0.02, 0.2, 0.42]) + np.array([np.sin(t * 27), np.sin(t * 23), 0]) * 0.012
                target = target * (1 - rise) + plea * rise
            fallen = shoulder + np.array([x * 0.3, 0.2 if side == "L" else -0.18, 0.0])
            fallen[2] = 0.05
            if limp > 0:
                target = target * (1 - limp) + fallen * limp
            target[2] = max(target[2], 0.05)
            prey.reach(upper, lower, hand_bone, target, np.array([x * 0.9, 0.35, -0.45 + 0.2 * limp]))
            ahead = unit(target - prey.at[lower])
            curled = unit(ahead + np.array([-x * 0.5, 0.0, 0.25]) * (1 - limp) + np.array([0, 0, -0.1]) * limp)
            prey.aim(hand_bone, curled)

        prey_track.append(prey.keep())
        wolf_track.append(wolf.keep())
        facts.append(float(np.linalg.norm(mouth() - anchor())) if grip > 0.95 else None)

    held = [f for f in facts if f is not None]
    print("TAKEDOWN", count, "frames; mouth off the grip at most %.3f m" % max(held))
    if extra:
        json.dump({"wolf": sticks(wolf_track, wolf), "prey": sticks(prey_track, prey)}, open(extra[0], "w"))
    write(wolf, wolf_track, "maul", wolf_out, np.eye(3))
    write(prey, prey_track, "mauled", prey_out, HALF)


main()
