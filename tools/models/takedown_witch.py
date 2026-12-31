"""The witch lifting her prey by the neck: both bodies solved together, second by second, in one space (see pair.py).

    blender -b --factory-startup -P takedown_witch.py -- CLIPS cadi.glb kacan.glb WITCH_OUT.glb PREY_OUT.glb [STICKS.json]

CLIPS is a folder of Mixamo files ("Writhing In Pain", "Hold Off Assailant", "Zombie Neck Bite"): the unrest of the bodies
comes from people who really moved; the course of the scene is keyed below. From the first touch on, her right hand
sits on the neck and does not slip; the body hangs from it. Neither the clips nor the results belong in the
public repository.
"""

import json
import os
import sys

import numpy as np

sys.dont_write_bytecode = True
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from pair import *  # noqa: E402,F403

SECONDS = 5.4
WITCH_SIZE, PREY_SIZE = 2.05, 1.75

# The course of the scene, in seconds: off the floor, the three cracks of her neck, the scream, the slam, the claws, the end.
LIFT, CRACKS, SCREAM, SLAM, RAKE, CLOSE = 1.02, (1.95, 2.22, 2.62), 3.08, 3.9, 4.42, 4.72

# --- the prey -------------------------------------------------------------------------------------------
# Where its throat is: pulled in over the floor, held, lifted, drawn to her face, thrown down.
THROAT = [[0.0, (0, 0.06, 1.33)], [0.14, (0.02, 0.2, 1.3)], [0.3, (0.0, 0.3, 1.33)], [0.46, (0.0, 0.2, 1.43)], [0.62, (0.0, 0.22, 1.46)], [0.86, (0.0, 0.21, 1.45)],
          [1.02, (0.0, 0.2, 1.56)], [1.3, (0.0, 0.18, 1.86)], [1.55, (0.0, 0.17, 1.98)], [1.75, (0.0, 0.17, 1.95)], [2.7, (0.0, 0.2, 1.97)],
          [2.95, (0.0, 0.24, 1.95)], [3.1, (0.0, 0.3, 1.95)], [3.45, (0.0, 0.29, 1.97)], [3.62, (0.0, 0.26, 2.12)], [3.7, (0.0, 0.1, 2.14)], [3.79, (0.0, -0.62, 1.5)],
          [3.9, (0.0, -1.38, 0.17)], [3.97, (0.0, -1.42, 0.21)], [4.06, (0.0, -1.42, 0.16)], [4.4, (0.0, -1.42, 0.16)], [4.47, (0.03, -1.42, 0.19)],
          [4.6, (0.0, -1.42, 0.16)], [4.78, (0.0, -1.42, 0.17)], [5.4, (0.0, -1.42, 0.155)]]
# The trunk over the floor: 0 upright, below 0 bent towards her, a quarter turn on its back.
TIP = [[0.0, -0.62], [0.14, -0.66], [0.3, -0.42], [0.46, 0.12], [0.62, 0.06], [1.0, 0.04], [1.5, 0.05], [2.9, 0.02], [3.15, -0.08], [3.45, -0.05],
       [3.62, -0.22], [3.7, 0.05], [3.79, 0.85], [3.9, 1.57], [5.4, 1.57]]
# How much fight is in it, and how much its legs find to stand on.
FIGHT = [[0.0, 0.5], [0.4, 0.7], [1.0, 0.8], [1.35, 1.25], [2.2, 1.05], [2.8, 0.7], [3.1, 1.2], [3.6, 0.9], [3.9, 0.5], [4.1, 0.75], [4.4, 0.5], [4.5, 1.0], [4.75, 0.45], [5.1, 0.06], [5.4, 0.0]]
HANGS = [[0.0, 0.0], [0.98, 0.0], [1.18, 1.0], [3.72, 1.0], [3.92, 0.0], [5.4, 0.0]]
# Hands on her wrist: 1 holds on.
HOLD_L = [[0.0, 0.0], [0.34, 0.0], [0.52, 1.0], [3.62, 1.0], [3.74, 0.0], [4.02, 0.0], [4.16, 1.0], [4.74, 1.0], [5.02, 0.0], [5.4, 0.0]]
HOLD_R = [[0.0, 0.0], [0.42, 0.0], [0.62, 1.0], [1.98, 1.0], [2.1, 0.0], [2.42, 0.0], [2.58, 1.0], [3.66, 1.0], [3.76, 0.0], [4.1, 0.0], [4.26, 1.0], [4.44, 1.0], [4.54, 0.0], [5.4, 0.0]]
LIMP = [[0.0, 0.0], [4.74, 0.0], [5.05, 1.0], [5.4, 1.0]]

