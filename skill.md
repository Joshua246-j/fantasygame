# `skill.md` — Lumenwood Art, Engineering and Migration Standards

**Current baseline:** Native Godot 4.7.2 Windows game, with existing campaign and scene work in `game/`.
**Migration direction:** Unreal Engine 5, staged on the user-provided G15 profile. No Unreal port or Unreal benchmark is claimed yet.
**Visual target:** Grounded, naturalistic dark-fantasy adventure with cinematic lighting and readable gameplay. “AAA” is a visual and production aspiration, not a claim about current scope or fidelity.

## 1. Pre-work Rules

1. Read `AGENTS.md`, this file, `docs/MIGRATION_TO_UNREAL.md`, `docs/HARDWARE_AUDIT.md`, `docs/KNOWN_ISSUES.md`, and `references/REFERENCE_INDEX.md`.
2. Preserve a Git snapshot before engine, asset, or save-format migrations. Work on a dedicated migration branch and keep Godot as a recoverable baseline.
3. Use the priority order: build stability; movement/physics/water; character silhouette/anatomy; environment composition; lighting/materials/VFX; combat/story/quests; detail; performance and release.
4. Never mark a check complete without direct evidence. Separate current Godot measurements, user-provided G15 specifications, Unreal goals, and future test results.

## 2. Hardware Profile and Performance Policy

The target G15 details currently come from the user, not a live system audit: Core i5-13450HX, 16 GB installed RAM (15.7 GB usable as reported), NVIDIA GeForce RTX 3050 Laptop GPU with 6 GB VRAM, Intel UHD integrated GPU, x64 Windows, and about 459 GB used of 954 GB storage as reported. Device and product identifiers are intentionally excluded. OS version, display resolution, GPU TGP, driver, DX12/SM6/DXR support, thermals and actual free space remain unverified.

Epic's current hardware page recommends 32 GB system RAM and 8 GB graphics RAM for Unreal development. The stated G15 is below those recommended values. It is a reasonable machine for a measured, scalable UE5 project, but not a guarantee of high settings or stable Lumen/Nanite performance. Keep editor, shader compilation and cook headroom in mind; do not equate “runs GTA V” with a validated Unreal frame budget.

### Target profiles (provisional until measured on G15)

- Start with **Balanced** at 1080p output if the display supports it; use temporal upscaling or resolution scaling only after image-quality review. Display resolution is not yet verified.
- Use DX12/SM6 when supported. Prefer the NVIDIA adapter for editor and game; keep an integrated-GPU-compatible fallback where practical.
- Begin with Lumen **Software Ray Tracing**; evaluate Hardware Ray Tracing as an optional profile after measuring frame time, VRAM, thermals and stability. Do not promise path tracing for gameplay.
- Apply Nanite selectively to suitable static environment meshes; use authored LODs, HLODs, instanced foliage, culling and conventional collision. Validate each asset type and target frame cost.
- Target a stable 30 FPS floor first for the representative gameplay slice; pursue 60 FPS only after baseline telemetry. Record average and 1% low FPS, frame times, RAM, VRAM, resolution, quality settings, GPU/CPU usage and test scene.
- Reduce texture memory, overdraw, dynamic shadow cost, Niagara counts and shader permutations before masking bottlenecks with aggressive upscaling.

## 3. Unreal Engine Asset and Rendering Pipeline

1. **Reference brief:** Translate each reference into composition, silhouette, palette, lighting, material and gameplay criteria in `references/REFERENCE_INDEX.md`. References do not grant asset rights.
2. **Source inventory:** Keep downloaded/source assets and editable `.blend` files outside runtime content. Record creator, source URL, license, attribution, source hash, dimensions, mesh/rig details and modifications in the asset manifest.
3. **Blender preparation:** Normalize real-world scale and origin; apply transforms; clean normals, UVs and material slots; create collision proxies and LODs; remove hidden geometry; inspect deformation at joints. Preserve original topology and source project where licensing permits.
4. **Interchange:** Use FBX for Unreal skeletal meshes and animation when the importer workflow requires it; keep a tested glTF/GLB route for appropriate static assets. Confirm axis, units, skeleton, root motion, material slots and animation naming with a small test export before batch conversion.
5. **Textures/materials:** Use packed ORM maps where suitable, correct sRGB flags, mipmaps and texture groups. Avoid uncompressed oversized hero maps; choose texture resolution from screen coverage and measured VRAM. Rebuild Unreal materials intentionally rather than assuming Godot shader/material parity.
6. **World and lighting:** Block out scale and traversal first. Use a physically plausible directional light, Sky Atmosphere, sky light/HDRI contribution, height fog and local fog only where useful; tune exposure and color grade with a neutral calibration scene. Prefer baked/static lighting when it meets the scene needs and saves runtime cost.
7. **Water, fire and particles:** Separate gameplay water queries from visual materials. Use spline-driven water/shore geometry, depth fade, absorption, foam and controlled refraction. Use Niagara for flame tongues, embers, sparks, smoke, mist and waterfall spray with scalability, pooling, bounds and collision costs controlled. Fire lights should be few, local and flicker subtly.
8. **Character and creature work:** Use a consistent humanoid/creature rig, retargeted locomotion/combat sets, authored anticipation/impact/recovery, additive breathing/idle, foot placement and restrained secondary motion. Boss readability and hit telegraphs take precedence over particle density.
9. **Cinematic look:** Establish a restrained filmic tone curve, white balance, highlight roll-off, shadow detail and controlled bloom. Keep gameplay silhouettes and navigable surfaces readable; dreamy haze must not obscure hazards, enemies or interactables.
10. **Build pipeline:** Commit only source/configuration and licensed runtime assets. Exclude `Binaries`, `Intermediate`, `Saved`, `DerivedDataCache`, local shader caches, editor logs and packaged `builds/`. Cook and package to a staging directory, then test outside the editor.

