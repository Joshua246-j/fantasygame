# Implementation Plan — Godot Baseline to Unreal Migration

This plan replaces the retired portfolio/Three.js implementation plan. The Godot project remains the current playable baseline. Unreal is the planned next engine; no UE project has been built yet.

## Phase 0 — Preserve, Audit and Prepare

- Preserve the current Git history and working changes; prepare a clean migration branch before engine work.
- Confirm the intended GitHub destination, branch and repository visibility; keep engine downloads and generated caches outside Git.
- Run the G15 Unreal preflight and record OS, GPU driver/API, RAM, display and actual free space.
- Reconcile asset provenance, licenses, model inventories and current Godot issues. Exclude private local app data and unverified raw archives from publication.
- Carry the reference image criteria in `references/REFERENCE_INDEX.md`; use images only as art direction unless rights are explicitly documented.

## Phase 1 — Toolchain Lock and Import Proof

- Install one supported Unreal Engine version with Epic Games Launcher and record its exact build.
- Confirm Visual Studio/SDK only if C++ modules are needed, according to the pinned engine's current documentation.
- Prove a Blender-to-Unreal static mesh and skeletal/animation import, including scale, axes, skeleton, materials, collision and LODs.
- Keep original source assets unchanged and record conversions in the manifest.

## Phase 2 — Vertical Slice

- Create a dedicated Unreal project and migration branch.
- Implement one forest path, third-person hero, camera collision, basic combat, one enemy, waterfall pool, torch/fire effect, quest/checkpoint, and broken-to-repaired bridge.
- Keep the broken bridge gap physically non-walkable until repair; enable visual span, collision and navigation in one authoritative state change.
- Validate readable character silhouettes, natural sky and lighting, water depth, fire/particles, and cinematic grade against the reference matrix.

## Phase 3 — Benchmark and Visual Lock

- Profile Editor and packaged Development build separately on the G15.
- Capture average and 1% low FPS, frame times, RAM, VRAM, resolution, scalability settings, GPU/CPU load, laptop power mode and thermal behavior.
- Test a Balanced baseline with Lumen Software Ray Tracing; compare hardware ray tracing and higher Nanite/shadow options only as measured variants.
- Lock quality defaults only after sustained tests meet the selected frame-time floor without memory or thermal instability.

## Phase 4 — Campaign Port

- Build the royal opening and King's court.
- Port Forest Outskirts, Waterfall Valley, timber gathering and Bridge Repair.
- Add Forbidden Forest ambushes and evidence/clue progression.
- Build Ancient Ruins, Gothic Fortress, Guardian boss and Princess rescue.
- Add escort return over the repaired crossing and Royal Ending.
- Implement versioned saves, checkpoints, idempotent quests, cinematics and skip-safe state transitions.

## Phase 5 — Optimization and Release

- Add Performance, Balanced and High/Cinematic scalability tiers based on G15 telemetry.
- Review all hero/creature models for anatomy, rig deformation, animation, material response and LODs; review environment assets for scale, repetition, collision and license.
- Capture and inspect all visual acceptance views and gameplay transitions.
- Package Development, test outside the Editor, fix logs/save/launch problems, then produce Shipping output and record actual checksum/size.
- Keep `builds/`, `Binaries/`, `Intermediate/`, `Saved/` and `DerivedDataCache/` out of Git.
