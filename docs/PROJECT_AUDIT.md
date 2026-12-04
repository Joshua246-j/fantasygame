> **Scope note:** This records the Godot 4.7.2 project state and, where stated, the former HP/Iris Xe results as of each document's original audit date. It is historical, not Unreal implementation or G15 telemetry. Reassess in the migration using `docs/MIGRATION_TO_UNREAL.md`.

# Complete Project Audit — Baseline (`v1.1.0` -> `v0.1` Rebuild Baseline)

**Audit Date:** 2026-12-03  
**Audited Engine & Build:** Godot Engine `4.7.2-stable` (`ed1daf0bf`), Forward+ Vulkan `1.3.280`, Jolt Physics, `game/scenes/world/LumenwoodWorld.tscn`.  
**Target/Audit Hardware:** `HP Laptop 15s-fq5xxx` (`12th Gen Intel Core i5-1235U`, `8192 MB` RAM / `7864 MB` OS visible, `Intel(R) Iris(R) Xe Graphics` `128 MB` dedicated / `3931 MB` shared, no Vulkan RT).

## 1. Live Baseline Execution Results (Measured 2026-12-03)

1. **`E2EVerify.tscn` (`evidence/baseline/logs/e2e_baseline.log`):**
   - `16` automated functional assertions passed (`MainMenu`, `Player` spawn, `Bridge` gap drop to `y = -1.51`, `Bridge` repair `y = 1.50`, `Courtyard` wall collision, `SaveManager`), **0** failed in script assertions.
   - **Measured Performance (`Balanced` preset, Forward+):**
     - `ForestGlade`: **`14.1 FPS`** (`MIN=7.5 FPS`, `VRAM=1585.9 MB`, `DRAWS=936`, `PRIMS=1,100,707`)
     - `RiverBank`: **`12.9 FPS`** (`MIN=7.8 FPS`, `VRAM=1585.9 MB`, `DRAWS=805`, `PRIMS=1,025,020`)
     - `WaterfallGorge`: **`11.1 FPS`** (`MIN=7.5 FPS`, `VRAM=1585.9 MB`, `DRAWS=316`, `PRIMS=545,819`)
     - `CourtyardGate`: **`16.1 FPS`** (`MIN=7.3 FPS`, `VRAM=1585.9 MB`, `DRAWS=460`, `PRIMS=710,600`)
     - `Sanctuary`: **`20.0 FPS`** (`MIN=7.3 FPS`, `VRAM=1585.9 MB`, `DRAWS=176`, `PRIMS=410,619`)
   - **Shutdown Leak:** `WARNING: 7 RIDs of type "Texture" were leaked` (`servers/rendering/rendering_device.cpp:8900`).
2. **`RendererBenchmark.tscn` (`1280×720`, VSync disabled, `~2.10M` stress primitives):**
   - `Forward+`: **`87.42 FPS`** avg (`11.44 ms`), **`82.50 FPS`** 1% low (`12.12 ms` P99), `109.2 MB` static RAM, `770.5 MB` VRAM, `308` draw calls.
   - `Mobile`: **`156.48 FPS`** avg (`6.39 ms`), **`150.00 FPS`** 1% low (`6.67 ms` P99), `81.9 MB` static RAM, `448.8 MB` VRAM, `191` draw calls.
   - **Root Cause Conclusion:** Godot `Forward+` itself runs fast (`87 FPS`) on Iris Xe. The `11–16 FPS` collapse in `LumenwoodWorld.tscn` is caused by scene architecture bottlenecks: `936` draw calls, `~50 MB` of packed uncompressed hero PNG textures pushing VRAM to `1586 MB` on shared DDR4-3200, non-instanced shadow-casting trees (`148` separate `Node3D`s), and heavy alpha-scissor overdraw (`9,550` foliage MultiMesh cards + 16 additive sun-shaft planes).

## 2. Visual, Physics & Gameplay Issue Register (Prioritized)

