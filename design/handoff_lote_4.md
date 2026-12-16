# HANDOFF — Lote 4: UI Icons e Mapa-Múndi

**Destino:** Designer + Diretor Visual (imagegen-mcp via ChatGPT Plus)
**Status:** ✅ VERIFICADO — 14/12/2026
**Critério de aceitação:** 17 assets PNG, pastas únicas por categoria para bulk import no Studio.

---

## Assets Gerados (17 total)

### `assets/ui/icons/` — 15 ícones UI (16×16, PNG transparente)
| Arquivo | Descrição |
|---------|-----------|
| moeda_ouro.png | Moeda de ouro |
| moeda_prata.png | Moeda de prata |
| moeda_cobre.png | Moeda de cobre |
| chave.png | Chave |
| coracao_vida.png | Coração cheio (vida) |
| coracao_vazio.png | Coração vazio |
| estamina.png | Barra de estamina |
| runa_furia.png | Runa de Fúria |
| runa_vigor.png | Runa de Vigor |
| runa_folego.png | Runa de Fôlego |
| espada_icon.png | Ícone de espada |
| escudo_icon.png | Ícone de escudo |
| pocao_icon.png | Ícone de poção |
| mapa_icon.png | Ícone de mapa |
| bussola_icon.png | Ícone de bússola |

### `assets/ui/worldmap/` — 2 mapas-múndi
| Arquivo | Dimensão | Descrição |
|---------|----------|-----------|
| worldmap_base.png | 256×256 | Mapa base com 5 ilhas + rotas + biomas |
| worldmap_icons.png | 128×128 | Marcadores: cidade, masmorra, boss, spawn, inferno |

---

## Especificação Técnica
- **Formato:** PNG com canal alfa (transparente para ícones, opaco para mapas)
- **Estilo:** 16-bit pixel art, dark medieval fantasy, flat lighting
- **Paleta:** Consistente com `assets/tiles/tilesheet.png` e `assets/ui/referencia.png`
- **Downscale:** Nearest neighbor (mantém pixels nítidos)
- **Organização:** Uma pasta por categoria → facilita bulk import no Studio Asset Manager

---

## Próximos Lotes
- **Lote 5:** 12 inimigos + 6 chefes (sprites animados: idle, walk, attack, hurt, death)
- **Lote 6:** Mapa-múndi detalhado + loading screens + promotional art