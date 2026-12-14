# Instruções de Integração - Lote 1 Terrenos Tileable

## Preparação Completa para Rojo

**Status:** ✅ PRONTO PARA INTEGRAÇÃO (aguarda janela exclusiva)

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

### PASSO 1: Verificar Backup Integral
```bash
# No Studio (por favor, verifique com o MAESTRO)
# 1. File > Export Place As...
# 2. Salvar em local verificável
# 3. Confirmar integridade
```

### PASSO 2: Criar Assets no Studio (sem alterar mapa)
```bash
# Usar Rojo para aplicar mudanças:
rojo push

# OU manualmente no Studio:
# 1. Criar pasta Assets no Explorer se não existir
# 2. Arrastrar assets/tiles/ para Assets
# 3. NÃO tocar em Workspace.City ou mapa existente
```

### PASSO 3: Importar Tiles como EditableImage
```lua
-- Criar script de importação no Studio
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local HttpService = game:GetService("HttpService")

local tiles = {
    { id = "grass", biome = Enum.Biome.Plains, type = "grass" },
    { id = "forest_ground", biome = Enum.Biome.TemperateForest, type = "forest_floor" },
    { id = "snow", biome = Enum.Biome.Tundra, type = "snow" },
    { id = "mountain_rock", biome = Enum.Biome.SnowyMountains, type = "rock" },
    { id = "sand", biome = Enum.Biome.Desert, type = "sand" },
    { id = "canyon_rock", biome = Enum.Biome.Canyons, type = "canyon_rock" },
    { id = "swamp_mud", biome = Enum.Biome.Swamp, type = "mud" },
    { id = "corrupted_soil", biome = Enum.Biome.CorruptedForest, type = "corrupted_soil" },
    { id = "ash", biome = Enum.Biome.Volcanic, type = "ash" },
    { id = "crystal", biome = Enum.Biome.CrystalLands, type = "crystal" },
    { id = "hell_ash", biome = Enum.Biome.Hell, type = "hell_ash" }
}

-- Este script deve ser executado no Studio após upload dos assets
```

### PASSO 4: Configurar Volumes de Bioma
```lua
local ZoneService = require(game.ServerScriptService.World.ZoneService)

-- Exemplo de volumes a criar:
ZoneService.RegisterVolume("bioma_plains", {
    Name = "Planícies Centrais",
    Type = "Overworld",
    Biome = "Plains",
    CFrame = CFrame.new(500, 12, 500),
    Size = Vector3.new(500, 32, 500),
    Priority = 10,
    Difficulty = 1
})

ZoneService.RegisterVolume("bioma_hell", {
    Name = "Terra do Inferno",
    Type = "Hell",
    Biome = "Hell",
    CFrame = CFrame.new(-500, 12, -500),
    Size = Vector3.new(300, 32, 300),
    Priority = 100,  -- Prioridade alta
    Difficulty = 5
})
```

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
-- 3. HellReturn: Attachment ou BasePart ancorado (opcional)
-- 4. Adicionar CollectionService.Tags correspondentes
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

## 4. Comandos Rojo Úteis

```bash
# Build do projeto
rojo build -o build.rmbl

# Push para o Studio
rojo push

# Watch (desenvolvimento)
rojo serve

# Verificar integridade
rojo build --dry-run
```

## 5. Arquivos Modificados/Criados

```diff
assets/
+ tiles/ (11 subpastas + tilesheet + metadados)
+ tiles/
  ├── plains/
  ├── temperate_forest/
  ├── tundra/
  ├── snowy_mountains/
  ├── desert/
  ├── canyons/
  ├── swamp/
  ├── corrupted_forest/
  ├── volcanic/
  ├── crystal_lands/
  └── inferno/

src/
├── ServerScriptService/World/HellService.luau (novo)
├── ServerScriptService/World/HellConfig.luau (novo)
├── ServerScriptService/World/HellProgress.luau (novo)
├── ServerScriptService/World/RegionalSpawns.luau (novo)
├── ServerScriptService/World/ZonePresence.server.luau (novo)
├── ServerScriptService/Combat/EnemyFamiliesConfig.luau (novo)
├── ServerScriptService/World/ZoneService.luau (modificado)
├── ServerScriptService/Combat/EnemyAI.luau (modificado)
└── ServerScriptService/CombatServer.server.luau (modificado)

PENDENCIAS.md (atualizado)
```

## 6. Coordenação com CODER

**Quando a janela exclusiva for concedida:**

1. **FAZER:** Copiar assets para o Studio
2. **FAZER:** Configurar volumes de bioma
3. **FAZER:** Posicionar marcadores de spawn
4. **FAZER:** Testar em Play
5. **NÃO FAZER:** Publicar o jogo
6. **NÃO FAZER:** Modificar Workspace.City

## 7. Perguntas para CODER

1. **Coordenadas exatas** para cada bioma (5 ilhas)?
2. **Nome dos volumes** - prefere `bioma_{nome}` ou outro padrão?
3. **Coordenadas Hell** - localização específica?
4. **Spawns regionais** - quantos por bioma?
5. **Validação visual** - preciso testar tileability no Studio?

---

**Status:** 📋 PRONTO PARO USO
**Próximo passo:** Janela exclusiva do MAESTRO/CODER