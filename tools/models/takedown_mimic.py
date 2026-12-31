"""The mimic holding somebody like a friend, and what comes after: both bodies solved together (see pair.py).

    blender -b --factory-startup -P takedown_mimic.py -- CLIPS taklitci.glb kacan.glb MIMIC_OUT.glb PREY_OUT.glb MASK_OUT.glb [STICKS.json]

CLIPS is a folder of Mixamo files ("Zombie Neck Bite", "Convulsing", "Hold Off Assailant"): the unrest of the bodies comes from
people who really moved; the course of the scene is keyed below. Until its skin splits, the hunter wears the
body of a survivor: MASK_OUT is the same first part for that body. Neither the clips nor the results belong
in the public repository.
"""

import json
import os
import sys

import numpy as np

sys.dont_write_bytecode = True
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from pair import *  # noqa: E402,F403

SECONDS, MASKED = 5.4, 1.8
MIMIC_SIZE, PREY_SIZE = 1.85, 1.75

# The course of the scene, in seconds: hands on the shoulders, the skin splits, the bite, the knees, the piece torn out, on its back.
TOUCH, SPLIT, BITE, WRENCH, KNEES, RIP, BACK, AGAIN = 0.32, 1.55, 2.2, (2.56, 2.92, 3.26), 3.42, 4.14, 4.58, 4.76

# --- the prey -------------------------------------------------------------------------------------------
HIPS = [[0.0, (0, 0.0, 0.8)], [0.32, (0, -0.01, 0.8)], [0.45, (0, -0.05, 0.79)], [1.5, (0, -0.04, 0.8)], [1.6, (0, 0.05, 0.78)], [1.75, (0, -0.02, 0.77)], [2.05, (0, -0.03, 0.78)],
        [2.22, (0, -0.16, 0.76)], [2.5, (0, -0.24, 0.75)], [2.8, (0, -0.32, 0.72)], [3.05, (0, -0.36, 0.67)], [3.4, (0, -0.33, 0.4)], [3.5, (0, -0.33, 0.42)], [3.62, (0, -0.34, 0.39)],
        [4.1, (0, -0.36, 0.36)], [4.3, (0, -0.42, 0.33)], [4.58, (0, -0.76, 0.14)], [4.68, (0, -0.78, 0.17)], [4.78, (0, -0.8, 0.14)], [5.4, (0, -0.8, 0.135)]]
# The trunk: 0 upright, below 0 bent towards it, a quarter turn on its back.
TIP = [[0.0, 0.0], [0.32, 0.03], [0.45, 0.13], [0.8, 0.04], [1.5, 0.05], [1.6, -0.12], [1.72, 0.2], [2.05, 0.18], [2.22, 0.36], [2.5, 0.22], [2.8, 0.26], [3.4, 0.08], [3.52, -0.02], [3.7, 0.1],
       [4.1, 0.2], [4.2, 0.12], [4.34, 0.55], [4.58, 1.55], [4.68, 1.5], [4.78, 1.57], [5.4, 1.57]]
