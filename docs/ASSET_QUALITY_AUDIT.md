> **Scope note:** This records the Godot 4.7.2 project state and, where stated, the former HP/Iris Xe results as of each document's original audit date. It is historical, not Unreal implementation or G15 telemetry. Reassess in the migration using `docs/MIGRATION_TO_UNREAL.md`.

# Asset Quality Audit — Lumenwood (v0.1)

Every character, creature, architecture piece, prop, material, and vegetation source asset was inspected in Blender 5.3.0 / Godot 4.7.2 under neutral studio lighting before promotion to production.

## Characters & Humanoids (P2 Targets: REF-02, REF-07, REF-11)

| Asset / Path | License | Measured Stats | Decision | Reasoning & Action |
|---|---|---|---|---|
| `game/assets/characters/TrailKnight.glb` | Procedural / Internal | 12,189 tris, 53 bones (`UAL`), cylinder limbs, detached stick fingers, open visor slit | **REJECT / REPLACE** | Cylindrical limbs, detached fingers, sky/grass visible through helmet slit. Replace with `HeroKnight.glb`. |
| `game/assets/characters/HeroAdventurer.glb` | Procedural / Internal | ~29.7 MB textures bloated, shared onto Elder Rowan | **REJECT / REPLACE** | Misused for Elder Rowan; replace both hero and Elder Rowan with dedicated MPFB2 characters. |
| `assets_source/candidates/oga/armored_knight_extracted/armor.blend` | CC-BY 3.0 | 19,217 tris, 2048px PBR maps (`color/metal/nmap/rough`), A-pose sculpted plate, crest, sword, shield | **KEEP & UPGRADE** | Sculpted gothic plate chest, pauldrons, gauntlets, greaves, helm. Pair over MakeHuman male anatomy + cape + UAL 53-bone skinning (`1k` compressed PBR) -> `HeroKnight.glb` & `RoyalGuard.glb`. |
| `assets_source/mint_cc0/armored-fantasy-knight.glb` | CC0-1.0 | 19,678 tris, 2048px PBR, fluted knight plate on circular pedestal in prayer pose | **UPGRADE / GUARD BASE** | Strip pedestal plinth; extract pauldrons/surcoat/helm proportions for Royal Guard pose / statue accents. |
| `assets_source/candidates/oga/animated_knight.blend` | CC-BY-SA 3.0 | 646 tris, 50 bones | **REJECT** | Far below photorealistic quality bar. |
| `assets_source/characters/oga_candidates/oga_Knight_0.blend` | CC-BY 3.0 | 41,745 tris, disconnected armor floaters, exposed bare thighs | **REJECT** | Cartoony silhouette and broken broken-out accessories. |
| `assets_source/candidates/oga/skeleton_knight.blend` | CC-BY 3.0 | 6,336 tris, 18 bones | **REJECT** | Stylized flat-shaded skeleton with low detail. |
| `assets_source/characters/innerscene/daniel.glb` | CC0-1.0 (MakeHuman) | 113,926 tris, realistic male head, hands, eyes, eyebrows, eyelashes | **KEEP & STRIP/RE-RIG** | Strip modern jeans/jacket; use MPFB2/Daniel head+skin textures for unhelmeted Knight face (`REF-11`) + Elder Rowan + King Alderic bases at `~12–16k` tris total. |
| `assets_source/characters/oga_candidates/oga_female_warrior_extracted/.../female warrior.blend` | CC0 / CC-BY (MakeHuman base) | 86,456 tris, female MakeHuman face/body + hair + eyelashes | **KEEP BASE / REMOVE TATTOO** | Use clean MakeHuman female head/eyes/skin base (or MPFB2 fresh `Gender=0`) stripped of fantasy face marks for Princess Lyra (`REF-11`). |
| `assets_source/candidates/mh/1379_Medieval_Dress__non-hist/` | CC-BY | 7,852 tris dress mesh + normal map + belt/bell sleeves | **KEEP & UPGRADE** | Draped pleated medieval dress (`mh_1379`) + gold trim -> primary gown for **Princess Lyra** (`REF-11`), shaded with sunset/twilight royal velvet/linen (`1k`). |
| `assets_source/candidates/mh/143_Viking_dress/` | CC0-1.0 | ~8k tris full-length apron-dress & brooches + normals | **KEEP** | Backup/villager medieval gown (`CC0`). |
| `assets_source/candidates/mh/1383_brass_circlet_crown/` | CC-BY | 4,692 tris ornate lotus circlet | **KEEP & DECIMATE** | Decimate gently (`~2.2k` tris) for Princess Lyra's royal circlet (`REF-11`) & heavier crown variant for King Alderic (`REF-07`). |
| `assets_source/candidates/mh/1471_O4saken_long01/` | CC0-1.0 | Long layered hair cards + normal map | **KEEP & STYLE** | Trim front fringe away from brow so face/eyes show cleanly under circlet (`REF-11`). |
| `assets_source/candidates/mh/1811_Elvs_Island_Princess_Hai/` | CC-BY | Flowing long hair cards + normal map | **KEEP (ALT HAIR)** | Strip floral headpiece; strong alternate princess hair. |
| `assets_source/candidates/mh/2014..2018` (`casco_templario`, `cota_malla_traje`, `peto_templario`, `guantes`) | CC0-1.0 | Chainmail suit 10,700 tris, tabard 167k (needs decimate to 5k), nasal helm 6,420 | **KEEP & DECIMATE** | Chainmail base layer & cloth tabard for Knight (`REF-02`), Guards (`REF-07`), and Dread Boss chainmail skirt. |
| `assets_source/candidates/mh/2406_Hero_cape_3/` | CC0-1.0 | 10,016 tris frayed/tattered draped cape (`mh_2406`) | **KEEP & DECIMATE** | Decimate `~3.5k` tris, double-sided velvet/wool cloth PBR -> Knight tattered cloak (`REF-02`) & King's crimson mantle. |
| `assets_source/candidates/mh/2614_Beard_Viking/`, `3125_BTH_Full_Brown_Beard/`, `2617..2619` | CC0-1.0 | Sculpted full beards + chainmail wool tunic/pants/boots | **KEEP** | Use for **King Alderic** (`REF-07` royal silver beard & crimson/gold embroidered tunic) and **Elder Rowan** (`3238` monk robe + beard). |
| `assets_source/candidates/mh/250`, `34`, `1482`, `1917` | Mixed | Wireframe hood, clipped cutout dresses, glossy suit | **REJECT** | Unsuitable cutouts, glitched skirts, or stylized wireframe. |

