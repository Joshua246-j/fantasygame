> **Scope note:** This records the Godot 4.7.2 project state and, where stated, the former HP/Iris Xe results as of each document's original audit date. It is historical, not Unreal implementation or G15 telemetry. Reassess in the migration using `docs/MIGRATION_TO_UNREAL.md`.

# Water & Waterfall Rendering (`WATER_RENDERING.md`)

**Asset Provenance & Pipeline:** Wave parameters derived from local `water/Waves.BLEND/Waves.blend` (`PHILLIPS` ocean spectrum, wind `30`, scale `0.63`), converted via `tools/bake_water_assets.py` and `tools/bake_water_ripples_and_streaks.py` into seamless `1024×1024` tileable maps in `game/assets/water/`: `water_normal_a.png`, `water_normal_b.png`, `water_caustics.png`, `water_foam.png`, and `waterfall_streaks.png`.

## 1. River & Pool Shaders (`game/shaders/water/`)

| Preset | Shader File | Rendering Features | Target FPS Role |
| :--- | :--- | :--- | :--- |
| **Cinematic** | `river_high.gdshader` | 6 directional Gerstner/sine surface ripples, dual scrolling flow normal maps (`normal_map_a/b`), `hint_depth_texture` linear depth reconstruction, Beer-Lambert turquoise-to-emerald absorption, `hint_screen_texture` chromatic refraction, animated Voronoi bed caustics, rock/shore depth foam, Schlick Fresnel grazing sky reflections | High/Cinematic preset (`Forward+`) |
| **Balanced** | `river_balanced.gdshader` | Dual scrolling normals, simplified vertex wave displacement, `hint_depth_texture` Beer-Lambert depth absorption + shoreline foam, Schlick Fresnel + subtle refraction | Default Iris Xe `Balanced` (`Forward+` / `Mobile`) |
| **Performance** | `river_low.gdshader` | Single pass dual-normal specular water with Fresnel reflection, shoreline edge alpha & surface caustics without full-screen copy overhead | `Performance` preset on constrained iGPUs |

## 2. Waterfall System (`game/shaders/waterfall/`)

Waterfalls are never a single flat scrolling quad. Each waterfall site combines:
1. **Multi-Layer Curved Drop Ribbons (`waterfall_cascade.gdshader`):** Primary main chute + secondary split side cascades + lower rock-ledge splash sheets sculpted with curved top lip -> vertical drop -> flared bottom foot.
2. **UV Erosion & Velocity-Based Brightness:** Scrolls stretched vertical flow streaks downward (`v` increasing downward with accelerating speed along the drop curve), modulates core opacity with animated `water_foam.png`, adds crest overhang break-up at `UV.y < 0.12` and churned whitewater aeration at `UV.y > 0.78`.
3. **Expanding Plunge Pool Foam Rings (`plunge_foam.gdshader`):** Submerged horizontal concentric rings pulsing outward from each waterfall impact point and fading smoothly into the pool surface.
4. **Spray & Mist GPU Particles (`GPUParticles3D`):** Rising soft radial mist clouds at the plunge basin + directional droplet spray + wet glossy shoreline stones (`roughness 0.16–0.28`, `metallic 0.04`).
5. **Spatial 3D Audio (`AudioStreamPlayer3D`):** Distance-attenuated waterfall roar + river babble (`SFX` / `Ambient` audio buses).

## 3. Shader refinement — 2026-12-04

- `river_high.gdshader` now breaks shoreline foam into a softer irregular band, adds restrained grazing glints from the existing foam texture, and varies foam brightness subtly over time. It uses the same depth, screen, normal, caustic, and foam texture reads as before; no render pass or texture input was added.
- `waterfall_cascade.gdshader` adds fine animated flow ribs and uses the existing streak/foam textures to break up the crest and impact whitewater. Sheet edges remain feathered by the existing mask.
- `sun_shaft_mesh.gdshader` replaces the hard sinusoidal banding with softer edge falloff and low-frequency value-noise variation. The change uses shader arithmetic only and adds no texture fetches.
- Runtime captures, shader warm-up, water-view FPS, and visual comparison have not yet been recorded for this revision. Keep these refinements provisional until checked in the waterfall and river views on Iris Xe.
