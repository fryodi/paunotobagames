# RELATÓRIO VISUAL — FOLHA DE REFERÊNCIA DO NOVO PROTAGONISTA
(análise feita por agente multimodal; os outros agentes não enxergam a imagem)

Arquivo de referência: `/mnt/games/endrew story/design/character_sheet.jpg`
Cópia recebida: `/tmp/Maestri-drops/a8840978-b8ab-4837-9794-377f583c791a.png` (1536x1024)
Fundo da folha: `#181A25` (azul-escuro). É só fundo, NÃO faz parte do personagem.

## 1. LEITURA GERAL

Personagem masculino jovem, estilo chibi/16-bit, cabelo bagunçado escuro,
camiseta escura de manga curta, calça escura, bota escura. Sem capa, sem
armadura, sem chapéu, sem elmo. Silhueta limpa, contorno escuro de 1px.
Nada de 3D, nada de sombreamento suave: tudo em blocos de pixel chapados.

Diferença crítica em relação ao protagonista atual: o atual tem camiseta/camisa
com gola e detalhe dourado, cabelo curto "penteado" e proporção menos chibi.
O novo é **cabeça grande (chibi), cabelo volumoso bagunçado, roupa toda escura
sem detalhe dourado**.

## 2. PALETA EXATA (extraída pixel a pixel)

Contorno geral ....... #0C0B12  (quase preto, levemente azulado)
Preto de olho ....... #000000

CABELO (rampa de 4 tons, do escuro ao claro)
  sombra ............ #231B21
  base .............. #2F292E  (também #33292D)
  meio .............. #473E41
  luz / brilho ...... #6F5755  (também #725752)
  (o cabelo é marrom-escuro/castanho muito queimado, NÃO é preto puro)

PELE (rampa de 4 tons)
  luz ............... #DCA58C
  base .............. #D09176
  sombra ............ #B68672
  sombra profunda ... #9B695B
  marca sob os olhos  #B7725E e #633834 (mancha avermelhada/olheira embaixo
                      dos dois olhos — é característica do personagem, aparece
                      em todos os frames e nas 4 cabeças de detalhe)

CAMISA (camiseta manga curta)
  base .............. #231B21
  manga / ombro ..... #2F292E
  contorno .......... #0C0B12
  (sem estampa, sem gola contrastante, sem dourado)

CALÇA
  base .............. #393A45  (cinza-azulado escuro)
  sombra ............ #2F292E
  luz ocasional ..... #7C7C85

BOTA
  base .............. #0C0B12
  topo / cano ....... #231D24

ESPADA / LÂMINA (só aparece na pose extra e nos VFX de corte)
  luz ............... #DAD0CC
  meio .............. #A6A3AA
  sombra ............ #7C7C85

VFX DE CORTE (arco branco dos ataques)
  núcleo ............ #DAD0CC
  borda ............. #A6A3AA

Observação: a folha tem um "swatch" de 4 blocos no canto direito (DETALHES)
com #725752, #372E32, #493F40, #090A13 — é a rampa de cabelo/sombra.

## 3. PROPORÇÕES (medidas na folha)

Sprite em pé na folha: ~48 px de largura x ~118 px de altura.
  topo do cabelo .... y=66
  olhos ............. y~96-112
  queixo ............ y~118   -> CABEÇA = 52 px = 44% da altura
  tronco ............ y 118-152 (34 px = 29%)
  pernas/bota ....... y 152-183 (31 px = 27%)
  largura máx. da cabeça = 44 px (mais larga que o tronco)
  ombros = ~40 px, quadril = ~34 px
  linha de base dos pés = y=183 em TODOS os frames em pé (alinhamento perfeito)

Convertendo para o frame do jogo (16 x 32 px, Config.Character.FrameWidth/Height):
  cabeça ≈ 13 px de altura e ≈ 12 px de largura
  tronco ≈ 9 px
  pernas ≈ 10 px
  largura total do corpo ≈ 13 px (com braços), ombros ≈ 11 px, quadril ≈ 9 px
  -> cabeça ocupa ~40% da altura: é mais chibi que o modelo atual (12x12 de
     cabeça em 32 de altura). Manter o frame 16x32 e a linha dos pés
     (FeetInsetPx = 2) intactos para não quebrar câmera/colisão.

## 4. DETALHES DO ROSTO E CABELO (seção DETALHES, 4 cabeças grandes)

Existem 4 cabeças em close (frente, 3/4, perfil, nuca) + o swatch.
- FRENTE: franja irregular cobrindo a testa em bicos (não é reta), tufos
  laterais passando da linha da orelha, topo com 2-3 pontas. Rosto: olhos
  pequenos e escuros (2x3 px), sobrancelhas finas escuras, sem nariz visível
  (1 px de sombra), boca como 1-2 px de sombra, mancha avermelhada sob cada olho.
- 3/4: mesma franja, orelha visível, sombra lateral na bochecha.
- PERFIL: nuca cheia, franja caindo na frente, queixo curto, orelha no meio.
- NUCA: cabelo cobre toda a parte de trás, com pontas irregulares na base
  do pescoço; não tem rosto.

