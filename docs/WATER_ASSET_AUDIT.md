> **Scope note:** This records the Godot 4.7.2 project state and, where stated, the former HP/Iris Xe results as of each document's original audit date. It is historical, not Unreal implementation or G15 telemetry. Reassess in the migration using `docs/MIGRATION_TO_UNREAL.md`.

# Critical Water Folder & Shader Audit (`WATER_ASSET_AUDIT.md`)

**Audit Date:** 2026-12-02  
**Inspected Locations:**
- `water/` (`Waves.BLEND.zip`, `Waves.BLEND/Waves.blend`)
- `studio/.cache/water_raw/Waves.blend` (identical duplicate copy of `water/Waves.BLEND/Waves.blend`)
- `studio/public/assets/textures/` (`ocean_surface.png`, `water_ocean_normal.png`, `water_ocean_caustics.png`, `water_ocean_foam.png`, `water_ripples.png`, `water_caustics.png`)
- `tools/asset-pipeline/bake_waves_textures.py`
- `studio/scripts/bake_ocean_surface.py` & `studio/scripts/build_waves_textures.py`
- `studio/src/game/shaders/waterShader.ts`
- Online listing referenced by prompt: `https://www.cgtrader.com/items/5738354/download-page` (HTTP 202 JS bot challenge — inspected local archive directly).

## 1. Recursive File Inventory

