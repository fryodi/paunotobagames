# HANDOFF — Lote 2: Água, Lava e Gelo

**Destino:** Designer (Kimi K3.1 Pro + codex-imagegen-mcp via ChatGPT Plus)
**Status:** VERIFICADO — 14/12/2026
**Critério de aceitação:** 6 tiles gerados, tileable verified, 16×16 PNG opaco.

## Objetivo
Gerar tiles de água e lava para conectar os biomas e dar consistência visual ao mundo. Estes tiles são essenciais para as transições costeiras, lagoas e zonas vulcânicas.

---

## Assets a gerar

| Nº | Nome | Caminho final | Dimensão final | Formato | Tileable |
|---|---|---|---|---|---|
| 1 | ocean_tile | `assets/tiles/water/ocean_tile.png` | 16×16 | PNG opaco | ✅ |
| 2 | shallow_water_tile | `assets/tiles/water/shallow_water_tile.png` | 16×16 | PNG opaco | ✅ |
| 3 | swamp_water_tile | `assets/tiles/swamp/swamp_water_tile.png` | 16×16 | PNG opaco | ✅ |
| 4 | lava_tile | `assets/tiles/volcanic/lava_tile.png` | 16×16 | PNG opaco | ✅ |
| 5 | hell_lava_tile | `assets/tiles/inferno/hell_lava_tile.png` | 16×16 | PNG opaco | ✅ |
| 6 | ice_tile | `assets/tiles/tundra/ice_tile.png` | 16×16 | PNG opaco | ✅ |

---

## Parâmetros de geração (codex-imagegen-mcp)

Para cada asset:
```json
{
  "model": "gptimage",
  "background": "opaque",
  "aspect_ratio": "1:1",
  "n": 1,
  "output_path": "assets/tiles/...",
  "output_format": "png"
}
```

Prompt negativo global:
```
3d render, photo, realistic, painterly, blurry, soft edges, anti-aliasing, smooth gradients, jpeg artifacts, noise, text, letters, numbers, watermark, signature, frame, border, vignette, isometric view, side view, perspective, depth of field, person, interface, user interface
```

---

## Critérios de aceitação

### Tileable
- Abra o PNG em um editor (GIMP, Aseprite, Photoshop).
- Copie 50% da largura para a esquerda, cole no lado direito → bem-sucedido se não houver linha vermelha visível (sem costura visível).
- Repita verticalmente. O tile deve ser perfeitamente seamless.

### Paleta
- **Água:** azul frio (#4a6b8f), branco gelado (#e0f0ff)
- **Lava:** laranja (#cc5533), vermelho (#aa3322), preto (#111111)
- **Gelo:** azul pálido (#a0d0ff), branco (#ffffff), cinza (#8888cc)

### Downscale
- Usar **nearest neighbor** (ImageMagick: `-filter point -resize 16x16!`).
- Os pixels devem permanecer nítidos, não suavizados.

---

## Próximos lotes (após concluir este)

- **Lote 3:** 15 props (árvores, cactos, cristais, etc.)
- **Lote 5:** 12 inimigos + 6 chefses
- **Lote 6:** Mapa-múndi + ícones UI