> **Scope note:** This records the Godot 4.7.2 project state and, where stated, the former HP/Iris Xe results as of each document's original audit date. It is historical, not Unreal implementation or G15 telemetry. Reassess in the migration using `docs/MIGRATION_TO_UNREAL.md`.

# Royal Court Art Pass — Research and Acceptance Checklist

Updated 2026-12-04. The reference is an AI-concept image, so the work targets its composition, Gothic forms, materials, and lighting; it does not promise a pixel-identical reproduction.

## 2026-12-04 measured pass and export

The current runtime throne uses the Blender-built 14,046-triangle Gothic asset. The court still uses `HeroAdventurer.glb` as a King stand-in and `TrailKnight.glb` for guards; those models do not yet meet the reference anatomy, costume, or animation target. The close-up also shows the King reading as too small and upright against the throne. The latest pass deepened the velvet blue, shifted the gold away from copper, softened the orange audience/face lights, and moved the King slightly toward the seat. These are presentation changes, not a model replacement or a completed seating animation.

Native Godot 4.7.2 Forward+ on the detected Intel Iris Xe at 1280×720, with VSync disabled in `game/tests/profile_palace.gd`, measured 68.4 FPS exterior, 57.3 FPS hall, and 50.1 FPS throne close-up over 45 sampled frames per shot. The same close-up reached 55.1 FPS with volumetric fog off and 61.2 FPS with both volumetric fog and SSAO off. The measured close-up used 189 draw calls, 294,264 primitives, and 323.4 MiB reported video memory. These short, fixed-camera averages are not minimum frame rates or whole-game benchmarks. The separate VSync-enabled capture reported 33 FPS, 188 draw calls, 294,114 primitives, and 281,397,888 renderer texture bytes. `game/tests/verify_palace.gd` passed the gate traversal and saved the gameplay capture. Godot still reports seven leaked Texture RIDs on shutdown.

`builds/Lumenwood.exe` and `builds/Lumenwood.pck` were exported with the Windows Desktop release preset and the executable exited with code 0 in a separate `--quit-after 120` launch. The EXE is 109,284,864 bytes (SHA-256 `1BE4BECE654CDB3FAA74FB626129FD2AC40CA4C80D4FE6E429EAF94FDE989F1C`); the PCK is 357,377,988 bytes (SHA-256 `30B99FBABFA7D45476393E9F5ADD63AE16BF8473E48BE35BA53D2BD871EF82EE`). The export log includes an editor settings save error under the locked user profile despite a successful export exit. A complete campaign playthrough and final visual acceptance have not been validated.

## 2026-12-04 follow-up: sky, fire, compact court and animated creature

- Palace sky now uses the already shipped 2K Poly Haven `alps_field_2k.hdr` panorama with a procedural-sky fallback. The palace uses restrained ACES exposure, contrast and saturation grading to retain warm sunlight and blue velvet. The existing forest HDR sky is retained with slightly richer contrast and saturation.
- Palace braziers now emit elongated warm flames and separate low-count glowing embers. Their runtime cost and graded appearance have not yet been measured in a fresh capture.
- The seated King scale was reduced from 1.18 to 1.08, keeping the model compact relative to the throne. Its anatomy and seated pose remain an active model gate.
- `ForestStalker.glb` was built from the documented CC0 creature source, retaining 5,562 measured triangles, 76 bones and six clips. The Ruin Guardian encounter now uses its real rig and `Idle`, `Walk`, `Melee_Hold`, and `Attack` animations in place of the static memorial statue. This promotes the documented `Attack`, `Dying`, `Idle`, `Melee_Hold`, `Stand`, and `Walk` clips, but does not yet establish a broad roster of distinct monsters.
- The refreshed Windows EXE/PCK pair was exported and the standalone executable exited with code 0 under `--quit-after 120`. The EXE remains 109,284,864 bytes (SHA-256 `1BE4BECE654CDB3FAA74FB626129FD2AC40CA4C80D4FE6E429EAF94FDE989F1C`). The PCK is 370,918,680 bytes (SHA-256 `3633CA2C8AB62448D610A9503B1A54589FF14C36791622E5BEB911D21F8184BB`). Export logged a user-profile editor-settings write error after pack completion. Current 1280×720 performance, visual frame captures, boss attack timing and the new palette have not yet been re-profiled in-engine.

