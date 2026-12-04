# Hardware Audit and Migration Target

**Status:** The prior HP profile below was measured on the old development PC. The G15 profile is supplied by the user and is pending live verification. It is not appropriate to use old HP performance numbers as G15 or Unreal benchmarks.

## Next Development PC — G15 (User-Provided, Not Yet Verified)

| Property | Reported value | Verification still needed |
|---|---|---|
| Device name | `G15` | Confirm with `Win32_ComputerSystem` |
| CPU | 13th Gen Intel Core i5-13450HX, 2.40 GHz | Confirm exact CPU, core/thread count and power mode |
| Installed RAM | 16.0 GB (15.7 GB usable, as reported) | Measure OS-visible and available memory during editor and game runs |
| Discrete GPU | NVIDIA GeForce RTX 3050 Laptop GPU, 6 GB | Confirm adapter, driver, TGP/power mode, DX12/SM6/DXR, and actual VRAM use |
| Integrated GPU | Intel UHD Graphics (128 MB as reported) | Confirm adapter and active display routing |
| Storage | 459 GB used of 954 GB total, as reported | Measure free space on the project and engine volumes before installing UE/DDC |
| System | 64-bit Windows, x64 processor | Record Windows edition, build, display mode and resolution |

Device ID and Product ID are omitted because they are not needed for development or migration.

### Capability implications

- The user-provided RTX 3050 Laptop GPU belongs to the RTX 2000 series or newer family named on Epic's current Lumen requirements page, but actual support/performance still depends on driver, engine version, RHI, project settings, laptop power and thermal limits.
- Epic currently lists 32 GB RAM and 8 GB graphics RAM as recommended Unreal development specifications. The reported 16 GB RAM and 6 GB VRAM are below those recommendations, so editor and shader compile headroom must be managed and the quality profile must be measured.
- Begin with a scalable 1080p-output candidate only after confirming display resolution. Use Lumen software tracing first; evaluate hardware ray tracing as optional. Do not assume path tracing is suitable for interactive gameplay.
- Select Nanite per static-mesh class and test VRAM, shader compile time, draw cost and fallback behavior. It is not a substitute for culling, instancing, LODs, collision authoring or content optimization.

## Prior Development PC — Historical Godot Baseline

The following was measured on 2026-12-03 on the former HP Laptop 15s-fq5xxx. These results describe only that machine and the checked Godot build.

| Property | Measured value |
|---|---|
| CPU | Intel Core i5-1235U; prior capture reported 4 logical CPUs |
| RAM | 8 GB installed; 7,864 MB OS-visible |
| GPU | Intel Iris Xe; 128 MB dedicated, 3,931 MB shared as reported by diagnostics |
| APIs | Vulkan 1.3.280, DirectX 12 feature level 12_1, OpenGL 4.6.0 |
| Vulkan ray-tracing extensions | None reported in the prior `vulkaninfo` audit |
| Display | 1920×1080, 60 Hz, SDR |

The former machine's audit reported a 11.1–20 FPS range in the full Godot world, 1,585.9 MB renderer memory and 936 draw calls for the specific captured scene. Separate stress and palace tests have different scenes/settings and must not be combined into one comparable benchmark. See `docs/PROJECT_AUDIT.md`, `docs/ROYAL_COURT_ART_PASS.md`, and `docs/RENDERING_PIPELINE.md` for their exact scopes.

## G15 Verification Procedure

Run `tools/check_unreal_environment.ps1` on the target PC before installation and again after setup. Save its output to `evidence/hardware/G15-preflight.txt` and record:

- Windows edition/build, CPU model/logical processors, installed and available RAM.
- All display adapters and drivers; active/high-performance GPU; DX12/SM6 and DXR support using the installed driver/toolchain.
- Display resolution/refresh, laptop power mode, temperatures under sustained load, and available/free space on project, engine, staging and cache volumes.
- The exact Unreal version, Visual Studio/compiler and Windows SDK versions.

Then capture in-engine telemetry from a packaged build at a recorded resolution and preset. Until these steps run, all G15 capability and performance values remain user-reported or targets.
