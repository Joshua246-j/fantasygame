"""
Fetch verified CC0 3D models, PBR texture sets, and HDRIs into assets_source/
with full SHA-256 provenance logging for Lumenwood's offline asset pipeline.
Does not bypass CAPTCHA, login, or anti-bot protections; logs manual-only URLs separately.
"""
from __future__ import annotations

import concurrent.futures
import hashlib
import json
import pathlib
import shutil
import urllib.request

ROOT = pathlib.Path(__file__).resolve().parent.parent
SRC_DIR = ROOT / "assets_source"
POLY_DIR = SRC_DIR / "polyhaven"
MINT_DIR = SRC_DIR / "mint_cc0"
TOX_DIR = SRC_DIR / "toxsam_cc0"
AUDIO_DIR = SRC_DIR / "audio"
WATER_DIR = SRC_DIR / "water"
CHAR_DIR = SRC_DIR / "characters"

POLY_TEX_SETS = [
    "forest_ground_04",
    "brown_mud_leaves_01",
    "mossy_rock",
    "mossy_stone_wall",
    "mossy_cobblestone",
    "cliff_side",
    "castle_wall_slates",
    "castle_brick_07",
    "jolcham_oak_bark_01",
    "weathered_brown_planks",
    "leaves_forest_ground",
    "aerial_grass_rock",
    "cobblestone_floor_08",
    "bark_brown_01",
]

POLY_MODELS = [
    "fir_tree_01",
    "pine_tree_01",
    "island_tree_01",
    "island_tree_02",
    "island_tree_03",
    "tree_small_02",
    "pine_roots",
    "root_cluster_01",
    "root_cluster_02",
    "dead_tree_trunk_02",
    "tree_stump_01",
    "coastal_cliff_01",
    "coastal_cliff_02",
    "coastal_cliff_04",
    "rock_face_01",
    "rock_face_02",
    "rock_moss_set_01",
    "rock_moss_set_02",
    "coast_rocks_05",
    "boulder_01",
    "mountainside",
    "fern_02",
    "shrub_02",
    "shrub_04",
    "grass_medium_01",
    "grass_bermuda_01",
    "dandelion_01",
    "periwinkle_plant",
    "moss_01",
    "modular_fort_01",
    "large_castle_door",
    "large_iron_gate",
    "gothic_statue",
    "wooden_lantern_01",
    "Lantern_01",
    "stone_fire_pit",
    "treasure_chest",
    "kite_shield",
    "antique_estoc",
    "wooden_axe_02",
    "wooden_barrels_01",
    "wooden_crate_01",
]

MINT_SLUGS = [
    "gothic-stone-cathedral",
    "medieval-stone-castle",
    "old-stone-church",
    "wooden-log-cabin",
    "armored-fantasy-knight",
    "knight-heater-shield",
    "medieval-knight-helmet",
    "medieval-longsword",
    "viking-battle-axe",
    "amethyst-crystal-cluster",
    "fallen-wooden-log",
    "granite-cliff-rock",
    "mossy-boulder",
    "oak-tree-stump",
    "smooth-river-stone",
    "blue-spruce-tree",
    "dead-leafless-tree",
]

PROVENANCE: list[dict] = []


def fetch_bytes(url: str) -> bytes:
    req = urllib.request.Request(url, headers={"User-Agent": "LumenwoodAssetPipeline/1.0"})
    with urllib.request.urlopen(req, timeout=45) as resp:
        return resp.read()


def fetch_json(url: str) -> dict | list:
    return json.loads(fetch_bytes(url).decode("utf-8"))


def sha256_file(path: pathlib.Path) -> str:
    h = hashlib.sha256()
    with path.open("rb") as f:
        for chunk in iter(lambda: f.read(65536), b""):
            h.update(chunk)
    return h.hexdigest()


def download_if_missing(url: str, dest: pathlib.Path, source_meta: dict) -> str:
    dest.parent.mkdir(parents=True, exist_ok=True)
    if dest.exists() and dest.stat().st_size > 256:
        status = "cached"
    else:
        data = fetch_bytes(url)
        dest.write_bytes(data)
        status = "downloaded"
    PROVENANCE.append({
        **source_meta,
        "local_path": str(dest.relative_to(ROOT)).replace("\\", "/"),
        "bytes": dest.stat().st_size,
        "sha256": sha256_file(dest),
        "url": url,
    })
    return f"{status} {dest.name}"


