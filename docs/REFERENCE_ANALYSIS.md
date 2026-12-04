> **Scope note:** This records the Godot 4.7.2 project state and, where stated, the former HP/Iris Xe results as of each document's original audit date. It is historical, not Unreal implementation or G15 telemetry. Reassess in the migration using `docs/MIGRATION_TO_UNREAL.md`.

# Visual Reference Analysis (`docs/REFERENCE_ANALYSIS.md`)

**Audit Date:** 2026-12-03  
**Baseline Evaluated Against:** `evidence/baseline/screenshots/*.png` (Godot `4.7.2-stable`, `Forward+`, Intel Iris Xe).

## 1. Per-Reference Deep Breakdown & Current Gap Analysis

### REF-01 — Realistic Flowing Water & Waterfall Lagoon (`03-realistic-flowing-water.jpg`)
- **Composition & Camera:** Low-to-mid eye-level cove view looking across a wide bright turquoise pool framed by stratified rocky cliff walls, sunlit mossy greenery, blue blossom clusters, and three vertical upper cascades feeding lower stepped chutes.
- **Materials & Lighting:** Sunlit pale limestone/grey granite ledges with deep dark wet basalt seams, lush saturated emerald foliage, sparkling sunlit turquoise shallow water showing riverbed stones through clear refracted water, frothy white plunge boils.
- **Shader / Engine Technique:** Depth-reconstructed Beer-Lambert RGB absorption + multi-layer UV-advected normal maps + curved cliff-hugging waterfall ribbons + soft FBM mist particles + smooth sloping shoreline bed.
- **Hardware Limits & Achievable Target:** Intel Iris Xe cannot run heavy per-pixel raytraced caustics; achievable cleanly with `river_high/balanced`, smooth terrain bed slopes, and batched cliff meshes.
- **Current Baseline Gap (`12_waterfall_valley.png`, `waterfall_01..04.png`):**
  1. Waterfall ribbons are isolated rectangular strips floating forward of the cliff with visible air gaps from side angles (`waterfall_02_side.png`).
  2. Underwater riverbed (`WorldTerrain.height_at`) has a hard `if/else` depth cliff (`-1.70` vs `-0.95`), producing stark polygonal bright-cyan bands/halos around rocks and banks (`07_broken_bridge_approach.png`, `08_broken_bridge_gap.png`, `waterfall_04_close.png`).
  3. Rock cliffs look overly black/flat in shadow due to missing warm bounce / ambient fill.

### REF-02 — Knight & Golden Forest Backlighting (`05-character-and-cinematic-lighting.jpg`)
- **Composition & Camera:** Elevated 3–4 m over-the-shoulder / rear three-quarter third-person view centered on the armored knight walking down a sunlit dirt trail flanked by dark rocks, autumn leaves, ferns, and towering trees.
- **Geometry & Materials:** Realistic human body proportions, layered dark steel armor plates, chainmail, textured fur collar, tattered heavy fabric cape with subtle weathered red cross, grounded boots kicking leaf litter.
- **Lighting & Shadows:** Low warm golden sun just above canopy line casting volumetric shafts through fine branches, strong rim highlights on knight shoulders/helmet/ground pebbles, atmospheric aerial haze.
- **Current Baseline Gap (`04_hero_front.png`, `05_hero_back_shoulder.png`, `10_forest_sunbeams.png`):**
  1. `TrailKnight.glb` is built from procedural lathe tubes and spheres, lacks inner head/coif behind visor slit (green grass shows right through helmet eye slit!), has stiff cape and awkward combat/block poses (`06_hero_combat_swing.png`, `shield_guard.png`).
  2. NPC (`ElderRowanNPC`) reuses the exact same knight armor asset.
  3. Trees use thick straight branch tubes with blocky alpha cards; grass cards are bright uniform green with sharp shadows/overdraw (`14.1 FPS`).

### REF-03 — Monumental Ancient Ruins & Overgrown Waterfalls (`02-ancient-fantasy-environment.jpg`)
- **Composition & Camera:** Symmetrical canyon corridor framed by multi-story overgrown stone ruins, thick twisting tree roots gripping masonry walls, tiered waterfalls in center background, and distant ruined tower backlit by warm sun.
- **Required Assets & Shaders:** `FantasyRuins_Ready` (`CathedralRuins_01`, `RuinArch_01`, `TempleRuin_01`, `RuinWallSegment_01..02`), ToxSam arches/towers, twisting root clusters, wet mossy masonry shader, localized mist volumes.
- **Current Baseline Gap:** `FantasyRuins_Ready` (CC0) in `assets_source/oga_cc0/` is completely unused! Current ruins (`fort_piece_01..05`) sit loosely on flat ground without vertical canyon framing or root integration.