# How hard it fights, and how hard it only shakes.
FIGHT = [[0.0, 0.1], [1.5, 0.12], [1.62, 1.0], [2.2, 1.2], [2.8, 0.8], [3.3, 0.4], [3.6, 0.15], [4.6, 0.1], [4.9, 0.0], [5.4, 0.0]]
CONVULSES = [[0.0, 0.0], [2.2, 0.0], [2.4, 0.7], [3.3, 1.0], [3.8, 0.7], [4.1, 0.5], [4.2, 1.0], [4.6, 0.5], [4.8, 0.7], [5.05, 0.1], [5.4, 0.0]]
# The head: over to the side, away from the teeth; and back.
ASIDE = [[0.0, 0.0], [1.3, 0.0], [1.55, -0.06], [2.08, 0.0], [2.22, -0.62], [3.4, -0.55], [4.12, -0.5], [4.3, -0.1], [4.6, 0.2], [4.8, -0.35], [5.4, -0.4]]
LOLLS = [[0.0, 0.0], [1.55, 0.0], [1.7, 0.2], [2.2, 0.3], [3.0, 0.35], [3.36, 0.3], [3.46, -0.1], [3.7, 0.55], [4.1, 0.62], [4.2, 0.2], [4.34, 0.2], [4.6, 0.1], [5.4, 0.12]]
# Each ankle, before the side of the leg is put in.
STEP_L = [[0.0, (0.12, 0.0, 0.12)], [2.1, (0.12, 0.0, 0.12)], [2.2, (0.15, -0.2, 0.22)], [2.32, (0.16, -0.4, 0.12)], [2.72, (0.16, -0.4, 0.12)], [2.86, (0.17, -0.52, 0.2)], [3.0, (0.17, -0.6, 0.13)],
          [3.4, (0.16, -0.64, 0.09)], [4.28, (0.16, -0.66, 0.08)], [4.46, (0.42, -0.62, 0.16)], [4.62, (0.44, -0.36, 0.14)], [4.85, (0.38, -0.16, 0.09)], [5.4, (0.4, -0.1, 0.08)]]
STEP_R = [[0.0, (0.12, 0.05, 0.12)], [0.34, (0.12, 0.05, 0.12)], [0.44, (0.13, -0.06, 0.18)], [0.54, (0.13, -0.16, 0.12)], [2.36, (0.13, -0.16, 0.12)], [2.48, (0.16, -0.38, 0.21)], [2.6, (0.17, -0.56, 0.12)],
          [3.4, (0.17, -0.6, 0.09)], [4.32, (0.17, -0.62, 0.08)], [4.5, (0.46, -0.58, 0.18)], [4.68, (0.36, -0.24, 0.13)], [4.9, (0.24, 0.02, 0.09)], [5.4, (0.24, 0.05, 0.08)]]
KNEEL = [[0.0, 0.0], [3.05, 0.0], [3.4, 1.0], [4.3, 1.0], [4.5, 0.0], [5.4, 0.0]]
# Its hands: on the arms of its friend; pushing at the face; fallen.
TRUST = [[0.0, 0.0], [0.55, 0.0], [0.85, 1.0], [1.55, 1.0], [1.68, 0.0], [5.4, 0.0]]
PUSH_L = [[0.0, 0.0], [1.6, 0.0], [1.76, 1.0], [3.0, 1.0], [3.35, 0.0], [5.4, 0.0]]
PUSH_R = [[0.0, 0.0], [1.6, 0.0], [1.8, 1.0], [2.3, 1.0], [2.45, 0.5], [3.4, 0.6], [3.75, 0.0], [5.4, 0.0]]

# --- the mimic ------------------------------------------------------------------------------------------
M_HIPS = [[0.0, (0, 1.32, 0.98)], [0.18, (0, 0.92, 0.97)], [0.34, (0, 0.63, 0.98)], [0.5, (0, 0.62, 0.99)], [1.5, (0, 0.62, 0.99)], [1.6, (0, 0.56, 0.95)], [1.75, (0, 0.5, 0.96)], [2.02, (0, 0.56, 0.99)],
          [2.2, (0, 0.24, 0.92)], [2.5, (0, 0.12, 0.92)], [2.8, (0, 0.04, 0.88)], [3.05, (0, 0.02, 0.84)], [3.42, (0, 0.14, 0.6)], [3.6, (0, 0.1, 0.62)], [4.08, (0, 0.08, 0.6)], [4.2, (0, 0.14, 0.72)],
          [4.36, (0, 0.08, 0.7)], [4.58, (0, -0.42, 0.62)], [4.78, (0, -0.68, 0.52)], [5.4, (0, -0.7, 0.5)]]
