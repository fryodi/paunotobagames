# WORLD LAYOUT — Arquipélago (referência as-built)

> Reescrito em 16/12/2026 contra o código real: `ArchipelagoConfig.luau` +
> `ArchipelagoBuilder.luau` + `ZoneService.luau` (após o merge d41b509/d9854c9).
> **O mundo é gerado por código** — `ArchipelagoBuilder.Build()` cria as zonas, spawns,
> portos, catacumbas e o Inferno. **Não criar volumes ZoneVolume à mão**; este documento
> é referência de coordenadas para arte, níveis e validação.

## 1. Convenções

- **Origem (0, 0)** = praça da cidade de Valdória (`CityBuilder`, chão 330×330, igreja em (0,0,-50)).
- **Eixos:** +X = leste, **-Z = norte**, +Z = sul.
- **Escala:** 1 px de arte = 1/8 stud → tile 16×16 px = 2×2 studs; `TerrainCell = 16 studs`
  = 8×8 tiles. Uma ilha (~305×209 studs) ≈ **19×13 células** ≈ 152×104 tiles.
- Zonas são Parts invisíveis com tag `ZoneVolume` + atributos `ZoneId/ZoneName/ZoneType/ZoneBiome/ZonePriority`
  — o `ZoneService` registra/desregistra sozinho.

## 2. Mapa (visão de cima, studs)

```
                        LESTE (+X)
                 Niflheim            Solária
                 (-1440,-560)        (1440,-560)
                 Tundra | Montanha   Cânions | Deserto
                 [GlacierCrown]      [DuneSovereign] (DevastatedKingdom)

   OCEANO        Valdória ★          OCEANO
                 (0,-352)  canal |
                 Campos | Bosque    para a
                 [RootRegent]       cidade

                 Umbrafell           Ignárion
                 (-1440,720)         (1440,720)
                 Pântano | Corrup.   Vulcânico | Cristal
                 [RotAbbess]         [PrismForger]          INFERNO
                 (DevastatedKingdom)                        (0,1600)
                                                    [ChainKeeper]
★ = cidade inicial / spawn (0,0) — fora das ilhas, ligada pelo canal da Valdória.
```

## 3. Ilhas (`ArchipelagoConfig.Islands`)

Terreno: elipse **x ∈ ±152, z ∈ ±104** (células de 16 studs), 2 biomas divididos em **x = 0**
do centro (oeste = `Biomes[1]`, leste = `Biomes[2]`). Ilha 1 tem canal em |x| ≤ 13.

| Ilha | Centro (X, Z) | Bioma oeste | Bioma leste | Type da zona | Boss |
|---|---|---|---|---|---|
| `valdoria` | 0, -352 | Plains (Campos de Valdória) | TemperateForest (Bosque das Raízes) | Overworld | RootRegent |
| `niflheim` | -1440, -560 | Tundra (Tundra de Niflheim) | SnowyMountains (Cordilheira Glacial) | Overworld | GlacierCrown |
| `solaria` | 1440, -560 | AridCanyons (Cânions de Solária) | Desert (Deserto das Coroas) | **DevastatedKingdom** | DuneSovereign |
| `umbrafell` | -1440, 720 | Swamp (Brejo de Umbrafell) | CorruptedForest (Floresta dos Ocos) | **DevastatedKingdom** | RotAbbess |
| `ignarion` | 1440, 720 | VolcanicLands (Campos de Cinza) | CrystalLands (Jardim do Prisma) | Overworld | PrismForger |
| `inferno` | 0, **1600** | — | — | Hell | ChainKeeper |

## 4. Zonas por ilha (offsets relativos ao centro; `addZone`/`marker` do Builder)

| Elemento | Offset (X, Y, Z) | Size | ZoneType | Priority | Bioma da zona |
|---|---|---|---|---|---|
| Zona bioma oeste | -80, 7, 0 | 160×30×224 | Type da ilha | 0 | Biomes[1] |
| Zona bioma leste | +80, 7, 0 | 160×30×224 | Type da ilha | 0 | Biomes[2] |
| Porto (`<ilha>_porto`) | -15, 0, 82 (zona @ +6 Y) | 34×32×28 | ProtectedVillage | 10 | Biomes[1] |
| Cais (part) | -15, 0, 82 | 28×2×18 | — | — | — |
| Arena boss (`<ilha>_arena`) | +97, 4, 0 | 56×24×56 | BossArena | 12 | Biomes[2] |
| Catacumba (`<ilha>_catacumba`) | altar +112, 0, -32; sala **Y-48** @ +4 Y | 54×18×30 | Catacomb | 5 | Biomes[2] |
| Spawns de encontro (4/ilha) | x = ∓63 (oeste) / +49 (leste), z = ±42 | — | Attachment `RegionalEnemySpawn` | — | família automática pelo bioma |
| Spawn do boss | arena − 3 Y | — | `EnemyFamily` + `ArenaRadius 27` + `RespawnDelay 180` | — | boss da ilha |
| Guarda da cripta | sala +15, 1, 0 | — | `RegionalEnemySpawn` | — | automático |