## Enemies & Boss (P2 Targets: REF-08, REF-10)

| Asset / Path | License | Measured Stats | Decision | Reasoning & Action |
|---|---|---|---|---|
| `assets_source/candidates/oga/forest_monster_extracted/forest-monster-final.blend` | CC0-1.0 | 6,582 tris, 76 bones, 6 actions (`Idle`, `Stand`, `Attack`, `Melee_Hold`, `Dying`) + AO/Norm/Spec maps | **KEEP & REBIND PBR** | Broken Blender Internal node texture links in `.blend` (`grey` in EEVEE); rebind PBR maps + alpha foliage crown -> `ForestStalker.glb` (`REF-08`). |
| `assets_source/candidates/oga/nightmare_hound.blend` | CC-BY 3.0 | 61,275 tris, 0 bones, vivid anatomical demon hound (`enemy_nightmare_hound.png`) | **KEEP & DECIMATE/RIG** | Visual match to `REF-08` dark forest predator; decimate `~12k` tris and rig quadruped `Idle`, `Run`, `Bite`, `Hit`, `Die` -> `NightmareHound.glb`. |
| `assets_source/candidates/oga/animated_boss_extracted/source/dhor.fbx` | CC-BY 4.0 | 41,200 tris, 77 bones, 15 actions, stylized WoW dwarf skeleton | **REJECT** | Stylized cartoon proportions violate photorealistic `REF-10` giant knight tone. |
| `assets_source/candidates/oga/chained_demon_extracted/...`, `demon.blend` | CC-BY 3.0 | 1,474 – 3,490 tris | **REJECT** | Too low-poly and unfinished for AAA final boss (`REF-10`). |
| `game/assets/props/knight_memorial_statue.glb` (current `RuinGuardian`) | Internal / `mint_cc0` | Static unrigged memorial sculpture on cylinder base | **REJECT FOR BOSS** | Visually reads as a statue slid on ice; replace with rigged two-phase **Dread Sovereign Boss** (`DreadBoss.glb`, `armor.blend` kitbashed dark spiked steel + horned helm + tattered cape + greatsword on `53-bone UAL rig`). |

