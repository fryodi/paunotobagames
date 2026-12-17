# Brief de Arte de Personagem - Endrew Story

## Referência Visual
**Arquivo:** `/tmp/Maestri-drops/8e513469-2118-429b-857e-681537ff5793.png`
**Dimensões:** 1536 × 1024 pixels
**Formato:** PNG RGB 8-bit

## ⚠️ REQUER ANÁLISE VISUAL
**Este briefing está INCOMPLETO.** O Diretor Visual/Áudio/FX não tem acesso visual à imagem referência.

### PENDENÇA: Coder 2D/UI precisa inspecionar a imagem e fornecer:
1. **Contagem exata de frames** por animação
2. **Dimensões individuais** de cada sprite/frame
3. **Layout da spritesheet** (horizontal, grid, frames por linha)
4. **Detalhes de cores** - paletas exatas RGB
5. **Detalhes de poses** - idle, walk, run, roll, direções, ataque basico/pesado, hurt, get up, die, other

## Proporções Base do Jogo (padrão Endrew Story)
- **Tile de chão:** 16×16 pixels = 2×2 studs (quadro base)
- **Personagem típico:** 16×32 pixels = 2×4 studs (proporção 1:2)
- **Altura do avatar:** ~32 pixels (~4 studs)

## Poses Mencionadas (precisam confirmação visual)
1. **Idle** - Pose repouso
2. **Walk** - Andar normal
3. **Run** - Corrida
4. **Roll** - Rolagem
5. **Run Direções** - Andar/correr nas 4 direções?
6. **Attack Basico** - Ataque leve
7. **Attack Pesado** - Ataque forte
8. **Hurt** - Recebendo dano
9. **Get Up** - Levantar após cair
10. **Die** - Morte
11. **Other** - Outras animações?

## Paletas Sugeridas (para confirmação visual)
**Personagem Principal:**
- Primary: RGB(186, 162, 141) - marrom claro madeira
- Secondary: RGB(139, 89, 54) - marrom escuro madeira
- Accent: RGB(210, 173, 109) - bege pergaminho

**Detalhes de equipamento:**
- Couro: RGB(76, 73, 63) - marrom escuro
- Metal: RGB(101, 101, 100) - cinza chumbo
- Roupas: RGB(194, 155, 90) - amarelo desbotado

## Especificações Técnicas (propostas, verificar)
- **Layout:** A definir visualmente
- **Moldura pixel:** 1 pixel preto (RGB 15,16,15)
- **Anti-aliasing:** Nenhum (pixel puro)
- **Transparência:** Usar LocalTransparencyModifier

## Ambiguidades a Resolver (AGUARDANDO ANÁLISE)
☐ Contar frames exatas por animação
☐ Confirmar dimensões de cada frame
☐ Mapear layout da spritesheet
☐ Verificar paletas exatas
☐ Identificar offset de animação
☐ Confirmar hitboxes de ataque

## Coordenação Coder 2D/UI
**Para:** Coder 2D/UI
**Instrução:** PRIORIZAR: Inspecionar imagem referência `/tmp/Maestri-drops/8e513469-2118-429b-857e-681537ff5793.png` e preencher briefing com dados exatos:
- Contagem de frames por animação
- Dimensões individuais (largura x altura)
- Layout da spritesheet
- Paletas RGB exatas
- Offset de animação por frame
- Hitboxes de ataque e colisão

**Formato resposta sugerido:**
```
ANIMACOES:
- idle: X frames, YxZ pixels
- walk: X frames, YxZ pixels
- run: X frames, YxZ pixels
...

PALETAS:
- primary: #RRGGBB (RGB r,g,b)
...
```

---
*Gerado pelo Diretor Visual/Áudio/FX - AGUARDANDO ANÁLISE VISUAL DO CODER 2D/UI*