M_LEAN = [[0.0, 0.2], [0.34, 0.04], [1.5, 0.05], [1.6, 0.26], [1.8, 0.32], [2.04, -0.1], [2.2, 0.42], [2.8, 0.46], [3.42, 0.7], [4.08, 0.74], [4.2, 0.0], [4.34, 0.14], [4.58, 0.95], [4.78, 1.22], [5.4, 1.25]]
M_WRING = [[0.0, 0.0], [2.04, 0.0], [2.2, -0.24], [4.1, -0.2], [4.2, 0.25], [4.5, 0.1], [4.78, -0.15], [5.4, -0.15]]
M_ROLL = [[0.0, 0.0], [1.0, 0.0], [1.3, 0.22], [1.36, 0.3], [1.41, 0.72], [1.46, 0.64], [1.54, 0.95], [1.62, 0.2], [2.0, 0.0], [2.2, 0.62], [4.08, 0.55], [4.2, -0.2], [4.4, 0.15], [4.78, 0.5], [5.4, 0.42]]
SHAKES = [[0.0, 0.0], [1.52, 0.0], [1.6, 1.0], [1.96, 0.7], [2.08, 0.0], [5.4, 0.0]]
GRIP = [[0.0, 0.0], [2.1, 0.0], [2.2, 1.0], [RIP - 0.02, 1.0], [RIP + 0.05, 0.0], [4.6, 0.0], [AGAIN - 0.02, 1.0], [5.4, 1.0]]
NOSE = [[0.0, (0, -1, 0)], [RIP, (0, -0.8, -0.6)], [4.22, (0.2, -0.9, 0.55)], [4.38, (0.05, -1, 0.1)], [4.58, (0, -0.8, -0.6)], [4.76, (0, -0.55, -1)], [5.4, (0, -0.55, -1)]]
# From the hold on the shoulders to the one round the back and the head.
EMBRACE = [[0.0, 0.0], [2.05, 0.0], [2.24, 1.0], [5.4, 1.0]]
M_STEP_L = [[0.0, (0.13, 1.3, 0.16)], [0.08, (0.13, 1.1, 0.24)], [0.2, (0.13, 0.62, 0.15)], [2.06, (0.13, 0.62, 0.15)], [2.14, (0.18, 0.42, 0.24)], [2.24, (0.22, 0.2, 0.15)], [2.76, (0.22, 0.2, 0.15)], [2.88, (0.26, 0.1, 0.22)],
            [3.0, (0.28, 0.02, 0.15)], [3.1, (0.28, 0.02, 0.15)], [3.42, (0.32, 0.4, 0.1)], [4.3, (0.32, 0.4, 0.1)], [4.48, (0.36, 0.1, 0.2)], [4.66, (0.36, -0.28, 0.1)], [5.4, (0.36, -0.3, 0.1)]]
M_STEP_R = [[0.0, (0.13, 1.0, 0.15)], [0.16, (0.13, 1.0, 0.15)], [0.26, (0.13, 0.84, 0.23)], [0.38, (0.13, 0.7, 0.15)], [2.3, (0.13, 0.7, 0.15)], [2.44, (0.2, 0.48, 0.24)], [2.56, (0.25, 0.28, 0.15)], [3.1, (0.25, 0.28, 0.15)],
            [3.42, (0.32, 0.46, 0.1)], [4.36, (0.32, 0.46, 0.1)], [4.54, (0.36, 0.2, 0.2)], [4.72, (0.36, -0.24, 0.1)], [5.4, (0.36, -0.26, 0.1)]]
M_KNEEL = [[0.0, 0.0], [3.05, 0.0], [3.42, 1.0], [5.4, 1.0]]


