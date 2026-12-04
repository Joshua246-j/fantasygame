# Asset & Dependency License Manifest

> **Migration note:** This file contains a mixture of archived website dependencies, Godot runtime assets and newer project-owned art. Its presence does not certify every file or archive currently tracked in Git. Unreal migration must retain per-asset provenance and license evidence. Unverified raw archives are not approved for redistribution; reference screenshots are visual briefs only.

Only assets with a specific source and license entry below are verified for the stated use. Verify current license terms and attribution again before promoting an asset into an Unreal package or publishing a build.

## 1. Archived Website Dependencies & Fonts (Not Game Runtime Dependencies)

| Package                                                   | Version           | License                | Purpose                                                                                                                 |
| :-------------------------------------------------------- | :---------------- | :--------------------- | :---------------------------------------------------------------------------------------------------------------------- |
| `three`                                                   | `0.187.0`         | MIT                    | Lazy-loaded high-graphics WebGL2 engine, `PerspectiveCamera`, `UnrealBloomPass`, `SMAAPass`, `OutputPass`, GLSL shaders |
| `motion`                                                  | `14.14.0`         | MIT                    | GPU-accelerated UI reveal & spring animations                                                                           |
| `lucide`                                                  | `1.84.0`          | ISC                    | Crisp vector UI & HUD iconography                                                                                       |
| `@fontsource/space-grotesk`                               | `5.3.0`           | SIL OFL 1.1            | Self-hosted display typography                                                                                          |
| `@fontsource/plus-jakarta-sans`                           | `5.3.0`           | SIL OFL 1.1            | Self-hosted editorial body typography                                                                                   |
| `@fontsource/jetbrains-mono`                              | `5.3.0`           | SIL OFL 1.1            | Self-hosted technical metadata & HUD labels                                                                             |
| `vite` / `vite-plugin-compression2`                       | `8.4.0` / `2.5.4` | MIT                    | Dev bundler, code splitting & Gzip/Brotli pre-compression                                                               |
| `@gltf-transform/*` / `meshoptimizer`                     | `4.3.0` / `1.3.0` | MIT                    | Build-time GLB optimization, simplification & quantization                                                              |
| `typescript` / `vitest` / `eslint` / `prettier` / `husky` | Dev tooling       | MIT / ISC / Apache-2.0 | Strict typechecking, unit testing, formatting & git hooks                                                               |

## 2. PolyHaven CC0-1.0 PBR Textures & 3D Models

The `studio/public/...` paths in the historical tables below refer to the retired web prototype and may no longer exist. For Unreal work, use `game/assets/` only as the current Godot runtime baseline and migrate from licensed original sources after checking the current asset manifest.

- **Creator:** Poly Haven (`https://polyhaven.com`)
- **License:** **CC0 1.0 Universal (Public Domain)** (`https://polyhaven.com/license`)

### A. Optimized 512×512 PBR Texture Sets (`studio/public/assets/textures/`)

| Asset ID               | PolyHaven Source URL                           | Local Files                                 | Dimensions | Total Size | Usage                                            |
| :--------------------- | :--------------------------------------------- | :------------------------------------------ | :--------- | :--------- | :----------------------------------------------- |
| `forest_ground_04`     | `https://polyhaven.com/a/forest_ground_04`     | `forest_ground_04_{diff,nor,rough}.jpg`     | 512×512    | ~206 KB    | Emerald Forest & meadow ground splat             |
| `mossy_rock`           | `https://polyhaven.com/a/mossy_rock`           | `mossy_rock_{diff,nor,rough}.jpg`           | 512×512    | ~209 KB    | Waterfall cliffs, ridges & rocky banks           |
| `mossy_stone_wall`     | `https://polyhaven.com/a/mossy_stone_wall`     | `mossy_stone_wall_{diff,nor,rough}.jpg`     | 512×512    | ~179 KB    | Ancient Stone Archway, ruins & sanctuary masonry |
| `bark_brown_01`        | `https://polyhaven.com/a/bark_brown_01`        | `bark_brown_01_{diff,nor,rough}.jpg`        | 512×512    | ~198 KB    | Flared tree trunks, limbs & wooden posts         |
| `weathered_planks`     | `https://polyhaven.com/a/weathered_planks`     | `oak_wood_planks_{diff,nor,rough}.jpg`      | 512×512    | ~64 KB     | Wooden rope bridge deck, docks & railings        |
| `cobblestone_floor_08` | `https://polyhaven.com/a/cobblestone_floor_08` | `cobblestone_floor_08_{diff,nor,rough}.jpg` | 512×512    | ~197 KB    | Archway steps, village plaza & ruin flagstones   |
| `castle_wall_slates`   | `https://polyhaven.com/a/castle_wall_slates`   | `castle_wall_slates_{diff,nor,rough}.jpg`   | 512×512    | ~596 KB    | Distant Sanctuary Citadel & round-tower masonry  |
| `castle_brick_07`      | `https://polyhaven.com/a/castle_brick_07`      | `castle_brick_07_{diff,nor,rough}.jpg`      | 512×512    | ~529 KB    | Castle trim, parapets & fortified walls          |
| `aerial_grass_rock`    | `https://polyhaven.com/a/aerial_grass_rock`    | `aerial_grass_rock_{diff,nor,rough}.jpg`    | 512×512    | ~450 KB    | Anti-tiled alpine meadow terrain splat           |
| `brown_mud_leaves_01`  | `https://polyhaven.com/a/brown_mud_leaves_01`  | `brown_mud_leaves_01_{diff,nor,rough}.jpg`  | 512×512    | ~626 KB    | Forest dirt trails & woodland footways           |