## Architecture, Ruins, Furniture & Nature (P3 Targets: REF-01..05, REF-07..09)

| Asset / Path | License | Measured Stats | Decision | Reasoning & Action |
|---|---|---|---|---|
| `assets_source/oga_cc0/fantasy_ruins/FantasyRuins_Ready/` (12 `.dae` -> `assets_work/ruins_converted/*.glb`) | CC0-1.0 | `52` to `3,433` tris per piece; includes `CathedralRuins_01`, `RuinArch_01`, `SpeakingStones_01`, `TempleRuin_01`, `TempleRuin_02` + hanging vines + normal maps | **KEEP & NORMALIZE SCALE** | Extraordinary silhouette & low tri budget; normalize scale (`~0.18–0.28`) + deduplicate textures into `1k/512px` shared PBR atlas (`REF-03`, `REF-09`). |
| `assets_source/toxsam_cc0/*.glb` & `assets_source/hf_cc0/*.glb` | CC0-1.0 | Modular stone arches, towers, bridge segments, banners | **KEEP** | Combine into Royal Throne Room pillars, Gothic Gatehouse arches, courtyard battlements, and banners (`REF-07`, `REF-09`). |
| `assets_source/mint_cc0/{gothic-stone-cathedral,medieval-stone-castle}.glb` | CC0-1.0 | 18.6k / 19.8k tris miniature landmark silhouettes | **KEEP (BACKGROUND ONLY)** | Texture texels too coarse close-up; reserve for mid/far castle keep skyline (`REF-09`). |
| `assets_source/candidates/polyhaven/{lantern_chandelier_01,brass_candleholders,GothicCabinet_01}` | CC0-1.0 | 5.9k / 41.9k (decimate to 6k) / 12.1k tris photorealistic props | **KEEP** | Ideal for `REF-07` Royal Throne Room & sanctuary micro-detail. |
| `assets_source/candidates/oga/redwood_throne_extracted/Throne.blend` | CC0-1.0 | 866 tris boxy stylized throne | **REJECT / REBUILD** | Too cartoonish/blocky; sculpt bespoke Gothic gilded-oak & crimson tufted velvet Royal Throne (`REF-07`). |
| `game/scripts/world/RoyalPalace.gd` (`_build_throne`, `_build_apse`) | Project-owned geometry + AmbientCG CC0 PBR | Batched Gothic rib arches, scaled tiered dais, brass tuft buttons, crest, carved arm details, rose tracery; 1K antique-gold, velvet and carpet maps | **KEEP / ITERATE** | Tuned for the local Iris Xe budget with instanced arch segments; this is an in-engine art pass, not a scan-based AAA asset. External high-detail model retrieval was unavailable in the build environment, so no unverified model is shipped. |
| `assets_source/candidates/polyhaven/{dead_tree_trunk,dry_branches_medium_01,fir_sapling,calathea_orbifolia_01}` | CC0-1.0 | 101k / 16.8k / 433k / 16.6k tris | **KEEP AFTER DECIMATION** | Must decimate (`2k–4k` tris LODs) and instance via `MultiMeshInstance3D`; skip `jacaranda_tree.bin` (`203 MB`). |
| `assets_source/candidates/ambientcg/{Carpet016,Fabric081C,Metal048A,Leather037,Bricks097,Wood094}` | CC0-1.0 | 1K PBR sets | **KEEP** | Royal crimson/woven carpet, gothic brickwork, armor brushed steel, timber & cloth micro-surfaces. |

### Royal Throne update — 2026-12-04

| Asset / Path | License | Measured Stats | Decision | Reasoning & Action |
|---|---|---|---|---|
| game/assets/architecture/royal_throne_gothic.glb | Project-owned geometry + AmbientCG CC0-1.0 maps | 14,046 triangles, 4 material surfaces, 3.55 × 3.92 × 1.95 m, 1,521,712 bytes | **KEEP / ITERATE** | Blender-built Gothic lancet frame, scrollwork, lapis crest, padded diamond-quilted velvet and engraved-metal PBR. Captured in Godot Forward+; the seated King model/pose and hall background remain below the photographic reference standard. |
