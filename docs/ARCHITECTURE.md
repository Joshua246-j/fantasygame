# Lumenwood Architecture and Unreal Target Layout

## Current source layout

The repository currently contains a native Godot 4.7.2 baseline under `game/`. This is the implemented project. The Unreal layout below is a target structure for a separate migration project and must not be mistaken for existing files.

```text
game/                 Godot project (current baseline)
assets_source/        Raw input assets; license review required
assets_work/          Intermediate Blender and processing work
docs/                 Audits, migration, setup and acceptance criteria
docs/references/      Reference images already stored in this repository
tools/                Setup, inspection and asset pipeline scripts
evidence/             Captured test and benchmark output
screenshots/           Runtime evidence, labeled by capture/build
builds/                Local exports; ignored by Git
```

## Unreal target structure (planned)

```text
unreal/Lumenwood.uproject
├── Config/                  Input, renderer, scalability and packaging settings
├── Content/
│   ├── Characters/          Hero, King, Princess, guards, enemies, Guardian
│   ├── Environments/        Forest, river, bridge, ruins, fortress, royal court
│   ├── Materials/           Master/instance PBR materials and functions
│   ├── VFX/                 Niagara fire, embers, spray, mist and combat effects
│   ├── Audio/               Licensed music, ambience, dialogue and SFX
│   ├── UI/                  Menus, HUD, subtitles and accessibility
│   ├── Data/                Items, quests, encounter and quality preset data
│   └── Maps/                Acts, arenas, benchmark and calibration scenes
├── Source/                  Game modules only if C++ is needed
└── Tests/                   Automation or documented QA harnesses
```

Generated `Binaries/`, `Intermediate/`, `Saved/` and `DerivedDataCache/` remain outside version control. Keep Godot and Unreal code/data separate during migration.

## System ownership principles

- One authoritative game/quest service owns act progression and idempotent rewards.
- Save service owns versioned persistent state and migration handling.
- Water gameplay volumes own depth/current/hazards; material graphs own appearance only.
- Bridge repair owns the synchronized visual, collision and navigation state.
- Character movement/animation and enemy AI expose clear state transitions and interruption recovery.
- Scalability settings control visual quality only; they must not change quest, collision or water gameplay semantics.
- Asset metadata is data-driven and retains source/license/provenance through Blender conversion and Unreal import.

## Rendering and world-building flow

Blender source → reviewed/export-ready mesh and textures → Unreal import proof → material/LOD/collision setup → level assembly and lighting → packaged profile → reference comparison and recorded telemetry. See `docs/MIGRATION_TO_UNREAL.md` and `skill.md` for exact pipeline criteria.
