# HANDOFF — Lote 5: Inimigos e Chefes (Sprites Animados)

**Destino:** Designer + Diretor Visual (imagegen-mcp via ChatGPT Plus)
**Status:** 🔄 EM ANDAMENTO — 14/12/2026
**Critério de aceitação:** 18 personagens × 5 animações (idle, walk, attack, hurt, death) = ~90 sprites, PNG transparente, organizados por bioma para bulk import.

---

## Personagens (baseado em EnemyFamiliesConfig.luau)

### Inimigos Comuns (12) — Grunt/Brute

| ID | Bioma | Nome | Tipo | Pasta Destino |
|----|-------|------|------|---------------|
| FieldHound | Plains | Cão dos Campos | Grunt | `assets/sprites/enemies/plains/` |
| ThornStalker | TemperateForest | Espreitador de Espinhos | Grunt | `assets/sprites/enemies/temperate_forest/` |
| FrostWisp | Tundra | Fagulha Glacial | Grunt | `assets/sprites/enemies/tundra/` |
| IceSentinel | SnowyMountains | Sentinela Glacial | Brute | `assets/sprites/enemies/snowy_mountains/` |
| DuneBurrower | Desert | Escavador das Dunas | Grunt | `assets/sprites/enemies/desert/` |
| RavineRam | AridCanyons | Aríete do Desfiladeiro | Brute | `assets/sprites/enemies/canyons/` |
| MireLeech | Swamp | Sanguessuga do Brejo | Grunt | `assets/sprites/enemies/swamp/` |
| HollowArcher | CorruptedForest | Arqueiro Oco | Grunt | `assets/sprites/enemies/corrupted_forest/` |
| CinderGolem | VolcanicLands | Golem de Cinzas | Brute | `assets/sprites/enemies/volcanic/` |
| PrismSentinel | CrystalLands | Guarda do Prisma | Brute | `assets/sprites/enemies/crystal_lands/` |
| AshWarden | Hell | Carcereiro de Cinzas | Brute | `assets/sprites/enemies/inferno/` |

### Chefes (6) — Boss

| ID | Bioma | Nome | Pasta Destino |
|----|-------|------|---------------|
| RootRegent | TemperateForest | Regente das Raízes | `assets/sprites/bosses/temperate_forest/` |
| GlacierCrown | SnowyMountains | Coroa do Glaciar | `assets/sprites/bosses/snowy_mountains/` |
| DuneSovereign | Desert | Soberano das Dunas | `assets/sprites/bosses/desert/` |
| RotAbbess | CorruptedForest | Abadessa da Podridão | `assets/sprites/bosses/corrupted_forest/` |
| PrismForger | CrystalLands | Forjador de Prismas | `assets/sprites/bosses/crystal_lands/` |
| ChainKeeper | Hell | Guardião das Correntes | `assets/sprites/bosses/inferno/` |

---

## Animações por Personagem (5 por personagem)

| Animação | Frames | Descrição |
|----------|--------|-----------|
| `idle` | 4-6 | Parado, respiração sutil |
| `walk` | 6-8 | Caminhada lateral (top-down) |
| `attack` | 4-6 | Golpe principal (conforme Patterns) |
| `hurt` | 3-4 | Recoil/dano recebido |
| `death` | 6-8 | Morte completa, corpo no chão |

**Total estimado:** ~90-100 sprites

---

## Especificação Técnica

- **Formato:** PNG com canal alfa real (transparente)
- **Dimensão:** 32×32 a 64×64 (conforme tamanho do inimigo)
- **Estilo:** 16-bit pixel art, dark medieval fantasy, top-down
- **Paleta:** Consistente com bioma (tilesheet.png + referencia.png)
- **Downscale:** Nearest neighbor
- **Organização:** **Uma pasta por bioma** → facilita bulk import no Studio