### Inferno (centro 0, 1600 — mesma altura do mar, ao sul)

| Elemento | Offset | Size | Nota |
|---|---|---|---|
| Zona `inferno_portoes` | 0, 6, 0 | 144×30×112 | Type `Hell`, Priority 5 |
| Terreno | x ±64, z ±48, célula 16 | — | 9×7 células |
| Arena `inferno_correntes` | +42, 4, 0 | 56×24×52 | BossArena, P12, ChainKeeper |
| Spawn `EncontroInfernal` | -32, 1, 10 | — | AshWarden automático |
| `HellArrival` | **-53, 4, -36** | — | chegada (5ª morte, 25%) |
| `HellExit` | **-22, 4, 36** | — | saída por prompt; `ExitDistance = 9` |
| `HellReturn` | **não existe** | — | fallback: `Workspace.SpawnLocation` protegido |

### Cidade

- Registrada **automaticamente pelo `ZoneService`** quando `Workspace.City` existe:
  id `cidade_inicial`, `InhabitedKingdom`, centro (0, 44, 0), **330×112×330** — cobre a muralha.
- Navegação: cais de cada ilha tem `WorldDestination`; partidas `WorldDeparture`
  ("Navegar a …") via `WorldTravel.server` — hub de partidas no cais de Valdória.

## 5. Gaps e recomendações (para o Coder)

1. **Costura reta em x = 0** entre os dois biomas de cada ilha — a troca é abrupta
   (célula a célula). Sugestão: decalques/decor da camada `decor` quebrando a linha
   (pedras, raízes, embers) nos 2×13 células centrais de cada ilha.
2. **Densidade de encontros:** os 4 marcadores ficam a ~140–150 studs entre si; com
   raio de ativação 75, dois podem ativar no mesmo instante (cap global 48 segura o
   pior caso). Se ficar difícil, afastar z para ±64.
3. **`HellReturn` ausente** — hoje morrer/abandonar o Inferno devolve ao `SpawnLocation`.
   Se quisermos retorno na praça de Valdória, criar part ancorada + attachment com a tag
   `HellReturn` perto da fonte (0, 3, 24).
4. **Solária/Umbrafell inteiras são `DevastatedKingdom`** (zona hostil) — o porto segue
   seguro (P10 > P0), mas o caminho do cais à arena cruza hostilidade total. Confirmar
   se é a intenção de dificuldade.

## 6. Direção de arte por ilha (minha lane — validar com prints)

| Ilha | Paleta dominante | Luz/atmosfera | Sinais visuais da fronteira x=0 |
|---|---|---|---|
| Valdória | verde campo → verde musgo | amena, dourada | trilha de terra batida + cercas |
| Niflheim | branco-azulado | névoa fria, contraste baixo | gelo rachando → rocha com neve |
| Solária | ocre/canyon → areia dourada | quente e dura | fendas escuras → dunas |
| Umbrafell | verde-lodo → roxo-preto | verde doentio, escura | névoa rasteira + árvores mortas |
| Ignárion | cinza-cinza → turquesa cristal | brilho laranja embaixo → ciano | brasas → cristais luminosos |
| Inferno | negro + laranja | vermelho profundo, partículas | — |

Texturas: os **IDs reais dos tiles já estão aplicados** (`TILE_ASSET_IDS` +
`BIOME_TILE_KEYS` em `BiomeTerrainGenerator.luau` — o mapeamento bioma→tile foi
corrigido; antes os decals nunca eram criados porque a chave derivada não batia).

## 7. Checklist de validação visual (me pedem, eu analiso)

1. Print top-down de cada ilha: costura dos 2 biomas, borda costeira, contraste do decal.
2. Print da cidade vista da ilha (canal): legibilidade do caminho.
3. Print do Inferno: chegada visível, arena marcada, contraste com o mundo.
4. Play: atributos `ZoneId/ZoneName/ZoneBiome` mudando ao cruzar x=0 da ilha e ao
   entrar em porto/arena/catacumba; boss spawnando com `ArenaRadius 27`.