# --- the witch ------------------------------------------------------------------------------------------
# Her hips are 1.07 m up at rest; she does not touch the floor.
HIPS = [[0.0, (0, 1.12, 1.0)], [0.2, (0, 1.1, 0.98)], [0.46, (0, 1.04, 1.02)], [0.8, (0, 1.02, 0.94)], [1.02, (0, 1.02, 1.02)], [1.35, (0, 0.97, 1.28)], [1.6, (0, 0.92, 1.36)],
        [2.7, (0, 0.9, 1.34)], [2.95, (0, 1.06, 1.32)], [3.1, (0, 0.99, 1.33)], [3.45, (0, 0.99, 1.36)], [3.64, (0, 0.9, 1.46)], [3.72, (0, 0.55, 1.4)], [3.8, (0, 0.02, 1.12)], [3.9, (0, -0.62, 0.72)],
        [4.0, (0, -0.6, 0.78)], [4.22, (0, -0.62, 0.84)], [4.36, (0, -0.64, 0.86)], [4.46, (0, -0.56, 0.86)], [4.6, (0, -0.52, 0.9)], [4.78, (0, -0.74, 0.7)], [5.4, (0, -0.76, 0.66)]]
LEAN = [[0.0, 0.3], [0.3, 0.12], [0.46, 0.2], [0.8, 0.34], [1.3, 0.1], [1.6, 0.06], [2.7, 0.12], [2.95, -0.06], [3.1, 0.14], [3.45, 0.1], [3.64, -0.22], [3.74, 0.3], [3.9, 1.12],
        [4.05, 1.0], [4.34, 0.82], [4.46, 1.1], [4.6, 1.0], [4.78, 1.32], [5.4, 1.34]]
WRING = [[0.0, 0.3], [0.46, 0.22], [1.6, 0.14], [2.7, 0.05], [3.1, 0.1], [3.62, 0.3], [3.9, -0.1], [4.34, -0.42], [4.47, 0.4], [4.7, 0.1], [5.4, 0.05]]
# Where her face is held, while it is held anywhere: over the prey on the floor.
FACE = [[3.72, (0, 0.2, 1.75)], [3.9, (0, -1.2, 0.72)], [4.1, (0.02, -1.3, 0.72)], [4.34, (0.05, -1.27, 0.76)], [4.47, (0.0, -1.34, 0.74)], [4.6, (-0.02, -1.36, 0.72)],
        [4.8, (0.02, -1.48, 0.52)], [5.05, (0.02, -1.53, 0.43)], [5.4, (0.02, -1.54, 0.41)]]
FACED = [[0.0, 0.0], [3.74, 0.0], [3.92, 1.0], [5.4, 1.0]]
# Her head lies over in three jerks, further than a neck goes, and is back at once.
ROLL = [[0.0, 0.1], [0.5, -0.08], [1.4, 0.0], [1.92, 0.04], [1.985, 0.44], [2.02, 0.38], [2.19, 0.4], [2.25, 0.88], [2.29, 0.8], [2.59, 0.84], [2.66, 1.5], [2.71, 1.4], [2.9, 1.44],
        [3.03, 1.36], [3.1, -0.1], [3.2, 0.06], [3.6, 0.0], [3.9, -0.3], [4.2, 0.34], [4.36, 0.42], [4.5, -0.3], [4.78, 0.25], [5.4, 0.3]]
SHAKES = [[0.0, 0.0], [3.02, 0.0], [3.1, 1.0], [3.4, 0.8], [3.55, 0.0], [5.4, 0.0]]
# The left hand: idle, creeping up beside the face, back for the scream, down on the floor, up, across the chest, over the eyes.
LEFT = [[0.0, (0.62, 0.62, 1.05)], [0.8, (0.66, 0.74, 1.1)], [1.5, (0.6, 0.72, 1.5)], [1.85, (0.36, 0.5, 1.72)], [2.1, (0.2, 0.36, 1.86)], [2.7, (0.17, 0.33, 1.9)], [2.95, (0.2, 0.4, 1.86)],
        [3.1, (0.62, 0.62, 2.0)], [3.45, (0.66, 0.55, 2.05)], [3.7, (0.66, 0.2, 1.95)], [3.9, (0.46, -1.0, 0.4)], [4.04, (0.42, -1.14, 0.2)], [4.18, (0.5, -0.9, 0.7)], [4.35, (0.56, -0.95, 1.12)],
        [4.42, (0.26, -1.08, 0.52)], [4.5, (-0.2, -1.0, 0.36)], [4.6, (0.26, -1.15, 0.46)], [4.78, (0.3, -1.44, 0.2)], [5.4, (0.3, -1.46, 0.18)]]