## 5. ANIMAÇÕES — QUANTIDADE DE FRAMES E O QUE ACONTECE EM CADA UMA

A folha tem 5 faixas horizontais. Contagens medidas por segmentação:

### Faixa 1 — IDLE (7 frames) | WALK (6) | RUN (7)
IDLE: em pé, braços caídos levemente afastados do corpo, respiração sutil
  (1 px de subida/descida no tronco e na cabeça). Pés fixos.
WALK: perfil andando, passo curto, braços balançando em oposição às pernas,
  corpo ereto, leve sobe/desce. Quadros alternam passada esquerda/direita.
RUN: perfil inclinado para frente (~10-15°), passada longa com joelho alto,
  braços dobrados bombeando, cabeça levemente abaixada, um quadro com os dois
  pés no ar.

### Faixa 2 — ROLL (7 frames) | RUN (DIREÇÕES) (10 poses)
ROLL: 1) agacha 2) encolhe a cabeça 3) bola (cabeça escondida, corpo arredondado)
  4) bola girando 5) bola girando 6) desenrola 7) levanta. A bola mede
  ~48x51 px na folha (≈ 13x14 px no frame do jogo), quase circular, com
  cabelo visível por cima e bota aparecendo embaixo.
RUN (DIREÇÕES): 10 poses de corrida em ângulos diferentes — frente, frente-
  esquerda, esquerda, trás-esquerda, costas, trás-direita, direita,
  frente-direita (+2 variações de passada). Serve para conferir que o
  personagem se mantém consistente em qualquer direção.

### Faixa 3 — ATTACK BÁSICO (7 frames) | ATTACK PESADO (6-7 frames)
BÁSICO: 1) guarda 2) preparo (braço para trás, tronco gira) 3) soco estendido
  4) golpe com arco branco 5) fim do arco 6) recolhe 7) volta à guarda.
  O arco branco mede ~46x45 px na folha (≈ 12x12 px no jogo), formato de
  foice "C" virada para frente, na altura do peito, à frente do corpo.
PESADO: 1) agacha e puxa o braço 2) passo largo para frente 3) soco/avanço
  4) arco duplo grande 5) segundo arco 6) recupera.
  Os arcos do pesado são MUITO maiores: ~123x98 px e ~76x83 px na folha
  (≈ 33x26 px no jogo), ocupando quase a altura inteira do sprite, à frente.

### Faixa 4 — HURT / DANO (7) | GET UP / LEVANTAR (6) | DIE / MORRER (5)
HURT: em pé -> impacto (tronco joga para trás, braços para cima) -> recuo com
  marcas brancas de impacto (traços de 1-2 px ao lado do corpo) -> agachado
  com dor -> volta. Não é preciso girar o personagem.
GET UP: 1) deitado no chão 2) apoia os braços 3) ajoelhado 4) sobe com apoio
  5) quase em pé 6) em pé. Progressão suave, sem teleporte de pose.
DIE: 1) em pé 2) cambaleia (tronco para trás) 3) joelhos dobram, corpo desce
  4) cai de lado 5) deitado no chão, corpo esticado (último quadro segura).
  Altura do sprite cai de 110 px para 31 px na folha (é o personagem deitado).

### Faixa 5 — OTHER (5) | DIREÇÕES (8 pequenas) | DETALHES (4 cabeças + swatch)
OTHER (poses complementares): 1) mão na cintura 2) braços ao lado, postura
  confiante 3) segurando um objeto pequeno na mão 4) espada levantada com
  brilho branco (16x18 px de brilho) 5) em pé neutro.
DIREÇÕES: 8 bonecos pequenos em 2 fileiras de 4 (frente, frente-esq, esq,
  trás-esq / trás, trás-dir, dir, frente-dir) — referência de 8 direções.
DETALHES: as 4 cabeças descritas no item 4 + swatch de paleta.

## 6. REGRAS DE CONSISTÊNCIA (o que o CODER tem de garantir)

1. Tamanho, proporção e paleta IDÊNTICOS em todas as animações e direções.
2. Linha de base dos pés sempre na mesma linha (no jogo: FeetInsetPx = 2).
   Nenhum frame pode "flutuar" ou afundar no chão.
3. Centro horizontal do corpo estável frame a frame (evitar tremer ao andar).
4. Direita é espelho exato da esquerda (não desenhar duas versões diferentes).
5. Nada de frames com contorno faltando ou cor "vazando".
6. Sem assets externos: continuar 100% gerado por código (EditableImage).
7. Não reaproveitar nada do modelo antigo (nem cabeça, nem rig, nem poses).

## 7. MAPA DE INTEGRAÇÃO (o que existe hoje e precisa mudar)

- `src/ReplicatedStorage/Shared/Pixel/CharacterSprites.luau` — É O PERSONAGEM.
  Reescrito do zero. Contrato público que NÃO pode quebrar:
    CharacterSprites.Animations / .ArmedAnimations / .Directions / .DefaultLook
    CharacterSprites.Build(paletteOverrides, lookOverrides) ->
      { Image, ArmedImage, IsArmed(anim), GetFrameOffset(anim, dir, frame) }
