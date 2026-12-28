# Karanlık Mühür: design

An asymmetric first-person horror mode inside Bıçak Arena, for friends on the same network (usually 5-6).

## Decided by the user

- Monsters are played by people. The host sets how many; roles are random and each player learns only their own,
  through a wheel on a loading-like screen.
- First catch downs, the second kills.
- No talking outside the game; in-game proximity voice with echo.
- Build order: a small playable slice first.

## Calls made while building (open to change)

- A pounce pins for 2.5 s; a friend's knife on the wolf frees. Otherwise downed (first time) or dead (second).
- Downed: 45 s to live, 5 s to be revived, can crawl. Everyone down or dead ends the hunt.
- A seal has 3 chains. A hit within 2.5 s of the previous one is loud and tells every wolf where; slower hits only
  hum nearby.
- After the last seal a 15 s siren, then the gate opens. Survivors win if at least half get out.
- Darkness is the same on every graphics setting.

## Approaches

Inside the arena match code, or a separate mode. Chosen: separate (`horror/`, own scene, rules and network), sharing
only the movement motor. The rules differ almost everywhere, and the arena game cannot break this way.

## Slices

1. This one: test map, survivors, Blind Wolf, seals, pin, down, revive, escape, match end.
2. Witch, Mimic, proximity voice, survivor equipment, doors.
3. Real map, animation and sound polish.