# Which way it points, and which way its palm looks.
LEFT_WAY = [[0.0, (0.1, -0.7, -0.7)], [0.8, (0.05, -0.8, -0.5)], [1.5, (-0.1, -0.9, 0.3)], [2.0, (-0.25, -0.75, 0.6)], [2.7, (-0.3, -0.75, 0.55)], [3.1, (0.3, -0.7, 0.75)], [3.6, (0.2, -0.6, 0.8)],
            [3.9, (0.1, -0.9, -0.4)], [4.04, (0.1, -0.95, -0.25)], [4.32, (0.1, -0.7, 0.7)], [4.42, (-0.5, -0.7, -0.5)], [4.5, (-0.8, -0.3, -0.5)], [4.62, (0.0, -0.9, -0.3)], [4.78, (-0.12, -0.97, -0.12)], [5.4, (-0.14, -0.97, -0.12)]]
LEFT_PALM = [[0.0, (-0.8, -0.3, -0.4)], [1.5, (-0.8, -0.5, 0.0)], [2.0, (-0.9, -0.4, 0.0)], [2.7, (-0.9, -0.45, 0.0)], [3.1, (-0.3, -0.9, -0.3)], [3.9, (0, -0.3, -0.95)], [4.32, (-0.3, -0.7, -0.6)],
             [4.42, (-0.6, 0.1, -0.8)], [4.6, (-0.7, -0.1, -0.7)], [4.78, (-1, 0.1, -0.15)], [5.4, (-1, 0.1, -0.15)]]
# How her right hand lies on the neck, in the space of the standing prey: from before the throat past its side to the nape.
GRIP_WAY, GRIP_PALM = np.array([-0.52, -0.84, 0.14]), np.array([0.85, -0.52, 0.0])


