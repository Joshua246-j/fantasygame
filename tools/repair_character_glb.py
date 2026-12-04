"""Repack Blender glTF image payloads for Godot's stricter PNG/JPEG decoders.

Run once after build_characters_v2.py. The untouched outputs are kept in
assets_work/characters_v2_raw before replacing runtime GLBs.
"""

from __future__ import annotations

import io
import json
import pathlib
import shutil
import struct

from PIL import Image


ROOT = pathlib.Path(__file__).resolve().parents[1]
RAW = ROOT / "assets_work" / "characters_v2_raw"
FILES = [
    ROOT / "game/assets/characters/HeroKnight.glb",
    ROOT / "game/assets/characters/RoyalGuard.glb",
    ROOT / "game/assets/characters/Princess.glb",
    ROOT / "game/assets/equipment/knight_longsword.glb",
    ROOT / "game/assets/equipment/knight_heater_shield.glb",
]


def pad4(data: bytes, fill: bytes) -> bytes:
    return data + fill * ((-len(data)) % 4)


def repair(path: pathlib.Path) -> None:
    RAW.mkdir(parents=True, exist_ok=True)
    backup = RAW / path.name
    if not backup.exists():
        shutil.copy2(path, backup)
    data = backup.read_bytes()
    json_len = struct.unpack_from("<I", data, 12)[0]
    scene = json.loads(data[20 : 20 + json_len])
    binary_offset = 20 + json_len
    binary_len = struct.unpack_from("<I", data, binary_offset)[0]
    binary = bytearray(data[binary_offset + 8 : binary_offset + 8 + binary_len])
    for image in scene.get("images", []):
        view = scene["bufferViews"][image["bufferView"]]
        start = view.get("byteOffset", 0)
        source = bytes(binary[start : start + view["byteLength"]])
        decoded = Image.open(io.BytesIO(source))
        output = io.BytesIO()
        if decoded.mode == "RGBA":
            decoded.save(output, format="PNG", optimize=True)
            image["mimeType"] = "image/png"
        else:
            decoded.convert("RGB").save(output, format="JPEG", quality=88, subsampling=0)
            image["mimeType"] = "image/jpeg"
        payload = output.getvalue()
        binary.extend(b"\x00" * ((-len(binary)) % 4))
        view["byteOffset"] = len(binary)
        view["byteLength"] = len(payload)
        binary.extend(payload)
    for animation in scene.get("animations", []):
        animation["name"] = animation.get("name", "").removesuffix(".001")
    binary = bytearray(pad4(binary, b"\x00"))
    scene["buffers"][0]["byteLength"] = len(binary)
    json_chunk = pad4(json.dumps(scene, separators=(",", ":")).encode(), b" ")
    total = 12 + 8 + len(json_chunk) + 8 + len(binary)
    with path.open("wb") as output:
        output.write(struct.pack("<4sII", b"glTF", 2, total))
        output.write(struct.pack("<I4s", len(json_chunk), b"JSON"))
        output.write(json_chunk)
        output.write(struct.pack("<I4s", len(binary), b"BIN\x00"))
        output.write(binary)
    print(path.name, "repacked", len(scene.get("images", [])), "images")


if __name__ == "__main__":
    for source_file in FILES:
        repair(source_file)
