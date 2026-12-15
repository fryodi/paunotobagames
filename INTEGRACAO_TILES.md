# Instruções de Integração - Lote 1 Terrenos Tileable

## Preparação Completa para Rojo

Os PNGs e metadados estão versionados. O backend foi testado com geometria temporária em Play. A montagem do mapa definitivo, a importação dos PNGs e os avisos do HUD permanecem na pendência #24.

## 1. Assets Criados

### Estrutura de Pastas
```
assets/tiles/
├── plains/
│   └── grass_tile.png (16×16, PNG opaco)
├── temperate_forest/
│   └── forest_ground_tile.png (16×16, PNG opaco)
├── tundra/
│   └── snow_tile.png (16×16, PNG opaco)
├── snowy_mountains/
│   └── mountain_rock_tile.png (16×16, PNG opaco)
├── desert/
│   └── sand_tile.png (16×16, PNG opaco)
├── canyons/
│   └── canyon_rock_tile.png (16×16, PNG opaco)
├── swamp/
│   └── swamp_mud_tile.png (16×16, PNG opaco)
├── corrupted_forest/
│   └── corrupted_soil_tile.png (16×16, PNG opaco)
├── volcanic/
│   └── ash_ground_tile.png (16×16, PNG opaco)
├── crystal_lands/
│   └── crystal_ground_tile.png (16×16, PNG opaco)
├── inferno/
│   └── hell_ground_tile.png (16×16, PNG opaco)
├── tilesheet.png (176×16 - 11 tiles em sequência)
├── tileset.lua
├── tileset_metadata.json
└── mosaic_test.png (teste criado)
```

## 2. Fluxo de Trabalho para CODER

### PASSO 1 — Preservar o lugar

Em Edit, use **Arquivo → Baixar uma cópia** para exportar o lugar como `.rbxl`. Abra o arquivo em outra janela do Studio e confira as fontes, a geometria e a hierarquia. Use uma duplicata desse arquivo nos testes.

### PASSO 2 — Sincronizar o backend no Studio

Na raiz deste repositório:

```sh
rojo sourcemap backend.project.json --include-non-scripts
rojo build backend.project.json -o /tmp/endrew-backend.rbxlx
rojo serve backend.project.json
```

O projeto `backend.project.json` mapeia apenas os scripts listados em
`ServerScriptService`. A opção `$ignoreUnknownInstances` protege os objetos
desconhecidos nos caminhos mapeados. O build gera um arquivo de validação de
mapeamento. O arquivo que contém o mundo é a cópia exportada pelo Studio.

1. Abra a duplicata do lugar em Edit. No plugin Rojo, desconecte a sessão atual, se houver, e conecte em `localhost:34873`.
2. Na revisão de sincronização, confira a lista de mudanças e compare as fontes dos scripts que já existem no Studio. Os caminhos mapeados podem receber novas fontes. Cancele se houver uma remoção ou uma alteração fora da lista esperada.
3. Confirme que `Workspace.City`, `Terrain`, `SpawnLocation`, `ReplicatedStorage.Input` e os scripts fora do mapeamento continuam no Explorer. Rode Play e valide zona, spawn e saída do Inferno. Para aplicar ao lugar original, obtenha a janela exclusiva e confira uma cópia atual antes de conectar.
4. Para a correção local de cilindros de uma cópia antiga, compare o sino e o caldeirão com o lugar atualizado. O módulo `CityBuilder` só gera peças quando `Build()` é chamado. Reaplicar a fonte via Rojo é suficiente para futuras gerações. Em 14/12/2026, as duas peças do lugar original foram corrigidas seletivamente no Studio.

### Gerar a fundação do arquipélago

Na cópia local sincronizada, execute em Edit pela barra de comandos:

```luau
local World = game:GetService("ServerScriptService").World
require(World.ArchipelagoBuilder).Build()
```

O gerador cria `Workspace.Arquipelago` com as cinco ilhas, biomas, portos,
criptas, arenas, spawns e a rota de fuga do Inferno. Mantenha a cidade existente.
A configuração de coordenadas fica em `ArchipelagoConfig.luau`. Repetir o
comando na mesma cópia retorna a pasta já criada. Valide em Play antes de
transferir a geometria ou a arte para o lugar principal.

