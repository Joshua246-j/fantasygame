# Lumenwood Migration to Unreal Engine 5

**Purpose:** Prepare the existing Godot game, art references and asset pipeline for a measured Unreal migration on the G15. This document is a plan; no Unreal conversion is claimed.

## Target Constraints

The user reports an i5-13450HX, 16 GB RAM, RTX 3050 Laptop GPU with 6 GB VRAM, Intel UHD integrated GPU, and 459 GB used of 954 GB storage. These values are not yet confirmed by system tools. Do not record Device ID or Product ID. Epic's current recommended UE development profile lists 32 GB system RAM and 8 GB graphics RAM, so keep shader compilation, DDC, editor and game-process memory in mind.

## Phase 0 — Preserve and Inventory

- Keep the Godot baseline intact and record the exact Git revision, export state, open issues, saves, and existing performance evidence.
- Run the Unreal preflight script on G15 and save its output. Confirm disk location and free space before downloading an engine or copying large source assets.
- Review `.gitignore`, licensing records and source archives. Do not push unverified third-party models/textures or local caches.
- Identify content owners for the original reference images. Use them as internal visual briefs; do not assume the screenshots can be redistributed outside this project.

## Phase 1 — Install and Lock the Toolchain

1. Install Epic Games Launcher and one exact Unreal Engine version that is supported by current Epic requirements and plugins.
2. Place engine, project working tree and Derived Data Cache on a volume with enough measured free space. Avoid putting caches in Git.
3. For C++ modules, install the Visual Studio/compiler and Windows SDK combination documented for the pinned UE version. A Blueprint-only prototype may not require the full C++ toolchain immediately.
4. Run `tools/check_unreal_environment.ps1` again. Record engine build, OS, display adapter/driver, DX12/SM6/DXR status, RAM and free space. Pin the exact version in migration docs and the `.uproject`.

## Phase 2 — Asset Audit and Interchange Proof

For each current hero/creature/world asset, record source file, license, creator, source URL, source checksum, dimensions, units, pivot, UV channels, material slots, skeleton, clips, collision and current disposition.

Use Blender as the offline staging point. Apply transforms, confirm centimeter-scale dimensions, repair normals/UV seams, remove unused materials, construct collision proxies and LODs, and check animation deformation. Export one static mesh and one skeletal mesh with a short animation before batch work. Validate scale, handedness/axes, skeleton naming, root motion, material slots and texture color-space flags in Unreal. Preserve source `.blend` and never overwrite an original download.

Rebuild Unreal materials from measured PBR intent: base color, roughness, metallic and normal first; add masks, wetness, moss and detail layers only after the base reads correctly. Keep ORM packing and texture group/mip policy documented. Optimize for the final camera coverage, not arbitrary texture dimensions.

## Phase 3 — Vertical Slice

Implement a narrow path containing:

- Third-person knight locomotion, camera collision, one weapon and responsive light/heavy/block/dodge timing.
- Natural forest ground/foliage, an atmospheric sky, golden directional sun, cool fill, subtle volumetric haze, and restrained cinematic grade.
- A waterfall into a pool with convincing depth, shoreline foam, spray and audio; game logic must use world-space water volumes/queries.
- A torch/fire encounter with Niagara fire, embers, smoke and sparks, plus no more dynamic lights than profiling allows.
- One enemy with idle/patrol/alert/chase/attack/recovery/death states and readable telegraphs.
- The broken bridge gap with no traversable center collider, then a quest-gated repaired span that enables collision and navigation at the same time.

Compare against the image-specific criteria in `references/REFERENCE_INDEX.md`. Keep exposure fixed while comparing material/lighting passes. Add motion and color grading after silhouettes and composition are approved.

## Phase 4 — Lighting, Environment and Effects

- Use a calibration scene with gray card, color patches, roughness/metal spheres and a human-scale mannequin before final look development.
- Establish time-of-day with Directional Light + Sky Atmosphere + Sky Light. Shape sky color and cloud detail with an HDRI/sky setup that remains art-directed and stable across gameplay. Use height fog for distance separation and local fog only to emphasize light shafts or waterfalls.
- Choose one primary GI path per scalability tier: test Lumen Software Ray Tracing first, then optional Hardware Ray Tracing. Keep direct sun shadows and local practical light contributions intentional; disable redundant shadow casters.
- Use a filmic tone curve, balanced white point, restrained contrast, highlight roll-off and subtle bloom. Avoid clipping warm windows/fire into featureless white or crushing dark armor/creatures to black.
- Build fire and creature VFX as scalable Niagara systems with bounds, pooling, fixed spawn budgets, LOD/scalability and collision only where gameplay requires. Separate lighting contribution from decorative particle count.
- Add wind, foliage motion, cloth and hair movement in layers. Measure GPU/CPU cost and avoid large translucent overdraw fields.

## Phase 5 — World, Acts, Story and Saves

Keep the intended campaign legible and compact:

1. **Prologue — The King's Charge:** establish the royal court, missing Princess and forest route.
2. **Act I — Heartwood Crossing:** meet guide, collect timber, learn the river hazard and repair the bridge.
3. **Act II — The Forbidden Wood:** navigate ambushes and gather clues about the ruined kingdom.
4. **Act III — The Fortress Oath:** enter the Gothic keep, defeat the multi-phase Guardian and free the Princess.
5. **Epilogue — The Road Home:** escort the Princess over the repaired bridge and resolve the royal court story.

Treat this as target design. Verify existing quest implementation in Godot before rewriting. In Unreal, use one authoritative quest/game-state service, data-driven quest definitions and idempotent reward events. Version save data and create migration code before changing schemas. Include checkpoint, inventory, equipment, bridge/gate, boss and escort state.

## Phase 6 — Performance, Compatibility and Package

Record scene, engine build, commit, resolution, scalability settings, VSync, power mode, GPU, temperature, average/P95/P99 frame time, 1% low FPS, system RAM, VRAM, shader compilation state and run duration. Capture an editor profile and a packaged profile separately. Run a sustained play session to expose laptop thermal throttling.

Test at least:

- Balanced on RTX 3050 at confirmed panel resolution.
- Performance fallback with lower internal resolution, shadows, fog, particles and water quality.
- High/Cinematic candidate with optional Hardware Ray Tracing only if stable and within measured VRAM/frame-time budgets.
- Relaunch, save/resume, bridge repair, boss defeat and princess escort after packaging outside the Editor.

Cook/package a Development build first and inspect logs. Then create Shipping only after QA passes. Record output folder, package size and SHA-256 from actual build artifacts. Do not commit engine binaries or `builds/` output unless a separate release artifact path is explicitly chosen.

## Visual Acceptance

Score each core view against the user references: composition, believable scale, model anatomy/silhouette, material response, lighting/exposure, atmosphere, animation, effect readability and performance. Resolve obvious source geometry/material defects before adding fog, bloom or more VFX. Every “passed” label requires an actual G15 screenshot or telemetry capture.