- `src/ReplicatedStorage/Shared/Config.luau` -> Config.Character.Clips define
  os clipes usados pelo jogo: Idle, Walk, Run, Roll, Attack, AttackHeavy,
  Pickup, Hurt, Death, GetUp + versões armadas (IdleSword, WalkSword, RunSword,
  AttackSword, AttackSwordHeavy, AttackSwordDash, HurtSword, DeathSword).
  TODOS precisam existir na arte nova, senão o jogo quebra.
- `src/ReplicatedStorage/Shared/SkinConfig.luau` e `ProfileConfig.luau` —
  passam paleta e look por chave. A arte nova tem de continuar aceitando as
  chaves H,h,S,s,E,B,T,t,U,Y,y,P,p,K,k,L,M,D,G,W,V,v e os campos
  HasHair/HairStyle/HasOutfit/HasPants/HasBoots/HasCape, senão a
  personalização de skins (8 estilos de cabelo, 12 cores, 6 tons, 12 camisas,
  8 calças) para de funcionar.
- `src/StarterPlayer/StarterPlayerScripts/Client/MainMenu.luau` — usa
  CharacterSprites.Build no `_previewSkin()` para Portrait, SkinPreview e
  BigPreview (recorte 16x32). Se a API mudar, o menu quebra.
- `src/StarterPlayer/StarterPlayerScripts/Client/SpriteRenderer.luau` e
  `SpriteAnimator.luau` — só consomem Image/ArmedImage/GetFrameOffset/Clips.
  Não precisam mudar se o contrato for mantido.
- `src/StarterPlayer/StarterPlayerScripts/ClientMain.client.luau` — escolhe a
  animação por estado (Idle/Walk/Run/Roll/Attack/AttackHeavy/Hurt/Death/GetUp
  e as armadas). Não precisa mudar.
- `design/character_sheet.jpg` — é a referência, pode ficar.

## 8. VERIFICAÇÃO FINAL QUE O CODER TEM DE FAZER

- [ ] Abrir no Studio (MCP), dar Play, andar, correr, rolar, atacar leve e
      pesado, levar dano, morrer, levantar.
- [ ] Conferir as 4 direções (cima, baixo, esquerda, direita) e a espada na mão.
- [ ] Abrir o menu principal: retrato do perfil e prévia de skin mostrando o
      personagem novo (mesmo visual do jogo).
- [ ] Aba Skin: trocar tom, cabelo (estilo e cor), camisa e calça e ver a
      prévia grande atualizar no modelo novo.
- [ ] Confirmar que nenhum sprite/pose do modelo antigo aparece.
- [ ] `stylua` e `selene` sem erros nos arquivos tocados.
- [ ] Atualizar `PENDENCIAS.md` e rodar `./sync.sh "..."`.

---

## 9. ACHADOS DA VERIFICACAO (agente multimodal — 16/12 20:5x)

O `CharacterSprites.luau` ja foi reescrito (884 linhas, 0 erros de parsing, contrato
mantido, 10 poses, FOOT=29, paleta da folha correta). Mas a execucao foi
interrompida e ha 3 bugs visuais + 2 de lint:

1. **PERSONAGEM SEM OLHOS**: os templates usam a letra `E` (HEAD_DOWN,
   HEAD_LEFT, BALD_*, BUZZ_*, BALL), mas `PAL` nao tem chave `E` (tem `EYE`).
   `PixelCanvas:Stamp` ignora letra sem cor -> olhos nao sao desenhados.
   Correcao: adicionar `E = C(0, 0, 0)` na PAL (ou trocar `E`->`EYE` nos templates).

2. **SEM MECHAS/BRILHO NO CABELO**: templates usam `m` minusculo; PAL nao tem `m`.
   Correcao: `m = C(111, 87, 85)` (igual a `Hl`).

3. **OLHEIRA SAINDO CINZA**: templates usam `M` com o comentario "M = EYE_MARK",
   mas `PAL.M` e a lamina cinza `#A6A3AA`. Resultado: bochecha/olheira cinza-azulada.
   Correcao: criar `R = C(183, 114, 94)` e trocar `M`->`R` nos templates de cabeca
   (manter `M` como lamina).

   Obs.: `B` tambem aparece em HEAD_LEFT/BALD_LEFT/BUZZ_LEFT/BALL e nao existe na PAL
   (SkinConfig injeta `B`, mas ProfileConfig.BuildSkin nao injeta `E`/`B`).
   Adicionar `B = C(183, 114, 94)` (ou o tom de bochecha) na PAL.

4. **stylua**: arquivo fora do formato (alinhamento de comentarios na PAL).
   Rodar `stylua src/ReplicatedStorage/Shared/Pixel/CharacterSprites.luau`.

5. **selene**: 1 erro `if_same_then_else` em `drawTorso` (linhas 361 e 365 iguais)
   e 3 warnings, incluindo `drawFoot` definido e nao usado. Corrigir.

Pendente: Play no Studio (validar visual/animoes/menu/skins), atualizar
`PENDENCIAS.md` e rodar `./sync.sh "..."`. Nao executado ainda.
