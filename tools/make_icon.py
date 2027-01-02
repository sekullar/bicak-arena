"""Draws the icon of the game as SVG and packs the finished pictures. Run: python tools/make_icon.py
Godot turns the drawings into pictures (tools/make_icon.gd); needs Pillow. Writes icon.png, icon.ico, icon.icns and
the knife of the loading screen into art/icon."""
import os
import subprocess
from pathlib import Path

from PIL import Image

ROOT = Path(__file__).resolve().parent.parent
OUT = ROOT / "art/icon"
ENGINE = os.environ.get("GODOT") or str(next(Path(os.environ["LOCALAPPDATA"], "Microsoft/WinGet/Packages").glob("GodotEngine*/Godot_v*_console.exe")))
SIZES = (16, 20, 24, 32, 40, 48, 64, 128, 256)
# Up to this size the fine lines only make the picture muddy.
SMALL = 32

# A knife standing on its handle, 1000 high, the edge on the right.
BLADE = "M -58 110 L -58 -250 C -56 -340 -30 -420 26 -500 C 62 -410 74 -330 74 -240 L 74 110 Z"
BEVEL = "M 14 110 L 14 -250 C 15 -345 20 -420 26 -500 C 62 -410 74 -330 74 -240 L 74 110 Z"


def knife(fine: bool) -> str:
    parts = []
    if fine:
        # Dark seam that lifts the knife off the red.
        parts.append(f'<g stroke="#07080b" stroke-width="46" stroke-linejoin="round" fill="#07080b"><path d="{BLADE}"/>'
                     '<path d="M -128 96 L 128 96 L 116 156 L -116 156 Z"/><path d="M -46 150 L 46 150 L 52 420 L -52 420 Z"/><path d="M -66 416 L 66 416 L 50 486 L -50 486 Z"/></g>')
    parts.append(f'<path d="{BLADE}" fill="url(#back)"/><path d="{BEVEL}" fill="url(#edge)"/>')
    if fine:
        parts.append('<path d="M -34 70 L -34 -240 C -33 -290 -24 -330 -12 -366 L -12 70 Z" fill="#5b616d"/>'
                     '<path d="M -34 70 L -34 -240 C -33 -290 -24 -330 -12 -366 L -17 -240 L -17 70 Z" fill="#3c414c"/>')
    # Handle, guard, pommel.
    wide = 46 if fine else 62
    parts.append(f'<path d="M -{wide} 150 L {wide} 150 L {wide + 6} 420 L -{wide + 6} 420 Z" fill="url(#grip)"/>')
    if fine:
        for i in range(5):
            y = 186 + i * 46
            parts.append(f'<path d="M -{47 + i} {y + 20} L {47 + i} {y - 12} L {47 + i} {y + 4} L -{47 + i} {y + 36} Z" fill="#0c0d12"/>')
    parts.append('<path d="M -128 96 L 128 96 L 116 156 L -116 156 Z" fill="url(#gold)"/>')
    parts.append('<path d="M -66 416 L 66 416 L 50 486 L -50 486 Z" fill="url(#gold)"/>')
    return "".join(parts)


def icon(fine: bool, mac: bool = False) -> str:
    # Small ones need a thicker knife.
    size = "0.96" if fine else "1.3 1.04"
    # A Mac icon keeps a margin around its sheet.
    frame = '<rect x="100" y="100" width="824" height="824" rx="186"/>' if mac else '<rect x="0" y="0" width="1024" height="1024" rx="170"/>'
    fit = "translate(100 100) scale(0.8047)" if mac else ""
    cut = strip(-190, 210, "url(#red)") + strip(-232, -190, "#f0212b") + (strip(-276, -256, "#8c1720") if fine else "")
    return drawing(f'''<clipPath id="frame">{frame}</clipPath>
<g clip-path="url(#frame)"><g transform="{fit}"><rect x="-20" y="-20" width="1064" height="1064" fill="url(#sheet)"/>{cut}
<g transform="translate(512 518) rotate(-38) scale({size})">{knife(fine)}</g></g></g>''', fine)


def strip(left: int, right: int, colour: str) -> str:
    """Leaning like the cut in the menu, only more."""
    return f'<path d="M {872 + left} -40 L {872 + right} -40 L {152 + right} 1064 L {152 + left} 1064 Z" fill="{colour}"/>'


def drawing(content: str, fine: bool) -> str:
    return f'''<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 1024 1024" width="1024" height="1024">
<defs>
<linearGradient id="sheet" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#1a1d26"/><stop offset="1" stop-color="#0b0c11"/></linearGradient>
<linearGradient id="red" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#b3151f"/><stop offset="1" stop-color="#5c0a11"/></linearGradient>
<linearGradient id="back" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#aab1bd"/><stop offset="1" stop-color="#7d8491"/></linearGradient>
<linearGradient id="edge" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#ffffff"/><stop offset="1" stop-color="#d9dde4"/></linearGradient>
<linearGradient id="grip" x1="0" y1="0" x2="1" y2="0"><stop offset="0" stop-color="{'#3a3e4a' if fine else '#6a707e'}"/><stop offset="1" stop-color="{'#1d2028' if fine else '#565b68'}"/></linearGradient>
<linearGradient id="gold" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#ffd566"/><stop offset="1" stop-color="#d9951c"/></linearGradient>
</defs>
{content}
</svg>'''


def main() -> None:
    """The drawings and single sizes lie in build/icon; only what the game needs goes into art/icon."""
    work = ROOT / "build/icon"
    work.mkdir(parents=True, exist_ok=True)
    (ROOT / "build/.gdignore").touch()
    OUT.mkdir(exist_ok=True)
    alone = f'<g transform="translate(512 512) rotate(-38) scale(1.0)">{knife(True)}</g>'
    drawings = {"fine": icon(True), "small": icon(False), "mac": icon(True, True), "knife": drawing(alone, True)}
    for name, text in drawings.items():
        (work / f"{name}.svg").write_text(text, encoding="utf-8")
    wanted = [("fine" if size > SMALL else "small", size) for size in SIZES] + [("mac", 1024), ("knife", 1024)]
    subprocess.run([ENGINE, "--headless", "--path", str(ROOT), "--script", "res://tools/make_icon.gd", "--",
                    *(f"{work.as_posix()}/{name}.svg={size}" for name, size in wanted)], check=True, stdout=subprocess.DEVNULL)
    pictures = [Image.open(work / f"{name}_{size}.png") for name, size in wanted]
    *windows, mac, blade = pictures
    windows[-1].save(OUT / "icon.png", optimize=True)
    windows[-1].save(OUT / "icon.ico", sizes=[(size, size) for size in SIZES], append_images=windows[:-1])
    mac.save(OUT / "icon.icns")
    blade.save(OUT / "knife.png", optimize=True)
    for file in sorted(OUT.glob("*.*")):
        print(f"{file.name}: {file.stat().st_size / 1000:.0f} kB")


if __name__ == "__main__":
    main()
