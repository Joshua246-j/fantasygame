# Engine Decision and Migration Status

**Current executable baseline:** Godot 4.7.2-stable.
**Next-engine direction:** Evaluate Unreal Engine 5 on the user-provided G15.
**Decision status:** Unreal is the planned migration target, not an existing port. Create a representative vertical slice and test it before retiring the Godot baseline.

## Why Evaluate Unreal Now

The G15 specification changes the hardware assumptions that led to the earlier Godot-only decision: it reports an RTX 3050 Laptop GPU with 6 GB VRAM and 16 GB system RAM. That should allow testing modern UE rendering features on a dedicated RTX GPU. However, Epic's current recommended Unreal development configuration lists 32 GB RAM and 8 GB graphics RAM, so this PC is below the recommended editor headroom. Performance must be proven on the actual laptop with its power/thermal settings and exact engine build.

## Engine Roles

| Area | Godot 4.7.2 current baseline | Unreal Engine 5 target |
|---|---|---|
| Existing content | Current scenes, scripts, shaders, settings and gameplay live under `game/` | Not created yet; implement under a separate Unreal project and migration branch |
| Rendering | Godot Forward+/Mobile/OpenGL experiments and their recorded evidence | Evaluate Lumen software tracing, selective Nanite, Sky Atmosphere, height fog, Niagara and scalable shadows on G15 |
| Asset exchange | Existing GLB/glTF source/runtime flow | Prepare Blender source and import-tested FBX/glTF asset pipeline, including skeletons, clips, materials and collision |
| Release | Existing Godot Windows `.exe`/`.pck` baseline, where present | Cook/package Windows Development first, then Shipping after external launch/save regression |
| Benchmark status | Prior figures are specific to the HP/Iris Xe and tested scene | No UE benchmark exists; all Unreal figures are pending |

## Unreal Feature Eligibility vs Cost

Epic's current documentation lists NVIDIA RTX 2000-series or newer for Lumen's hardware path, and DX12/SM6-class requirements for relevant UE5 rendering features. The reported RTX 3050 Laptop GPU is of that family, but its precise driver/API support and real-world cost have not been queried on G15. Start with Lumen Software Ray Tracing and compare Hardware Ray Tracing only in the vertical slice. Use Nanite selectively for appropriate static environment meshes, with conventional collision, foliage instances, culling and LOD/HLOD strategy.

UE's feature requirements mean “can enable” and do not guarantee a target frame rate. Prioritize content quality and frame time together. A GTA V comparison is not a performance benchmark for a different engine, scene, resolution, effects stack or laptop power configuration.

## Migration Gate

Proceed to full campaign port only when the G15 vertical slice demonstrates:

1. Stable editor startup, shader compilation, save/reopen, and packaged launch.
2. Correct movement, camera, combat hit timing, water hazards, broken/ repaired bridge collision and quest state.
3. Readable hero/enemy silhouettes, natural sky/lighting, believable waterfall/water, fire/particles and a cohesive cinematic grade against `references/REFERENCE_INDEX.md`.
4. Recorded RAM/VRAM/frame-time/1% low and thermal results over a sustained packaged run at known resolution and settings.
5. Verified licenses/provenance and a repeatable Blender-to-Unreal asset import process.

If the editor is unworkable at 16 GB RAM or the target profile cannot be held on the RTX 3050, adjust feature quality, cache location and migration scope before deciding whether the engine direction remains viable. Do not delete the Godot project as part of this evaluation.

## Official Unreal References

- [Hardware and Software Specifications](https://dev.epicgames.com/documentation/en-us/unreal-engine/hardware-and-software-specifications-for-unreal-engine)
- [Lumen Global Illumination and Reflections](https://dev.epicgames.com/documentation/unreal-engine/lumen-global-illumination-and-reflections-in-unreal-engine)
- [Lumen Performance Guide](https://dev.epicgames.com/documentation/unreal-engine/lumen-performance-guide-for-unreal-engine)
- [Nanite Virtualized Geometry](https://dev.epicgames.com/documentation/unreal-engine/nanite-virtualized-geometry-in-unreal-engine)
- [Packaging Your Project](https://dev.epicgames.com/documentation/unreal-engine/packaging-your-project)
