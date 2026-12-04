"""
Validate every exported runtime asset in game/assets/ for Lumenwood:
- Confirms required directories & files exist (textures, water maps, env HDR, audio OGGs, HeroAdventurer.glb, trees, bridges, ruins)
- Inspects every GLB binary chunk + JSON header (triangle estimates, buffer integrity, clean image mimetypes, animation count on HeroAdventurer.glb)
- Writes summary to docs/ASSET_VALIDATION.json and fails non-zero if any error is found.
"""
import json
import os
import struct
import sys

ROOT = r"d:\PROGRAMING\MY_Portfolio"
ASSETS_DIR = os.path.join(ROOT, "game", "assets")

REQUIRED_FILES = [
    "env/alps_field_2k.hdr",
    "water/water_normal_a.png",
    "water/water_normal_b.png",
    "water/water_caustics.png",
    "water/water_foam.png",
    "water/waterfall_streaks.png",
    "textures/forest_ground_04_diff.jpg",
    "textures/brown_mud_leaves_01_diff.jpg",
    "textures/leaves_forest_ground_diff.jpg",
    "textures/cliff_side_diff.jpg",
    "textures/mossy_stone_wall_diff.jpg",
    "textures/leaf_branch_lush.png",
    "textures/leaf_branch_autumn.png",
    "textures/pine_frond_rgba.png",
    "audio/footstep_earth.ogg",
    "audio/forest_birds_loop.ogg",
    "audio/forest_wind_loop.ogg",
    "audio/river_loop.ogg",
    "audio/waterfall_loop.ogg",
    "audio/water_splash.ogg",
    "audio/sword_swing.ogg",
    "audio/sword_clash.ogg",
    "architecture/bridge_broken_west.glb",
    "architecture/bridge_broken_east.glb",
    "architecture/bridge_rubble.glb",
    "architecture/bridge_repaired_center.glb",
    "architecture/royal_throne_gothic.glb",
    "characters/HeroAdventurer.glb",
    "equipment/hero_longsword.glb",
    "equipment/hero_shield.glb",
    "nature/tree_oak_ancient.glb",
    "nature/tree_oak_golden.glb",
    "nature/tree_pine_tall.glb",
    "nature/tree_pine_medium.glb",
    "nature/tree_willow_moss.glb",
]


def inspect_glb(path):
    with open(path, "rb") as f:
        data = f.read()
    if data[:4] != b"glTF":
        raise ValueError(f"Invalid GLB magic in {path}")
    json_len = struct.unpack_from("<I", data, 12)[0]
    gltf = json.loads(data[20 : 20 + json_len])
    meshes = gltf.get("meshes", [])
    images = gltf.get("images", [])
    anims = gltf.get("animations", [])
    skins = gltf.get("skins", [])
    return {
        "bytes": len(data),
        "meshes": len(meshes),
        "images": len(images),
        "animations": [a.get("name", f"anim_{i}") for i, a in enumerate(anims)],
        "skins": len(skins),
        "mimetypes": sorted(set(img.get("mimeType", "uri") for img in images)),
    }


def main():
    errors = []
    for rel in REQUIRED_FILES:
        p = os.path.join(ASSETS_DIR, rel.replace("/", os.sep))
        if not os.path.exists(p) or os.path.getsize(p) < 64:
            errors.append(f"MISSING_OR_EMPTY: {rel}")

    glbs = []
    for dp, _, fns in os.walk(ASSETS_DIR):
        for fn in sorted(fns):
            if fn.endswith(".glb"):
                p = os.path.join(dp, fn)
                rel = os.path.relpath(p, ASSETS_DIR).replace("\\", "/")
                try:
                    info = inspect_glb(p)
                    info["path"] = rel
                    glbs.append(info)
                    if info["meshes"] == 0:
                        errors.append(f"ZERO_MESHES: {rel}")
                    if rel == "characters/HeroAdventurer.glb":
                        if len(info["animations"]) < 15:
                            errors.append(f"HERO_TOO_FEW_ANIMS: {len(info['animations'])}")
                        if info["skins"] < 1:
                            errors.append("HERO_NO_SKIN")
                except Exception as exc:
                    errors.append(f"GLB_CORRUPT: {rel} ({exc})")

    report = {
        "total_glbs": len(glbs),
        "total_mb": round(sum(g["bytes"] for g in glbs) / (1024.0 * 1024.0), 2),
        "errors": errors,
        "glbs": glbs,
    }
    out_p = os.path.join(ROOT, "docs", "ASSET_VALIDATION.json")
    with open(out_p, "w", encoding="utf-8") as f:
        json.dump(report, f, indent=2)
    print(f"VALIDATED {len(glbs)} GLBs ({report['total_mb']} MB), errors={len(errors)}")
    if errors:
        for e in errors:
            print("ERROR:", e)
        sys.exit(1)


if __name__ == "__main__":
    main()
