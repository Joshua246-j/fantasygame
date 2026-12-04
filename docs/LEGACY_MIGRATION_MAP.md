# Legacy Project Migration Map

This file records the earlier website/portfolio-to-native-game transition. The web stack is retired from the active product; this note is historical context, not a directive to recreate portfolio pages.

## Current state

- Current native baseline: Godot 4.7.2 under `game/`.
- Planned next step: a separately implemented Unreal Engine 5 migration on the G15, gated by `docs/MIGRATION_TO_UNREAL.md`.
- No Unreal project exists yet. Keep the Godot baseline recoverable until the UE vertical slice and package have passed acceptance.
- The old portfolio/web tooling on the archived branch is not a runtime dependency of the game.

## Migration continuity

| Existing source | Unreal migration action |
|---|---|
| Godot scenes/scripts | Inspect and map gameplay behavior; reimplement and verify in Unreal, do not mechanically translate without a test |
| GLB/Blender assets | Preserve originals, verify provenance, test FBX/glTF import and rebuild materials/collision/LODs |
| Godot shaders/materials | Treat as visual references; author Unreal material graphs/FX and validate per renderer |
| Quest/save data | Preserve story and behavior; design a versioned UE schema with conversion tests if save compatibility is required |
| `docs/references/` and visual briefs | Retain as reference documentation; never assume they are production assets |
| Godot exports/caches | Do not copy as Unreal source; regenerate engine intermediates on G15 |
