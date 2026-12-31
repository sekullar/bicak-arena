"""Draws the asylum of the horror hunt and writes it to horror/ward_plan.gd.

    python tools/make_horror_ward.py

A dense labyrinth: narrow corridors that turn every few metres, small junction halls, and themed rooms, large and
small, in between. Most dead ends are opened into round ways, so that somebody who is chased can nearly always
run on. The seed is fixed: the same plan every time.
"""
import os
import random

ACROSS, DOWN = 36, 38  # nodes of the labyrinth; one is a single cell, with a wall cell between neighbours
WIDTH, HEIGHT = ACROSS * 2 + 1, DOWN * 2 + 3
LARGE, SMALL, OPEN = 22, 18, 26  # rooms of three by three and of two by two nodes, junction halls without doors
HALL = (16, 16)  # first node of the central hall, four by four nodes
GATE = 18  # node column of the start and the gate
KINDS = ["ward", "surgery", "storage", "morgue", "office"]
random.seed(1907)


def draw():
    """One try: the grid and its rooms, or nothing if some part cannot be reached."""
    grid = [["#"] * WIDTH for _ in range(HEIGHT)]

    def carve(x, y, w, h, letter="."):
        for row in range(y, y + h):
            for column in range(x, x + w):
                grid[row][column] = letter

    owner = {}  # node -> the place it belongs to: ("room", n), ("open", n) or the node itself
    for x in range(4):
        for y in range(4):
            owner[HALL[0] + x, HALL[1] + y] = ("open", -1)
    carve(HALL[0] * 2 + 1, HALL[1] * 2 + 1, 7, 7)
    for x in (2, 4):
        for y in (2, 4):
            grid[HALL[1] * 2 + 1 + y][HALL[0] * 2 + 1 + x] = "#"
    spots = [(x, y) for x in range(ACROSS) for y in range(DOWN - 1)]
    rooms = []
    for what, many, across in (("room", LARGE, 3), ("room", SMALL, 2), ("open", OPEN, 2)):
        random.shuffle(spots)
        put = 0
        # The large room in the corner is where the tests stand.
        for x, y in ([(1, 1)] if across == 3 else []) + spots:
            if put == many or x + across > ACROSS or y + across > DOWN - 1:
                continue
            around = [(x + i, y + j) for i in range(-1, across + 1) for j in range(-1, across + 1)]
            # Never wall to wall: a corridor runs between any two of them.
            if any(node in owner for node in around):
                continue
            put += 1
            place = (what, len(rooms) if what == "room" else put)
            for i in range(across):
                for j in range(across):
                    owner[x + i, y + j] = place
            wide = across * 2 - 1
            carve(x * 2 + 1, y * 2 + 1, wide, wide)
            if what == "room":
                rooms.append((x * 2 + 1, y * 2 + 1, wide, wide, KINDS[(len(rooms) * 3 + x) % len(KINDS)]))
    for x in range(ACROSS):
        for y in range(DOWN):
            if (x, y) not in owner:
                owner[x, y] = (x, y)
                carve(x * 2 + 1, y * 2 + 1, 1, 1)

    links = []
    for (x, y), one in owner.items():
        for step in ((1, 0), (0, 1)):
            other = owner.get((x + step[0], y + step[1]))
            if other is not None and other != one:
                links.append(((x, y), step, one, other))
    random.shuffle(links)
    group = {place: place for place in owner.values()}

    def root(place):
        while group[place] != place:
            place = group[place]
        return place

    ways = {place: 0 for place in group}

    def is_room(place):
        return place[0] == "room"

    def open_link(link):
        (x, y), step, one, other = link
        ways[one] += 1
        ways[other] += 1
        group[root(one)] = root(other)
        carve(x * 2 + 1 + step[0], y * 2 + 1 + step[1], 1, 1)

    left = []
    for link in links:
        one, other = link[2], link[3]
        if root(one) != root(other) and all(ways[place] < 3 for place in (one, other) if is_room(place)):
            open_link(link)
        else:
            left.append(link)
    # Round ways instead of dead ends; a few of those stay.
    for link in left:
        ends = [place for place in link[2:] if ways[place] < 2]
        rooms_full = any(is_room(place) and ways[place] >= 3 for place in link[2:])
        if not rooms_full and ends and random.random() < 0.8:
            open_link(link)
    if len({root(place) for place in group}) > 1:
        return None

    for x, y, w, h, kind in rooms:
        grid[y + h // 2][x + w // 2] = "S"
        if random.random() < 0.3 and grid[y + 1][x] == ".":
            grid[y + 1][x] = "L"
    for (x, y), place in owner.items():
        if place == (x, y) and (x * 5 + y * 8) % 17 == 0:
            grid[y * 2 + 1][x * 2 + 1] = "L"
    grid[HALL[1] * 2 + 4][HALL[0] * 2 + 4] = "W"
    column, bottom = GATE * 2 + 1, DOWN * 2 - 1
    grid[bottom][column - 2] = grid[bottom][column + 2] = "L"
    grid[bottom][column] = "P"
    grid[bottom + 1][column] = "G"
    grid[bottom + 2][column] = "E"
    return grid, rooms


drawn = None
while drawn is None:
    drawn = draw()
grid, rooms = drawn
floor = {(x, y) for y in range(HEIGHT) for x in range(WIDTH) if grid[y][x] != "#"}
start = next((x, y) for x, y in floor if grid[y][x] == "P")
seen, stack = {start}, [start]
while stack:
    x, y = stack.pop()
    for step in [(x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1)]:
        if step in floor and step not in seen:
            seen.add(step)
            stack.append(step)
assert floor == seen, sorted(floor - seen)
out = os.path.join(os.path.dirname(__file__), "..", "horror", "ward_plan.gd")
with open(out, "w", encoding="utf-8", newline="\n") as file:
    file.write("class_name HorrorWardPlan\nextends RefCounted\n")
    file.write("## Written by tools/make_horror_ward.py; change the plan there.\n\n")
    file.write("const PLAN: Array[String] = [\n")
    file.write("".join('\t"%s",\n' % "".join(row) for row in grid))
    file.write("]\n\n## Column, row, width, height and use of every room.\nconst ROOMS: Array[Array] = [\n")
    file.write("".join('\t[%d, %d, %d, %d, "%s"],\n' % room for room in rooms))
    file.write("]\n")
print(len(rooms), "rooms,", len(floor), "floor cells,", WIDTH * 3, "by", HEIGHT * 3, "metres")
