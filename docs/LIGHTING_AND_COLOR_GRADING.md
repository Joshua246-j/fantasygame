> **Scope note:** This records the Godot 4.7.2 project state and, where stated, the former HP/Iris Xe results as of each document's original audit date. It is historical, not Unreal implementation or G15 telemetry. Reassess in the migration using `docs/MIGRATION_TO_UNREAL.md`.

# Lighting & Color Grading (`LIGHTING_AND_COLOR_GRADING.md`)

**Visual Direction:** Golden afternoon/late-morning fantasy sunlight filtering through forest canopy haze (`#FFE2AF` key light), cool mossy/blue-slate ambient shadow fill (`#6E8F84` / sky hemisphere), turquoise-emerald crystal river depths, soft horizon mist, and natural ACES Filmic highlights without over-saturated neon tinting or washed-out flat gray shadows.

## 1. Sky & Directional Sun Setup

| Element | Setting / Value | Purpose |
| :--- | :--- | :--- |
| **Sky Resource** | `PanoramaSkyMaterial` using PolyHaven `alps_field_2k.hdr` (with `ProceduralSkyMaterial` fallback) | Realistic HDR ambient specular reflections on wet stones, water, and knight armor |
| **Sun Key (`DirectionalLight3D`)** | Warm Golden `Color(1.0, 0.89, 0.71)`, `light_energy = 2.6`, Pitch `-31°`, Yaw `+36°` | Long sculptural tree & ruin shadows, warm stonework rim highlights |
| **Directional Shadow Mode** | `SHADOW_PARALLEL_4_SPLITS` (`Cinematic`), `SHADOW_PARALLEL_2_SPLITS` (`Balanced`/`Performance`) | Crisp near-hero shadows inside 18 m while cutting Iris Xe shadow vertex passes in half on `Balanced` |
| **Shadow Max Distance** | `85 m` (`Balanced`) / `110 m` (`Cinematic`) / `55 m` (`Performance`) | Covers foreground valley, bridge, ruins, and mid-ground treeline cleanly |
| **Shadow Bias & Blur** | `shadow_bias = 0.03`, `shadow_normal_bias = 1.6`, `shadow_blur = 1.4` | Eliminates shadow acne on uneven stone masonry & cliff slopes |

## 2. Volumetric Atmosphere & Distance Fog

- **Depth Fog (`fog_enabled = true`):** Subtle sage-mist horizon blend (`Color(0.75, 0.83, 0.78)`, `fog_density = 0.0038`, `fog_aerial_perspective = 0.45`, `fog_sun_scatter = 0.35`) so distant castle silhouettes stay atmospheric without turning the foreground chalky (tuned down from the initial `0.0085` benchmark test haze).
- **Volumetric Fog (`volumetric_fog_enabled = true` on `Balanced`/`Cinematic`):** `density = 0.011`, warm scattering `albedo = Color(0.96, 0.88, 0.72)`, `anisotropy = 0.62`, `length = 68.0`, `detail_spread = 2.0`. Combines with gentle additive depth-faded `sun_shaft_mesh.gdshader` light beams inside the forest canopy glade and waterfall gorge.
- **Waterfall Gorge Local Boost:** Localized `FogVolume` (`Additive` / gentle mist box) near the plunge pool to hold backlit waterfall spray mist.

## 3. Indirect Lighting & Color Grading

- **Baked `LightmapGI`:** Quality `Medium`, `bounces = 3`, directional lightmap enabled for all static ruins, stone arches, castle towers, bridge piers, and cliff faces.
- **`ReflectionProbe` Coverage:** Two overlapping box probes (`ValleyBridgeProbe`, `WaterfallSanctuaryProbe`) in `UPDATE_ONCE` mode so river surfaces and metallic armor reflect actual surrounding cliffs and canopy without per-frame cubemap cost.
- **ACES Filmic Tonemap & Color Balance:**
  - `tonemap_mode = Environment.TONE_MAPPER_ACES`
  - `tonemap_exposure = 1.02`
  - `tonemap_white = 6.0`
  - `adjustment_enabled = true`, `adjustment_contrast = 1.06`, `adjustment_saturation = 1.08` — rich emerald/turquoise water & moss greens paired with warm gold sunlight and dark iron/slate contrast.