### B. Simplified & Packed PolyHaven GLB Models (`studio/public/assets/models/`)

| Asset ID            | Source URL                                  | Local Path                           | Size   | Triangles       | Tex Size | Usage                                    |
| :------------------ | :------------------------------------------ | :----------------------------------- | :----- | :-------------- | :------- | :--------------------------------------- |
| `rock_moss_set_01`  | `https://polyhaven.com/a/rock_moss_set_01`  | `models/nature/rock_moss_set_01.glb` | 275 KB | 9,106 (6 rocks) | 512×512  | Mossy boulders & river outcrops          |
| `rock_moss_set_02`  | `https://polyhaven.com/a/rock_moss_set_02`  | `models/nature/rock_moss_set_02.glb` | 307 KB | 9,006 (7 rocks) | 512×512  | Stratified mossy rock formations         |
| `fern_02`           | `https://polyhaven.com/a/fern_02`           | `models/nature/fern_02.glb`          | 135 KB | 2,778 (4 ferns) | 512×512  | Forest floor ferns & path verges         |
| `tree_stump_01`     | `https://polyhaven.com/a/tree_stump_01`     | `models/nature/tree_stump_01.glb`    | 314 KB | 4,920           | 512×512  | Felled harvest tree stumps & props       |
| `wooden_lantern_01` | `https://polyhaven.com/a/wooden_lantern_01` | `models/ruins/wooden_lantern_01.glb` | 295 KB | 3,768           | 512×512  | Hanging & pedestal warm amber lanterns   |
| `stone_fire_pit`    | `https://polyhaven.com/a/stone_fire_pit`    | `models/village/stone_fire_pit.glb`  | 192 KB | 1,749           | 512×512  | Village hearth & campfire ring           |
| `modular_fort_01`   | `https://polyhaven.com/a/modular_fort_01`   | `models/ruins/modular_fort_01.glb`   | 999 KB | —               | 512×512  | Sanctuary round towers & stone keep      |
| `large_castle_door` | `https://polyhaven.com/a/large_castle_door` | `models/ruins/large_castle_door.glb` | 296 KB | —               | 512×512  | Sanctuary citadel arched gateway door    |
| `gothic_statue`     | `https://polyhaven.com/a/gothic_statue`     | `models/ruins/gothic_statue.glb`     | 432 KB | —               | 512×512  | Ruins guardian stone statue landmark     |
| `mountainside`      | `https://polyhaven.com/a/mountainside`      | `models/nature/mountainside.glb`     | 288 KB | —               | 512×512  | Grounded sanctuary cliff plinth & ridges |
| `grass_medium_01`   | `https://polyhaven.com/a/grass_medium_01`   | `models/nature/grass_medium_01.glb`  | 824 KB | —               | 512×512  | Meadow clump scatter & trailside grass   |
| `dandelion_01`      | `https://polyhaven.com/a/dandelion_01`      | `models/nature/dandelion_01.glb`     | 511 KB | —               | 512×512  | Meadow wildflowers                       |
| `moss_01`           | `https://polyhaven.com/a/moss_01`           | `models/nature/moss_01.glb`          | 56 KB  | —               | 512×512  | Forest stone & root moss accents         |

