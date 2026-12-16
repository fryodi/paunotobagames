# WORLD LAYOUT — Volumes de zona, spawns regionais e âncoras do Inferno

> Gerado pelo Diretor Visual/Áudio/FX a partir do código real (`ZoneService.luau`,
> `RegionalSpawns.luau`, `HellService/HellConfig`, `EnemyFamiliesConfig.luau`, `CityBuilder.luau`).
> Fecha o item "coordenadas a definir" dos próximos passos em `PENDENCIAS.md`.
> Execução: humano/Coder cria as Parts no Studio (ou via MCP) seguindo as tabelas abaixo.

## 1. Convenções

- **Origem (0, 0)** = praça da cidade inicial. O `CityBuilder` constrói a cidade em
  **330×330 studs** em volta do spawn (chão em `blockAt(0, 0.05, 0, 330×330)`, igreja em (0,0,-50)).
- **Eixos:** +X = leste, **-Z = norte** (padrão Roblox), +Z = sul.
- **Escala de arte:** 1 px = 1/8 stud → tile 16×16 px = 2×2 studs; chunk Tiled 64×64 = **128×128 studs**;
  **região de bioma = 8×8 chunks = 1024×1024 studs** (alinha o mapa Tiled com os volumes).
- **Altura dos volumes de superfície:** centro **Y = 16**, `Size.Y = 128` (cobre de -48 a +80).
  Se o terreno real passar disso, ajustar só o Y — X/Z são contract.
- Volumes são **Parts ancoradas, `CanCollide = false`, `Transparency = 1`**, na pasta
  `Workspace/Zones`, com a tag **`ZoneVolume`** e os atributos da tabela. O `ZoneService`
  registra/desregistra sozinho ao ver a tag.

### Atributos de um ZoneVolume (contrato do código)

| Atributo | Obrigatório | Valor |
|---|---|---|
| `ZoneId` | sim | string única (ex.: `niflheim`) |
| `ZoneVolumeId` | não | default = `ZoneId` |
| `ZoneType` | sim | `InhabitedKingdom` `ProtectedVillage` `Overworld` `DevastatedKingdom` `Catacomb` `BossArena` `Hell` |
| `ZoneName` | não | nome exibido (ex.: `Niflheim`) |
| `ZoneBiome` | não | `Plains` `TemperateForest` `DenseForest` `Swamp` `Desert` `AridCanyons` `Tundra` `SnowyMountains` `VolcanicLands` `CorruptedForest` `CrystalLands` `Hell` |
| `ZonePriority` | não | número; empate resolve pelo id; maior vence |

### Prioridades adotadas

Cidade 100 · Vilas/Porto 90 · Arena de boss 50 · Catacumba 40 · Reino devastado 30 ·
Floresta densa 15 · Bioma base 10 · Inferno 5 (dimensão própria, sem sobreposição real).

## 2. Mapa do mundo (visão de cima)

```
                        LESTE  (+X)
        x=-2048        x=-1024        x=0             x=1024        x=2048
z=-1024  Terras        Niflheim       Montanha-       Floresta      (oceano)
         Cristalinas   [Tundra]       Fortaleza       Temperada     (norte)
                       [SnowyMtn      [Tundra+
                        +Glacier]      montanha]
────────────────────────────────────────────────────────────────────────────
z=0      (oceano       Cânions de     VALDÓRIA ★      Pântano       (oceano
         oeste)        Minas          (cidade +       (Swamp)       leste)
                       [AridCanyons]  planícies)      + vila
z=+1024  (oceano       Reinos         Deserto de      Ignarion      (oceano)
         sul-oeste)    Devastados +   Solaria         [Volcanic]
                       Catacumba 2    + catacumba 1?
────────────────────────────────────────────────────────────────────────────
z ≥ +1536  ................  OCEANO SUL  ................  Porto em (0, ~1408)
                       [CorruptedForest] [Desert]      [VolcanicLands]

INFERNO: caixa 2048×2048 em Y = -512 (sob o mundo), chegada em (0, -512, 0).
★ = spawn do jogador / cidade segura.
```

- **DenseForest** não tem família de inimigos (`Registry.ByBiome` não o cobre): entra como
  sub-região hostil de ambiente na Floresta Temperada (sem spawns, só navegação/visão).
- Oceano: bordas oeste/leste/norte externas + faixa sul inteira (tiles `water/ocean` do Lote 2).

## 3. Tabela de volumes (criar como Part + tag `ZoneVolume`)

Formato: id · Type · centro (X, Y, Z) · Size (X, Y, Z) · Priority · ZoneBiome · ZoneName.

