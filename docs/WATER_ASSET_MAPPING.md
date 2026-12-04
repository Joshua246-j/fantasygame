> **Scope note:** This records the Godot 4.7.2 project state and, where stated, the former HP/Iris Xe results as of each document's original audit date. It is historical, not Unreal implementation or G15 telemetry. Reassess in the migration using `docs/MIGRATION_TO_UNREAL.md`.

# Water Asset Conversion & Godot Shader Mapping (`WATER_ASSET_MAPPING.md`)

## 1. Asset Disposition Matrix

| Source Asset | Decision | Output Asset(s) in `game/` | Rationale |
| :--- | :--- | :--- | :--- |
| `water/Waves.BLEND/Waves.blend` (Ocean modifier + Bump + Voronoi) | **Bake & Reconstruct** | `assets_work/water/water_ocean_normal_1k.png`, `water_foam_1k.png`, `water_caustics_1k.png` -> `game/assets/water/*.png` | Blender `Ocean` modifier, `4D` noise/Voronoi drivers, and Cycles `Transmission` nodes cannot export cleanly to GLB/Godot. We bake periodic seamless 1024px tangent normal, cellular caustic, and foam maps in Blender 5.3 and reconstruct shading natively in Godot 4 `.gdshader`. |
| `studio/public/assets/textures/water_ocean_normal.png` (`512px`) | **Upgrade / Re-bake (1024px)** | `game/assets/water/water_normal_a.png` | Upgrade to crisp 1024px periodic tileable normal map for close-up river detail without visible pixelation. |
| `studio/public/assets/textures/water_ripples.png` (`512px`) | **Convert / Upgrade (1024px)** | `game/assets/water/water_normal_b.png` | Secondary cross-scroll normal map for multi-directional ripple interference (eliminates sliding conveyor-belt look). |
| `studio/public/assets/textures/water_ocean_caustics.png` (`512px`) | **Upgrade (1024px)** | `game/assets/water/water_caustics.png` | Projected onto shallow riverbed & blended underwater in river shader. |
| `studio/public/assets/textures/water_ocean_foam.png` & `water_caustics.png` | **Bake / Combine** | `game/assets/water/water_foam.png`, `game/assets/water/waterfall_streaks.png` | Seamless multi-octave foam mask for shoreline/rock contact foam and vertical whitewater waterfall ribbons. |
| `studio/src/game/shaders/waterShader.ts` (Three.js GLSL) | **Reject / Replace** | `game/shaders/water/river_high.gdshader`, `river_balanced.gdshader`, `river_low.gdshader`, `waterfall.gdshader` | Three.js `ShaderMaterial` lacks Godot 4 reverse-Z depth reconstruction, `hint_screen_texture`, PBR roughness/specular integration, and `ReflectionProbe` support. |
| `studio/src/game/world/TerrainBuilder.ts` (`riverGeo`, `wfMainGeo`) | **Reconstruct in Blender/Godot** | `game/assets/water/river_mesh.glb`, `game/assets/water/waterfall_chute.glb` | Replace flat river/quad planes with flow-UV-aligned continuous spline river mesh following terrain gorge + multi-layer curved waterfall ribbons + side streams hugging cliff rock geometry. |

## 2. Target Godot 4 Shader Architecture Mapping

| `Waves.blend` Feature | Godot 4 Native Equivalent |
| :--- | :--- |
| `LayerWeight (Fresnel, 0.975)` | Schlick Fresnel `pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 4.0)` + F0 `0.02` water reflectance |
| `Principled BSDF` Transmission + Deep Teal/Cyan | Depth reconstruction (`INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, depth, 1.0)`) -> Beer-Lambert exponential absorption (`exp(-water_depth * absorption)`) blending shallow transparent riverbed (`vec3(0.14, 0.76, 0.78)`) into deep turquoise-teal (`vec3(0.02, 0.28, 0.38)`), plus screen-space UV refraction (`hint_screen_texture`) on `river_high` & `river_balanced` |
| `ShaderNodeTexNoise` animated `W` normal bump | Dual counter-flowing tangent-space normal maps (`water_normal_a`, `water_normal_b`) advected by river flow UV / flow-map + derivative normal blending (`UDN` / Reoriented Normal Mapping) |
| `ShaderNodeTexVoronoi (SMOOTH_F1)` caustics | Dual-scrolling `water_caustics.png` attenuated by shallow water depth and projected onto submerged terrain/rocks |
| `OceanModifier` foam vertex layer | Depth-difference contact foam (`smoothstep(foam_depth, 0.0, water_depth)`) modulated by `water_foam.png` along shorelines, protruding river boulders, and waterfall plunge pool |
| Specular glints (`Roughness = 0.0`) | `ROUGHNESS = mix(0.04, 0.35, foam_mask); SPECULAR = 0.65; METALLIC = 0.0;` + `ReflectionProbe` environment reflections (+ SSR on Forward+ Cinematic) |
