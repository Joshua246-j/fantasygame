# Performance Budget — Unreal Migration Target

**Status:** Provisional targets for the user-reported G15. No Unreal runtime results exist yet. Historical Godot/Iris Xe measurements are summarized separately below and do not carry over.

## 1. Reported target hardware

i5-13450HX, 16 GB RAM, RTX 3050 Laptop GPU with 6 GB VRAM plus Intel UHD iGPU. GPU TGP, active adapter, driver, resolution, thermals and actual free storage have not been measured. Epic currently recommends 32 GB RAM and 8 GB graphics RAM for Unreal development, so the target is below recommended editor headroom.

## 2. Provisional runtime goals

| Profile | Initial use | Goal and tuning direction |
|---|---|---|
| **Performance** | Fallback for thermal/load or lower-end adapters | Stable 30 FPS floor first; reduce internal resolution, shadows, fog, foliage density, water refraction and particle counts; preserve gameplay readability |
| **Balanced** | First G15 gameplay candidate | 1080p output only if the display supports it; Lumen Software Ray Tracing; selective Nanite; scalable shadows/effects; target 30 FPS floor before trying for 60 |
| **High/Cinematic** | Visual comparison and cutscene candidate | Higher shadow/effect/material quality; evaluate Hardware Ray Tracing only if the exact driver/engine supports it and packaged telemetry stays within budget |

These are starting goals, not guaranteed settings. Freeze no preset values until a packaged G15 run has been measured. Keep GPU memory below the card's 6 GB capacity with room for OS/driver allocations; record actual peak and transient use. Track system memory for both editor and standalone runs because shader compilation and Derived Data Cache can create spikes.

## 3. Required benchmark record

For each test capture:

- Commit, exact Unreal build, map/scene, run duration and warm/cold shader state.
- Output and internal resolution, preset, VSync/frame cap, graphics API, GI/reflection path and anti-aliasing/upscaler.
- Average FPS, 1% low, P95/P99 frame time, CPU/GPU frame time, draw/primitive counts where available.
- Process/whole-system RAM, dedicated/shared GPU memory, utilization, temperature and power/performance mode.
- Camera path and effect states (fog, water, fire, Niagara count, foliage density, shadow settings).

Profile an editor run separately from a packaged Development build. Use sustained gameplay to detect laptop thermal throttling. Do not compare results with a different resolution or renderer without labeling the change.

## 4. Optimization order

1. Confirm which GPU renders the game; select the NVIDIA adapter when available.
2. Fix oversized textures, redundant materials, excessive translucent overdraw, unnecessary shadow casters and unbounded effects.
3. Instance repeated foliage/props; use culling, HLOD/LOD and Nanite only where content tests justify it.
4. Reduce dynamic light/shadow cost and simplify water refraction/volumetric effects by scalability tier.
5. Evaluate resolution scaling/upscaler quality on the target display and camera motion.
6. Repeat profiling after each significant content or renderer change.

## 5. Historical Godot measurements (HP / Iris Xe only)

The former HP Laptop 15s-fq5xxx had 8 GB system RAM and Intel Iris Xe. Prior Godot 4.7.2 tests reported scene-specific results including a full-world 11.1–20.0 FPS range with 1,585.9 MB renderer memory and 936 draw calls, and separate synthetic renderer benchmarks with different primitives, settings and performance. These numbers explain why the old project had optimization concerns; they are not Unreal/G15 measurements or comparable to one another without matching test details. See `docs/PROJECT_AUDIT.md`, `docs/ROYAL_COURT_ART_PASS.md` and `docs/RENDERING_PIPELINE.md`.