def main():
    clips, witch_path, prey_path, witch_out, prey_out = sys.argv[sys.argv.index("--") + 1:][:5]
    extra = sys.argv[sys.argv.index("--") + 6:]
    empty_scene()
    writhing, holding, feeding = load_clips(clips, "Writhing In Pain", "Hold Off Assailant", "Zombie Neck Bite")
    witch, prey = Body(witch_path, WITCH_SIZE), Body(prey_path, PREY_SIZE)

    trunk = {"hips": ("Hips", "Spine"), "spine": ("Spine", "Spine2"), "chest": ("Spine2", "Neck")}
    mean = look_of(feeding, trunk)
    lie = np.mean([f["Hips"] for f in writhing], axis=0)
    still = {}
    for side, word in SIDES:
        for bone, a, b, _ in LEG:
            still[bone.format(L=side)] = unit(np.mean([unit(f[b.format(S=word)] - f[a.format(S=word)]) for f in writhing], axis=0))
    still_chest = unit(np.mean([unit(f["Neck"] - f["Spine2"]) for f in writhing], axis=0))

    throat_rest = np.array([0.0, -0.03, 0.335 + 0.5]) * PREY_SIZE
    face_rest = np.array([0.0, -0.2, 1.86])
    stand = turn(UP, np.pi)

    prey_track, witch_track, slips = [], [], []
    hang = Spring(34.0, 3.4)
    whip = Spring(210.0, 15.0)
    last_throat, last_speed = None, np.zeros(3)
    robes, hip_was = [Spring(90.0 - 22 * k, 11.0 - 2 * k, 2) for k in range(3)], None
    count = int(SECONDS * FPS) + 1

    for i in range(count):
        t = i / FPS
        fight, hangs = along(FIGHT, t), along(HANGS, t)
        down = level(t, 3.72, 3.9)

        # --- the prey: it hangs from its throat
        throat = along(THROAT, t)
        # Its own kicking swings it about; her arm gives a little.
        tug = np.array([np.sin(t * 7.3) * 0.022, np.sin(t * 5.9 + 1) * 0.014, np.sin(t * 10.1) * 0.012]) * fight * hangs
        throat = throat + tug
        speed = (throat - last_throat) * FPS if last_throat is not None else np.zeros(3)
        push = np.clip((speed - last_speed) * FPS, -120, 120) if i > 1 else np.zeros(3)
        last_throat, last_speed = throat, speed
        # What hangs below comes after.
        kick = np.array([np.sin(t * 6.1) * 2.6, np.sin(t * 8.7 + 0.6) * 2.2, 0.0]) * fight * hangs
        lag = hang.step(np.zeros(3), (-push * 0.42 + kick) * np.array([1.0, 1.0, 0.0])) * (1 - down) * (0.35 + 0.65 * hangs)
        lag = np.clip(lag, -0.5, 0.5)

        pose = at_frame(writhing, t * 1.5)
        j = {k: HALF @ (v - lie) for k, v in pose.items()}
        stirred = between(HALF @ still_chest, j["Neck"] - j["Spine2"])
        tip = along(TIP, t)
        # Lying it writhes as they did; upright only their unrest is left.
        back = turn(X, tip - np.pi / 2)
        stir = part_of(back @ stirred @ back.T, 0.8 * min(fight, 1.0))
        trunk_way = turn(X, tip) @ UP
        below = unit(trunk_way * 0.65 - np.array([lag[0], lag[1], 0.0]))
        swing_hips = between(trunk_way, below)
        level_ = turn(X, tip) @ stand
        arch = 0.16 * level(t, 3.88, 3.94, 4.0, 4.3) + 0.12 * level(t, 1.1, 1.5, 3.4, 3.7) * np.sin(t * 4.1)
        turns = {
            "hips": part_of(stir, 0.5) @ turn(X, arch) @ part_of(swing_hips, 1.35) @ level_,
            "spine": part_of(stir, 0.8) @ swing_hips @ level_,
            "chest": stir @ part_of(swing_hips, 0.55) @ turn(X, -arch * 0.8) @ level_,
        }
        prey.lay(np.zeros(3), turns)
        anchor = lambda: prey.point("chest", throat_rest)
        prey.root = throat - anchor()
        prey.update()
        low = min(prey.at["hips"][2] - 0.115, prey.at["chest"][2] - 0.12) * down
        if low < 0:
            prey.turns["hips"] = turn(X, low * 0.8) @ prey.turns["hips"]
            prey.root[2] -= low
            prey.update()

        # The hand under the jaw presses the chin up; what the shoulders do throws the head.
        whip.step(np.zeros(3), -push * 0.5)
        nod = np.clip(whip.at * 3.0, -0.8, 0.8)
        pressed = 0.24 * level(t, 0.3, 0.55) * (1 - down) + 0.1 * down
        faint = level(t, 4.8, 5.15)
        skull = turn(Y, nod[0] * 0.9 + 0.35 * faint) @ turn(X, pressed - nod[1] * 0.7 - nod[2] * 0.4 * down) \
            @ turn(UP, 0.1 * np.sin(t * 6.7) * min(fight, 1.0) + 0.3 * faint) @ prey.d["chest"]
        if hangs > 0 or t < 1.0:
            # Its face stays on hers.
            skull = mix(skull, turn(X, pressed + tip * 0.2) @ stand, 0.5 * (1 - down))
        prey.turns["neck"] = mix(prey.d["chest"], skull, 0.5)
        prey.turns["head"] = skull
        prey.update()

        # --- its legs
        for side, word in SIDES:
            x = -1.0 if side == "L" else 1.0
            thigh, shin, foot = (n % side for n in ("thigh_%s", "shin_%s", "foot_%s"))
            # What the one who writhed did with this leg, beyond how it lay.
            own = {}
            for name, a, b, _ in LEG:
                a, b = a.format(S=word), b.format(S=word)
                own[name.format(L=side)] = (unit(j[b] - j[a]), between(HALF @ still[name.format(L=side)], j[b] - j[a]))
            # In the air: it runs and finds nothing.
            beat = 2 * np.pi * (1.75 * t + (0.0 if side == "L" else 0.53)) + 0.5 * np.sin(t * 3.1 + x)
            wild = min(fight, 1.25)
            raise_ = 0.22 - 0.3 * level(t, 2.85, 3.05, 3.6, 3.7) + wild * (0.36 + 0.58 * np.sin(beat))
            bend = 0.3 + wild * (0.55 + 0.7 * np.cos(beat - 0.5))
            # Drawn back before the throw, then left behind.
            trail = level(t, 3.66, 3.74, 3.84, 3.92)
            raise_, bend = raise_ * (1 - trail) + 0.5 * trail, max(bend, 0.12) * (1 - trail) + 0.35 * trail
            seat = prey.d["hips"] @ stand.T
            in_air = seat @ turn(X, raise_) @ np.array([x * (0.14 + 0.1 * np.sin(beat * 0.5)), 0.0, -1.0])
            shin_air = seat @ turn(X, raise_ - bend) @ np.array([x * 0.06, 0.0, -1.0])
            foot_air = seat @ turn(X, raise_ - bend) @ np.array([x * 0.1, 0.5, -0.86])
            much = 0.8 * min(fight, 1.0)
            up_again = turn(X, -np.pi / 2)
            in_air = part_of(up_again @ own[thigh][1] @ up_again.T, much) @ in_air
            shin_air = part_of(up_again @ own[shin][1] @ up_again.T, much) @ shin_air
            # On the floor: as the one who writhed, the knees thrown up by the slam.
            jolt = level(t, 3.86, 3.95, 4.0, 4.28)
            on_floor = unit(own[thigh][0] + UP * (0.7 * jolt + 0.35 * np.sin(t * 9 + x) * max(fight - 0.4, 0)) + X * x * 0.14)
            shin_floor = unit(own[shin][0] + Y * 0.8 * jolt + UP * 0.5 * jolt)
            for bone, lying, airy, child in ((thigh, on_floor, in_air, shin), (shin, shin_floor, shin_air, foot), (foot, own[foot][0], foot_air, None)):
                prey.aim(bone, unit(lying * down + unit(airy) * (1 - down)), child)
            if t < 1.3 and hangs < 1:
                # Dragged over the floor, toes scraping; then it stands on them, then only just.
                come = [[0.0, (0.1, -0.62, 0.3)], [0.18, (0.12, -0.5, 0.26)], [0.34 + 0.05 * x, (0.12, -0.28, 0.22)], [0.47 + 0.06 * x, (0.13, 0.1 + 0.12 * x, 0.12)],
                        [0.7 + 0.05 * x, (0.13, 0.05 + 0.1 * x, 0.1)], [0.98, (0.12, 0.1 + 0.05 * x, 0.2)], [1.3, (0.12, 0.12, 0.42)]]
                ankle = along(come, t) * np.array([x, 1.0, 1.0])
                ankle = ankle * (1 - hangs) + prey.at[foot] * hangs
                way = prey.d[foot] @ prey.way(foot)
                prey.reach(thigh, shin, foot, ankle, np.array([x * 0.15, 1.0, 0.1]))
                flat = np.array([x * 0.15, 0.9, -0.25 - 0.9 * level(t, 0.8, 1.0) - 0.6 * (1 - level(t, 0.34, 0.5))])
                prey.aim(foot, unit(flat) * (1 - hangs) + unit(way) * hangs)
            ankle = prey.at[foot].copy()
            if ankle[2] < 0.09 and t > 1.3:
                ankle[2] = 0.09
                knee = unit(prey.at[shin] - prey.at[thigh])
                prey.reach(thigh, shin, foot, ankle, UP + knee * 0.3)
                prey.aim(foot, unit(np.array([0.25 * x, 0.5, 0.75])))

        # --- the witch
        lean, wring = along(LEAN, t), along(WRING, t)
        pulse = at_frame(feeding, t * 0.55)
        stir = {b: between(mean[b], pulse[q] - pulse[p]) for b, (p, q) in trunk.items()}
        much = 0.35
        bob = np.array([0.018 * np.sin(t * 1.9), 0.012 * np.sin(t * 1.3), 0.022 * np.sin(t * 2.6)]) * (1 - down)
        # The weight that kicks at the end of her arm goes through her.
        hips = along(HIPS, t) + bob + tug * 0.5
        shake = along(SHAKES, t)
        turns = {
            "hips": part_of(stir["hips"], much * 0.5) @ turn(X, lean * 0.7),
            "spine": part_of(stir["spine"], much) @ turn(UP, wring * 0.4) @ turn(X, lean * 0.9),
            "chest": part_of(stir["chest"], much) @ turn(UP, wring) @ turn(X, lean),
        }
        witch.lay(hips, turns)
        eyes = prey.at["head"] + prey.d["head"] @ np.array([0.0, -0.12, 0.08])
        roll = along(ROLL, t) + shake * 0.16 * np.sin(t * 58)
        faced = along(FACED, t)
        goal = along(FACE, t)
        face = lambda: witch.point("head", face_rest)
        if faced > 0:
            witch.pull([("hips", 0.05 * faced), ("spine", 0.16 * faced), ("chest", 0.26 * faced), ("neck", 0.5 * faced)], face, face() * (1 - faced) + goal * faced, 5)
        for _ in range(2):
            nose = unit(eyes - face()) if faced < 0.5 or t < 4.7 else unit(np.array([0.0, -0.5, -1.0]))
            nose = unit(nose + np.array([0, 0, 0.05]))
            # Her neck breaks over first, the head goes on.
            witch.turns["neck"] = turn(nose, roll * 0.45) @ mix(witch.d["chest"], between(np.array([0, -1.0, 0]), nose), 0.55)
            witch.turns["head"] = turn(nose, roll) @ turn(UP, shake * 0.14 * np.sin(t * 47)) @ between(np.array([0.0, -1.0, 0.0]), nose)
            witch.update()
        if faced > 0:
            witch.root = witch.root + (goal - face()) * faced * 0.8
            witch.update()

        # The robe hangs, trails behind her haste, and lies along the floor where there is no room to hang.
        at_hips = witch.at["hips"]
        flight = (at_hips - hip_was) * FPS if hip_was is not None else np.zeros(3)
        hip_was = at_hips.copy()
        above = at_hips
        for k in range(3):
            bone = "robe%d" % (k + 1)
            child = "robe%d" % (k + 2) if k < 2 else None
            long_ = np.linalg.norm(witch.way(bone, child))
            wave = 0.05 * (k + 1) * np.sin(t * 1.9 - k * 0.9)
            back_ = 0.3 * lean * (1 - 0.3 * k) + np.clip(-flight[1] * 0.2 + flight[2] * 0.1, -0.5, 1.1) + wave
            aside = np.clip(-flight[0] * 0.2, -0.4, 0.4) + 0.04 * (k + 1) * np.cos(t * 1.4 - k)
            angle = robes[k].step(np.array([back_, aside]))
            room = (above[2] - 0.05) / long_
            behind = angle[0]
            if np.cos(behind) > room:
                behind = np.arccos(np.clip(room, 0.0, 1.0))
            witch.aim(bone, unit(np.array([np.sin(angle[1]), np.sin(behind), -np.cos(behind)])), child)
            above = witch.at[child] if child else above

        # Her right hand sits on the neck and goes with it.
        to_neck = prey.d["neck"] @ stand.T
        way, palm = to_neck @ unit(GRIP_WAY), to_neck @ unit(GRIP_PALM)
        middle = prey.point("neck", throat_rest + np.array([0.0, 0.02, 0.02]))
        wrist = middle - way * 0.2 - palm * 0.085
        # Until it has them, it comes on from where the long arm ended.
        taken = level(t, 0.0, 0.12)
        for side in ("L", "R"):
            s = 1.0 if side == "L" else -1.0
            upper, lower, hand = "upper_arm_" + side, "forearm_" + side, "hand_" + side
            if side == "R":
                spot, w, p = wrist, way, palm
                pole = np.array([-0.75, 0.35, -0.6]) * (1 - down) + np.array([-0.9, 0.3, 0.5]) * down
            else:
                spot, w, p = along(LEFT, t), unit(along(LEFT_WAY, t)), along(LEFT_PALM, t)
                stirs = np.array([np.sin(t * 2.7), np.sin(t * 3.3), np.sin(t * 2.1 + 1)]) * 0.012
                spot = spot + stirs * (1 - down)
                pole = np.array([0.95, 0.4, -0.35]) * (1 - down) + np.array([0.9, 0.35, 0.6]) * down
            witch.reach(upper, lower, hand, spot, pole)
            # Too many joints: they do not lie in one line.
            crook = 0.42 if side == "L" else 0.16
            axis = unit(np.cross(witch.at[hand] - witch.at[lower], pole))
            witch.swing("fore2_" + side, turn(axis, crook))
            witch.swing("fore3_" + side, turn(axis, crook * 0.6))
            witch.pull([(upper, 0.6), (lower, 0.9)], lambda: witch.at[hand], spot, 8)
            turn_hand(witch, side, w, p)
            if side == "R":
                slips.append(float(np.linalg.norm(witch.at[hand] - spot)) if t > 0.1 else 0.0)

        # --- its arms, last: they answer her
        push_off = at_frame(holding, t * 1.7)
        upright = frame(push_off["Neck"] - push_off["Spine2"], push_off["LeftArm"] - push_off["RightArm"])
        own_ = frame(prey.d["chest"] @ prey.way("chest", "neck"), prey.d["chest"] @ X)
        limp = along(LIMP, t)
        for side, word in SIDES:
            x = -1.0 if side == "L" else 1.0
            upper, lower, hand = "upper_arm_" + side, "forearm_" + side, "hand_" + side
            for bone, name in ((upper, "upper_arm_{L}"), (lower, "forearm_{L}")):
                a, b = (v.format(S=word) for v in LIMBS[name])
                prey.aim(bone, own_ @ upright.T @ unit(push_off[b] - push_off[a]), lower if bone == upper else hand)
            wrist_ = prey.at[hand].copy()
            shoulder = prey.at[upper]
            grab = along(HOLD_L if side == "L" else HOLD_R, t)
            # Round her wrist and round her forearm.
            arm_way = unit(witch.at["hand_R"] - witch.at["fore3_R"])
            if side == "L":
                on = witch.at["hand_R"] - arm_way * (0.1 + 0.16 * down) + np.array([-0.07 - 0.03 * down, 0.0, -0.07 * (1 - down)])
            else:
                on = witch.at["hand_R"] - arm_way * (0.2 + 0.1 * down) + np.array([0.07 + 0.03 * down, 0.0, -0.07 * (1 - down)])
            strain = np.array([np.sin(t * 41 + x), np.sin(t * 37), np.sin(t * 33 + 1)]) * 0.008 * fight
            toward = unit(on - shoulder)
            target = wrist_ * (1 - grab) + (on - toward * 0.13 + strain) * grab
            free = 1 - grab
            if side == "R" and 1.95 < t < 2.6:
                # One hand lets go and claws at the face before it.
                claw = face() + np.array([0.24, -0.06, -0.16]) + np.array([np.sin(t * 15) * 0.04, np.sin(t * 12) * 0.05, np.sin(t * 17) * 0.07])
                target = target * (1 - free) + (claw - unit(claw - shoulder) * 0.2) * free
            if t < 0.6:
                # Dragged in, its arms fly out before it.
                out = shoulder + np.array([x * 0.22, 0.36 + 0.06 * np.sin(t * 20 + x), 0.05 - 0.1 * x])
                target = target * (1 - free) + out * free
            if 3.62 < t < 4.3:
                # Left behind as it is thrown, then flung out over the floor.
                thrown = shoulder + np.array([x * 0.34, 0.24 - 0.3 * level(t, 3.84, 3.96), 0.3 * (1 - level(t, 3.86, 3.95))])
                target = target * (1 - free) + thrown * free
            fallen = shoulder + np.array([x * 0.32, 0.12 if side == "L" else -0.2, 0.0])
            fallen[2] = 0.05
            if side == "R" and t > 4.5:
                target = target * grab + fallen * (1 - grab)
            target = target * (1 - limp) + fallen * limp
            target[2] = max(target[2], 0.05)
            prey.reach(upper, lower, hand, target, np.array([x * 0.8, 0.25, -0.6 + 0.75 * down]))
            ahead = unit(target - prey.at[lower])
            hold_way = unit(ahead + unit(on - target) * 1.2)
            prey.aim(hand, unit(hold_way * grab + ahead * (1 - grab)))

        prey_track.append(prey.keep())
        witch_track.append(witch.keep())

    print("TAKEDOWN", count, "frames; hand off the neck at most %.3f m" % max(slips), "at", [round(k / FPS, 2) for k, v in enumerate(slips) if v > 0.02])
    if extra:
        json.dump({"wolf": sticks(witch_track, witch), "prey": sticks(prey_track, prey)}, open(extra[0], "w"))
    write(witch, witch_track, "maul", witch_out, np.eye(3))
    write(prey, prey_track, "lifted", prey_out, HALF)


main()
