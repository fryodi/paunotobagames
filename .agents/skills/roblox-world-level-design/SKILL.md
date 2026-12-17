---
name: roblox-world-level-design
description: Design Roblox worlds, levels, hubs, zones, biomes, cities, dungeons, arenas, and exploration spaces. Use for spatial layout, landmarks, player flow, spawn design, objective placement, onboarding paths, traversal, sightlines, social spaces, performance-aware world layout, and guiding players without text. Integrates with Roblox Studio MCP for live world inspection.
---

# Roblox World Level Design

## Goal

Build spaces that guide players naturally, support the core loop, and feel good on mobile/desktop. Use with Roblox Studio MCP for live iteration.

## Spatial Flow

Design for:

- **Spawn facing first objective/landmark** — player sees where to go immediately
- **First action reachable within 10-30 seconds** — no empty walking
- **Clear routes** using shape, color, lighting, motion, landmarks (not text)
- **Short loops** returning players to rewards, upgrades, social areas
- **New zones visibly tease future goals** — silhouettes on horizon
- **Safe space before challenge space** — gradual difficulty ramp

## Landmarks And Readability

- Each zone has **readable silhouette + color identity**
- **Tall/distinct landmarks** for orientation
- Important interactables **visually louder** than decoration
- Avoid clutter hiding objectives/enemies
- Paths understandable **without walls of text**

## Gameplay Placement

Place:

- Objectives where players **naturally look and move**
- Rewards **immediately after effort**
- Shops/upgrades near **loop return points**
- Social spaces where players **show progress**
- Bosses/challenges after **preparation cues**
- Hidden secrets **off main path**, not onboarding path

## Biomes And Zones (10 Biomes)

| Biome | Palette | Identity | Transition |
|-------|---------|----------|------------|
| Plains | Greens, golds | Open, safe start | → Forest, Desert |
| TemperateForest | Dark greens, browns | Vertical trees, dappled light | → Plains, DenseForest |
| DenseForest | Deep greens, shadows | Maze-like, hidden paths | → Forest, Swamp |
| Swamp | Murky greens, browns | Waterlogged, fog, boardwalks | → Plains, Forest |
| Desert | Sands, oranges, reds | Open, harsh, landmarks critical | → Canyons, Plains |
| AridCanyons | Reds, oranges, stratified rock | Verticality, narrow passages | → Desert, Volcanic |
| Tundra | Whites, pale blues, greys | Flat, wind-swept, cold | → SnowyMountains, Corrupted |
| SnowyMountains | Whites, blues, rock greys | Peaks, caves, elevation | → Tundra, Volcanic |
| VolcanicLands | Blacks, reds, oranges, lava | Dangerous, vertical, glowing | → Canyons, Mountains |
| CorruptedForest | Purples, blacks, sickly greens | Twisted, hostile, magical | → Swamp, Tundra |

## Cities And Settlements

Each settlement has **unique identity** (not recolored copies):

- **Layout reflects geography** (coastal = port, mountain = terraced, forest = tree-houses)
- **Landmark triad**: Center landmark + edge landmark + hidden gem
- **Flow**: Spawn → center → districts → exits
- **Services clustered**: Market, crafting, social near center
- **Interiors explorable**: Not just facades

## Performance-Aware Layout

- **Stream/distant content**: Use `StreamingEnabled` + chunk system (128x128 or 256x256)
- **Avoid over-dense props** in first playable area
- **Intentional particles/transparency/physics/lights**
- **Occlusion + terrain shape + zone gates** to control visual complexity
- **Biome masks** prevent natural elements invading cities (priority system)

## MCP Workflow (Roblox Studio)

1. **Inspect world**: `search_game_tree`, `inspect_instance`, `screen_capture`
2. **Test routes**: `character_navigation` during Play → test first-action time
3. **Adjust layout**: `execute_luau` for measurements, markers, adjustments
4. **Playtest**: check `get_console_output` after changes

## Output Format

Return:
- Player path (spawn → first objective → loop)
- Landmarks and guidance cues per zone
- Objective/reward placement rationale
- Social space plan
- Mobile/performance risks
- Playtest checklist

## Next Steps

Check layout cost with `roblox-performance-optimization`, confirm player flow with `roblox-playtest-qa`.

## Integration With This Project

Your world already has:
- ✅ 5 main islands (2000-5000 studs radius)
- ✅ 10 biomes with territory masks (priority system)
- ✅ Procedural cities via Poisson Disk + graphs (not grids)
- ✅ Streaming chunks (128x128) via ChunkManager
- ✅ Roads via A* pathfinding

Use this skill when: adding new biomes, redesigning cities, placing POIs, fixing player flow, optimizing streaming.