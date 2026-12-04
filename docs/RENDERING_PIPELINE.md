# Rendering Pipeline — Unreal Target and Godot History

**Unreal status:** Planned and unbenchmarked. Use a vertical slice on the user-reported G15 before locking settings.
**Current implementation:** The source game under `game/` is Godot 4.7.2; its shader and renderer decisions are Godot-specific.

## 1. Unreal Render Path to Evaluate

- Windows DX12 and Shader Model 6, subject to the exact engine/driver capability check.
- Lumen Software Ray Tracing as the first global illumination/reflection candidate; compare Hardware Ray Tracing as an optional tier, not an assumed default.
- Nanite only for suitable static geometry after import, memory and frame-time checks. Retain conventional LOD/HLOD, foliage instancing and authored collision where useful.
- Sky Atmosphere, physically scaled Directional Light, Sky Light and authored cloud/sky detail; avoid relying on overexposed bloom to create daylight.
- Height fog and restrained local volumetric effects for depth and shafts; use quality tiers and camera readability tests.
- Filmic tone mapping, controlled exposure/white balance, highlight roll-off, shadow detail and restrained bloom. Fix lighting/material response before cinematic grading.
- Niagara for fire, embers, sparks, impact dust, waterfall spray and mist; use scalability, bounds, pooling, fixed spawn budgets and limited translucent overdraw.

Treat each renderer effect as a measured option. Do not assume the reported RTX 3050 Laptop GPU or 6 GB VRAM guarantees any particular frame rate. Start with a 30 FPS floor and profile a packaged build, then raise the target only if sustained results allow it.

## 2. Visual Look Development

1. Build a calibration map with neutral gray/color patches and roughness/metal spheres.
2. Fix exposure and white point; calibrate the natural sky/daylight range, then tune materials.
3. Place primary directional light and ambient fill to show armor, face, foliage and rock forms without flattening shadows.
4. Add mist, shafts and particles only to explain scale, weather or action. Preserve contrast and readable paths.
5. Grade the complete sequence from forest daylight to torchlit ambush, fortress interiors, boss arena and warm return ending so color continuity survives transitions.
6. Capture static reference views and gameplay motion at the same settings. Check ghosting, foliage shimmer, temporal artifacts, translucent water and UI readability.

## 3. Water, Sky and Fire

- Keep water gameplay volumes/queries authoritative for depth, current, exit, hazard and bridge-rapids behavior. Screen-space depth/refraction affects appearance only.
- Build water from spline/bank/riverbed geometry with depth fade, absorption, foam and restrained refraction. Validate shore contact and waterfall attachment at near, side and distant views.
- Sky should show natural hue gradients, cloud breakup and atmospheric depth that support silhouette separation. Use a neutral baseline, then add dreamy haze selectively.
- Fire consists of controlled flame shape, emissive core, warm light, embers, smoke and sparks. Keep lighting contribution stable enough for gameplay and use scalability to reduce particle/translucent load.

## 4. Asset and Shader Pipeline

Blender source → test export → Unreal import → PBR material setup → LOD/Nanite/collision decision → world placement/lighting → packaged profile → evidence and visual review. Each asset keeps its license and provenance record.

Prefer reusable master materials and instances with intentional parameter sets. Avoid unnecessary shader permutations. Store textures with correct color space, mip settings and compression; validate normal map orientation and ORM channels after import. Use Niagara/Material effects for dynamic fire/water VFX, but separate appearance from gameplay.

## 5. Historical Godot Renderer Data

The existing `Forward+`, `Mobile` and OpenGL Compatibility measurements are specific to Godot 4.7.2 and the former HP/Iris Xe environment. Renderer benchmark values in older evidence files refer to distinct scene versions/settings. They must not be copied into the Unreal benchmark or used as G15 predictions. `docs/KNOWN_ISSUES.md` and `docs/PROJECT_AUDIT.md` retain the Godot-specific issue history.
