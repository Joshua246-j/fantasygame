# Lumenwood — The Lost Princess

Lumenwood is a native third-person dark-fantasy action-adventure. This repository currently contains the playable **Godot 4.7.2** baseline and a documented, staged handoff plan for evaluating a migration to **Unreal Engine 5** on the user's G15 PC. The Unreal project and its performance have not yet been created or verified.

The art direction aims for naturalistic materials, cinematic forest and fortress lighting, readable combat, detailed characters, believable water and a compact story campaign. Reference images are visual briefs, not production assets or proof of licensed content.

## Start with the Migration Handoff

1. Read [`AGENTS.md`](AGENTS.md) and [`skill.md`](skill.md).
2. Review [`docs/MIGRATION_TO_UNREAL.md`](docs/MIGRATION_TO_UNREAL.md), [`docs/HARDWARE_AUDIT.md`](docs/HARDWARE_AUDIT.md), and [`references/REFERENCE_INDEX.md`](references/REFERENCE_INDEX.md).
3. On the G15, run `powershell -ExecutionPolicy Bypass -File .\tools\check_unreal_environment.ps1` to capture actual hardware, engine, compiler, driver and disk state.
4. Install the chosen Unreal Engine version from Epic Games Launcher manually, then record its exact version in migration docs. The setup helper does not download the large engine.
5. Use [`prompt.md`](prompt.md) as the Unreal migration brief. Start with a measured vertical slice before porting the full campaign.

## Current Repository Areas

- `game/` — existing Godot project and current gameplay baseline.
- `assets_source/`, `assets_work/` — raw and intermediate material; verify license before reuse or redistribution.
- `docs/` — current audits, migration pipeline, setup and acceptance checklists.
- `docs/references/` — reference imagery already stored in the repository.
- `references/REFERENCE_INDEX.md` — reference details and Unreal acceptance criteria, including user attachments not yet copied into the repository.
- `tools/` — Godot setup and Unreal migration environment checks.
- `evidence/`, `screenshots/` — evidence folders; new Unreal evidence must be captured from actual G15 runs.

## Godot Baseline

The current game can be opened with Godot 4.7.2. Its former HP/Iris Xe measurements remain historical and do not predict performance on the G15 or in Unreal. See [`docs/ENGINE_SELECTION.md`](docs/ENGINE_SELECTION.md), [`docs/RENDERING_PIPELINE.md`](docs/RENDERING_PIPELINE.md), and [`docs/KNOWN_ISSUES.md`](docs/KNOWN_ISSUES.md) for limits and status.

## Unreal Toolchain

Install the engine through Epic Games Launcher after checking available disk space and selecting an exact supported version. For C++ modules, install the compiler/Windows SDK combination supported by that engine version. Keep the launcher-managed engine install outside this repository. See [`docs/TOOLCHAIN_SETUP.md`](docs/TOOLCHAIN_SETUP.md).

```powershell
powershell -ExecutionPolicy Bypass -File .\tools\check_unreal_environment.ps1
powershell -ExecutionPolicy Bypass -File .\tools\setup_unreal.ps1
```

`setup_unreal.ps1` is a preflight and guidance script; it does not silently download Unreal Engine, install drivers, or change project settings.

## Repository Hygiene

Commit source, project configuration, licensed runtime assets, reference documentation and captured evidence. Do not commit engine binaries, Godot import caches, Unreal `Binaries/`, `Intermediate/`, `Saved/`, `DerivedDataCache/`, local IDE state, private credentials, or private machine identifiers. See [`.gitignore`](.gitignore).