## 3. KayKit & Quaternius CC0-1.0 3D Assets

### A. Characters, Banners & Ruins — KayKit (Kay Lousberg)

- **Creator:** Kay Lousberg (`https://www.kaylousberg.com` / `https://github.com/KayKit-Game-Assets`)
- **License:** **CC0 1.0 Universal (Public Domain)**
- **Assets (`studio/public/assets/models/`):**
  - `characters/hero_joshua.glb`: Retargeted onto Quaternius CC0 `Man_Adventurer.glb` with 24 Universal Animation Library clips (`Idle_Loop`, `Jog_Fwd_Loop`, `Sprint_Loop`, `Roll`, `Sword_Attack`, `Axe_Chop`, `Jump_*`, etc.), customized with cerulean-teal tunic, dark hair, glasses, emerald-teal flowing cape, and dynamic weapon/tool swapping.
  - `characters/NpcGuide.glb`: Retargeted onto Quaternius CC0 `Woman_Adventurer.glb` with 5 Universal Animation Library clips (`Idle_Loop`, `Idle_Talking_Loop`, `Walk_Loop`, `Spell_Simple_*`) and sage traveling cloak.
  - `characters/SkeletonSentinel.glb`: Pruned `Skeleton_Warrior.glb` (5,934 tris, 10 clips) wielding `Sword_Golden.glb`.
  - `ruins/`: `banner_blue.glb`, `banner_thin_blue.glb`, `wall_broken.glb`, `wall_half.glb`, `wall_cracked.glb`, `wall_arched.glb`, `wall_pillar.glb`, `pillar.glb`, `pillar_decorated.glb`, `stairs_wide.glb`, `stairs_walled.glb`, `floor_tile_rocks.glb`, `floor_tile_weeds.glb`, `floor_tile_weeds_b.glb`, `floor_tile_large.glb`, `torch_lit.glb`, `rubble_large.glb`.

### B. Environment, Buildings, Props, Wildlife & Enemies — Quaternius

- **Creator:** Quaternius (`https://quaternius.com`)
- **Upstream Source:** Official CC0 packs mirrored via `https://github.com/trebeljahr/quaternius-showcase/blob/main/LICENSES.md`
- **License:** **CC0 1.0 Universal (Public Domain)**
- **Assets (`studio/public/assets/models/`):**
  - `nature/`: `Mountain_Group_1.glb`, `Mountain_Group_2.glb`, `MountainLarge_Single.glb`, `Bush_1.glb`, `BushBerries_1.glb`, `Flowers.glb`, `Grass.glb`, `Plant_1.glb`, `Plant_2.glb`, `Plant_4.glb`, `Wheat.glb`, `Lilypad.glb`, `WoodLog.glb`, `WoodLog_Moss.glb` (supplemented by procedural botanical PBR trees in `TreeBuilder.ts`).
  - `village/`: `House_1.glb`, `House_2.glb`, `House_3.glb`, `House_4.glb`, `Inn.glb`, `Mill.glb`, `Dock_FirstAge.glb`, `Gazebo.glb`, `Blacksmith.glb`, `Bell_Tower.glb`, `Well.glb`, `Cart.glb`, `Barrel.glb`, `Crate.glb`, `Fence.glb`, `Bench_1.glb`, `Bonfire_Lit.glb`, `Stairs.glb`, `Bridge_Small.glb`, `Bridge_Stone.glb`, `BoatWSail.glb`.
  - `ruins/`: `Temple_Sanctuary.glb`, `PointyTower.glb`, `LargeTower.glb`, `LargeSquareTowerBricks.glb`, `WallEntrance.glb`, `WallEntranceBricks.glb`.
  - `tech/`: `Computer_Large.glb`, `Bookshelf.glb`, `Light_Desk.glb`, `Chair_3.glb`, `Houseplant_7.glb`.
  - `props/`: `Axe.glb`, `Backpack.glb`, `Sword.glb`, `Sword_Golden.glb`, `Heart.glb`, `Crystal1.glb`, `Chest_Closed.glb`, `Chest_Open.glb`, `Scroll.glb`.
  - `characters/`: `ShibaInu.glb`, `Fox.glb`, `Deer.glb`, `BlightBeetle.glb` (`Spider.glb`), `CanopyWasp.glb` (`Wasp.glb`).