### REF-04 & REF-05 — Destroyed Bridge, Riverbanks & RPG Camera (`04-destroyed-bridge-and-ruins.jpg`, `06-broken-bridge-topdown-layout.jpg`)
- **Composition & Lighting:** Misty cool conifer gorge framing a dramatic snapped medieval stone-and-timber arch bridge plunging into churning rapids below; top-down layout enforces zero deck collision across the central missing span.
- **Current Baseline Gap (`07_broken_bridge_approach.png`, `08_broken_bridge_gap.png`, `11_river_refraction.png`):**
  1. Broken central collision check passes (`y = -1.51` drop), **but** `08_broken_bridge_gap.png` exposes jagged cyan polygons around submerged rubble and stiff arm pose when falling/swimming.
  2. Giant boulder floats visibly in mid-air above the eastern riverbank in `07_broken_bridge_approach.png`!
  3. Straight underwater step cliff creates unnatural pale-blue square edge in `07`.

### REF-06 — Modular Native Godot Architecture (`image.png`)
- **Target:** `Lumenwood.exe` native Windows offline build on Godot 4 with cleanly separated Rendering, World, Character, Physics, Water, Gameplay, Asset, and Game Services layers plus automated verification.
- **Current Baseline Gap:** World logic is crammed into a single 1,027-line `LumenwoodWorld.gd` with hardcoded coordinates, missing dedicated `WaterBody` spatial volume manager, `NavigationRegion3D` AI navigation, `Cinematics` director, and `Princess` / `Royal` / `Enemy` modular systems.

### REF-07 — Royal Throne Room (`Screenshot 2026-12-03 151739.png`)
- **Composition:** Grand Gothic cathedral hall with high arched stone columns, tall sunlit stained-glass/lancet windows on left casting volumetric light beams across a rich crimson-and-gold royal carpet leading up stepped dais to an ornate dark-and-gold Gothic throne seated with the King, flanked by armored royal guards.
- **Current Baseline Gap:** **100% MISSING** — Current game spawns directly at a small forest campfire (`Watchfire Camp`) with no Royal Kingdom / Throne Room, no King, no Royal Guards, and no opening or ending Royal cinematic!

### REF-08 — Dark Forest Enemy Encounters (`Screenshot 2026-12-03 151757.png`)
- **Composition:** Dark brooding forest undergrowth lit by crackling torches on stakes and eerie green creature magic; hunched feral forest beasts/fiends with jagged fur/horns/bone ornaments facing the armored cloaked knight wielding a broad greatsword.
- **Current Baseline Gap:** **100% MISSING** — Zero forest ambush enemies exist in `LumenwoodWorld.gd`!

### REF-09 — Monumental Gothic Fortress (`Screenshot 2026-12-03 151813.png`)
- **Composition:** Imposing low-angle view up worn stone steps toward a towering dark weathered Gothic gatehouse with wrought-iron portcullis, warm hanging wall lanterns, twin round crenellated towers, lancet windows, and swirling cold grey-blue fog.
- **Current Baseline Gap (`13_courtyard_gate.png`, `14_guardian_combat.png`):** Current fort uses bright warm tan `modular_fort_01` walls and a white marble Roman rotunda (`sanctuary_rotunda.glb`) with rocks clipping through walls and stairs! Lacks Gothic dark slate/stone, towering silhouette, arched gatehouse, and cold atmospheric fog.

### REF-10 — Final Boss Arena (`Screenshot 2026-12-03 151829.png`)
- **Composition:** Dramatic wide combat camera inside a grand dark stone fortress arena with hanging chains/cages, fire braziers, dust/smoke/sparks, and a towering horned armored juggernaut boss swinging a colossal notched cleaver against the nimble cloaked knight.
- **Current Baseline Gap (`14_guardian_combat.png`):** Current `RuinGuardian` is a static statue mesh (`armored-fantasy-knight.glb`) sliding around ON ITS ROUND PLASTIC STATUE BASE DISC, with a floating warhammer and orange rectangle visor (`0/5` boss animation!).

### REF-11 — Princess Rescue & Warm Sunset Return (`Screenshot 2026-12-03 151842.png`)
- **Composition:** Warm golden-amber sunset forest path looking slightly from behind as the unhelmeted knight (realistic brown wavy hair, steel plate armor, draped crimson cloak, hip-sheathed sword) and the princess (realistic human proportions, long flowing auburn wavy curls with delicate circlet, fitted olive-gold bodice & flowing layered cream/olive medieval gown) walk together hand-in-hand toward the sunlit valley distant castle.
- **Current Baseline Gap:** **100% MISSING** — No Princess character, no unhelmeted knight look, no prison rescue, no navigation-driven escort mechanic, and no sunset return cinematic!