class Scene:
    def __init__(self, folder):
        self.feeding, self.shaking, self.holding = load_clips(folder, "Zombie Neck Bite", "Convulsing", "Hold Off Assailant")
        self.trunk = {"hips": ("Hips", "Spine"), "spine": ("Spine", "Spine2"), "chest": ("Spine2", "Neck"), "neck": ("Neck", "Head")}
        self.fed = look_of(self.feeding, self.trunk)
        self.shaken = look_of(self.shaking, self.trunk)
        self.stand = turn(UP, np.pi)

    def play(self, hunter, prey, seconds):
        """Both bodies over so many seconds: their tracks, and how far the mouth strays from the wound."""
        kacan = prey.size
        bite_rest = np.array([-0.075, 0.005, 0.318 + 0.5]) * kacan
        throat_rest = np.array([0.0, -0.03, 0.335 + 0.5]) * kacan
        tall = hunter.size / MIMIC_SIZE
        mouth_rest = np.array([0.0, -0.135, 1.625]) if tall == 1.0 else np.array([0.0, -0.13, 1.545])
        stand = self.stand
        prey_track, hunter_track, facts = [], [], []
        whip = Spring(210.0, 15.0)
        tug = Spring(130.0, 13.0)
        last_place, last_speed = None, np.zeros(3)
        for i in range(int(seconds * FPS) + 1):
            t = i / FPS
            fight, ill = along(FIGHT, t), along(CONVULSES, t)
            down = level(t, 4.34, 4.6)
            grip = along(GRIP, t)
            # Each wrench goes through both: a pull to its side, and back.
            throw = sum(np.exp(-((t - at) / 0.055) ** 2) - 0.6 * np.exp(-((t - at - 0.13) / 0.06) ** 2) for at in WRENCH)
            throw += 0.45 * np.sin(t * 27) * level(t, 4.8, 4.86, 4.98, 5.06)

            # --- the prey
            fit = at_frame(self.shaking, t * 1.9)
            tip = along(TIP, t)
            back = turn(X, tip - np.pi / 2)
            jerks = {}
            for bone, (p, q) in self.trunk.items():
                jerk = between(HALF @ self.shaken[bone], HALF @ (fit[q] - fit[p]))
                jerks[bone] = part_of(back @ jerk @ back.T, 1.7 * ill)
            tremor = 0.035 * ill * np.sin(t * 2 * np.pi * 8.3)
            breath = 0.012 * np.sin(t * 5.2)
            # Taken by the shoulders it is shaken a little: it is me.
            nudge = 0.05 * np.sin((t - 0.5) * 2 * np.pi * 3.1) * level(t, 0.5, 0.58, 0.78, 0.9)
            base = turn(X, tip) @ stand
            turns = {
                "hips": part_of(jerks["hips"], 0.6) @ turn(X, tip * -0.25 * (1 - down)) @ base,
                "spine": part_of(jerks["spine"], 0.8) @ base,
                "chest": jerks["chest"] @ turn(X, tremor + breath + nudge) @ turn(UP, 0.12 * throw) @ base,
            }
            hips = along(HIPS, t) + np.array([0.012 * np.sin(t * 2.2), 0.0, 0.0]) * (1 - down)
            haul = tug.step(np.array([throw * 0.11, -abs(throw) * 0.02, abs(throw) * 0.03]) * (grip > 0.5))
            prey.lay(hips + haul * np.array([0.45, 0.6, 0.3]), turns)
            anchor = lambda: prey.point("chest", throat_rest if t > 4.4 else bite_rest)
            prey.pull([("hips", 0.12), ("spine", 0.45), ("chest", 0.6)], anchor, anchor() + haul * 0.6, 4)
            low = min(prey.at["hips"][2] - 0.115, prey.at["chest"][2] - 0.12, prey.at["neck"][2] - 0.09)
            if low < 0:
                prey.root[2] -= low
                prey.update()
            place = prey.at["neck"].copy()
            speed = (place - last_place) * FPS if last_place is not None else np.zeros(3)
            push = np.clip((speed - last_speed) * FPS, -90, 90) if i > 1 else np.zeros(3)
            last_place, last_speed = place, speed
            whip.step(np.zeros(3), -push * 0.5)
            nod = np.clip(whip.at * 3.0, -0.7, 0.7)
            # Upright, over to the side is about the way it looks; lying, about the upright.
            aside = along(ASIDE, t)
            skull = turn(prey.d["chest"] @ -Y, aside) @ turn(Y, nod[0] * 0.8) @ turn(X, along(LOLLS, t) - nod[1] * 0.7 * (1 - down) - nod[2] * 0.4 * down + tremor * 1.6) @ prey.d["chest"]
            if t < 2.1:
                skull = mix(skull, turn(X, 0.06 + along(LOLLS, t)) @ stand, 0.6)
            prey.turns["neck"] = mix(prey.d["chest"], skull, 0.5)
            prey.turns["head"] = skull
            prey.update()
            self.legs(prey, t, (STEP_L, STEP_R), along(KNEEL, t), down, 1.0, -1.0, tremor)

            # --- the mimic
            lean, wring = along(M_LEAN, t), along(M_WRING, t)
            pulse = at_frame(self.feeding, 0.9 + t * 0.8)
            stir = {b: between(self.fed[b], pulse[q] - pulse[p]) for b, (p, q) in self.trunk.items()}
            much = 0.75 * level(t, 1.5, 1.7)
            feed = np.sin(t * 2 * np.pi * 2.3) * 0.03 * grip
            hips = along(M_HIPS, t) * np.array([1.0, 1.0, tall]) + np.array([-throw * 0.05, 0.0, feed * 0.4])
            hips[2] -= 0.135 * tall
            turns = {
                "hips": part_of(stir["hips"], much * 0.4) @ turn(X, lean * 0.6),
                "spine": part_of(stir["spine"], much) @ turn(UP, wring * 0.4) @ turn(X, lean * 0.85),
                "chest": turn(UP, throw * 0.14) @ part_of(stir["chest"], much) @ turn(UP, wring) @ turn(X, lean + nudge * 0.6),
            }
            hunter.lay(hips, turns)
            face = prey.at["head"] + prey.d["head"] @ np.array([0.0, -0.1, 0.06])
            mouth = lambda: hunter.point("head", mouth_rest)
            shake = along(SHAKES, t)
            hold = anchor()
            # The nose lies across the neck, not in it.
            into = unit(prey.d["neck"] @ np.array([0.35, 0.75, -0.25])) if t < 4.4 else unit(np.array([0.1, -0.6, -1.0]))
            free = unit(face - hunter.at["head"] - UP * 0.03) if t < RIP - 0.02 else unit(along(NOSE, t))
            nose = unit(free * (1 - grip) + into * grip)
            roll = along(M_ROLL, t) + shake * 0.13 * np.sin(t * 61) + throw * 0.5 + feed * 2.0
            for _ in range(3):
                if grip > 0:
                    hunter.pull([("hips", 0.05), ("spine", 0.16), ("chest", 0.25), ("neck", 0.7)], mouth, mouth() * (1 - grip) + hold * grip, 3)
                skull = turn(nose, roll) @ turn(UP, shake * 0.1 * np.sin(t * 49)) @ between(-Y, nose)
                hunter.turns["neck"] = mix(hunter.d["chest"], skull, 0.5) if grip < 0.5 else hunter.turns.get("neck", hunter.d["neck"])
                hunter.turns["head"] = skull
                hunter.update()
            hunter.root = hunter.root + (hold - mouth()) * grip
            hunter.update()
            self.legs(hunter, t, (M_STEP_L, M_STEP_R), along(M_KNEEL, t), 0.0, -1.0, tall, 0.0)

            around = along(EMBRACE, t)
            for side in ("L", "R"):
                s = 1.0 if side == "L" else -1.0
                # On the shoulders: its left hand on the right one of the prey.
                shoulder = prey.at["upper_arm_" + ("R" if side == "L" else "L")]
                chest = prey.d["chest"] @ stand.T
                spot = shoulder + chest @ np.array([-s * 0.02, 0.14 * tall, 0.075])
                way, palm = chest @ unit(np.array([-s * 0.12, -0.96, -0.12])), chest @ unit(np.array([-s * 0.25, -0.1, -1.0]))
                if side == "R":
                    # Holds the head away from the neck.
                    skull_ = prey.d["head"] @ stand.T
                    spot2 = prey.at["head"] + skull_ @ np.array([-0.135, 0.1, 0.04])
                    way2, palm2 = skull_ @ unit(np.array([0.1, -0.85, 0.5])), skull_ @ np.array([1.0, 0.15, 0.0])
                else:
                    spot2 = prey.at["chest"] + chest @ np.array([0.24, -0.02, 0.06])
                    way2, palm2 = chest @ unit(np.array([-0.55, -0.8, 0.1])), chest @ unit(np.array([-0.8, 0.55, 0.0]))
                    if down > 0:
                        # On its back there is no reaching round it: down on the shoulder.
                        spot3 = shoulder + np.array([0.02, 0.06, 0.13])
                        spot2 = spot2 * (1 - down) + spot3 * down
                        way2 = unit(way2 * (1 - down) + np.array([0.05, -0.75, -0.66]) * down)
                        palm2 = palm2 * (1 - down) + np.array([0.0, 0.3, -1.0]) * down
                spot = spot * (1 - around) + spot2 * around
                way, palm = unit(way * (1 - around) + way2 * around), palm * (1 - around) + palm2 * around
                upper, lower, hand = "upper_arm_" + side, "forearm_" + side, "hand_" + side
                # It comes up to them with its arms already held out.
                came = level(t, 0.0, 0.3)
                out = hunter.at[upper] + np.array([-s * 0.03, -0.42, -0.06]) * tall
                spot = out * (1 - came) + spot * came
                hunter.reach(upper, lower, hand, spot, np.array([s * 0.7, 0.45 * around, -0.7 + 0.5 * around + 0.5 * down]))
                turn_hand(hunter, side, way, palm)

            self.arms(prey, hunter, t, fight, tremor, down)
            prey_track.append(prey.keep())
            hunter_track.append(hunter.keep())
            facts.append(float(np.linalg.norm(mouth() - anchor())) if grip > 0.98 else 0.0)
        return prey_track, hunter_track, max(facts)

    def legs(self, body, t, steps, kneel, down, ahead, tall, tremor):
        """Feet stay where they were put; knees that give way go to the floor before them."""
        tall = abs(tall)
        for (side, _), keys in zip(SIDES, steps):
            x = (1.0 if side == "L" else -1.0) * (-1.0 if ahead > 0 else 1.0)
            thigh, shin, foot = (n % side for n in ("thigh_%s", "shin_%s", "foot_%s"))
            ankle = along(keys, t) * np.array([x, 1.0, 1.0])
            ankle = ankle + np.array([x * 0.4, 0.3, 0.2]) * tremor
            ankle[2] = 0.02 + (ankle[2] - 0.02) * tall
            knee = np.array([x * (0.15 + 0.35 * kneel), ahead, -0.75 * kneel]) * (1 - down) + np.array([x * 0.75, 0.2, 0.8]) * down
            body.reach(thigh, shin, foot, ankle, knee)
            lift = np.clip((ankle[2] - 0.15 * tall) / 0.1, 0, 1) * (1 - kneel)
            flat = np.array([x * 0.2, ahead * 0.9, -0.42 - 0.8 * lift])
            under = np.array([x * 0.15, -ahead * 0.9, -0.2])
            lying = np.array([x * 0.55, 0.6, 0.55])
            body.aim(foot, unit(unit(flat) * (1 - kneel) * (1 - down) + unit(under) * kneel + unit(lying) * down))

    def arms(self, prey, hunter, t, fight, tremor, down):
        push_off = at_frame(self.holding, t * 1.8)
        upright = frame(push_off["Neck"] - push_off["Spine2"], push_off["LeftArm"] - push_off["RightArm"])
        own = frame(prey.d["chest"] @ prey.way("chest", "neck"), prey.d["chest"] @ X)
        chest = prey.d["chest"] @ self.stand.T
        for side, word in SIDES:
            x = -1.0 if side == "L" else 1.0
            upper, lower, hand = "upper_arm_" + side, "forearm_" + side, "hand_" + side
            trust, push = along(TRUST, t), along(PUSH_L if side == "L" else PUSH_R, t)
            shoulder = prey.at[upper].copy()
            # Hanging: elbows a little bent, the hands shaking when nothing else in it still moves.
            hang = shoulder + (chest * (1 - down) + np.eye(3) * down) @ np.array([x * 0.12, 0.09, -0.5]) * (1 - down)
            hang = hang + np.array([np.sin(t * 43 + x), np.sin(t * 39), np.sin(t * 47)]) * 0.35 * abs(tremor)
            # Taken by surprise, its hands come up first.
            startled = level(t, 0.3, 0.42, 0.62, 0.85)
            hang = hang + np.array([-x * 0.02, 0.16, 0.24]) * startled
            other = "R" if side == "L" else "L"
            arm = hunter.at["forearm_" + other] * 0.55 + hunter.at["hand_" + other] * 0.45
            on_arm = arm + np.array([x * 0.03, 0.02, -0.04])
            target = hang * (1 - trust) + (on_arm - unit(on_arm - shoulder) * 0.1) * trust
            # What a real one did who pushed somebody off, laid against the face over it.
            seen = own @ upright.T @ unit(push_off[word + "Hand"] - push_off[word + "Arm"])
            beat = np.array([np.sin(t * 13 + x), np.sin(t * 11), np.sin(t * 16 + 1)]) * np.array([0.05, 0.03, 0.05]) * fight
            if side == "L":
                on_face = hunter.at["head"] + hunter.d["head"] @ np.array([-0.1, -0.06, 0.08])
            else:
                on_face = hunter.at["head"] + hunter.d["head"] @ np.array([0.16, 0.06, 0.05])
            on_face = on_face + beat
            on_face = on_face - unit(on_face - shoulder) * 0.17 + seen * 0.05
            target = target * (1 - push) + on_face * push
            # Flung out as it goes over, and left lying.
            flung = shoulder + np.array([x * 0.4, -0.16 if side == "L" else 0.14, 0.0])
            flung[2] = max(0.05, shoulder[2] - 0.06)
            target = target * (1 - down) + flung * down
            target[2] = max(target[2], 0.05)
            prey.reach(upper, lower, hand, target, np.array([x * 0.55, -0.5 * (1 - down), -0.5 + 0.7 * down]))
            ahead = unit(target - prey.at[lower])
            bent = unit(ahead + np.array([-x * 0.35, 0.1, -0.05]) * (1 - push) * (1 - down) + UP * 0.5 * push)
            if prey.at[hand][2] < 0.2:
                bent[2] = max(bent[2], -0.05)
            prey.aim(hand, bent)


def main():
    clips, mimic_path, prey_path, mimic_out, prey_out, mask_out = sys.argv[sys.argv.index("--") + 1:][:6]
    extra = sys.argv[sys.argv.index("--") + 7:]
    empty_scene()
    scene = Scene(clips)
    mimic, prey, mask, stand_in = Body(mimic_path, MIMIC_SIZE), Body(prey_path, PREY_SIZE), Body(prey_path, PREY_SIZE), Body(prey_path, PREY_SIZE)
    prey_track, mimic_track, off = scene.play(mimic, prey, SECONDS)
    _, mask_track, _ = scene.play(mask, stand_in, MASKED)
    print("TAKEDOWN", len(prey_track), "frames; mouth off the wound at most %.3f m" % off)
    if extra:
        json.dump({"wolf": sticks(mimic_track, mimic), "prey": sticks(prey_track, prey), "mask": sticks(mask_track, mask)}, open(extra[0], "w"))
    write(mimic, mimic_track, "maul", mimic_out, np.eye(3))
    write(prey, prey_track, "embraced", prey_out, HALF)
    write(mask, mask_track, "embrace", mask_out, np.eye(3))


main()