### PASSO 3 — Integrar os PNGs

`assets/tiles/` fornece os arquivos de arte e metadados para a ferramenta de mapa. O projeto Rojo de backend mapeia scripts, e nenhum dos projetos atuais mapeia PNGs de `assets/tiles/`. O Coder 2D/UI define com o Designer o fluxo de importação e os IDs autorizados. Os identificadores de bioma são strings do contrato do mapa.

### PASSO 4 — Gerar os volumes do mapa

Para cada objeto da camada `zones`, gere uma `BasePart` ancorada, invisível,
sem colisão, sem toque e sem consulta no `Workspace`. Use a caixa orientada
do volume e aplique a tag `ZoneVolume` após preencher os atributos:

| Atributo | Preenchimento |
|---|---|
| `ZoneId` | Identificador estável da região, replicado ao HUD. |
| `ZoneType` | `Overworld`, `InhabitedKingdom`, `ProtectedVillage`, `DevastatedKingdom`, `Catacomb`, `BossArena` ou `Hell`. |
| `ZoneVolumeId` | Identificador único da peça. Obrigatório quando várias caixas compartilham o mesmo `ZoneId`. |
| `ZoneName` | Nome exibido. Opcional, padrão `ZoneId`. |
| `ZoneBiome` | Chave que `EnemyFamiliesConfig` conhece, por exemplo `Plains`, `AridCanyons`, `VolcanicLands` ou `Hell`. |
| `ZonePriority` | Prioridade numérica entre volumes da mesma classe de proteção. Dê prioridade maior à arena de chefe sobre o volume do Inferno. |

Use uma ou mais caixas para aproximar polígonos. Inclua o piso e a altura dos
personagens no volume. No HUD, leia `ZoneId`, `ZoneName`, `ZoneType`,
`ZoneBiome`, `InSafeZone` e `InHell` no `Player`. Um chefe dentro do Inferno
pode aparecer como `ZoneType = BossArena` e `InHell = true`.

### PASSO 5: Posicionar Spawns Regionais
```lua
-- Criar Attachments com tag via Explorer:
-- 1. Criar Part (ancorada, invisível, sem colisão)
-- 2. Adicionar Attachment na altura dos pés
-- 3. Adicionar CollectionService.Tag = "RegionalEnemySpawn"
-- 4. Atributos opcionais:
--    - EnemyFamily = "FieldHound" (ou outro)
--    - ArenaRadius = 60 (para chefes)
```

### PASSO 6: Configurar Hell Arrival/Exit/Return
```lua
-- Criar marcadores:
-- 1. HellArrival: Attachment ou BasePart ancorado
-- 2. HellExit: Attachment ou BasePart ancorado 
-- 3. HellReturn: Attachment ou BasePart em zona protegida (opcional)
-- 4. Aplicar as tags correspondentes aos marcadores na altura da raiz
-- 5. Chegada e retorno precisam de piso a até 7 studs abaixo
```

## 3. Testes Recomendados

### Teste de Tiles
```bash
# Visualizar no Studio após upload:
# 1. Criar part de teste
# 2. Aplicar ImageLabel com cada tile
# 3. Verificar repetição suave
```

### Teste de Zonas
```lua
-- Script de teste rápido:
local ZoneService = require(game.ServerScriptService.World.ZoneService)

print("Teste de zonas:")
print("Praça (0,0):", ZoneService.GetZone(Vector3.new(0, 0, 0)))
print("Fora da cidade:", ZoneService.GetZone(Vector3.new(500, 0, 500)))
```

### Teste de Spawns
```lua
-- Verificar se spawns aparecem:
-- 1. Proximidade do jogador
-- 2. Zona hostil
-- 3. Limite de 48 inimigos
```

## 4. Handoff do mapa definitivo

O Coder 2D/UI define as coordenadas de biomas e Inferno, a distribuição dos pontos
de encontro e os avisos no HUD. Em Play, percorra a fronteira de uma zona protegida,
verifique o limite de 48 inimigos regionais e confira o retorno de cada saída
do Inferno. O teste de persistência entre servidores continua na pendência #25.
