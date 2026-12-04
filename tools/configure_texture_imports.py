"""Enable GPU texture compression for Godot's 3D source and GLB sidecars.

Run after --editor --import has extracted GLB images, then reimport again.
UI icons and HDR sky images are intentionally left at their existing settings.
"""

from __future__ import annotations

import pathlib


ROOT = pathlib.Path(__file__).resolve().parents[1] / "game/assets"
GROUPS = ("architecture", "characters", "equipment", "nature", "props", "textures", "water")
SUFFIXES = (".jpg.import", ".jpeg.import", ".png.import", ".webp.import")


def configure(path: pathlib.Path) -> bool:
    old = path.read_text(encoding="utf-8")
    new = old.replace("compress/mode=0", "compress/mode=2")
    new = new.replace("compress/high_quality=false", "compress/high_quality=true")
    new = new.replace("mipmaps/generate=false", "mipmaps/generate=true")
    if new != old:
        path.write_text(new, encoding="utf-8", newline="\n")
        return True
    return False


if __name__ == "__main__":
    modified = 0
    for group in GROUPS:
        for file in (ROOT / group).rglob("*.import"):
            if file.name.lower().endswith(SUFFIXES):
                modified += int(configure(file))
    print(f"VRAM-compressed imports configured: {modified}")
