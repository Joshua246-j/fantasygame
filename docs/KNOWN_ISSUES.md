# Known Issues and Migration Blockers

Updated for the Unreal migration handoff. “Open” means not yet resolved or verified by the required evidence. Historical Godot test findings remain scoped to the old build/PC.

## Unreal migration blockers

1. **No Unreal project yet.** Create a dedicated project and pin an exact engine build after G15 preflight.
2. **G15 is not live-verified.** CPU/GPU/RAM values were supplied by the user; driver, GPU TGP, DX12/SM6/DXR support, display, thermals and available disk space are unmeasured.
3. **Memory headroom is below Epic's recommendation.** The reported 16 GB system RAM and 6 GB VRAM are below the currently documented recommended Unreal development values of 32 GB and 8 GB. Prove editor/shader compile stability and a scalable packaged profile.
4. **Asset conversion is unproven.** Test a representative static mesh, skeletal mesh and animation before batch conversion; preserve licenses and source files.
5. **Unreal campaign parity is not implemented.** World acts, water, fire, AI, combat, boss, rescue/escort, saves and packaging require migration and runtime checks.

## Historical Godot baseline findings

These are retained from the prior HP Laptop 15s-fq5xxx / Iris Xe audit and are not current Unreal results:

- Full Godot world runs and synthetic renderer benchmarks had different results because they used different scenes and settings. The audit recorded a 11.1–20.0 FPS full-world range, 1,585.9 MB renderer memory and up to 936 draw calls for a specific test; standalone renderer and palace captures measured different scopes.
- Prior runs reported seven Texture RID leaks on shutdown. Recheck on the current Godot build before calling this fixed.
- Previous water, character, camera and campaign issue notes remain attached to the Godot revision and screenshots in `docs/PROJECT_AUDIT.md`.

Do not convert a historical issue to “fixed” because an Unreal design doc describes a proposed solution. Update this register only after a repeatable target build reproduces and closes the issue.