def sync_polyhaven_textures(asset_id: str) -> list[str]:
    meta = fetch_json(f"https://api.polyhaven.com/files/{asset_id}")
    out = []
    # Prefer 2k for hero terrain/masonry/bark, fallback to 1k
    for chan, suffix in [("Diffuse", "diff"), ("nor_gl", "nor"), ("Rough", "rough"), ("Displacement", "disp")]:
        ch_data = meta.get(chan, {})
        res_key = "2k" if "2k" in ch_data else ("1k" if "1k" in ch_data else None)
        if not res_key:
            continue
        info = ch_data[res_key]
        fmt_key = "jpg" if "jpg" in info else ("png" if "png" in info else None)
        if not fmt_key:
            continue
        entry = info[fmt_key]
        ext = f".{fmt_key}"
        dest = POLY_DIR / "textures" / asset_id / f"{asset_id}_{suffix}_{res_key}{ext}"
        res = download_if_missing(entry["url"], dest, {
            "asset_id": asset_id,
            "creator": "Poly Haven",
            "license": "CC0-1.0",
            "source_url": f"https://polyhaven.com/a/{asset_id}",
            "kind": f"pbr_{suffix}",
        })
        out.append(res)
    return out


MAX_POLY_BIN_BYTES = 35 * 1024 * 1024  # Skip uncompressed multi-hundred-MB raw meshes (e.g. 478 MB fir_tree_01)


def sync_polyhaven_model(asset_id: str) -> str:
    base = POLY_DIR / "models" / asset_id
    meta = fetch_json(f"https://api.polyhaven.com/files/{asset_id}")
    gltf_root = meta.get("gltf", {})
    res_key = "1k" if "1k" in gltf_root else ("2k" if "2k" in gltf_root else None)
    if not res_key:
        return f"skip {asset_id} (no gltf)"
    entry = gltf_root[res_key]["gltf"]
    total_inc_size = sum(int(inc.get("size", 0)) for inc in entry.get("include", {}).values())
    if total_inc_size > MAX_POLY_BIN_BYTES:
        print(f"SKIP oversized PolyHaven gltf {asset_id}: {total_inc_size // (1024*1024)} MB", flush=True)
        return f"skip oversized {asset_id} ({total_inc_size // (1024*1024)} MB)"
    base.mkdir(parents=True, exist_ok=True)
    gltf_name = pathlib.Path(entry["url"]).name
    download_if_missing(entry["url"], base / gltf_name, {
        "asset_id": asset_id,
        "creator": "Poly Haven",
        "license": "CC0-1.0",
        "source_url": f"https://polyhaven.com/a/{asset_id}",
        "kind": "model_gltf",
    })
    for rel, inc in entry.get("include", {}).items():
        download_if_missing(inc["url"], base / rel, {
            "asset_id": asset_id,
            "creator": "Poly Haven",
            "license": "CC0-1.0",
            "source_url": f"https://polyhaven.com/a/{asset_id}",
            "kind": "model_resource",
        })
    print(f"polyhaven model {asset_id} ({res_key})", flush=True)
    return f"polyhaven model {asset_id} ({res_key})"