### 3.1 Cidade e vilas (seguras)

| VolumeId | Type | Centro | Size | Pri | Biome | Nome |
|---|---|---|---|---|---|---|
| `cidade_inicial` | InhabitedKingdom | 0, 16, 0 | 384, 128, 384 | 100 | Plains | Valdoria |
| `vila_niflheim` | ProtectedVillage | -1024, 16, -768 | 192, 128, 192 | 90 | Tundra | Vila de Niflheim |
| `vila_solaria` | ProtectedVillage | 0, 16, 768 | 192, 128, 192 | 90 | Desert | Oásis de Solaria |
| `porto_maritimo` | ProtectedVillage | 0, 16, 1408 | 320, 128, 256 | 90 | Desert | Porto Marítimo |

> `cidade_inicial` é o id que o `ZoneService` já espera (`initialCityVolumeId`) — usar
> exatamente esse `ZoneId`. A caixa 384 cobre a muralha da cidade (330×330) com folga.

### 3.2 Biomas base (hostis de Exterior)

Todas 1024×128×1024, Priority 10, Type `Overworld`.

| VolumeId | Centro | Biome | Nome |
|---|---|---|---|
| `planicies_valdoria` | 0, 16, 0 | Plains | Planícies de Valdoria |
| `niflheim` | -1024, 16, -1024 | Tundra | Niflheim |
| `montanha_fortaleza` | 0, 16, -1024 | SnowyMountains | Montanha-Fortaleza |
| `floresta_temperada` | 1024, 16, -1024 | TemperateForest | Floresta Temperada |
| `floresta_densa` | 1024, 16, -1280 | DenseForest | Heartwood (sub-box 1024×128×512, **Priority 15**) |
| `canion_minas` | -1024, 16, 0 | AridCanyons | Cânions de Minas |
| `pantano` | 1024, 16, 0 | Swamp | Pântano |
| `reinos_devastados_bioma` | -1024, 16, 1024 | CorruptedForest | Floresta Corrompida |
| `deserto_solaria` | 0, 16, 1024 | Desert | Deserto de Solaria |
| `ignarion` | 1024, 16, 1024 | VolcanicLands | Ignarion |
| `terras_cristalinas` | -2048, 16, -1024 | CrystalLands | Terras Cristalinas |

### 3.3 Zonas especiais hostis

| VolumeId | Type | Centro | Size | Pri | Biome | Nota |
|---|---|---|---|---|---|---|
| `devastado_oeste` | DevastatedKingdom | -1280, 16, 896 | 512, 128, 512 | 30 | CorruptedForest | Reino_Devastado_1 |
| `devastado_sul` | DevastatedKingdom | -768, 16, 1408 | 512, 128, 512 | 30 | CorruptedForest | Reino_Devastado_2 |
| `catacumba_valdoria` | Catacomb | -512, 16, -128 | 256, 128, 256 | 40 | Plains | entrada oeste da cidade |
| `catacumba_niflheim` | Catacomb | -768, 16, -1536 | 256, 128, 256 | 40 | Tundra | entrada na costa norte |
| `inferno` | **Hell** | 0, **-512**, 0 | 2048, 256, 2048 | 5 | Hell | dimensão sob o mundo; `ZoneId = inferno` |

### 3.4 Arenas de boss (BossArena, Priority 50, caixa 96×128×96)

Cada arena recebe **1 Attachment** com tag `RegionalEnemySpawn`, atributos
`EnemyFamily` (explícito) e `ArenaRadius` (24–32).

| VolumeId | Centro | EnemyFamily | ArenaRadius | Boss (nome) |
|---|---|---|---|---|
| `arena_root_regent` | 1024, 16, -768 | RootRegent | 28 | Regente das Raízes |
| `arena_glacier_crown` | 0, 16, -768 | GlacierCrown | 28 | Coroa do Glaciar |
| `arena_dune_sovereign` | 0, 16, 768 | DuneSovereign | 28 | Soberano das Dunas |
| `arena_rot_abbess` | -1024, 16, 768 | RotAbbess | 28 | Abadessa da Podridão |
| `arena_prism_forger` | -2048, 16, -1024 | PrismForger | 28 | Forjador de Prismas |
| `arena_chain_keeper` | 0, -512, -512 | ChainKeeper | 32 | Guardião das Correntes (dentro do Inferno) |

> Arenas ficam **deslocadas do centro da região** para o jogador encontrar o boss
> explorando, não ao cruzar a fronteira. `BossArena` (P=50) vence o bioma (P=10) e o
> Inferno (P=5) onde sobreposto — como o contrato exige.

