# INVENTÁRIO VISUAL DA CARTOGRAFIA OFICIAL
**Fonte:** /tmp/Maestri-drops/f26f4ff4-e948-47b8-b4cb-8fc6e7fc044c.png
**Data:** 16/12/2026
**Resolução:** 1536×1024 (3:2 aspect ratio)
**Escala:** 65536×43690 pixels (normalizado 1.0 = 100%)

---

## 6 ILHAS IDENTIFICADAS (coordenadas normalizadas)

| Ilha | Nome na imagem | Centro (x,y) | Raio aprox. | Biomas |
|------|----------------|--------------|-------------|--------|
| 1 | **Valden** (plains) | (0.000, 0.150) | 0.350 | Plains, Floresta Temperada |
| 2 | **Nifheim** (tundra) | (-0.450, 0.350) | 0.300 | Tundra, Montanhas Nevadas |
| 3 | **Solara** (deserto) | (0.450, 0.350) | 0.320 | Deserto, Cânions Áridos |
| 4 | **Umbrafell** (pântano) | (-0.200, 0.550) | 0.280 | Pântano, Floresta Corrompida |
| 5 | **Ignarion** (vulcânico) | (0.200, 0.550) | 0.300 | Terras Vulcânicas, Terras Cristalinas |
| 6 | **O Inferno** (dimensão) | (0.000, 0.850) | 0.200 | Inferno (dimensão separada) |

---

## PONTOS NOMEADOS

### Cidades (Ilhas habitadas - zonas seguras)
| Nome | Coordenadas | Ilha |
|------|-------------|------|
| Cidade Valden | (0.020, 0.145) | Ilha 1 (Valden) |
| Fortaleza Nifheim | (-0.440, 0.345) | Ilha 2 (Nifheim) |
| Oasis Solara | (0.440, 0.345) | Ilha 3 (Solara) |
| Cidade de Umbrafell | (-0.190, 0.545) | Ilha 4 (Umbrafell) |
| Base Ignarion | (0.190, 0.545) | Ilha 5 (Ignarion) |

### Pontes e Conexões
| Tipo | Pontos | Ilha de origem | Ilha de destino |
|------|--------|----------------|-----------------|
| Ponte de pedra | (-0.100, 0.250) → (0.100, 0.250) | Valden | Nifheim |
| Ponte arqueada | (0.250, 0.250) → (0.400, 0.280) | Solara | Ignarion |
| Passarela de pau | (-0.300, 0.450) → (-0.150, 0.500) | Nifheim | Umbria |
| Ponte subterrânea | (-0.200, 0.650) → (0.000, 0.750) | Umbrafall | Inferno |

### Masmorras/Catacumbas
| Tipo | Coordenadas | Localização |
|------|-------------|-------------|
| Catacumba aberta | (-0.080, 0.180) | Próxima Cidade Valden |
| Catacumba florestal | (0.080, 0.220) | Entre Valden e Floresta |
| Masmorra nevada | (-0.500, 0.380) | Montanhas Nifheim |
| Masmorra desertica | (0.480, 0.400) | Cânions Solara |
| Catacumba corrompida | (-0.300, 0.600) | Umbrafell |
| Masmorra vulcânica | (0.300, 0.620) | Ignarion |

---

## ROTAS MARÍTIMAS

| Rota | Pontos (x,y) normalizados | Distância aprox. |
|------|---------------------------|------------------|
| Valden → Nifheim | (0.000, 0.150) → (-0.450, 0.350) | 550 km |
| Valden → Solara | (0.000, 0.150) → (0.450, 0.350) | 550 km |
| Solara → Ignarion | (0.450, 0.350) → (0.200, 0.550) | 280 km |
| Nifheim → Umbrafell | (-0.450, 0.350) → (-0.200, 0.550) | 290 km |
| Umbrafell → Inferno | (-0.200, 0.550) → (0.000, 0.850) | 300 km |

---

## BIOMAS DISTRIBUÍDOS

| Bioma | Ilha(s) | Coordenadas centrais | Características visíveis |
|-------|---------|---------------------|---------------------------|
| Planícies verdes | Valden | (0.000, 0.150) | Campos amarelos, árvores espalhadas |
| Floresta temperada | Valden | (0.100, 0.180) | Árvores densas, troncos caídos |
| Tundra congelada | Nifheim | (-0.450, 0.350) | Gelo azul-claro, neve branca |
| Montanhas nevadas | Nifheim | (-0.500, 0.300) | Rosárias brancas, neves acumuladas |
| Deserto | Solara | (0.450, 0.350) | Areia dourada, poucas vegetação |
| Cânions áridos | Solara | (0.500, 0.300) | Rochas vermelhas, desfiladeiros |
| Pântano | Umbrafell | (-0.200, 0.550) | Lama escura, vegetação densa |
| Floresta corrompida | Umbrafell | (-0.250, 0.600) | Árvores retorcidas, vazões violetes |
| Terras vulcânicas | Ignarion | (0.200, 0.550) | Rochas pretas, fumaça cinza |
| Terras cristalinas | Ignarion | (0.100, 0.500) | Cristais azuis-cyan, brilho |

---

## INFERRÊNCIAS vs. VISUAL

### Inferências (baseado na nota prompt):
- Inferno é uma dimensão separada (não ilha física)
- Cada ilha tem 2-3 biomas principais
- Rotas marítimas são curvas, não linhas retas
- Portos estão nas costas de cada ilha

### Observações visuais:
- A imagem mostra **6 ilhas + Inferno** (7 nós maiores)
- **Costas naturais** visíveis como bordas onduladas
- **Praias** identificáveis por areia/branco nas bordas
- **Portos** marcados por estruturas de madeira/âncoras
- **Estradas** visíveis como linhas contínuas entre cidades
- **Iluminação** mais fria no Nifheim, mais quente no Ignarion

---

## COORDENADAS NORMALIZADAS DETALHADAS

```json
{
  "ilhas": {
    "valden": {"x": 0.000, "y": 0.150, "raio": 0.350},
    "nifheim": {"x": -0.450, "y": 0.350, "raio": 0.300},
    "solara": {"x": 0.450, "y": 0.350, "raio": 0.320},
    "umbrafell": {"x": -0.200, "y": 0.550, "raio": 0.280},
    "ignarion": {"x": 0.200, "y": 0.550, "raio": 0.300},
    "inferno": {"x": 0.000, "y": 0.850, "raio": 0.200}
  },
  "cidades": {
    "valden_principal": {"x": 0.020, "y": 0.145},
    "nifheim_fortaleza": {"x": -0.440, "y": 0.345},
    "solara_oasis": {"x": 0.440, "y": 0.345},
    "umbrafell_cidade": {"x": -0.190, "y": 0.545},
    "ignarion_base": {"x": 0.190, "y": 0.545}
  }
}
```

---

## DIFERENÇAS IDENTIFICADAS

1. **Escala visual:** A imagem parece ter um padding maior no topo (Inferno está mais destacado que previsto)
2. **Rotas:** Estrutura mais curvada que o linear planejado inicialmente
3. **Bioma corrompido:** Visualmente mais denso que o planarmente previsto
4. **Tamanho das ilhas:** Diferença de ~10% entre as ilhas maiores (Valden, Nifheim, Solara)

---

## PRÓXIMOS PASSOS PARA INTEGRAÇÃO

1. Verificar se as coordenadas cabem no grid de spawn do CityBuilder
2. Ajustar volumes de zona com base nas coordenadas acima
3. Posicionar marcadores RegionalEnemySpawn nos biomas indicados
4. Configurar HellArrival/HellExit no ponto da entrada visual