## 2026-12-04 shader and release refresh

Refined existing high-quality river foam/glints, waterfall crest breakup and sun-shaft softness; see `docs/WATER_RENDERING.md`. No additional shader texture reads or render passes were added. A new Windows Desktop export completed, and `Lumenwood.exe --quit-after 120` exited with code 0. Current EXE size/SHA-256: `109,284,864` bytes / `1BE4BECE654CDB3FAA74FB626129FD2AC40CA4C80D4FE6E429EAF94FDE989F1C`. Current PCK size/SHA-256: `370,918,912` bytes / `A6E61722CAA82E1E2F5F57449DAB519BCBACF33FB15D861415BE23B8CC603E09`. The export log still reports a write failure saving editor settings under the Windows user profile after the package completes. The new shader visuals and frame rate still need a rendered river/waterfall capture.

## Hardware and render budget

The checked target remains the HP 15s-fq5xxx with Core i5-1235U, Intel Iris Xe, and 8 GB RAM (`docs/HARDWARE_AUDIT.md`). The game runs native Godot Forward+ and Vulkan on that iGPU. The latest throne close-up capture reported 33 FPS, 197 draw calls, 207,466 primitives, and 270,125,696 renderer texture bytes; this is one cinematic camera sample, not an average gameplay benchmark. GTA V / Dark Souls playability is useful context, but their GPU budgets do not validate this scene's frame rate.

The build must keep the court playable at 30 FPS in the measured target camera, with 8 GB RAM headroom. Favor shared materials, instancing, low-cost baked detail, character LODs, and scalable shadows/fog. No hardware ray-tracing path is assumed for Iris Xe; use raster shadows, reflection probes, screen-space effects, and volumetric fog only where the measured preset sustains the target.

## Model research and disposition