| Issue ID | Severity | System | Reproduction / Evidence | Root Cause |
| :--- | :---: | :--- | :--- | :--- |
| **ISS-01** | **CRITICAL** | Campaign / Story (`REF-07..11`) | Launch `LumenwoodWorld` -> spawns directly at forest camp with Watchfire/Sanctuary quest; no Royal Throne Room, King, Guards, Forest Ambushes, Gothic Fortress, Princess, Rescue, Escort, or Return Ending. | Previous v1.1.0 implemented only an early 4-chapter Sanctuary Beacon slice rather than *Lumenwood — The Lost Princess*. |
| **ISS-02** | **CRITICAL** | Character Models (`REF-02`, `REF-10`, `REF-11`) | Inspect `screenshots/04_hero_front.png`, `05_hero_back_shoulder.png`, `06_hero_combat_swing.png`, `14_guardian_combat.png`. | `TrailKnight.glb` uses cylinder lathes/tubes with an empty visor slit (grass visible through helmet eyes!), Elder Rowan clones the knight model, Boss (`RuinGuardian`) is a static statue sliding on a grey round base pedestal with floating hammer and box visor, and Princess/King/Enemies don't exist yet. |
| **ISS-03** | **CRITICAL** | Performance & Memory | Run `E2EVerify.tscn` -> `11.1–16.1 FPS`, `1585.9 MB VRAM`, `936` draw calls, `7` leaked Texture RIDs. | Two massive character GLBs (`29.7 MB` + `24.6 MB`) + `50 MB` packed PNGs + 148 un-instanced trees + 9,550 high-overdraw grass/pebble instances + un-freed `ImageTexture`s. |
| **ISS-04** | **HIGH** | Water & Riverbed Depth (`REF-01`, `REF-04`) | Inspect `07_broken_bridge_approach.png`, `08_broken_bridge_gap.png`, `waterfall_04_close.png`. | `WorldTerrain.height_at()` uses a discontinuous `if/else` step (`-1.70` vs `-0.95`), producing a sharp bright-cyan underwater cliff line; decimated river stones create jagged cyan polygons in `river_high.gdshader`. |
| **ISS-05** | **HIGH** | Waterfall Geometry & Lighting (`REF-01`) | Inspect `waterfall_02_side.png`, `12_waterfall_valley.png`. | Curved cascade sheets float forward of cliff rocks (visible air gaps from side view), harsh dark shadow cliffs, and `PlayerController` enters deep pool without proper wading/swimming transition poses. |
| **ISS-06** | **HIGH** | Level Placement & Camera Obstruction | Inspect `07_broken_bridge_approach.png` (floating boulder on east riverbank), `13_courtyard_gate.png` (rock blocking camera), `15_sanctuary_overlook.png` (cliff wall clipping into marble rotunda). | Manual prop coordinates (`y` offsets) and ungrounded boulders float or intersect architecture; camera yaw presets clip near rocks. |
| **ISS-07** | **HIGH** | Animation & Combat Rigging | Inspect `06_hero_combat_swing.png`, `shield_guard.png`, `08_broken_bridge_gap.png`. | `Sword_Attack` splays arms unnaturally; `ShieldGuard.gd` twists arm/shield awkwardly; no `AnimationTree` blendspace, foot IK, or multi-attack/stagger/tree-chop/repair states. |
| **ISS-08** | **MEDIUM** | Architecture & Navigation | Inspect `game/scripts/world/LumenwoodWorld.gd` (1,027 lines). | World building, foliage, quests, lighting, and colliders live in one monolithic script with no `WaterBody` spatial volume manager, `NavigationRegion3D`, `Cinematics`, or `EscortAI`. |
| **ISS-09** | **LOW** | Legacy Repo Cleanup | `git status` shows deleted `studio/` and root JS configs uncommitted. | `backup/pre-native-migration` (`aba2f1c`) already archives legacy web files cleanly; commit clean native baseline. |