## 4. Reference Art Direction

- Forest and waterfall: deep layered woodland, mossy rock, cool water, natural sky gradients, restrained sun shafts, readable trail and water depth.
- Broken bridge: unmistakable missing center span before repair; repaired span visually and physically joins both banks.
- Fortress and throne room: monumental gothic stone, controlled warm practical lights against cool ambient fill, detailed throne and believable court staging. Keep the King readable as the narrative focus.
- Enemies and boss: distinct anatomy and silhouette, grounded materials, anticipation and recovery animations, authored attack tells, limited but intentional fire, embers, sparks and dust.
- Princess rescue: human-scale performance, natural fabric/hair motion and warm late-day palette; avoid stiff mannequin posing.

## 5. Physics, Water and Campaign Integrity

- Use Unreal Character Movement/physics and collision channels intentionally. Keep collision simple enough for stable movement and use complex-as-simple only for appropriate static geometry.
- A broken bridge cannot have a traversable central deck collider before the bridge-repair quest. Repair changes visual span, blocking/collision and navigation in one authoritative state transition.
- Gameplay swimming uses world-space water volumes/queries, depth, current, exits and hazards, never a screen-space shader depth value.
- Preserve the core arc: Royal Court → Forest Outskirts → Waterfall Valley → Broken Bridge → Gathering/Repair → Forest Ambush → Ancient Ruins → Gothic Fortress → Guardian → Princess Rescue → Escort Return over repaired bridge → Royal Ending.
- Save data is versioned and includes chapter, quest flags, checkpoint, inventory, equipment, player state, bridge/gate state, boss state, rescue/escort state and graphics settings. Add migration handling before changing the schema.

## 6. Porting and Validation Gates

- **Gate A — Baseline:** Inventory Godot scenes, scripts, assets, licenses, current issues and known working exports. Keep hashes/measurements tied to their source revision.
- **Gate B — UE toolchain:** Run `tools/check_unreal_environment.ps1` on G15; record engine version, GPU driver/API, display, free space and actual RAM/GPU telemetry.
- **Gate C — Vertical slice:** Implement one forest path, hero, waterfall pool, one enemy encounter and bridge gap/repair interaction. Compare behavior and visuals against references.
- **Gate D — Performance:** Profile packaged Development build on G15 at recorded resolution. Tune preset defaults and test thermals/stability after a sustained run.
- **Gate E — Campaign:** Port world acts, AI, boss, rescue/escort, saves and cinematics in dependency order; run regression checks at every milestone.
- **Gate F — Release:** Package Windows Development, validate all launch paths and saves, then package Shipping. Record size, checksum, logs, screenshots and measured hardware in evidence.

## 7. Asset Classification and Provenance

Classify every model `KEEP`, `UPGRADE`, `REBUILD`, `REPLACE` or `REJECT`, with the reason and measured/observed evidence. Check topology, scale, normals, UVs, material slots, skeleton, skin weights, clips, collision and license. Hero characters, King, Princess and boss require close-up anatomy/material inspection and deformation review before approval.

Only redistribute content under licenses explicitly approved in the asset register (for example CC0, MIT, CC-BY with attribution, or SIL OFL for fonts). Verify the exact source license per asset. Unverified archive contents are not automatically redistributable.

## 8. Definition of Done

The Unreal migration is complete only when the UE project builds and packages from documented setup, the campaign-critical gameplay and save flows work, licenses and provenance are complete, compatibility presets are measured on G15, representative references pass visual review, and all claims have captured evidence. The existing Godot game is not an Unreal release and must remain labeled as the earlier baseline until then.
