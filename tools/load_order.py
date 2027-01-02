"""Writes scripts/load_order.gd: the scripts of both modes in the order in which Passage loads them. Run: python tools/load_order.py
A script brings along everything it names, so the ones others build on come first: that keeps every step short.
tools/release.py runs this too. An old list does no harm, the steps only get longer."""
import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
OUT = ROOT / "scripts/load_order.gd"
SKIPPED = ("build/", "oldVersiyon/", "tests/", "tools/", "art/preview/", ".godot/")
AUTOLOADS = {"Graphics": "scripts/graphics/graphics.gd", "GameInput": "scripts/player/game_input.gd"}
# Measured: a script costs about as much as this many lines before its first one.
BASE = 200
HEAD = """class_name LoadOrder
## Written by tools/load_order.py, do not change it by hand. Every script of a mode and about how long it takes to load,
## those that others build on first. See Passage.

"""

scripts: dict[str, str] = {}
classes = dict(AUTOLOADS)
for file in ROOT.rglob("*.gd"):
    path = file.relative_to(ROOT).as_posix()
    if path.startswith(SKIPPED) or path == "scripts/load_order.gd":
        continue
    scripts[path] = re.sub(r"^\s*#.*", "", file.read_text(encoding="utf-8"), flags=re.M)
    if found := re.search(r"^class_name (\w+)", scripts[path], re.M):
        classes[found.group(1)] = path


def named_by(path: str) -> list[str]:
    if path not in scripts:
        file = ROOT / path
        return re.findall(r'path="res://([^"]+)"', file.read_text(encoding="utf-8")) if path.endswith((".tscn", ".tres")) and file.exists() else []
    plain = re.sub(r'"[^"\n]*"', '""', scripts[path])
    words = {classes[word] for word in re.findall(r"\b[A-Z]\w+\b", plain) if word in classes}
    return sorted((words | set(re.findall(r'preload\("res://([^"]+)"', scripts[path]))) - {path})


def in_order(roots: list[str]) -> list[list[str]]:
    """Groups of files that need each other, every group after those it needs (Tarjan)."""
    number: dict[str, int] = {}
    low: dict[str, int] = {}
    stack: list[str] = []
    groups: list[list[str]] = []

    def visit(path: str) -> None:
        number[path] = low[path] = len(number)
        stack.append(path)
        for other in named_by(path):
            if other not in number:
                visit(other)
                low[path] = min(low[path], low[other])
            elif other in stack:
                low[path] = min(low[path], number[other])
        if low[path] == number[path]:
            at = stack.index(path)
            groups.append(stack[at:])
            del stack[at:]

    for root in roots:
        if root not in number:
            visit(root)
    return groups


def listed(name: str, roots: list[str]) -> str:
    lines = []
    for group in in_order(roots):
        group = [path for path in group if path in scripts]
        # The first one brings the others of its group along.
        costs = [BASE + len(scripts[path].splitlines()) for path in group]
        for i, path in enumerate(group):
            lines.append(f'\t"res://{path}": {sum(costs) if i == 0 else 1},\n')
    return f"const {name}: Dictionary[String, int] = {{\n{''.join(lines)}}}\n"


def main() -> None:
    sys.setrecursionlimit(5000)
    figures = []
    for file in sorted((ROOT / "characters").glob("*.tres")):
        figures += re.findall(r'model_path = "res://([^"]+)"', file.read_text(encoding="utf-8"))
    OUT.write_text(HEAD + listed("ARENA", ["scenes/main.tscn", *figures]) + "\n" + listed("HORROR", ["horror/horror.tscn"]), encoding="utf-8", newline="\n")
    print(f"{OUT.name}: {OUT.read_text(encoding='utf-8').count('res://')} entries")


if __name__ == "__main__":
    main()
