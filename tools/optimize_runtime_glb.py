"""Resize embedded runtime textures while preserving GLB meshes, skins and clips.

The original licensed GLBs are copied to assets_work/runtime_glb_original. Repeated
runs always read that backup, so output quality cannot degrade cumulatively.
"""

from __future__ import annotations

import io
import json
import pathlib
import shutil
import struct

from PIL import Image


ROOT = pathlib.Path(__file__).resolve().parents[1]
BACKUP = ROOT / "assets_work/runtime_glb_original"
TARGETS = {
    "characters/TrailKnight.glb": 768,
    "characters/HeroAdventurer.glb": 512,
    "nature/tree_oak_ancient.glb": 512,
    "nature/tree_oak_golden.glb": 512,
    "nature/tree_pine_tall.glb": 512,
    "nature/tree_pine_medium.glb": 512,
    "nature/tree_willow_moss.glb": 512,
    "nature/tree_willow_01.glb": 512,
    "nature/tree_willow_02.glb": 512,
}


def aligned(data: bytes | bytearray, fill: bytes) -> bytes:
    return bytes(data) + fill * ((-len(data)) % 4)


def optimize(relative: str, max_dimension: int) -> None:
    path = ROOT / "game/assets" / relative
    source = BACKUP / relative
    source.parent.mkdir(parents=True, exist_ok=True)
    if not source.exists():
        shutil.copy2(path, source)
    original = source.read_bytes()
    if original[:4] != b"glTF":
        raise ValueError(f"Invalid GLB: {source}")
    json_len = struct.unpack_from("<I", original, 12)[0]
    data = json.loads(original[20 : 20 + json_len])
    bin_chunk = 20 + json_len
    bin_len = struct.unpack_from("<I", original, bin_chunk)[0]
    old_bin = original[bin_chunk + 8 : bin_chunk + 8 + bin_len]
    images_by_view = {image["bufferView"]: image for image in data.get("images", []) if "bufferView" in image}
    new_bin = bytearray()
    resized = 0
    for index, view in enumerate(data.get("bufferViews", [])):
        start = view.get("byteOffset", 0)
        payload = old_bin[start : start + view["byteLength"]]
        image_json = images_by_view.get(index)
        if image_json is not None:
            im = Image.open(io.BytesIO(payload))
            if max(im.size) > max_dimension:
                im.thumbnail((max_dimension, max_dimension), Image.Resampling.LANCZOS)
                resized += 1
            stream = io.BytesIO()
            if im.mode in ("RGBA", "LA") and im.getchannel("A").getextrema()[0] < 255:
                im.save(stream, format="PNG", optimize=True)
                image_json["mimeType"] = "image/png"
            else:
                im.convert("RGB").save(stream, format="JPEG", quality=88, subsampling=0)
                image_json["mimeType"] = "image/jpeg"
            payload = stream.getvalue()
        new_bin.extend(b"\x00" * ((-len(new_bin)) % 4))
        view["byteOffset"] = len(new_bin)
        view["byteLength"] = len(payload)
        new_bin.extend(payload)
    new_bin = bytearray(aligned(new_bin, b"\x00"))
    data["buffers"][0]["byteLength"] = len(new_bin)
    json_bytes = aligned(json.dumps(data, separators=(",", ":")).encode(), b" ")
    file_length = 12 + 8 + len(json_bytes) + 8 + len(new_bin)
    with path.open("wb") as output:
        output.write(struct.pack("<4sII", b"glTF", 2, file_length))
        output.write(struct.pack("<I4s", len(json_bytes), b"JSON"))
        output.write(json_bytes)
        output.write(struct.pack("<I4s", len(new_bin), b"BIN\x00"))
        output.write(new_bin)
    print(relative, f"{len(original) / 1048576:.2f} -> {file_length / 1048576:.2f} MiB", f"{resized} images resized")


if __name__ == "__main__":
    for asset, dimension in TARGETS.items():
        optimize(asset, dimension)
