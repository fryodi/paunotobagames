---
name: roblox-luau-architecture
description: Design, inspect, and refactor Roblox Luau game architecture. Use for ModuleScript/service boundaries, client-server flow, RemoteEvents/RemoteFunctions, ReplicatedStorage organization, reusable systems, script placement, and safe Studio MCP code-edit workflows.
---

# Roblox Luau Architecture

## Goal

Keep Roblox game code modular, server-authoritative, and easy to extend. Use Roblox Studio MCP to inspect existing scripts before changing architecture.

## MCP Workflow (Roblox Studio)

1. Start with `list_roblox_studios`, `set_active_studio` if needed, `get_studio_state`
2. Locate code with `script_search` or `script_grep`
3. Read relevant scripts with `script_read` before editing
4. Apply edits with `multi_edit`
5. Playtest with `start_stop_play`
6. Check `get_console_output` for regressions

## Placement Rules

| Location | Purpose | Examples |
|----------|---------|----------|
| `ServerScriptService` | Authoritative game logic, services | CombatServer, StaminaService, ItemService, WorldGenerator |
| `ReplicatedStorage/Shared` | Constants, types, remotes, pure helpers | Config, CombatConfig, DamageCalculator (server), CharacterSprites |
| `ReplicatedStorage/Client` | Client-only modules | UI controllers, InputContext, CameraController |
| `StarterPlayerScripts` | Client entry points, local systems | ClientMain, PlayerController, CombatInput |
| `Workspace` | Rare, intentional; prefer service-style scripts | Tagged instances, configured folders |

**Avoid**: Scattering duplicated constants across client/server. Scattering logic in Workspace scripts.

## Remote Boundaries (Security)

- **Every client payload is untrusted** — validate everything
- **Narrow remotes** with explicit action names + typed payload checks
- **Rate-limit** player-triggered remotes affecting economy/inventory/combat/placement
- **RemoteFunctions sparingly** — avoid long-yielding server calls from client
- **Never let client decide**: currency, inventory, ownership, damage, quest completion, purchase grants

## Module Pattern

Use modules for:

- **Services** with `Init` and `Start` lifecycle
- **Data access wrappers** (DataStore abstraction)
- **Economy calculations** (pure functions)
- **Reward tables + balancing constants**
- **UI controllers** (client)
- **Shared utilities** (deterministic, side-effect-light)

**Keep modules small** — another system should depend without importing unrelated behavior.

## Deep Modules Over Shallow

**Deep module**: lots of behavior behind small, stable interface  
**Shallow module**: interface nearly as complex as implementation

**Interface** = function signature + invariants + ordering + error modes + which side may call it  
In Roblox, a Remote's contract IS part of its interface.

**Deletion test**: Imagine deleting a module. If complexity vanishes → pass-through → inline it. If same complexity reappears across call sites → keep it and deepen it.

**Locality**: Related behavior + its valuable-state rules in ONE module (not scattered across LocalScript, Script, 3 constants files).

**Good seams** named from game vocabulary ("coin economy service", "quest tracker") not generic ("Handler", "Manager").

## Your Project's Current Architecture

```
src/
├── ServerScriptService/
│   ├── CombatServer.server.luau      ← Combat authority
│   ├── ItemService.server.luau       ← Inventory authority
│   ├── StaminaService.server.luau    ← Stamina authority
│   ├── SkillService.server.luau      ← Skills authority
│   ├── EnvironmentService.server.luau
│   ├── World/
│   │   ├── WorldGenerator.luau       ← Procedural world (NEW)
│   │   ├── BiomeTerrainGenerator.luau
│   │   ├── TerrainGenerator.luau     ← Perlin/fBm
│   │   ├── BiomeDistributor.luau     ← Temp/Moisture → biomes
│   │   ├── TerritoryMasks.luau       ← Priority masks
│   │   ├── CityGenerator.luau        ← Poisson Disk + graphs
│   │   ├── RoadGenerator.luau        ← A* paths
│   │   ├── ChunkManager.luau         ← Streaming 128x128
│   │   ├── WorldValidator.luau       ← Auto-validation
│   │   └── ZoneService.luau          ← Zone attributes
│   └── Combat/
│       ├── EnemyAI.luau              ← AI state machines
│       └── EnemyFamiliesConfig.luau  ← Data-driven enemies
├── ReplicatedStorage/
│   ├── Shared/
│   │   ├── Config.luau               ← All constants
│   │   ├── CombatConfig.luau         ← Combat constants
│   │   ├── CharacterSprites.luau     ← Sprite system
│   │   └── Pixel/                    ← Pixel art generators
│   ├── Input/                        ← InputContext (GameplayContext)
│   └── Combat/Remotes/               ← RemoteEvents
├── StarterPlayer/StarterPlayerScripts/Client/
│   ├── ClientMain.client.luau        ← Entry point
│   ├── PlayerController.luau         ← Movement (camera-relative)
│   ├── CameraController.luau         ← Isometric orthographic
│   ├── CombatController.luau         ← Client combat intent
│   ├── CombatHud.luau, InventoryHud, etc.
│   └── WorldItems.luau
└── assets/                           ← Tiles, sprites, UI, audio
```

## Refactor Output Format

When proposing architecture changes, include:
- Current script locations + responsibilities
- Proposed module/service boundaries
- Remote contract changes
- Migration steps
- Playtest + console checks

## Next Steps

Slice architecture work with `roblox-to-issues` (one safe change at a time), verify each with playtest. For valuable-state modules, review trust boundary with security-economy. For cleanup, use code-maintenance-refactor.

## When To Use This Skill

- Adding new service/module → where does it live?
- Adding RemoteEvent → client-server contract
- Refactoring duplicated logic → module extraction
- Debugging authority issues → trust boundary check
- Code review via MCP → inspect before edit