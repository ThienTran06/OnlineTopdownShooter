"""Cut Enter the Gungeon Sprite assets out of an AssetRipper JSON export.

Input is the "Export Primary Content" style folder that contains:
  Sprite/*.json        one file per Unity Sprite (m_Name, m_RD.m_Texture, m_RD.m_TextureRect)
  SpriteAtlas/*.json   sprite atlases (m_Name, m_RenderDataMap -> texture PathID)
  Texture2D/*.png      exported textures (atlas pages are sactx-*-<AtlasName>-*.png)

Usage:
  python -I tools/etg/slice_sprites.py --extract "<...>/Assets" --out "<output dir>" [--manifest manifest.json]
"""

import argparse
import collections
import io
import json
import math
import os
import re
import sys

from PIL import Image


def load_json(path):
    with io.open(path, encoding="utf-8") as handle:
        return json.load(handle)


def atlas_texture_map(assets):
    """(collection, pathID) -> PNG path for every SpriteAtlas render texture."""
    atlases = {}
    for name in os.listdir(os.path.join(assets, "SpriteAtlas")):
        if not name.endswith(".json"):
            continue
        data = load_json(os.path.join(assets, "SpriteAtlas", name))
        atlas = data.get("m_Name") or os.path.splitext(name)[0]
        refs = collections.Counter()
        for entry in data.get("m_RenderDataMap", []):
            tex = (entry.get("Value") or {}).get("m_Texture") or {}
            refs[(tex.get("m_Collection"), tex.get("m_PathID"))] += 1
        atlases[atlas] = refs
    mapping = {}
    textures = os.listdir(os.path.join(assets, "Texture2D"))
    for atlas, refs in atlases.items():
        pages = [f for f in textures if f.lower().startswith("sactx") and ("-%s-" % atlas) in f]
        if len(pages) != 1:
            print("WARN atlas %r: %d matching sactx pages" % (atlas, len(pages)), file=sys.stderr)
            continue
        for ref in refs:
            mapping[ref] = pages[0]
    return mapping


def rect_pixels(rd, image_size):
    """Unity m_TextureRect (bottom-left origin, float) -> PIL box (left, top, right, bottom)."""
    rect = rd.get("m_TextureRect") or {}
    x, y = float(rect.get("m_X", 0)), float(rect.get("m_Y", 0))
    w, h = float(rect.get("m_Width", 0)), float(rect.get("m_Height", 0))
    left, top_unity = int(math.floor(x + 0.5)), int(math.floor(y + 0.5))
    width, height = int(math.floor(w + 0.5)), int(math.floor(h + 0.5))
    height_px = image_size[1]
    return (left, height_px - (top_unity + height), left + width, height_px - top_unity)


def safe_name(text):
    return re.sub(r'[<>:"/\\|?*]', "_", text).strip() or "sprite"


def slice_all(assets, out_dir):
    os.makedirs(out_dir, exist_ok=True)
    atlases = atlas_texture_map(assets)
    sprite_dir = os.path.join(assets, "Sprite")
    manifest = []
    errors = []
    cache = {}
    for filename in sorted(os.listdir(sprite_dir)):
        if not filename.endswith(".json"):
            continue
        data = load_json(os.path.join(sprite_dir, filename))
        rd = data.get("m_RD") or {}
        texture_ref = rd.get("m_Texture") or {}
        tex_file = atlases.get((texture_ref.get("m_Collection"), texture_ref.get("m_PathID")))
        if tex_file is None:
            candidate = (data.get("m_Name") or "") + ".png"
            if os.path.exists(os.path.join(assets, "Texture2D", candidate)):
                tex_file = candidate
        if tex_file is None:
            errors.append((filename, "texture not found"))
            continue
        if tex_file not in cache:
            cache[tex_file] = Image.open(os.path.join(assets, "Texture2D", tex_file)).convert("RGBA")
        image = cache[tex_file]
        box = rect_pixels(rd, image.size)
        left, top, right, bottom = box
        if left < 0 or top < 0 or right > image.width or bottom > image.height or right <= left or bottom <= top:
            errors.append((filename, "rect %s outside %s" % (box, image.size)))
            continue
        cut = image.crop(box)
        out_name = safe_name(os.path.splitext(filename)[0]) + ".png"
        cut.save(os.path.join(out_dir, out_name))
        pivot = data.get("m_Pivot") or {}
        offset = rd.get("m_AtlasRectOffset") or {}
        manifest.append({
            "name": data.get("m_Name") or os.path.splitext(filename)[0],
            "file": out_name,
            "texture": tex_file,
            "rect": [left, image.height - bottom, right - left, bottom - top],
            "pivot": [round(float(pivot.get("m_X", 0.5)), 4), round(float(pivot.get("m_Y", 0.5)), 4)],
            "atlas_offset": [offset.get("m_X", 0), offset.get("m_Y", 0)],
            "pixels_to_units": data.get("m_PixelsToUnits"),
        })
    return manifest, errors


def main():
    parser = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    parser.add_argument("--extract", required=True, help="AssetRipper Assets folder with Sprite/, SpriteAtlas/, Texture2D/")
    parser.add_argument("--out", required=True, help="folder for cut PNG files")
    parser.add_argument("--manifest", default=None, help="optional manifest JSON path (default: <out>/manifest.json)")
    args = parser.parse_args()
    manifest, errors = slice_all(os.path.abspath(args.extract), os.path.abspath(args.out))
    manifest_path = os.path.abspath(args.manifest) if args.manifest else os.path.join(os.path.abspath(args.out), "manifest.json")
    with io.open(manifest_path, "w", encoding="utf-8", newline="\n") as handle:
        json.dump(manifest, handle, ensure_ascii=False, indent=1)
    print("sliced %d sprites, %d errors -> %s" % (len(manifest), len(errors), args.out))
    for filename, reason in errors[:20]:
        print("  ERROR %s: %s" % (filename, reason))


if __name__ == "__main__":
    main()
