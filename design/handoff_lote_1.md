# HANDOFF — Lote 1: Terrenos Tileable

**Destino:** Designer (Kimi K3.1 Pro + codex-imagegen-mcp via ChatGPT Plus)
**Status:** PENDENTE — aguardando geração
**Critério de aceitação:** todos os 11 tiles gerados, tileable verified, downscale para 16×16, PNG opaco.

## Objetivo
Gerar tilesets de terreno para destravar o desenvolvimento do mapa base. Estes tiles são o fundamento do mundo: planícies, florestas, tundra, montanhas, deserto, canyons, pântano, floresta corruptionada, vulcânico, cristalino e terra do Inferno.

---

## Assets a gerar

| Nº | Nome | Caminho final | Dimensão final | Formato | Tileable |
|---|---|---|---|---|---|
| 1 | grass_tile | `assets/tiles/plains/grass_tile.png` | 16×16 | PNG opaco | sim |
| 2 | forest_ground_tile | `assets/tiles/temperate_forest/forest_ground_tile.png` | 16×16 | PNG opaco | sim |
| 3 | snow_tile | `assets/tiles/tundra/snow_tile.png` | 16×16 | PNG opaco | sim |
| 4 | mountain_rock_tile | `assets/tiles/snowy_mountains/mountain_rock_tile.png` | 16×16 | PNG opaco | sim |
| 5 | sand_tile | `assets/tiles/desert/sand_tile.png` | 16×16 | PNG opaco | sim |
| 6 | canyon_rock_tile | `assets/tiles/canyons/canyon_rock_tile.png` | 16×16 | PNG opaco | sim |
| 7 | swamp_mud_tile | `assets/tiles/swamp/swamp_mud_tile.png` | 16×16 | PNG opaco | sim |
| 8 | corrupted_soil_tile | `assets/tiles/corrupted_forest/corrupted_soil_tile.png` | 16×16 | PNG opaco | sim |
| 9 | ash_ground_tile | `assets/tiles/volcanic/ash_ground_tile.png` | 16×16 | PNG opaco | sim |
| 10 | crystal_ground_tile | `assets/tiles/crystal_lands/crystal_ground_tile.png` | 16×16 | PNG opaco | sim |
| 11 | hell_ground_tile | `assets/tiles/inferno/hell_ground_tile.png` | 16×16 | PNG opaco | sim |

---

## Parâmetros de geração (codex-imagegen-mcp)

Para cada asset:
```json
{
  "model": "gptimage",           // ou use a mesma que o designer prefira
  "background": "opaque",
  "aspect_ratio": "1:1",
  "n": 1,                        // gerar 1× para escolher, depois regenerar a melhor
  "output_path": "assets/tiles/...",
  "output_format": "png"
}
```

Prompt positivo (copiar e adaptar):
```
seamless tileable top-down 16-bit pixel art grass texture, lush green meadow with small grass blade clusters and subtle color variation, dark medieval fantasy, flat lighting, crisp pixels, seamless tileable texture filling the entire frame edge to edge, no objects, no characters, no shadows, no border
```

Prompt negativo global:
```
3d render, photo, realistic, painterly, blurry, soft edges, anti-aliasing, smooth gradients, jpeg artifacts, noise, text, letters, numbers, watermark, signature, frame, border, vignette, isometric view, side view, perspective, depth of field, person, interface, user interface
```

---

## Critérios de aceitação (Diretor Visual)

### Tileable
- Abra o PNG em um editor (GIMP, Aseprite, Photoshop).
- Copie 50% da largura para a esquerda, cole no lado direito → bem-sucedido se não houver linha vermelha visível (sem costura visível).
- Repita verticalmente. O tile deve ser perfeitamente seamless.

### Paleta
- Cores dominante: verdes profundos (#3a5a2e), marrons apagados (#5a4636), azuis frios (#4a6b8f).
- Para o Inferno: preto (#0a0a0a) com vermelho-aranjado (#cc5533) e cinzas (#4a4a4a).
- Evitar cores fora da paleta (exceto cristais: ciano #4cbec8, violeta #7a4c8f).

### Contraste
- Variação de tom entre tiles vizinhos para evitar repetição rígida.
- Textura deve ter pequenas variações naturais (folhas, sementes, rachaduras).

### Downscale
- Usar **nearest neighbor** (ImageMagick: `-filter point -resize 16x16!`).
- Os pixels devem permanecer nítidos, não suavizados.
- Verificar que o tile continua tileable após downscale.

---

## Teste rápido
Após receber os PNGs, testar no Tiled ou no próprio Studio:
1. Criar um patch de 4×4 tiles.
2. Verificar costura perfeita.
3. Exportar como `.tsx` para o CityBuilder.

---

## Próximos lotes (não iniciar até concluir este)
- **Lote 2:** água e lava (6 tiles)
- **Lote 3:** vegetação e props transparentes
- **Lote 5:** inimigos e bosses (prioridade média)

---

## Instruções para fallback manual
Se o codex-imagegen-mcp atingir limite de uso, gerar via **Leonardo.ai** com os mesmos prompts. Usar a mesma paleta de cores e configurar como "seamless texture". Após download, aplicar o mesmo processo de downscale e verificação.

---

## Enviar depois de concluído
1. Salvar arquivos em `assets/tiles/` (criar pastas se necessário).
2. Atualizar checklist no Prompt Sheet.
3. Notificar MAESTRO: "Lote 1 concluído — [X] tiles gerados e validados".
4. Aguardar próximo handoff ou iniciar Lote 2.