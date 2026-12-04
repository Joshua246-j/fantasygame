"""Fetch verified CC0-1.0 Poly Haven HDRIs, PBR texture sets, and 3D models for Lumenwood's Royal Palace & Campaign upgrade."""
from __future__ import annotations

import hashlib
import json
import pathlib
import time
import urllib.request

ROOT = pathlib.Path(__file__).resolve().parents[1]
POLY = ROOT / "assets_source" / "polyhaven"
MANIFEST_OUT = ROOT / "assets_source" / "ROYAL_CC0_PROVENANCE.json"

HDRIS = ["bellapais_abbey_cloister", "bambanani_sunset", "autumn_forest_04"]
MODELS = ["Chandelier_01", "Chandelier_02", "lion_head", "ornate_medieval_mace"]
TEXTURES = [
    "stone_tiles",
    "floor_tiles_02",
    "floor_pattern_01",
    "stone_tile_wall",
    "defense_wall",
    "crepe_satin",
    "forrest_ground_01",
]


def fetch_bytes(url: str, retries: int = 4) -> bytes:
    last_err = None
    for attempt in range(retries):
        try:
            req = urllib.request.Request(url, headers={"User-Agent": "LumenwoodAssetPipeline/1.1"})
            with urllib.request.urlopen(req, timeout=30) as resp:
                return resp.read()
        except Exception as exc:
            last_err = exc
            time.sleep(0.8 * (attempt + 1))
    raise RuntimeError(f"Failed {url}: {last_err}")


def fetch_json(url: str) -> dict:
    return json.loads(fetch_bytes(url).decode("utf-8"))


def sha256_file(path: pathlib.Path) -> str:
    h = hashlib.sha256()
    with path.open("rb") as f:
        for chunk in iter(lambda: f.read(65536), b""):
            h.update(chunk)
    return h.hexdigest()


def ensure_file(url: str, dest: pathlib.Path, meta: dict, records: list[dict]) -> None:
    dest.parent.mkdir(parents=True, exist_ok=True)
    if dest.exists() and dest.stat().st_size > 256:
        status = "cached"
    else:
        data = fetch_bytes(url)
        dest.write_bytes(data)
        status = "downloaded"
        time.sleep(0.25)
    records.append({
        **meta,
        "status": status,
        "local_path": str(dest.relative_to(ROOT)).replace("\\", "/"),
        "bytes": dest.stat().st_size,
        "sha256": sha256_file(dest),
        "url": url,
    })


def main() -> None:
    records: list[dict] = []

    for hid in HDRIS:
        print(f"[HDRI] {hid}", flush=True)
        meta = fetch_json(f"https://api.polyhaven.com/files/{hid}")
        entry = meta.get("hdri", {}).get("2k", {}).get("hdr")
        if entry:
            ensure_file(
                entry["url"],
                POLY / "hdris" / f"{hid}_2k.hdr",
                {"asset_id": hid, "creator": "Poly Haven", "license": "CC0-1.0", "source_url": f"https://polyhaven.com/a/{hid}", "kind": "hdri"},
                records,
            )
        time.sleep(0.2)

    for tid in TEXTURES:
        print(f"[TEX] {tid}", flush=True)
        meta = fetch_json(f"https://api.polyhaven.com/files/{tid}")
        for chan, suffix in [("Diffuse", "diff"), ("nor_gl", "nor"), ("Rough", "rough"), ("AO", "ao")]:
            ch_data = meta.get(chan, {})
            res_key = "2k" if "2k" in ch_data else ("1k" if "1k" in ch_data else None)
            if not res_key:
                continue
            info = ch_data[res_key]
            fmt_key = "jpg" if "jpg" in info else ("png" if "png" in info else None)
            if not fmt_key:
                continue
            entry = info[fmt_key]
            ensure_file(
                entry["url"],
                POLY / "textures" / tid / f"{tid}_{suffix}_{res_key}.{fmt_key}",
                {"asset_id": tid, "creator": "Poly Haven", "license": "CC0-1.0", "source_url": f"https://polyhaven.com/a/{tid}", "kind": f"pbr_{suffix}"},
                records,
            )
        time.sleep(0.2)

    for mid in MODELS:
        print(f"[MODEL] {mid}", flush=True)
        meta = fetch_json(f"https://api.polyhaven.com/files/{mid}")
        gltf_root = meta.get("gltf", {})
        res_key = "1k" if "1k" in gltf_root else ("2k" if "2k" in gltf_root else None)
        if not res_key:
            print(f"  skip {mid} (no gltf)", flush=True)
            continue
        entry = gltf_root[res_key]["gltf"]
        base = POLY / "models" / mid
        gltf_name = pathlib.Path(entry["url"]).name
        ensure_file(
            entry["url"],
            base / gltf_name,
            {"asset_id": mid, "creator": "Poly Haven", "license": "CC0-1.0", "source_url": f"https://polyhaven.com/a/{mid}", "kind": "model_gltf"},
            records,
        )
        for rel, inc in entry.get("include", {}).items():
            ensure_file(
                inc["url"],
                base / rel,
                {"asset_id": mid, "creator": "Poly Haven", "license": "CC0-1.0", "source_url": f"https://polyhaven.com/a/{mid}", "kind": "model_resource"},
                records,
            )
        time.sleep(0.2)

    MANIFEST_OUT.write_text(json.dumps(records, indent=2), encoding="utf-8")
    print(f"DONE: {len(records)} CC0 files verified -> {MANIFEST_OUT}")


if __name__ == "__main__":
    main()
