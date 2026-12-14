# TILESET SPEC — Tiled Map Editor — Expansão do Mundo

> Base: "nota prompt" + assets definidos em `design/prompts_assets.md`.
> Escala do jogo: **tile 16×16 px = 2×2 studs**; personagem **16×32 px = 2×4 studs**; 1 px de arte = 1/8 stud.
> Formato de exportação: **TMJ (JSON)** — o gerador Luau lê o JSON para instanciar o mundo no Roblox.

## 1. Configuração do projeto Tiled
- Tile size: **16×16** (sem margem/spacing).
- Mapa: **orthogonal**, orientação top-down.
- Render order: right-down.
- Chunk de trabalho: regiões de **64×64 tiles** (128×128 studs) por área de bioma.
- Importar como **Collection of tilesets** (um .tsx por família).

## 2. Camadas (ordem de desenho)
1. `ground` — terreno base (tiles cheios, sem transparência).
2. `ground_overlay` — transições e decalques semi-transparentes (bordas de bioma, trilhas, raso sobre fundo).
3. `decor` — vegetação/props sem colisão (flores, pedrinhas, juncos, embers).
4. `props_solid` — props com colisão (árvores, rochas, cristais, construções).
5. `collision` — só para leitura do gerador: tiles marcados com classe.
6. `zones` (object layer) — polígonos/retângulos com **type**: `kingdom_safe`, `kingdom_ruined`, `catacomb`, `boss_arena`, `inferno`, `biome_<nome>`.
7. `spawns` (object layer) — pontos/áreas de spawn por família de inimigo (propriedade `enemy_family`).
8. `poi` (object layer) — pontos de interesse, entradas de catacumba, portais, portos, NPCs.

## 3. Tilesets necessários (alimentados pelos assets do Leonardo)

| Tileset | Arquivo fonte (assets/tiles/...) | Tiles | Animado |
|---|---|---|---|
| ts_water | water/ocean, water/shallow | ocean, raso, borda espuma | sim (3 frames) |
| ts_swamp_water | swamp/swamp_water | água escura, borda | sim (3 frames) |
| ts_lava | volcanic/lava, inferno/hell_lava | lava, borda rocha | sim (3 frames) |
| ts_ice | tundra/ice | gelo, rachaduras | não |
| ts_plains | plains/grass | grama + 12 bordas (blob) | não |
| ts_temperate_forest | temperate_forest/forest_ground | solo + folhas | não |
| ts_tundra | tundra/snow | neve + bordas | não |
| ts_snowy_mountains | snowy_mountains/mountain_rock | rocha + neve acumulada | não |
| ts_desert | desert/sand | areia + dunas | não |
| ts_canyons | canyons/canyon_rock | rocha + fendas | não |
| ts_swamp | swamp/swamp_mud | lama + poças | não |
| ts_corrupted_forest | corrupted_forest/corrupted_soil | solo + veias violeta | não |
| ts_volcanic | volcanic/ash_ground | cinza + fissuras | não |
| ts_crystal_lands | crystal_lands/crystal_ground | pedra + cristais | não |
| ts_inferno | inferno/hell_ground | solo + fendas | não |
| ts_paths | (gerado: terra batida) | trilha, estrada, ponte | não |

Props (sprites individuais, 1 tile de colisão no pé):
- plains: tree_oak (32×48), bush, small_stone
- temperate_forest: tree_pine (32×48), fallen_log, forest_ground decor
- tundra: tree_snowy_pine (32×48), ice decor
- snowy_mountains: mountain_rock_tile variants, yeti_cave placeholder
- desert: cactus (16×32), dune decor
- canyons: canyon_rock_formation (32×32)
- swamp: tree_dead (32×48), swamp_reeds
- corrupted_forest: tree_corrupted (32×48), corrupted decor
- volcanic: volcanic_rock, lava cracks decor
- crystal_lands: large_crystal (16×32), crystal decor
- inferno: hell_spikes (16×24), soul_wisp, hell decor
- shared: catacomb_entrance (48×48), hell_portal (32×48), dock (64×48), boats, flags, emblems

## 4. Transições de terreno (regra blob 47 tiles ou simples 8-bordas)
Obrigatórias para o gerador:
- grass ↔ sand, grass ↔ forest_ground, grass ↔ path
- sand ↔ canyon_rock, sand ↔ water (praia)
- snow ↔ mountain_rock, snow ↔ ice (lago)
- swamp_mud ↔ swamp_water, mud ↔ grass
- corrupted_soil ↔ forest_ground
- ash_ground ↔ lava, ash ↔ mountain_rock
- crystal_ground ↔ mountain_rock
- hell_ground ↔ hell_lava
- ocean ↔ todas as costas (praia/rocha/penhasco)

## 5. Classes de colisão (propriedade `class` do tile)
- `solid` — bloqueia movimento (árvores no tronco, rochas, paredes).
- `water_deep` — bloqueia a pé; navegável de barco.
- `water_shallow` — atravessável com lentidão (0.5× velocidade).
- `lava` — dano por segundo no servidor + bloqueio sem imunidade.
- `ice` — atrito reduzido (deslize).
- `mud` — 0.6× velocidade.
- `portal` — trigger de dimensão (Inferno).
- `stairs_down` — trigger de catacumba.

## 6. Regras de conteúdo por região (para o gerador e os level designers)
- Toda região 64×64 precisa de: caminho válido entrada→saída, ≥1 POI, ≥1 área de spawn coerente com o bioma.
- Reinos habitados (`kingdom_safe`): sem spawn hostil; portão único; NPC de viagem rápida.
- Catacumbas: corredores ≥3 tiles de largura; sala de boss ≥16×16 tiles; sempre 1 saída alternativa.
- Inferno: mapa separado (TMJ próprio `inferno.tmj`); portais de fuga a cada região interna.
- Marítimo: layer `sea_routes` (polyline) ligando portos; ilhotas decorativas opcionais.

## 7. Checklist Tiled
- [ ] Criar projeto com tilesets da seção 3 (após receber os PNGs).
- [ ] Definir terrain transitions no Tiled (Terrain Sets) para os blob tiles.
- [ ] Template de chunk 64×64 por bioma.
- [ ] Mapa-múndi esquemático (1 tile = 16 tiles) para planejar as 5 ilhas antes do detalhe.
- [ ] Exportar TMJ e validar leitura pelo gerador Luau.