## 4. Spawns regionais (`RegionalEnemySpawn`)

- Attachment em **Part ancorada** (pedra/marcador invisível), **altura dos pés** (contrato da PENDENCIAS).
- **Sem `EnemyFamily`**: o bioma do volume decide (ex.: Tundra → FrostWisp). Explícito só em arenas.
- **Espaçamento mínimo entre marcadores: 256 studs** (raio de ativação 75 + desligamento 120;
  abaixo disso dois encontros disputam o mesmo jogador).
- 4 marcadores por bioma base, nos offsets **(±384, ±384)** do centro da região — nunca
  dentro de vila/arena/catacumba (a zona de maior prioridade bloqueia o spawn por si só,
  mas evite o custo).

| Região | Marcadores (X, Z) |
|---|---|
| planicies_valdoria | (-384,-384) (384,-384) (-384,384) (384,384) |
| niflheim | (-1408,-1408) (-640,-1408) (-1408,-640) (-640,-640) |
| montanha_fortaleza | (-384,-1408) (384,-1408) (-384,-640) (384,-640) |
| floresta_temperada | (640,-1408) (1408,-1408) (640,-640) (1408,-640) |
| canion_minas | (-1408,-384) (-640,-384) (-1408,384) (-640,384) |
| pantano | (640,-384) (1408,-384) (640,384) (1408,384) |
| reinos_devastados_bioma | (-1408,640) (-640,640) (-1408,1408) (-640,1408) |
| deserto_solaria | (-384,640) (384,640) (-384,1408) (384,1408) |
| ignarion | (640,640) (1408,640) (640,1408) (1408,1408) |
| terras_cristalinas | (-2432,-1408) (-1664,-1408) (-2432,-640) (-1664,-640) |
| inferno | 8 marcadores em grade ±(512/1024), Y = -512, evitando a chegada (raio 96) |

## 5. Âncoras do Inferno (tags em Attachment, part ancorada)

| Tag | Posição (X, Y, Z) | Função |
|---|---|---|
| `HellArrival` | 0, -512, 0 | chegada (25% das 5ª mortes consecutivas) |
| `HellExit` | 8, -512, 0 | saída de emergência; a ≤ `ExitDistance` (9 studs) da chegada |
| `HellReturn` | 0, 3, 32 | retorno à superfície — praça de Valdoria, ao lado da fonte |

> A chegada fica **a ≥ 96 studs** da arena do ChainKeeper e dos spawns do Inferno,
> para o jogador respirar ao cair.

## 6. Transições e acabamento visual (minha lane de arte)

- Entre biomas vizinhos: faixa de transição de **2 chunks (256 studs)** usando
  `GenerateTransition` (procedural) ou a camada `ground_overlay` no Tiled (regra blob).
- Costura visual obrigatória: Plains↔TemperateForest (N), Plains↔Desert (S), Tundra↔SnowyMountains,
  Swamp↔CorruptedForest, Desert↔VolcanicLands, CrystalLands↔Tundra.
- Iluminação por região (atmosphere/fog a validar com print do Studio depois):
  Niflheim/Montanha — névoa fria azulada; Pântano — névoa verde-escura; Ignarion — brilho
  laranja embaixo; Cristalinas — ciano claro; Inferno — vermelho profundo + partículas de brasa.

## 7. Checklist de aplicação (Coder/humano, Studio ou MCP)

1. Criar pasta `Workspace/Zones`.
2. Para cada linha da seção 3: Part ancorada, sem colisão, invisível, tamanho/posição da
   tabela, tag `ZoneVolume`, atributos `ZoneId/ZoneType/ZoneName/ZoneBiome/ZonePriority`.
3. Arenas: + Attachment `RegionalEnemySpawn` com `EnemyFamily` e `ArenaRadius`.
4. Spawns da seção 4: Part ancorada discreta + Attachment com a tag (sem atributos).
5. Âncoras da seção 5: parts ancoradas + Attachments com as tags `HellArrival/HellExit/HellReturn`.
6. Play de validação: cruzar 2 biomas e conferir `ZoneId/ZoneName/ZoneBiome` no jogador;
   morrer 5× para cair no Inferno; morrer no Inferno e voltar pela `HellReturn`; verificar
   spawn de família certa por bioma e boss na arena.
7. Me mandem um **print top-down do mapa** após aplicar: eu confiro sobreposições,
   cobertura dos volumes e proporção das regiões contra este documento.
