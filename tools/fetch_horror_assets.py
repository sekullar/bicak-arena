"""Downloads the CC0 textures (ambientCG) and props (Poly Haven) of the horror map.

    python tools/fetch_horror_assets.py DOWNLOAD_CACHE
"""
import io
import json
import os
import sys
import urllib.request
import zipfile

ROOT = os.path.join(os.path.dirname(__file__), "..", "horror")
TEXTURES = {"wall": "PaintedPlaster017", "tile": "Tiles107", "floor": "Concrete034",
            "ceiling": "Concrete036", "rust": "Rust009",
            "brick": "Bricks105", "wood": "WoodFloor041"}
PROPS = ["old_bed_frame", "wheelchair_01", "medical_box", "industrial_storage_cart", "painted_wooden_chair_01",
         "metal_stool_01", "cardboard_box_01", "vintage_cabinet_01", "barrel_03", "metal_office_desk", "wooden_bookshelf_worn", "painted_wooden_cabinet",
         "wooden_table_02", "hanging_industrial_lamp", "utility_box_01", "plastic_crate_01",
         "old_military_crate", "bleach_bottle", "drawer_cabinet"]


def get(url):
    request = urllib.request.Request(url, headers={"User-Agent": "asset-fetch/1.0"})
    with urllib.request.urlopen(request, timeout=120) as response:
        return response.read()


def save(path, data):
    os.makedirs(os.path.dirname(path), exist_ok=True)
    with open(path, "wb") as file:
        file.write(data)


def textures():
    for name, asset in TEXTURES.items():
        archive = zipfile.ZipFile(io.BytesIO(get("https://ambientcg.com/get?file=%s_1K-JPG.zip" % asset)))
        for suffix, kind in [("Color", "colour"), ("NormalGL", "normal"), ("Roughness", "rough")]:
            save(os.path.join(ROOT, "textures", "%s_%s.jpg" % (name, kind)),
                 archive.read("%s_1K-JPG_%s.jpg" % (asset, suffix)))
        print("texture", name, asset)


def props():
    for asset in PROPS:
        files = json.loads(get("https://api.polyhaven.com/files/" + asset))
        entry = files["gltf"]["1k"]["gltf"]
        folder = os.path.join(ROOT, "props", asset)
        save(os.path.join(folder, asset + ".gltf"), get(entry["url"]))
        total = 0
        for path, info in entry["include"].items():
            data = get(info["url"])
            total += len(data)
            save(os.path.join(folder, *path.split("/")), data)
        print("prop", asset, total // 1024, "KB")


textures()
props()
with open(os.path.join(ROOT, "textures", "CREDITS.md"), "w", encoding="utf-8") as file:
    file.write("All CC0.\n\nTextures from ambientCG: %s.\nProps from Poly Haven: %s.\n"
               % (", ".join(TEXTURES.values()), ", ".join(PROPS)))
    file.write("Music arranged from VSCO 2 Community Edition samples (CC0).\n")
