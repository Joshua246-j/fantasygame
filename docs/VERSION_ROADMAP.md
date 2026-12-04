# Lumenwood Roadmap — Unreal Migration

This roadmap supersedes the old Godot-only v0.x list. The current Godot game remains a baseline; every Unreal milestone below is pending implementation and evidence.

| Milestone | Focus | Exit evidence |
|---|---|---|
| **M0 — Transfer ready** | Push project, remove local caches from Git, verify licenses and reference docs | Clean clone on G15; no missing source assets; exact revision recorded |
| **M1 — Toolchain locked** | Select/install UE version, verify GPU/API/compiler/storage | Preflight output, engine build/version and environment captured |
| **M2 — Import proof** | Blender → Unreal assets for hero, creature, environment and animation | Correct scale/skeleton/material/LOD/collision on reopened project; license data retained |
| **M3 — Vertical slice** | Forest path, hero/camera/combat, waterfall, enemy, fire, bridge repair, save/checkpoint | Repeatable packaged gameplay and reference comparison |
| **M4 — Rendering lock** | Natural sky, lighting, Lumen, Nanite, Niagara and quality tiers | G15 editor + packaged profiles at known settings, sustained thermal run, chosen defaults documented |
| **M5 — Acts and world** | Royal opening, forest, bridge, ambush, ruins, fortress, Guardian, rescue and return | Complete quest/save regression with visual captures and collision validation |
| **M6 — Release candidate** | Optimization, accessibility, settings, Windows packaging and credits | Development package passes; Shipping package, size/checksum/logs/screenshots recorded |

Do not skip M2 or M3 to bulk-import the full world. Record failures and revise the pipeline before scaling content.
