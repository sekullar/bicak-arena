kurt.glb: "Howling" by Daniele De Filippis, https://sketchfab.com/3d-models/none-dcfbf9904cd64ea598d5600e7451a6d1
License CC BY 4.0 (https://creativecommons.org/licenses/by/4.0/). Changed: resized and given a skeleton.
kurt_kollar.glb: the arms of kurt.glb, cut out (same credit).
hand.glb: "FPS arms rigged only" from OpenGameArt (CC0, https://opengameart.org/content/fps-arms-rigged-only),
Poly Haven "fish_knife" (CC0) and the ambientCG cloth texture Fabric030 (CC0).

## Animation clips (kacan_anim.glb, kurt_anim.glb)

Retargeted with tools/models/retarget.py from two CC0 packs by Quaternius (https://quaternius.com):
Universal Animation Library (Standard) for the survivors, Ultimate Animated Animals (Wolf) for the werewolf.

kacan_parca.glb is cut from kacan.glb with tools/models/horror_gibs.py; the finger bones of kurt.glb are added with
tools/models/horror_fingers.py (same licences as the models they come from).

## Mixamo clips (mixamo/kurt_mixamo.glb, not in the repository)

The "Creature Pack" and "Mutant Swiping" from Adobe Mixamo (https://www.mixamo.com), moved onto kurt.glb with
`tools/models/retarget.py -- mutant`. Mixamo content may ship inside the game but is not published as files;
without the folder the game falls back to the older movements.

The same goes for mixamo/kacan_mixamo.glb (survivor: reeling, dying, looking about; `retarget.py -- victim`),
mixamo/cadi_mixamo.glb (`-- witch`) and mixamo/taklitci_mixamo.glb (`-- beast`), both from the "Creature Pack".

## The witch and the mimic (cadi.glb, taklitci.glb and their *_kollar.glb)

Made for this game: our own reference pictures turned into raw models with TRELLIS, then rigged and baked with
tools/models/horror_rig.py, fingers from horror_fingers.py, first-person arms from horror_wolf_arms.py.

The blood in horror/blood/ is computed by tools/make_blood.py, the skin of the witch's broken arm by tools/make_limb.py. The voices of the two monsters are bent out of the
recordings in horror/audio by tools/make_fiend_sounds.py (same licences as those).

mixamo/kurt_takedown.glb and mixamo/kacan_takedown.glb (the wolf tearing at its prey, both bodies as one scene) are made by
`tools/models/takedown.py` out of Mixamo's "Zombie Biting", "Writhing In Pain" and "Hold Off Assailant"; mixamo/kurt_blows.glb
(two slashes) by `retarget.py -- mutant_blows` out of "Zombie Attack". The same terms apply: in the game, not as files.
Without them the older hand-set poses play.

The catches of the other two are made the same way, both bodies as one scene: mixamo/cadi_takedown.glb and
mixamo/kacan_lifted.glb by `tools/models/takedown_witch.py` out of "Writhing In Pain", "Hold Off Assailant" and "Zombie Neck
Bite"; mixamo/taklitci_takedown.glb, mixamo/kacan_embraced.glb and mixamo/kacan_embrace.glb by
`tools/models/takedown_mimic.py` out of "Zombie Neck Bite", "Convulsing" and "Hold Off Assailant". The same terms apply.
