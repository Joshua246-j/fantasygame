# Acts, World and Compatibility Checklist

This is the acceptance plan for the Unreal migration. Existing Godot act/quest changes are in the baseline and are not evidence of Unreal parity. Mark an item complete only with source inspection or captured runtime evidence.

## Campaign and world arc

- [ ] **Prologue — The King's Charge:** throne-room opening, King dialogue, Princess absence, clear route and quest state.
- [ ] **Act I — Heartwood Crossing:** guide, forest path, river hazard, timber gathering, bridge repair and return-safe checkpoint.
- [ ] **Act II — The Forbidden Wood:** distinct creature silhouettes, readable ambush telegraphs, clues and ruin approach.
- [ ] **Act III — The Fortress Oath:** fortress access, staged arena, multi-phase Guardian, rescue interaction and safe boss state.
- [ ] **Epilogue — The Road Home:** Princess follow/escort behavior, combat pause, repaired bridge crossing, stuck recovery and royal ending.
- [ ] One authoritative quest/service state prevents duplicate rewards, skips and disagreement between dialogue, UI, save and world.
- [ ] Save/load preserves act, flags, checkpoint, inventory/equipment, bridge/gate, boss and escort state.

## Visual compatibility

- [ ] Royal court composition: throne on the right/center focal depth, staged guards, carpet path, tall arches and directional warm light.
- [ ] Natural sky and lighting: readable daylight gradient/clouds, believable ambient fill, controlled exposure and atmospheric depth.
- [ ] Water: correct gameplay depth/current/hazards, surface variation, shoreline foam, spray, mist and readable submerged rocks.
- [ ] Fire: layered flame/embers/smoke, controlled warm bounce, no excessive overexposure or particle overdraw.
- [ ] King, guards, Knight, Princess, forest creatures and Guardian have distinct silhouettes, anatomy, materials and inspected animations.
- [ ] Cinematic look remains consistent while controls, exits, enemies and interactables remain visible.

## Renderer and hardware compatibility

- [ ] Test the packaged Unreal game on the RTX 3050 Laptop GPU at a recorded resolution and preset.
- [ ] Confirm editor/game choose the NVIDIA adapter; record whether integrated-GPU fallback starts.
- [ ] Profile Lumen Software Ray Tracing first and optional Hardware Ray Tracing separately.
- [ ] Compare effects and frame timing in Performance, Balanced and High/Cinematic tiers.
- [ ] Record RAM, VRAM, frame times, 1% lows, temperatures and sustained-run stability. Do not transfer HP/Iris Xe figures to G15.
- [ ] Test save/resume and core story progression in the cooked package with the Editor closed.

## Bridge physics gate

- [ ] Broken state: no walkable central deck collider; fall/hazard and river response are valid.
- [ ] Repaired state: visible deck, collision and navigation link enable together; both directions are traversable.
- [ ] Save/load restores the correct physical and visual bridge state.