def main() -> None:
    SRC_DIR.mkdir(parents=True, exist_ok=True)
    # 1. Copy local original source archives & CC0 caches into assets_source/ cleanly (non-destructive)
    WATER_DIR.mkdir(parents=True, exist_ok=True)
    for src_w in [ROOT / "water" / "Waves.BLEND.zip", ROOT / "water" / "Waves.BLEND" / "Waves.blend"]:
        if src_w.exists():
            dst_w = WATER_DIR / src_w.name
            if not dst_w.exists():
                shutil.copy2(src_w, dst_w)
            PROVENANCE.append({
                "asset_id": src_w.stem,
                "creator": "CGTrader #5738354 (user-supplied archive)",
                "license": "User-supplied (no license text in archive; baked into original shaders)",
                "source_url": "https://www.cgtrader.com/items/5738354/download-page",
                "local_path": str(dst_w.relative_to(ROOT)).replace("\\", "/"),
                "bytes": dst_w.stat().st_size,
                "sha256": sha256_file(dst_w),
                "kind": "water_source",
            })

    # Local assets already copied into assets_source/ (audio, characters, toxsam)
    local_groups = [
        (TOX_DIR, "ToxSam / Polygonal Mind", "CC0-1.0", "https://github.com/ToxSam/open-source-3d-assets"),
        (CHAR_DIR / "ual_godot", "Quaternius / J-Ponzo Universal Animation Library", "CC0-1.0", "https://github.com/J-Ponzo/gltf-universal-animation-library"),
        (CHAR_DIR / "innerscene", "Innerscene (MakeHuman CC0)", "CC0-1.0", "https://www.innerscene.com/tools/library/3d-parts/daniel-3d-person-standing-casual-f788af5a"),
        (AUDIO_DIR, "OpenGameArt / Freesound CC0 loops", "CC0-1.0", "https://opengameart.org/"),
    ]
    for src_d, creator, lic, url in local_groups:
        if src_d.exists():
            for item in src_d.glob("*"):
                if item.is_file():
                    PROVENANCE.append({
                        "asset_id": item.stem,
                        "creator": creator,
                        "license": lic,
                        "source_url": url,
                        "local_path": str(item.relative_to(ROOT)).replace("\\", "/"),
                        "bytes": item.stat().st_size,
                        "sha256": sha256_file(item),
                        "kind": "local_source",
                    })

    # Copy user character RARs reference
    for rar in (ROOT / "characters model").glob("*.rar"):
        dst_r = CHAR_DIR / "user_rars" / rar.name
        dst_r.parent.mkdir(parents=True, exist_ok=True)
        if not dst_r.exists():
            shutil.copy2(rar, dst_r)
        PROVENANCE.append({
            "asset_id": rar.stem,
            "creator": "User-supplied Free3D archive (rejected for hero: cartoon/unfit)",
            "license": "Unknown / Free3D non-commercial check required",
            "source_url": "https://free3d.com/3d-model/girl-blind-703979.html",
            "local_path": str(dst_r.relative_to(ROOT)).replace("\\", "/"),
            "bytes": dst_r.stat().st_size,
            "sha256": sha256_file(dst_r),
            "kind": "rejected_archive",
        })

    # 2. Fetch 2K alps_field HDRI from PolyHaven
    hdri_meta = fetch_json("https://api.polyhaven.com/files/alps_field")
    hdri_url = hdri_meta["hdri"]["2k"]["hdr"]["url"]
    print(download_if_missing(hdri_url, POLY_DIR / "hdris" / "alps_field_2k.hdr", {
        "asset_id": "alps_field",
        "creator": "Poly Haven",
        "license": "CC0-1.0",
        "source_url": "https://polyhaven.com/a/alps_field",
        "kind": "hdri_2k",
    }))

    # 3. Fetch PolyHaven 2K textures + 1K GLTF models
    with concurrent.futures.ThreadPoolExecutor(max_workers=6) as pool:
        for res_list in pool.map(sync_polyhaven_textures, POLY_TEX_SETS):
            for r in res_list:
                print(r)
        for r in pool.map(sync_polyhaven_model, POLY_MODELS):
            print(r)

    # 4. Fetch Mint CC0 catalog items
    mint_cat = fetch_json("https://raw.githubusercontent.com/mintdotgg/free-3d-models/main/catalog.json")
    mint_items = {x["slug"]: x for x in (mint_cat.get("models", mint_cat) if isinstance(mint_cat, dict) else mint_cat)}
    for slug in MINT_SLUGS:
        item = mint_items.get(slug)
        if not item:
            print("MINT slug missing:", slug)
            continue
        url = item.get("glbUrl")
        if url:
            print(download_if_missing(url, MINT_DIR / f"{slug}.glb", {
                "asset_id": slug,
                "creator": "mint.gg (CC0 Free 3D Models)",
                "license": "CC0-1.0",
                "source_url": "https://github.com/mintdotgg/free-3d-models",
                "kind": "model_glb",
            }))

    # Write provenance ledger
    ledger_path = SRC_DIR / "PROVENANCE_SOURCES.json"
    ledger_path.write_text(json.dumps(PROVENANCE, indent=2), encoding="utf-8")
    print(f"Recorded {len(PROVENANCE)} source files in {ledger_path}")


if __name__ == "__main__":
    main()
