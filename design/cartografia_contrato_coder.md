# CONTRATO COORDENADAS - CODER 2D/UI
**Imagem fonte:** /tmp/Maestri-drops/f26f4ff4-e948-47b8-b4cb-8fc6e7fc044c.png
**Escala:** 24 studs por pixel
**Origem:** (650, 510)
**Eixos:** X leste positivo, +Z sul positivo
**Fórmula:** X=(px-650)*24, Z=(py-510)*24

---

## ILHAS - COORDENADAS DETALHADAS

### Valenor (1ª ilha - norte)
**Centro:** Pixel (400, 650) → Studs (-6000, 3360)
**Cantos (aproximados):**
- Noroeste: (250, 550) → (-9600, 960)
- Nordeste: (550, 550) → (-2400, 960)
- Sudoeste: (250, 750) → (-9600, 5760)
- Sudeste: (550, 750) → (-2400, 5760)

### Hroldar (2ª ilha - centro-noroeste)
**Centro:** Pixel (830, 600) → Studs (+4320, 2160)
**Cantos:**
- Noroeste: (680, 520) → (+360, 240)
- Nordeste: (980, 520) → (+8040, 240)
- Sudoeste: (680, 680) → (+360, 4080)
- Sudeste: (980, 680) → (+8040, 4080)

### Sylvaris (3ª ilha - leste)
**Centro:** Pixel (1150, 650) → Studs (+12000, 3360)
**Cantos:**
- Noroeste: (1000, 570) → (+8400, 1440)
- Nordeste: (1300, 570) → (+15600, 1440)
- Sudoeste: (1000, 730) → (+8400, 5280)
- Sudeste: (1300, 730) → (+15600, 5280)

### Vulkaryn (4ª ilha - sul-oeste)
**Centro:** Pixel (300, 400) → Studs (-8400, -3360)
**Cantos:**
- Noroeste: (150, 300) → (-12240, -1440)
- Nordeste: (450, 300) → (-3840, -1440)
- Sudoeste: (150, 500) → (-12240, -4560)
- Sudeste: (450, 500) → (-3840, -4560)

### Serath (5ª ilha - sul-leste)
**Centro:** Pixel (1000, 400) → Studs (+10800, -3360)
**Cantos:**
- Noroeste: (850, 300) → (+4080, -1440)
- Nordeste: (1150, 300) → (+13920, -1440)
- Sudoeste: (850, 500) → (+4080, -4560)
- Sudeste: (1150, 500) → (+13920, -4560)

---

## CIDADES - COORDENADAS ESPECÍFICAS

| Cidade | Pixel | Studs | Zona |
|--------|---------|-------|------|
| Miramar Hub | (650, 680) | (0, 4080) | Reino habitado |
| Fortaleza Hroldar | (780, 620) | (3120, 2880) | Reino habitado |
| Oasis Sylvaris | (1080, 620) | (10320, 2880) | Reino habitado |
| Cidade Vulkaryn | (420, 360) | (-5400, -3600) | Reino habitado |
| Setor Serath | (930, 360) | (6720, -3600) | Reino habitado |

---

## PONTOS DE ENTRADA/ SAÍDA INFERNO

**IMPORTANTE:** Inferno é dimensão separada - não tem coordenadas 2D no mapa

| Ponto | Tipo | Localização |
|-------|------|-------------|
| HellSpawn | Spawn | Fora do mapa (Workspace separado) |
| HellEntry | Portal | Entrada ao Inferno (coordenadas no lugar) |
| HellExit | Portal | Saída do Inferno (gerada pelo servidor) |
| HellReturn | Portal | Retorno opcional (coordenadas definidas) |

---

## ZONAS SEGURAS - BUFFER MADEIRA

| Zona | Centro Pixel | Centro Studs | Raio studs | Buffer |
|------|--------------|--------------|------------|--------|
| Zona Miramar | (650, 680) | (0, 4080) | 120 studs | 1.5 studs |
| Zona Hroldar | (780, 620) | (3120, 2880) | 120 studs | 1.5 studs |
| Zona Sylvaris | (1080, 620) | (10320, 2880) | 120 studs | 1.5 studs |
| Zona Vulkaryn | (420, 360) | (-5400, -3600) | 120 studs | 1.5 studs |
| Zona Serath | (930, 360) | (6720, -3600) | 120 studs | 1.5 studs |

---

## PONTOS DE REVISÃO

### A revisar com o MAESTRO:
1. **Inferno:** Confirmar que é Workspace separado
2. **Rotas marítimas:** Definir pontos intermediários para curvas
3. **Portos:** Confirmar que todos os 5 principais estão incluídos
4. **Biomas:** Verificar se os limites batem com a arte final

### Erros de estimativa (sinalizados):
- Coordenadas dos cantos: ±30 studs de erro
- Portas de entrada: ±15 studs
- Pontes: ±20 studs

---

## ARQUIVO DE SAÍDA PARA INTEGRAÇÃO

```lua
-- Coordenadas normalizadas para CityBuilder
local WorldDimensions = {
    Valenor = { x = -6000, z = 3360, radius = 400*24 },
    Hroldar = { x = 4320, z = 2160, radius = 350*24 },
    Sylvaris = { x = 12000, z = 3360, radius = 420*24 },
    Vulkaryn = { x = -8400, z = -3360, radius = 380*24 },
    Serath = { x = 10800, z = -3360, radius = 360*24 },
    Miramar = { x = 0, z = 4080, radius = 250*24 },
}

local SafeZones = {
    Miramar = { center = Vector3.new(0, 0, 4080), radius = 120 },
    Hroldar = { center = Vector3.new(3120, 0, 2880), radius = 120 },
    Sylvaris = { center = Vector3.new(10320, 0, 2880), radius = 120 },
    Vulkaryn = { center = Vector3.new(-5400, 0, -3600), radius = 120 },
    Serath = { center = Vector3.new(6720, 0, -3600), radius = 120 },
}
```

---

## STATUS: PRONTO PARA VALIDAÇÃO

**Para revisão:**
- [ ] MAESTRO confirma nomes: Valenor, Hroldar, Sylvaris, Vulkaryn, Serath, Miramar
- [ ] MAESTRO confirma Inferno como dimensão separada
- [ ] CODER valida coordenadas em Play
- [ ] Ajustar após feedback