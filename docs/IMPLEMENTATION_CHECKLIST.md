# Migration and Release Checklist

Checkboxes represent evidence-backed state. Items are intentionally open until someone performs them on the target G15/Unreal project.

## Repository and transfer

- [x] Root engineering guide and skill file distinguish the Godot baseline from the planned Unreal migration.
- [x] User-provided machine specifications are labeled unverified; device/product IDs are excluded from project docs.
- [x] Unreal-oriented story, reference art criteria, setup guide and reusable implementation prompt are documented.
- [ ] Audit full Git status; commit only source, licensed assets, needed references and evidence. Exclude local caches and private automation files.
- [ ] Confirm GitHub repository access and push the prepared `main` branch.
- [ ] Clone on the G15 and confirm the destination commit and project files.

## G15 and Unreal preflight

- [ ] Run `tools/check_unreal_environment.ps1` on G15 and save the output to `evidence/hardware/`.
- [ ] Confirm Windows build, CPU, installed/available RAM, display resolution, GPU driver, DX12/SM6/DXR support, power mode, temperatures and free disk space.
- [ ] Install Epic Games Launcher and one supported UE version manually; record exact version/build.
- [ ] Confirm Visual Studio and Windows SDK version if C++ is required.
- [ ] Set a local DDC location outside Git and confirm storage headroom.

## Vertical slice

- [ ] Import representative hero, creature, architecture, foliage, water and animation assets from Blender.
- [ ] Review exact license, attribution, scale, pivots, normals, UVs, materials, skeleton, clips, LODs and collision for each asset.
- [ ] Implement hero locomotion, camera collision, weapon, enemy encounter, quest/checkpoint and save/resume.
- [ ] Implement water volume/query gameplay independently from the water shader/material.
- [ ] Verify broken bridge remains non-walkable and repair enables visual deck, collision and navigation together.
- [ ] Produce a Niagara fire/waterfall effect pass with scalability and readable gameplay.
- [ ] Review sky, natural lighting, model detail, atmosphere and color grade against reference criteria.

## Profiling and campaign

- [ ] Profile Editor and packaged Development build separately on G15.
- [ ] Record resolution, preset, average/1% low FPS, frame times, RAM, VRAM, GPU/CPU load, temperature, run duration and engine build.
- [ ] Compare Lumen Software and Hardware paths only when supported; record per-preset results.
- [ ] Port royal court, forest, waterfall, bridge repair, ambushes, ruins, fortress, Guardian, Princess rescue, escort return and ending.
- [ ] Validate versioned save migration, checkpoint recovery, quest idempotence, cinematics and skip behavior.
- [ ] Run a sustained packaged play session to check laptop thermal stability and memory pressure.

## Package and evidence

- [ ] Cook/package Windows Development and launch outside the Editor.
- [ ] Verify settings, input, logs, save/resume, repaired bridge and final escort in the packaged build.
- [ ] Capture actual G15 screenshots and test output for each reference view.
- [ ] Produce Shipping build only after regression review; record package size and SHA-256 from the real artifact.
- [ ] Update docs from observed results and note unresolved issues. Never mark unrun checks as passed.
