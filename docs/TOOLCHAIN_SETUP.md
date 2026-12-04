# Toolchain Setup and PC Migration

This guide separates tools for the current Godot baseline from the planned Unreal migration. The G15 configuration is not live-verified yet. Do not install or download an engine until available space is checked on the target volume.

## 1. Before Moving the Project

- Push or copy the Git repository and verify the destination commit.
- Preserve licensed source files needed for rebuilds; omit `.godot/`, local app data, engine binaries, editor caches and packaged build output.
- The repository intentionally ignores `assets_source/`, `assets_work/`, the root `water/` folder and `characters model/` archives until source licenses and redistribution rights are confirmed. Copy any needed and verified source material separately; do not assume it is in Git.
- Keep large source libraries on a separate drive or archive when their licenses permit. Copy the asset manifest and licenses with them.
- On the G15, clone the repository to a short, writable local path on the fastest suitable SSD. Confirm the actual free space before installing Unreal Engine or building shader caches.
- Do not copy `.git/config` if it contains local credentials or machine-specific helper settings. Re-add the remote from the documented repository URL and use Git Credential Manager.

## 2. Unreal Target Toolchain (G15)

1. Verify Windows build, CPU, installed/available RAM, GPU and driver, display, power mode, and free space:

   ```powershell
   powershell -ExecutionPolicy Bypass -File .\tools\check_unreal_environment.ps1
   ```

2. Install Epic Games Launcher from Epic's official site and install one supported Unreal Engine version using the Launcher. Record the exact version/build. The project does not pin a version yet, and no engine is bundled in Git.
3. Start with Blueprint development if useful for the prototype. If native C++ is needed, install the Visual Studio and Windows SDK versions currently documented for the pinned UE release; Epic's documentation can change, so verify it at installation time.
4. Set `UE_ROOT` to the exact engine installation folder if automatic detection does not find it. Optional example:

   ```powershell
   $env:UE_ROOT = 'C:\Program Files\Epic Games\UE_5.x'
   ```

   Replace `5.x` with the installed version. Do not save a personal absolute install path into a shared project file.
5. Run the checker again and save output under `evidence/hardware/`. Confirm the active high-performance GPU and available space for the project, Derived Data Cache, staging output and backups.
6. Put Unreal's Derived Data Cache on a fast local drive with room to grow. It is disposable and must remain outside version control.

`tools/setup_unreal.ps1` prints the manual install steps and invokes the preflight checker; it does not install Unreal, change GPU drivers, or download large packages.

## 3. Unreal Requirements to Verify

- Current Epic requirements list 32 GB RAM and 8 GB graphics RAM as recommended for development. The reported G15 has 16 GB RAM and 6 GB VRAM, so close unneeded applications during editor and shader compile work, keep content/texture budgets measured, and avoid multiple editor instances.
- Verify DX12, Shader Model 6, driver, Lumen feature support and Nanite support for the exact engine/driver. Treat Hardware Ray Tracing as optional until profiled.
- For C++ work, use the compiler/SDK combination Epic lists for the exact pinned engine version. For Blueprint-only work, C++ build tools can be added later if needed.
- Optional: Blender for source inspection and export; Git LFS if future individual source assets approach hosting limits; RenderDoc or Unreal Insights for profiling. Do not install optional tools unless needed.

Official links: [UE hardware/software requirements](https://dev.epicgames.com/documentation/en-us/unreal-engine/hardware-and-software-specifications-for-unreal-engine), [Visual Studio setup](https://dev.epicgames.com/documentation/en-us/unreal-engine/setting-up-visual-studio-for-unreal-engine), [project packaging](https://dev.epicgames.com/documentation/unreal-engine/packaging-your-project).

## 4. Existing Godot Baseline Tools

The existing portable setup remains for Godot 4.7.2 baseline work:

```powershell
powershell -ExecutionPolicy Bypass -File .\tools\check_environment.ps1
powershell -ExecutionPolicy Bypass -File .\tools\setup.ps1
```

`setup.ps1` fetches Godot and export templates and verifies official SHA-512 files. It is not the Unreal installer. Keep old HP/Iris Xe audit numbers attached to their original tests only.

## 5. Blender Interchange Notes

- Preserve `.blend` sources and raw inputs separately from Unreal runtime content.
- Test a single static mesh and a single rigged character before batch export.
- Record unit scale, forward/up axes, applied transforms, pivot, normals/tangents, UVs, texture color-space, skeleton, root motion and animation clip names.
- Use Blender-to-FBX for skeletal/animation workflows when validated by the selected engine version. Use GLB/glTF for asset classes where the UE importer path is verified. No format is accepted without an import/reopen test.
- Keep the existing asset license and source URL with every converted asset; conversion does not change redistribution rights.