## 4. User-Supplied Local Archives (Water & Characters)

- `water/Waves.BLEND.zip` and `water/Waves.BLEND/Waves.blend` are user-supplied source material used for Godot water research. Their redistribution/license status must be confirmed before moving them into a public Unreal project or package.
- `characters model/50-girl-blend.rar`, `91-anime_character.rar` and `97-girl-fbx.rar` are user-supplied archives. `docs/ASSET_RESEARCH.md` records inspection and rejection of the examined characters for the realistic hero role. No license evidence is recorded here that would authorize redistribution or runtime use; do not promote them into a shipped game without rights verification.

## 5. Project-Owned Artwork & Procedural Systems

- The `studio/` artwork and Three.js systems listed in earlier revisions belong to the retired website prototype and are not game runtime dependencies.
- `docs/references/` plus `references/REFERENCE_INDEX.md` hold user-supplied visual direction. They are not runtime assets and do not grant redistribution rights for embedded artwork.
- Project-authored Godot runtime content (including the royal throne and current effects/materials) is described in the corresponding sections below. Re-review and convert it for Unreal only after source files and provenance are confirmed.

### Royal throne-room PBR surfaces — AmbientCG

- **Creator:** AmbientCG (`https://ambientcg.com`)
- **License:** **CC0 1.0 Universal**. The AmbientCG surface archive records CC0 provenance in `assets_source/candidates/CANDIDATES_DOWNLOAD.json`.
- **Runtime maps:** `game/assets/textures/royal/antique_gold_{color,normal,roughness,metalness}.jpg` (Metal048A), `blue_velvet_{color,normal,roughness}.jpg` (Fabric081C), and `carpet_{color,normal,roughness}.jpg` (Carpet016). These 1K PBR maps add fine metal wear, velvet weave and woven carpet relief to the palace scene.

### Meadow, tree bark and water ripples

- [Grass Ground](https://polyhaven.com/a/grass_ground) and [Japanese Zelkova Bark](https://polyhaven.com/a/japanese_zelkova_bark) by Charlotte Baglioni, Poly Haven, CC0-1.0. The game uses 512 px color, OpenGL normal and roughness maps.
- The Godot runtime water maps are stored under `game/assets/water/`; their current runtime role is specific to the Godot project. Rebuild/reimport for Unreal after source/license review.
- [Bermuda Grass](https://polyhaven.com/a/grass_bermuda_01) by Rico Cilliers, Poly Haven, CC0-1.0. The game uses six medium-sized clumps from the collection.
- [Daniel, standing casual](https://www.innerscene.com/tools/library/3d-parts/daniel-3d-person-standing-casual-f788af5a) by Innerscene, adapted from MakeHuman assets, CC0-1.0. The optimized figure appears at the village fire.

The earlier runtime ocean normal and caustic generation notes describe the Godot-era water study. Preserve the source provenance and verify the current generated files before reuse in Unreal.

### Project-authored Gothic royal throne

- **Runtime model:** `game/assets/architecture/royal_throne_gothic.glb`, rebuilt reproducibly by `tools/build_royal_throne.py` in Blender 5.3.0. Geometry is project-authored; the model has 9,636 measured triangles and four PBR material overrides at runtime.
- **Texture provenance:** Runtime gold and velvet color/normal/roughness maps reuse the existing AmbientCG Metal048A and Fabric081C CC0-1.0 assets documented above. The GLB contains no duplicate texture payload; no restricted throne download is included.

### Forest Stalker creature

- **Source:** `assets_source/candidates/oga/forest_monster_extracted/forest-monster-final.blend`, authored by Čestmír Dammer (CDmir); the accompanying source `Licenses.txt` states CC0. The texture files are included in the supplied source archive.
- **Runtime model:** `game/assets/characters/ForestStalker.glb`, promoted by `tools/export_forest_monster.py`. The exported asset retains the 76-bone rig and six source clips (`Attack`, `Dying`, `Idle`, `Melee_Hold`, `Stand`, `Walk`); measured geometry is 5,562 triangles. The Blender script binds the supplied skin, normal and ambient-occlusion maps into a Godot-compatible PBR material.