### Estrutura de Pastas
```
assets/sprites/enemies/
├── plains/           # FieldHound
├── temperate_forest/ # ThornStalker
├── tundra/           # FrostWisp
├── snowy_mountains/  # IceSentinel
├── desert/           # DuneBurrower
├── canyons/          # RavineRam
├── swamp/            # MireLeech
├── corrupted_forest/ # HollowArcher
├── volcanic/         # CinderGolem
├── crystal_lands/    # PrismSentinel
└── inferno/          # AshWarden

assets/sprites/bosses/
├── temperate_forest/ # RootRegent
├── snowy_mountains/  # GlacierCrown
├── desert/           # DuneSovereign
├── corrupted_forest/ # RotAbbess
├── crystal_lands/    # PrismForger
└── inferno/          # ChainKeeper
```

### Nomenclatura dos Arquivos
```
{EnemyID}_{animation}_{frame}.png
Exemplos:
- FieldHound_idle_1.png ... FieldHound_idle_4.png
- FieldHound_walk_1.png ... FieldHound_walk_6.png
- FieldHound_attack_1.png ... FieldHound_attack_4.png
- FieldHound_hurt_1.png ... FieldHound_hurt_3.png
- FieldHound_death_1.png ... FieldHound_death_6.png
```

---

## Prompts Base (imagegen-mcp)

### Inimigos Comuns (Grunt)
```
Use case: stylized-concept
Asset type: 2D game enemy sprite sheet frames
Primary request: top-down 16-bit pixel art of a [DESCRIPTION], dark medieval fantasy, flat lighting, crisp pixels, transparent background, no ground shadow, isolated subject
Style/medium: clean pixel art, 16-bit SNES era
Constraints: single character, centered, transparent background, consistent palette
```

### Brutes (maiores)
```
Use case: stylized-concept
Asset type: 2D game brute enemy sprite sheet frames
Primary request: top-down 16-bit pixel art of a large [DESCRIPTION], dark medieval fantasy, flat lighting, crisp pixels, transparent background, no ground shadow, isolated subject, imposing presence
Style/medium: clean pixel art, 16-bit SNES era
Constraints: larger silhouette, centered, transparent background
```

### Bosses (maiores ainda, mais detalhes)
```
Use case: stylized-concept
Asset type: 2D game boss sprite sheet frames
Primary request: top-down 16-bit pixel art of a massive [BOSS NAME], dark medieval fantasy, flat lighting, crisp pixels, transparent background, no ground shadow, isolated subject, boss-tier detail, distinct silhouette
Style/medium: clean pixel art, 16-bit SNES era, dramatic
Constraints: large canvas (64x64+), centered, transparent background, phase 2 variant hints
```

---

## Referências Visuais por Bioma

| Bioma | Paleta | Referência Tile |
|-------|--------|-----------------|
| Plains | Verdes terrosos, marrom | grass_tile.png |
| TemperateForest | Verdes floresta, marrom casca | forest_ground_tile.png |
| Tundra | Brancos, azuis gelados | snow_tile.png |
| SnowyMountains | Cinzas, brancos, azuis | mountain_rock_tile.png |
| Desert | Amarelos, laranjas, areia | sand_tile.png |
| AridCanyons | Vermelhos, laranjas, rocha | canyon_rock_tile.png |
| Swamp | Verdes musgo, marrons | swamp_mud_tile.png |
| CorruptedForest | Roxos, pretos, verdes doentios | corrupted_soil_tile.png |
| VolcanicLands | Vermelhos, pretos, cinzas | ash_ground_tile.png |
| CrystalLands | Azuis, cianos, roxos cristalinos | crystal_ground_tile.png |
| Hell/Inferno | Vermelhos sangue, pretos, laranja fogo | hell_ash_tile.png |

---

## Entrega
Quando concluído: `maestri ask "MAESTRI 2" "Lote 5 concluído - ~90 sprites em assets/sprites/enemies/ e assets/sprites/bosses/ organizados por bioma"`