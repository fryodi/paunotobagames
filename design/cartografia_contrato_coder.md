# CONTRATO COORDENADAS - CODER 2D/UI
**Imagem fonte:** /tmp/Maestri-drops/f26f4ff4-e948-47b8-b4cb-8fc6e7fc044c.png
**Escala:** 24 studs por pixel
**Origem:** (650, 510) - centro da imagem
**Eixos:** X leste positivo, +Z sul positivo
**Resolução:** 1536×1024 pixels

---

## CÁLCULO DE COORDENADAS REAIS

### Fórmula de conversão:
- **X studs** = (pixel_x - 650) * 24
- **Z studs** = (510 - pixel_y) * 24  [inverte Y]
- **Origem mundo:** (0, 0) = centro do mapa

### Ilhas principais:

| Ilha | Pixel (x,y) | Studs (X,Z) | Raio studs |
|------|-------------|-------------|------------|
| Valden | (770, 770) | (0, 6240) | 8400 studs |
| Nifheim | (480, 750) | (-4080, 5760) | 7200 studs |
| Solara | (920, 750) | (6480, 5760) | 7680 studs |
| Umbrafell | (590, 540) | (-1440, 1080) | 6720 studs |
| Ignarion | (780, 540) | (3120, 1080) | 7200 studs |
| Inferno | (770, 170) | (0, -8160) | 4800 studs |

---

## CIDADES E PONTOS CHAVE (em studs)

| Local | Pixel (x,y) | Studs (X,Z) |
|-------|-------------|-------------|
| Cidade Valden | (778, 767) | (72, 672) |
| Fortaleza Nifheim | (492, 772) | (-3816, 1632) |
| Oasis Solara | (932, 772) | (6696, 1632) |
| Cidade Umbrafell | (618, 567) | (-1512, -1032) |
| Base Ignarion | (808, 567) | (3792, -1032) |

---

## AMBIGUIDADES IDENTIFICADAS

### 1. **Precisão de bordas**
- As costas das ilhas são curvas e não definem um raio exato
- **Recomendação:** Usar polígono com ~20 vértices por ilha para precisão visual

### 2. **Posição do Inferno**
- Na imagem, Inferno aparece como "ilha suspensa" acima do mapa
- **Questão:** Deve ser volume separado (Workspace) ou dentro do mesmo lugar?
- **Dúvida:** Coordenadas de entrada (HellArrival) - é no centro (0, -8160)?

### 3. **Portos e atracados**
- Marcações visuais são pequenas (~3-5 pixels)
- **Precisão:** ±60 studs de erro na posição real
- **Dúvida:** Devo priorizar os 5 portos principais ou todos os pequenos?

### 4. **Rotas marítimas**
- Rota Valden→Nifheim: curva detectada visualmente
- **Questão:** A rota Solara→Ignarion passa por cima do desfiladeiro ou ao norte?
- **Dúvida:** Rotas precisam ser polígonos ou apenas pontos de referência?

### 5. **Zonas seguras**
- Cidades têm limites visuais difusos
- **Precisão:** ±120 studs para fronteira segura
- **Dúvida:** A cidade de Nifheim abrange a fortaleza ou apenas o recinto central?

---

## PIXEIS ESTIMADOS PARA CONFINES

### Limite por ilha (aproximado):
```
Valden:  X: -8400→+8400, Z: +2160→+12960  (4200×3600 studs)
Nifheim: X: -8880→-4080, Z: +2880→+8880  (4800×3600 studs)
Solara:  X: +6480→+14160, Z: +2880→+8880 (5280×3600 studs)
Umbrafall: X: -4320→+2640, Z: -5520→+5280 (6960×3840 studs)
Ignarion: X: +2160→+11040, Z: -5520→+5280 (8880×3840 studs)
Inferno: X: -4800→+4800, Z: -12960→-3360 (9600×3840 studs)
```

---

## COORDENADAS NORMALIZADAS (0-1) PARA REFERÊNCIA

```json
{
  "ilhas_normalizadas": {
    "valden": {"x": 0.500, "y": 0.750, "raio": 0.55},
    "nifheim": {"x": 0.312, "y": 0.738, "raio": 0.47},
    "solara": {"x": 0.606, "y": 0.738, "raio": 0.50},
    "umbrafell": {"x": 0.389, "y": 0.420, "raio": 0.44},
    "ignarion": {"x": 0.516, "y": 0.420, "raio": 0.47},
    "inferno": {"x": 0.500, "y": 0.111, "raio": 0.31}
  }
}
```

---

## RECOMENDAÇÕES PARA INTEGRAÇÃO

1. **Passos iniciais:**
   - Criar volumes de bioma com base nas coordenadas acima
   - Posicionar spawns regionais nos limites visuais

2. **Validação:**
   - Testar em Play antes de ajustar coordenadas finais
   - Ajustar zonas seguras com base na experiência do jogador

3. **Pendências:**
   - Aguardar confirmação sobre Inferno (dimensão separada?)
   - Confirmar rotas marítimas detalhadas
   - Ajustar portos conforme sprites finais

---

## ARQUIVO DE SAÍDA

**Local:** `design/cartografia_contrato_coder.md`
**Atualizações futuras:** Registrar em versões com timestamp