| Candidate | Verified listing facts | Decision |
|---|---|---|
| [Free Rigged Dark Fantasy Knight — Fab](https://www.fab.com/listings/04f3294d-4338-4458-a7a9-16f6fc11142c) / [itch.io direct edition](https://darkplates.itch.io/dark-fantasy-knight-free) | Fab lists 517,488 triangles and 70 bones, but no usable license terms on its page. The creator's direct itch edition has GLB and FBX downloads, says it imports in Godot 4, and publishes a custom end-product license; the model and most motions are AI-assisted, and the license does not warrant copyright ownership in AI-generated parts. | Strongest replacement candidate found for a non-final import test. Not shipped in this pass because its custom license is outside the repository's allowed CC0/MIT/CC-BY 4.0/SIL set. At 517k tris it also needs decimation, LODs, deformation and animation tests before a many-NPC scene. Preserve a source link and revisit only after a permitted source is available. |
| [Fantasy Gothic-Baroque Cathedral Complex — Sketchfab](https://sketchfab.com/3d-models/free-fantasy-gothic-baroque-cathedral-complex-4a4e1101f4f74dbda6e0b5f2812c3e0b) | Listing reports 2 million triangles, CC Attribution (version not specified on the page), and “Generated with AI.” It is an exterior landmark with dome, towers and pointed windows, not a ready interior hall kit. | Reference only. Too heavy for this room and its stated license is outside the repo allowlist. |
| [Gothic Obsidian Throne — Sketchfab](https://sketchfab.com/3d-models/gothic-obsidian-throne-34adfcbe959447d1977c0bd4e14268ce) | Listing reports 2 million triangles, CC Attribution (version not specified), and AI-generated provenance. Its description names obsidian, silver runes, purple gems and dragon armrests. | Reference only: too heavy, wrong blue-and-gold design, and license/version does not meet the repo allowlist. |
| [Ceremonial Chair or Throne — Cleveland Museum of Art](https://sketchfab.com/3d-models/2024140-ceremonial-chair-or-throne-d72f5cf4c8e24daca0de504f342b8cf1) | CC0; 255.4k triangles; 1800s Chokwe carved wood/leather chair. | Permissively licensed source study, but not Gothic and too dense for direct runtime use. Could be simplified for carving reference if the art direction calls for it. |

Research sources were checked on 2026-12-04. For the Dark Fantasy Knight, the direct creator page states its custom distribution terms and AI disclosure; the marketplace edition refers to marketplace terms instead. No protected download or login bypass was used.

## Ordered implementation gates

Work one gate at a time. Capture the same 1280×720 opening, hall, audience, and throne close-up after each gate; record FPS, draw calls, primitives, renderer texture bytes, and whether the player can still traverse the region. Do not check a gate until a visual capture and its relevant gameplay checks pass.

### 1. Throne and seated King — active

- [x] Keep an authored, named-material Blender source and Godot GLB, with verified CC0 surface maps.
- [x] Build a pointed, dark-blue-and-antique-gold silhouette with a heraldic crest and padded upholstery.
- [x] Capture the 14,046-triangle revision in Godot (`screenshots/royal_throne_closeup.png`).
- [ ] Review the same throne from full-court and gameplay distances.
- [x] Correct the mirrored arm-bend sign so both hands lower symmetrically.
- [ ] Replace the current low-detail Knight-derived King with a realistic permitted humanoid and royal armor set.
- [ ] Seat the pelvis, thighs, knees, feet, shoulders, elbows and hands against measured throne contact points; inspect skinning from front and side.
- [ ] Add believable head/beard/crown silhouette, plate layering, seams, scratches and restrained metal response.
- [ ] Pass close-up and full-court visual review at stable target frame rate.

### 2. Gothic wall, windows and pillars

- [ ] Replace the plain box-wall read with repeating clustered piers, layered bases/capitals, pointed arch bays, recessed stone panels and lancet tracery.
- [ ] Build the hall interior from licensed, compatible modular parts or project-authored low-cost geometry; avoid importing the 2M-triangle exterior cathedral.
- [ ] Put tall left-side windows in the correct light direction; make clear collision agree with visible stone.
- [ ] Review silhouette and scale from the entrance, court center and throne camera.

### 3. Floor, stairs and ceremonial carpet

- [ ] Replace broad flat dais slabs with layered stone risers, eased edges, wear and fitted collision.
- [ ] Rebuild the central carpet as deep red woven fabric with cream/gold border geometry and repeating motif; avoid stretched texture-only stripes.
- [ ] Verify clean floor transitions, no hovering/intersecting props, and clear NPC walking lanes.

### 4. King and court characters

- [ ] Select a licensed realistic humanoid; measure triangle count, bone count, texture memory and license before promotion.
- [ ] Make a seated King pose with tested joint limits/contact points; use a separate seated idle rather than applying a standing loop over the pose.
- [ ] Give foreground and background guards distinct stance, spear/sword grip and cloth accents; use LODs and animation throttling at distance.
- [ ] Verify weapon grips, ground contact, collision capsules, and non-intersecting formations in a live scene.

### 5. Sun, fire, fog and particles

- [ ] Let directional golden light enter from the left and give the throne a readable, controlled key/rim against a darker hall.
- [ ] Compare shadow maps, volumetric fog and ambient occlusion at the target preset; profile the GPU cost.
- [ ] Replace repeated identical fire billboards with layered low-cost flame shapes, embers and local light flicker; keep particles above braziers and within bounds.
- [ ] Add sparse dust/sun shafts and atmospheric depth without obscuring faces or crushing shadow detail.
- [ ] Test fire, fog and sunlight on the target iGPU and ensure the benchmark remains playable.

### 6. Release gate

- [ ] Run the opening, palace traversal, collision and full regression suite after changes.
- [ ] Capture final runtime frames from the exported build, not just the editor.
- [ ] Export EXE/PCK, record file sizes and SHA-256 checksums, and verify independent launch.
- [ ] Record actual target-machine FPS/RAM results and known visual gaps; do not claim unmeasured telemetry.
