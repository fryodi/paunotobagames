# HANDOFF — Lote 3: Vegetação e Props

**Destino:** Designer (Kimi K3.1 Pro + codex-imagegen-mcp via ChatGPT Plus)
**Status:** ✅ VERIFICADO — 14/12/2026
**Critério de aceitação:** 15 sprites com fundo transparente, 16×16 a 32×48, downscale nearest neighbor.

## Objetivo
Gerar vegetação e props para decorar os biomas. Estes sprites são estáticos e não têm colisão, servindo apenas para estética e ambientação.

---

## Assets a gerar (PNG transparente)

| Nº | Nome | Caminho final | Dimensão final |
|---|---|---|---|
| 1 | tree_oak | `assets/sprites/plains/tree_oak.png` | 32×48 |
| 2 | tree_pine | `assets/sprites/temperate_forest/tree_pine.png` | 32×48 |
| 3 | tree_snowy_pine | `assets/sprites/tundra/tree_snowy_pine.png` | 32×48 |
| 4 | tree_dead | `assets/sprites/swamp/tree_dead.png` | 32×48 |
| 5 | tree_corrupted | `assets/sprites/corrupted_forest/tree_corrupted.png` | 32×48 |
| 6 | cactus | `assets/sprites/desert/cactus.png` | 16×32 |
| 7 | canyon_rock_formation | `assets/sprites/canyons/canyon_rock_formation.png` | 32×32 |
| 8 | large_crystal | `assets/sprites/crystal_lands/large_crystal.png` | 16×32 |
| 9 | volcanic_rock | `assets/sprites/volcanic/volcanic_rock.png` | 16×16 |
| 10 | bush | `assets/sprites/plains/bush.png` | 16×16 |
| 11 | small_stone | `assets/sprites/shared/small_stone.png` | 16×16 |
| 12 | fallen_log | `assets/sprites/temperate_forest/fallen_log.png` | 32×16 |
| 13 | swamp_reeds | `assets/sprites/swamp/swamp_reeds.png` | 16×16 |
| 14 | hell_spikes | `assets/sprites/inferno/hell_spikes.png` | 16×24 |
| 15 | soul_wisp | `assets/sprites/inferno/soul_wisp.png` | 16×16 |

---

## Parâmetros de geração (codex-imagegen-mcp)

Para cada asset:
```json
{
  "model": "gptimage",
  "background": "transparent",
  "n": 1,
  "output_path": "assets/sprites/..."
}
```

Prompt modelo:
`top-down 16-bit pixel art of a single [OBJECT], dark medieval fantasy, flat lighting, crisp pixels, transparent background, no ground shadow`

---

## Critérios de aceitação

1. PNG com canal alfa real (transparência natural, não magenta)
2. Centralizado no canvas
3. Hitbox 16×16 tiles para colisão
4. Paleta consistente com o tileset do bioma