| Filename | Path | Format | File Size | Dimensions / Polycount | Purpose & Provenance | Compatibility with Godot 4.7.2 |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| `Waves.BLEND.zip` | `water/Waves.BLEND.zip` | `.zip` | `111,986 B` | Contains `Waves.blend` (`851,280 B`) | Original user-supplied realistic water archive (CGTrader #5738354) | Source archive; never ship directly in game |
| `Waves.blend` | `water/Waves.BLEND/Waves.blend` | `.blend` (v`2.92.15`) | `851,280 B` | Base Cube `8` verts / `6` polys; Evaluated Ocean `10,201` verts / `10,000` polys (`50.29 × 50.60 × 1.14 m`) | Procedural Blender Ocean modifier + Cycles/Eevee node shader | **Not directly importable** (modifiers, drivers & Cycles nodes do not export to GLB); **Bake & Reconstruct** |
| `Waves.blend` (dup) | `studio/.cache/water_raw/Waves.blend` | `.blend` | `851,280 B` | Identical to `water/Waves.BLEND/Waves.blend` | Legacy cache duplicate | Remove with `studio/` cleanup or consolidate in `assets_source/water/` |
| `ocean_surface.png` | `studio/public/assets/textures/ocean_surface.png` | `.png` (RGB) | `302,767 B` | `484 × 484` px | Periodic vertex normal map baked from `Waves.blend` Ocean modifier (`viewport_resolution=22`) | **Direct texture reuse / re-bake at 1024px** |
| `water_ocean_normal.png` | `studio/public/assets/textures/water_ocean_normal.png` | `.png` (RGB) | `419,957 B` | `512 × 512` px | Tangent-space normal map baked via Cycles (`OceanHi` + `Bump`) in `bake_waves_textures.py` | **Direct texture reuse / upgrade to 1024px seamless** |
| `water_ocean_caustics.png` | `studio/public/assets/textures/water_ocean_caustics.png` | `.png` (RGB) | `323,983 B` | `512 × 512` px | Periodic 4D Voronoi `DISTANCE_TO_EDGE` caustics baked via Cycles in `bake_waves_textures.py` | **Direct texture reuse / upgrade to 1024px** |
| `water_ocean_foam.png` | `studio/public/assets/textures/water_ocean_foam.png` | `.png` (RGB) | `210,090 B` | `512 × 512` px | Ocean modifier `foam` vertex attribute baked via Cycles | **Direct texture reuse / re-bake** |
| `water_ripples.png` | `studio/public/assets/textures/water_ripples.png` | `.png` (RGB) | `299,345 B` | `512 × 512` px | Seamless FFT + Voronoi tangent normal map from `build_waves_textures.py` | **Direct texture reuse** |
| `water_caustics.png` | `studio/public/assets/textures/water_caustics.png` | `.png` (L) | `130,584 B` | `512 × 512` px | Seamless Voronoi cellular caustic mask from `build_waves_textures.py` | **Direct texture reuse** |

## 2. Deep Blender Scene Inspection (`Waves.blend` in Blender 5.3.0)

Automated Python inspection inside Blender 5.3.0 verified the exact contents of `water/Waves.BLEND/Waves.blend`:

- **File Blender Version:** `2.92.15`, Render Engine `BLENDER_EEVEE`, `24 fps`, frames `1..240`.
- **Collections:** `["Collection"]`.
- **Objects:**
  1. `Camera` (`[0, -42.84, 25.65]`)
  2. `Light` (`[0, 0, 100]`, directional/sun)
  3. `Cube` (`MESH`, 8 verts / 6 polys) with **1 Modifier**:
     - `Ocean` (`OCEAN`, `geometry_mode = GENERATE`, `spectrum = PHILLIPS`, `spatial_size = 50`, `size = 1.0`, `resolution = 7`, `viewport_resolution = 10`, `depth = 200.0`, `wave_scale = 0.63`, `wave_alignment = 0.0`, `wind_velocity = 30.0`, `damping = 0.5`, `wave_scale_min = 0.01`, `random_seed = 5`, `use_normals = false`, `use_foam = false`).
     - **Driver:** `modifiers["Ocean"].time = frame / 50`.
- **Material (`Material`) Node Graph:**
  - `Principled BSDF`: `Base Color = (0.1715, 0.9375, 1.0, 1.0)` (bright turquoise-cyan), `Metallic = 0.75`, `Roughness = 0.0`, `IOR = 1.5`, `Transmission Weight = 1.0`, `Thin Film IOR = 1.33`.
  - `ShaderNodeTexNoise` (`Scale = 5.0`, `Detail = 2.0`, driver `W = frame / 400`) -> `ShaderNodeBump` (`Strength = 0.0` in source, `Distance = 1.0`) -> `Principled BSDF.Normal`.
  - `ShaderNodeLayerWeight` (`Blend = 0.975`, `Fresnel` output) -> `Principled BSDF.Alpha`.
  - `ShaderNodeTexVoronoi` (`feature = SMOOTH_F1`, `Scale = 1.75`, driver `W = frame / 300`) -> `Math` -> `Math.001` -> `Mix (MULTIPLY)` -> `Emission (Strength = 0.5)` -> `Mix Shader (Factor = 0.5)`.
- **Geometry Nodes / External Images:** None (`node_groups = []`, `external_paths = []`, only empty `Render Result` image).
- **Licensing Note:** No `LICENSE.txt` or author attribution file is bundled inside `Waves.BLEND.zip`. Source URL (`https://www.cgtrader.com/items/5738354/download-page`) is gated behind CGTrader anti-bot HTTP 202. Therefore, **raw `Waves.blend` geometry/material is not shipped directly**; instead we bake derivative seamless wave normal, caustic, and foam textures (`1024×1024`) and build original MIT-licensed Godot 4 `.gdshader` shaders inspired by its turquoise palette, Fresnel behavior, and cellular caustics.

## 3. Blender Render Verification (`water/waves_preview.png`)

Rendering `Waves.blend` at frame `45` via Cycles (`960×540`, `16 samples`) revealed:
- With default `Bump.Strength = 0.0`, `Metallic = 0.75`, `Transmission = 1.0`, and `resolution = 7`, the raw `.blend` renders as a very smooth pale-cyan sheet with subtle Voronoi highlights — suitable as a deep ocean reference, **not** directly suitable as a forest river/waterfall without adding flow-direction UV advection, shoreline depth absorption, rock-intersection foam, and layered whitewater waterfall ribbons.

## 4. Existing Web Shader (`studio/src/game/shaders/waterShader.ts`) Audit

- **Strengths:** Separates river, lagoon, pond, waterfall chute, waterfall mist, and plunge splash pool modes; implements Gerstner swell + Fresnel + Voronoi caustics.
- **Defects:**
  - Relies on `gl_FragColor` (Three.js GLSL, incompatible with Godot 4 `.gdshader` PBR/depth pipeline).
  - Has **no depth buffer reading** (`DEPTH_TEXTURE`) and **no screen refraction** (`SCREEN_TEXTURE`), so water cannot show submerged riverbed rocks fading naturally from transparent shallows to deep turquoise, nor generate true intersection foam around arbitrary boulders and riverbanks (it approximated banks only with `abs(vUv.x - 0.5)`).
  - Applies ocean-scale vertical waves (`0.055m + 0.042m + 0.022m`) uniformly to a narrow forest stream.
