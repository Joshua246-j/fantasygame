> **Scope note:** This records the Godot 4.7.2 project state and, where stated, the former HP/Iris Xe results as of each document's original audit date. It is historical, not Unreal implementation or G15 telemetry. Reassess in the migration using `docs/MIGRATION_TO_UNREAL.md`.

# Asset Research & External Source Report (`ASSET_RESEARCH.md`)

**Research Date:** 2026-12-02

## 1. Required URL Inspection Results (Non-Bypass Policy Enforced)

| Requested Resource URL | Inspection Result | Action Taken / Status |
| :--- | :--- | :--- |
| `https://www.cgtrader.com/free-3d-models/exterior/landmark/free-medieval-castle` | **HTTP 202 (Empty body / JS bot challenge)** | **Do not bypass.** Recorded manual download requirement below. Replaced with verified CC0 `mint.gg` `medieval-stone-castle` + `gothic-stone-cathedral` + PolyHaven `modular_fort_01` + `large_castle_door` + `ToxSam` CC0 medieval towers/arches. |
| `https://www.cgtrader.com/items/5738354/download-page` (Realistic Water) | **HTTP 202 (JS bot challenge)**; **Archive already supplied locally** in `water/Waves.BLEND.zip` & `water/Waves.BLEND/Waves.blend` | Audited `Waves.blend` directly in Blender 5.3; baked seamless tangent normal, caustic & foam maps into `assets_work/water/` and reconstructed Godot 4 depth-aware water shaders (`WATER_ASSET_AUDIT.md`). |
| `https://www.cgtrader.com/free-3d-models/industrial/other/free-post-apocalypse-survivor-environment-kitbash-set` | **HTTP 202 (JS bot challenge)** | **Do not bypass.** Furthermore, modern post-apocalyptic industrial kitbash assets conflict with the medieval fantasy art direction; replaced with verified CC0 medieval ruins, rocks, cliffs, and nature props. |
| `https://free3d.com/3d-model/girl-blind-703979.html` | **HTTP 403 Forbidden**; **Archives already supplied locally** in `characters model/50-girl-blend.rar`, `91-anime_character.rar`, `97-girl-fbx.rar` | Extracted and rendered `Girl.blend` in Blender 5.3 (`assets_work/previews/girl_blend.png`). **Rejected for Hero:** cartoon proportions, modern sweater/leggings, missing eye/mouth texture links. |
| `https://www.cgtrader.com/free-3d-models/character` | **CGTrader JS challenge** | Replaced with local CC0 `Innerscene Daniel` realistic human anatomy + `mint.gg` CC0 medieval armor/sword/shield + Blender 5.3 rigged onto `Quaternius UAL` 53-bone Godot Standard humanoid skeleton. |
| `https://www.mixamo.com/` | Requires Adobe interactive web sign-in | **Manual-only external tool**; replaced cleanly offline by `Quaternius/J-Ponzo AnimationLibrary_Godot_Standard.gltf` (**CC0-1.0**, 45+ Godot-native humanoid clips). |

## 2. Verified Permissive Open Asset Libraries Used (`CC0-1.0` / `CC-BY`)

1. **Poly Haven (`https://polyhaven.com/`, `https://api.polyhaven.com/`) — `CC0-1.0`:**
   - **2K PBR Terrain/Masonry/Bark Maps:** `forest_ground_04`, `brown_mud_leaves_01`, `mossy_rock`, `mossy_stone_wall`, `mossy_cobblestone`, `cliff_side`, `castle_wall_slates`, `castle_brick_07`, `jolcham_oak_bark_01`, `weathered_brown_planks`, `leaves_forest_ground`, `aerial_grass_rock`, `cobblestone_floor_08`, `bark_brown_01`.
   - **2K Sky HDRI:** `alps_field_2k.hdr`.
   - **3D Models:** `fir_tree_01`, `pine_tree_01`, `island_tree_01..03`, `tree_small_02`, `pine_roots`, `root_cluster_01..02`, `dead_tree_trunk_02`, `tree_stump_01`, `coastal_cliff_01..04`, `rock_face_01..02`, `rock_moss_set_01..02`, `coast_rocks_05`, `boulder_01`, `mountainside`, `fern_02`, `shrub_02`, `shrub_04`, `grass_medium_01`, `grass_bermuda_01`, `dandelion_01`, `periwinkle_plant`, `moss_01`, `modular_fort_01`, `large_castle_door`, `large_iron_gate`, `gothic_statue`, `wooden_lantern_01`, `Lantern_01`, `stone_fire_pit`, `treasure_chest`, `kite_shield`, `antique_estoc`, `wooden_axe_02`, `wooden_barrels_01`, `wooden_crate_01`.
2. **mint.gg Free 3D Models (`https://github.com/mintdotgg/free-3d-models`) — `CC0-1.0`:**
   - `medieval-stone-castle`, `gothic-stone-cathedral`, `old-stone-church`, `wooden-log-cabin`, `knight-heater-shield`, `medieval-knight-helmet`, `medieval-longsword`, `viking-battle-axe`, `amethyst-crystal-cluster`, `granite-cliff-rock`, `mossy-boulder`, `smooth-river-stone`, `fallen-wooden-log`, `oak-tree-stump`, `blue-spruce-tree`, `dead-leafless-tree`.
3. **ToxSam / Polygonal Mind Open Source 3D Assets (`https://github.com/ToxSam/open-source-3d-assets`) — `CC0-1.0`:**
   - `Spooky_Bridge_Fragment_01_Art.glb`, `Spooky_Bridge_Fragment_02_Art.glb`, `Spooky_Rock_BridgeSection_Art.glb`, `Str_Ruins_01_Art.glb`, `TempleArch01_Art.glb`, `TempleArch02_Art.glb`, `TempleWall01_Art.glb`, `Tower_Base_01_Art.glb`, `Tower_Base_Column_Art.glb`.
4. **Quaternius / J-Ponzo Godot Standard Animation Library (`https://github.com/J-Ponzo/gltf-universal-animation-library`) — `CC0-1.0`:**
   - `AnimationLibrary_Godot_Standard.gltf` (53-bone Godot humanoid armature + 45+ locomotion, jump, roll, sword combat, interaction, and hit/death clips).
5. **Innerscene (`https://www.innerscene.com/tools/library/3d-parts/daniel-3d-person-standing-casual-f788af5a`) — `CC0-1.0`:**
   - Realistic human anatomy/head/skin/hair base (`daniel.glb`, 2048px textures), re-dressed in medieval adventurer armor, fur mantle, and weathered cloak in Blender 5.3 for `HeroAdventurer.glb`.
6. **OpenGameArt (`https://opengameart.org/`) — `CC0-1.0`:**
   - `oga_knights_sword.blend` (`CC0-1.0`), `park_ambience_{river,birds,wind}.wav`, `splash1_0.wav`, `footsteps_leather_armor`, `sword_swings`, `sword_clashes` -> runtime `.ogg` clips. (Note: `oga_female_warrior.zip` is `CC-BY-SA 4.0` and `oga_Knight_0.blend` lacked a confirmed permissive license badge on the page, so **neither is shipped** in `game/assets/`).

## 3. Remaining Manual Download Options (Optional User Action)

If the user later chooses to download additional commercial-free models manually via browser login from CGTrader/Mixamo:
- Medieval Castle: `https://www.cgtrader.com/free-3d-models/exterior/landmark/free-medieval-castle` (place under `assets_source/manual/` and re-run `tools/process_assets.py`).
- Mixamo extra animations: `https://www.mixamo.com/` (sign in manually and export FBX without skin for Godot retargeting).
