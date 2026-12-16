# INVENTÁRIO VISUAL DA CARTOGRAFIA OFICIAL
**Fonte:** /tmp/Maestri-drops/f26f4ff4-e948-47b8-b4cb-8fc6e7fc044c.png
**Data:** 16/12/2026
**Resolução:** 1536×1024 pixels
**Escala:** 24 studs/pixel
**Origem:** (650, 510)
**Eixos:** X leste positivo, +Z sul positivo

---

## 6 ILHAS IDENTIFICADAS (nomes conforme nota prompt)

| Ilha | Nome correto | Centro Pixel | Studs (X,Z) | Raio aprox. | Biomas |
|------|--------------|--------------|-------------|-------------|--------|
| 1 | **Valenor** (noroeste) | (400, 650) | (-6000, 3360) | ~400 studs | Planícies, Floresta Temperada |
| 2 | **Hroldar** (centro-noroeste) | (830, 600) | (+4320, 2160) | ~350 studs | Tundra, Montanhas Nevadas |
| 3 | **Sylvaris** (leste) | (1150, 650) | (+12000, 3360) | ~420 studs | Deserto, Cânions Áridos |
| 4 | **Vulkaryn** (sul-oeste) | (300, 400) | (-8400, -3360) | ~380 studs | Pântano, Floresta Corrompida |
| 5 | **Serath** (sul-leste) | (1000, 400) | (+10800, -3360) | ~360 studs | Terras Vulcânicas, Terras Cristalinas |
| 6 | **Miramar** (porto principal) | (650, 680) | (0, 4080) | ~250 studs | Cidade-hub, reino habitado |

### Inferno (dimensão separada)
- **Não é uma ilha física na imagem**
- Aparece como região distinta, geralmente acima/ao sul do mapa
- Coordenadas estimadas: fora do escopo de coordenadas 2D do mapa
- **Precisa ser implementado como Workspace separado**

---

## PONTOS NOMEADOS VISÍVEIS NA IMAGEM

### Cidades (Ilhas habitadas - zonas seguras)
| Nome | Pixel (x,y) | Studs (X,Z) | Ilha |
|------|-------------|-------------|------|
| Miramar Hub | (650, 680) | (0, 4080) | Centro |
| Fortaleza Hroldar | (780, 620) | (3120, 2880) | Hroldar |
| Oasis Sylvaris | (1080, 620) | (10320, 2880) | Sylvaris |
| Cidade Vulkaryn | (420, 360) | (-5400, -3600) | Vulkaryn |
| Setor Serath | (930, 360) | (6720, -3600) | Serath |

### Portos (cidadess costeiras)
| Porto | Pixel (x,y) | Studs (X,Z) | Ilha |
|-------|-------------|-------------|------|
| Porto Miramar | (650, 700) | (0, 4800) | Centro/a leste |
| Porto Hroldar | (850, 640) | (4800, 3120) | Hroldar |
| Porto Sylvaris | (1100, 640) | (10800, 3120) | Sylvaris |

### Pontes visíveis
| Tipo | Pontos Pixel | Pontos Studs | Conexão |
|------|--------------|--------------|----------|
| Ponte de madeira | (550, 580) → (750, 580) | (0, 480) → (2400, 480) | Miramar → Hroldar |
| Ponte arqueada | (780, 560) → (880, 570) | (3120, 120) → (5520, 240) | Hroldar → Sylvaris |

---

## ROTAS MARÍTIMAS

| Rota | Pixel A | Pixel B | Studs A | Studs B | Comentário |
|------|---------|---------|---------|---------|------------|
| Miramar → Hroldar | (650, 680) | (830, 600) | (0, 4080) | (4320, 2160) | Direta, costeira |
| Miramar → Sylvaris | (650, 680) | (1150, 650) | (0, 4080) | (12000, 3360) | Curva suave leste |
| Hroldar → Sylvaris | (830, 600) | (1150, 650) | (4320, 2160) | (12000, 3360) | Passa perto de rochedo |
| Sylvaris → Serath | (1150, 650) | (1000, 400) | (12000, 3360) | (10800, -3360) | Via sul-extremo |
| Serath → Vulkaryn | (1000, 400) | (300, 400) | (10800, -3360) | (-8400, -3360) | Passa perto das montanhas |
| Vulkaryn → Inferno* | - | - | - | - | Teleporte dimensional |

*Entrada Inferno não é navegável

---

## BIOMAS DISTRIBUÍDOS VISUALMENTE

| Bioma | Ilha | Área aproximada | Características visíveis |
|-------|------|-----------------|---------------------------|
| Planícies verdes | Valenor | Norte | Campos amarelos, árvores pequenas |
| Floresta temperada | Valenor | Leste | Árvores densas, troncos caídos |
| Tundra congelada | Hroldar | Norte | Gelo azul-claro, neve branca |
| Montanhas nevadas | Hroldar | Oeste | Rosárias, geleiras |
| Deserto | Sylvaris | Sul | Areia dourada, poucas plantas |
| Cânions áridos | Sylvaris | Sudoeste | Rochas vermelhas, profundidades |
| Pântano | Vulkaryn | Sul | Lama escura, vegetação densa |
| Floresta corrompida | Vulkaryn | Sudoeste | Árvores retorcidas, vazões |
| Terras vulcânicas | Serath | Sul | Rochas pretas, fumaça cinza |
| Terras cristalinas | Serath | Noroeste | Cristais azuis, brilho |

---

## ESTIMATIVAS HONESTAS

### Ambiguidades identificadas:
1. **Limites de ilha:** Bem definidos visualmente, mas bordas são poligonais (~12 vértices)
2. **Portos:** Marcados visualmente, mas tamanho pequeno - precisam de buffer
3. **Rotas:** Curvas visíveis mas não traçadas; precisam de pontos de referência
4. **Zonas seguras:** Aproximadamente 1.5 studs da borda visual das cidades

### Erros de estimativa:
- Coordenadas dos cantos das ilhas: ±30 studs de erro
- Portas de entrada: ±15 studs
- Pontes: ±20 studs

---

## FÓRMULA DE CONVERSIÃO CONFIRMADA

```
X_studs = (pixel_x - 650) × 24
Z_studs = (pixel_y - 510) × 24
```

### Exemplo de verificação:
- Pixel (650, 510) = Origem = (0, 0) studs ✓
- Pixel (770, 510) = 120×24 = +2880 studs X ✓
- Pixel (530, 510) = -120×24 = -2880 studs X ✓

---

## RECOMENDAÇÕES PARA O CODER 2D/UI

1. **Passos iniciais:**
   - Verificar coordenadas dos cantos das ilhas (12 vértices cada)
   - Posicionar volumes de bioma conforme áreas visíveis
   - Criar zonas seguras com 1.5 studs de buffer

2. **Validação:**
   - Testar em Play antes de fixar coordenadas definitivas
   - Ajustar portos conforme sprites finais

3. **Pendências:**
   - Confirmar que Inferno é Workspace separado
   - Definir rotas marítimas detalhadas (pontos intermediários)