# Architecture Decision Record

## ADR-001 — Keep the existing Godot game as a recoverable baseline

- **Status:** Accepted.
- **Decision:** Preserve `game/` and its current scenes, scripts, assets, saves and evidence while evaluating Unreal separately.
- **Reason:** Unreal migration is a new production path. The existing game is not yet ported, so deleting it would remove the only current engine implementation.

## ADR-002 — Evaluate Unreal Engine 5 for the G15 target

- **Status:** Accepted for evaluation; full migration is gated by a vertical slice.
- **Decision:** Build a separate Unreal project after live hardware/toolchain preflight. Do not assume a version, renderer setting or benchmark before running on G15.
- **Context:** The user reports an RTX 3050 Laptop GPU (6 GB VRAM) and 16 GB RAM. Epic's current recommended Unreal development figures are 8 GB graphics RAM and 32 GB system RAM, so the machine needs controlled editor memory and measured scalable settings.

## ADR-003 — Validate import pipeline before bulk content conversion

- **Status:** Accepted.
- **Decision:** Test one static mesh, a rigged hero and an animation through Blender-to-Unreal import before converting the full asset library.
- **Acceptance:** Correct scale, axes, pivots, normals/tangents, UVs, texture flags, skeleton, root motion, animation names, materials, collision, LODs and license records survive conversion.

## ADR-004 — Use measured scalability rather than a fixed “Ultra” default

- **Status:** Accepted.
- **Decision:** Start a G15 prototype on a Balanced profile, profile Lumen software tracing first, and evaluate optional hardware ray tracing and Nanite per content class. Tune presets only from packaged-build results.
- **Acceptance:** Record resolution, engine build, average/1% lows, frame times, RAM, VRAM, thermal state, GPU/CPU utilization and sustained run duration.

## ADR-005 — Game state is independent of rendering

- **Status:** Accepted.
- **Decision:** Quest, save, bridge, navigation, combat and water gameplay state cannot depend on post-process or screen-space shader state.
- **Acceptance:** Bridge repair enables deck visuals, collision and navigation together. Save/load restores the same quest/world state.

## ADR-006 — Reference screenshots define visual goals, not asset rights

- **Status:** Accepted.
- **Decision:** Use reference images to describe composition, lighting, atmosphere, models and effects. Track licensed production assets separately in the manifest.
- **Acceptance:** No reference screenshot is redistributed as an in-game texture or assumed to grant permission for third-party models.
