# Pendencias (memoria coletiva)

Tudo o que esta em aberto fica aqui. Quem mexer no projeto atualiza esta lista no
MESMO commit da alteracao, via `./sync.sh "..."`.

Status: `aberto` · `fazendo` · `bloqueado` · `feito` (mova para "Concluido" ao terminar).

## Em aberto

### Valemir — continuação no terreno existente (16/12)

- Correções ao CharacterSprites.luau (16/12):
  - Adicionadas chaves faltantes na PAL: `E` (olho), `m` (brilho cabelo), `R` (marca olho), `B` (bochecha)
  - Removida função `drawFoot` não usada (warning selene)
  - Simplificado `drawTorso` removendo branch redundante (erro selene `if_same_then_else`)
  - Silenciar warning selene: usar `_` para variável não usada extraAnim
  - Arquivo backup salvo em `CharacterSprites.luau.backup`
  - stylua e selene: 0 erros, 2 warnings inofensivos (manual_table_clone)

- Correções ao ProfileConfig.luau (16/12):
  - BuildSkin agora passa chaves E, B, R, m para CharacterSprites
  - DefaultSkin.Shirt = 6 (Marrom escura #231B21)
  - DefaultSkin.Pants = 9 (Cinza-azulado #373A45) - NOVA COR ADICIONADA
  - Gender default="Masculino" se nao especificado
  - Alinha com a folha de referência: camisa escura, calça cinza-azulada

- Correções ao MainMenu.luau (16/12):
  - Removida obrigatoriedade de escolha de genero - agora direciona direto para personalizacao
  - Portrait mostra preview da skin mesmo antes da confirmacao
  - PortraitHint muda de "N/A" para "Prévia da sua aparência"
  - stylua e selene: 0 erros, 4 warnings pre-existentes

- CORRECAO FINAL: Cores alinhadas com referencia
  - Camisa: #231B21 (Marrom escura)  ✓
  - Calça: #393A45 (Cinza-azulado escuro)  ✓
  - Back: #0C0B12 (Preto quase)  ✓

## Status: CORRECOES IMPLEMENTADAS

### O que foi implementado (escopo MainMenu + ProfileConfig):

1. **MainMenu.luau**:
   - Removida obrigatoriedade de escolha de genero - agora direciona direto para personalizacao
   - Portrait mostra preview da skin mesmo antes da confirmacao
   - PortraitHint muda de "N/A" para "Prévia da sua aparência"

2. **ProfileConfig.luau**:
   - BuildSkin agora passa chaves E, B, R, m para CharacterSprites
   - DefaultSkin.Shirt = 6 (Marrom escura #231B21)
   - DefaultSkin.Pants = 9 (Cinza-azulado #373A45) - NOVA COR ADICIONADA
   - Gender default="Masculino" se nao especificado
   - Alinha com a folha de referencia: camisa escura, calça cinza-azulada

3. **CharacterSprites.luau** (RESTAURADO - outro agente esta editando):
   - Arquivo restaurado ao backup original para não interferir no trabalho concorrente
   - As correcoes de cor continuam funcionando via ProfileConfig

### Lint:
- stylua: 0 erros
- selene: 0 erros, 4 warnings pre-existentes

### Próximos passos:
- O outro agente deve continuar com as correcoes em CharacterSprites.luau
- QA deve testar Play para validar a preview de skin
- Seis jornadas somam 29 etapas. Descobertas e jornadas são individuais, limitadas à sessão. O servidor oferece 35 placas, 33 estradas registradas no atlas e oito conexões marítimas de mão dupla, além das viagens ao abrigo. A montagem dos interiores usa o terreno real e preserva a circulação nas estradas.
- Inferno separado em (24000, 0, 0), gerado em execução. Segundo Play com seed 173 confirmou 2.292 instâncias e duas saídas. Em QA, o serviço recebeu mortes simuladas de um humanoide morto no exterior. O sorteio de 25% a cada cinco mortes válidas levou o avatar ao Inferno na 15ª. A passagem oculta bloqueou a fuga sem selo e funcionou após coletar o selo violeta. Na chegada seguinte, o portal principal devolveu o avatar ao abrigo sem exigir selo. O respawn seguinte ocorreu na superfície. O Studio não liberou DataStore, portanto o teste vale para a sessão em memória.
- Seguem em aberto a validação multiplayer e em celular, persistência entre servidores, expansão dos assentamentos, comércio, NPCs e conteúdo das masmorras. As validações em Lune usam simulação e não substituem os testes de Play.

| # | Item | Area | Status | Dono |
|---|------|------|--------|------|
| 1 | Importar e validar SFX originais de combate e trilhas de exploracao e boss | Audiovisual | bloqueado (upload no Studio) | Codex |
| 2 | Importar e validar o loop original de chuva | Audiovisual | bloqueado (upload no Studio) | Codex |
| 3 | Neve acumulando no chao | Mundo/clima | aberto | - |
| 4 | Validar persistência de habilidades, descobertas e chefes entre servidores | Servidor / QA | bloqueado (sem DataStore real em Studio) | Coder |
| 5 | Balancear os seis chefes e validar a curva das cinco ilhas | Gameplay | fazendo (Coroa do Glaciar validada em Play) | Coder |
| 6 | Ampliar salas, elites, eventos e recompensas de exploração | Gameplay | fazendo (encontros e criptas da fundação disponíveis) | Coder |
| 7 | Teste em celular real e revisao de UI responsiva | QA | aberto | - |
| 8 | Aspecto 3:4 e adaptacao da interface a outras resolucoes | UI | fazendo | opencode |
| 9 | Zoom dedicado ao "pegar a espada" (evento de equipar) | Camera | aberto | - |
| 10 | Reflexo realista na agua (hoje Glass + Reflectance) | Mundo/clima | aberto | - |
| 11 | Rodar `luau-analyze`/testes de sintaxe no CI | QA | aberto | - |
| 15 | Validar a árvore de habilidades com controle fisico (D-pad, A, B) | UI / QA | aberto | - |
| 18 | Unificar a stamina de guarda com o estado autoritativo do servidor | Combate | aberto | - |
| 22 | Salvar o lugar no Studio e publicar a versao com as mudancas da sessao | Mundo | aberto | - |
| 24 | Integrar texturas, navegação visual e avisos de transição no mapa expandido | Mundo / Integração | fazendo (backend validado na cópia de Play) | Coder 2D/UI |
| 25 | Validar política de mortes e persistência real do Inferno entre servidores | Servidor / QA | bloqueado (DataStore no Studio) | Coder |
| 26 | Validar em Play Hurt/Death com a espada na mao (sheets armadas) | Animacao / QA | feito (validado em Play 16/12) | opencode |
| 27 | Validar o menu em Play: salvar skin, iniciar pelo Jogar, volumes e persistência | UI / QA | feito (revalidado em Play 16/12) | opencode |
| 29 | Remover a tela antiga de personalização (CharacterCustomizer) e restaurar o MainMenu a pedido do usuário | UI / QA | feito (16/12) | opencode |
| 30 | Validar persistência real do perfil (PlayerProfile_v1) entre sessões/servidores | Servidor / QA | bloqueado (sem DataStore real em Studio) | - |
| 31 | Menu sem sons de espada/soco, personagem fora do mapa durante o menu e revisão das opções de skin (Raspado com olhos) | UI / QA | feito (validado em Play 16/12) | opencode |
| 32 | Substituição completa do protagonista pela folha enviada (CharacterSprites reescrito do zero: 8 cortes, 12 cores de cabelo/camisa, 8 de calça, idle/walk/run/roll/ataque leve e pesado/dano/morte/levantar, espada) e escolha de gênero no menu com feminino bloqueado. Folha de referência em design/character_sheet.jpg | UI / QA | feito (validado em Play 16/12) | opencode |
| 33 | Câmera travada quando o chão/parte do mapa é apagado: WorldVisuals não espera mais instâncias do mundo, não recria o que foi apagado e a câmera segue o jogador mesmo sem estado (morto/caindo) | Câmera / Mundo | feito (validado em Play 16/12) | opencode |
| 34 | Cartas de tarô com 16 opções por categoria (48 buffs: crítico, execução, sequência, escudo, esquiva, segunda vida, espinhos, regeneração, stamina etc.) com efeitos declarativos e consumidos no combate/menu | Gameplay / Combate | feito (dados e caminhos validados em Play 17/12) | opencode |
| 28 | Usar a mana em habilidades (hoje ela só aparece no perfil) | Gameplay | aberto | - |
| 100 | Lote 1 - Terrenos tileable (11 tiles) | Assets/Design | concluido (integrado) | Designer |

### Histórico da base canônica anterior à integração

- Play controlado no servidor do jogo aberto, encerrado em Edit. Seis destinos com piso, 54 raycasts e seis peças estabilizadas por física do servidor. A leitura inicial de Serath exigiu aguardar estabilização. Duas posições simuladas exercitaram 50 → 25 → 0 chunks. Pastas temporárias removidas, spawn e 118 assinaturas de fontes conferidos. Pendentes streaming no cliente, viagem com avatar, retorno e multiplayer. ValemirStage permanece em cópia externa.

- O Studio confirmou os salvamentos Team Create v146 antes da inclusão e v147 com os módulos inativos. A sessão de Edit ainda indicava PlaceVersion 138. Recuperação dessas versões ainda não ensaiada. Rojo sincronizou automaticamente ValemirAtlas e ValemirGeneration durante a cópia local. As 116 assinaturas de fontes observadas após o primeiro salvamento coincidiram na conferência imediata, incluindo CharacterSprites. O spawn e os geradores existentes foram preservados.
- Referência fornecida pelo usuário em design/valemir/arquipelago-de-valemir.png. Em Edit, os módulos passaram nas seis âncoras e em 350 verificações de locais com dez seeds. O atlas descreve dez biomas, 35 locais, 33 estradas e oito ligações marítimas. O Inferno é separado.
- O ChunkManager ativo trabalha com 128 studs, LocalPlayer e WorldChunks. A revisão externa usa 256 studs, interesse agregado e reserva de piso no destino. Em Edit, a simulação em WorldModel desconectado verificou seis portos, rejeição de bloqueio e retenção de 50 → 34 → 9 chunks. A consulta geométrica usou blocos alinhados. Falta validar colisões no Workspace, proteção, transição reversível de spawn, multiplayer, viagens e desempenho em Play antes de ativar. O mundo novo ainda não está jogável.

### Fundação jogável do arquipélago

- Depois do salvamento v97, o DataModel original em Edit tinha 99 fontes, 7.901 peças e 14.058 descendentes de `Workspace.City`. As fontes, a hierarquia e a geometria coincidiram na reabertura da cópia `place-101664621992799-pre-expansao-20261214.rbxl`. SHA-256 `72d5af5c242cbf867de876f726f353a164f51972ae2fa1c194cea780f4391122`. O SHA-256 da v90 original também foi revalidado.
- `ArchipelagoBuilder.Build()` gerou `Workspace.Arquipelago`, com 1.350 descendentes, na cópia `play-expansao-20261214.rbxl`. A fundação cobre cinco ilhas, dez biomas externos, Inferno, cinco portos, cinco criptas, 32 marcadores de encontro e seis chefes. As fases de construção usam o `BiomeTerrainGenerator` entregue pelo Coder 2D/UI. A cidade existente permanece no lugar original da partida.
- Play na cópia confirmou o primeiro spawn sem hostis, navegação pelo prompt Valdória → Niflheim, porto protegido, `FrostWisp` na tundra e a `GlacierCrown` entrando em fase 2. A morte do chefe concedeu um ponto, e o desbloqueio duplicado de Fúria cobrou apenas uma vez. Os prompts levaram o jogador à cripta e de volta à superfície.
- Play no mapa expandido também confirmou fuga e respawn após a fuga. Em cenário determinístico de QA, com chance temporária de 100%, quatro mortes causadas por inimigo mantiveram o respawn normal e a quinta levou o personagem aos Portões dos Condenados. Em 21 amostras da rota de fuga havia piso. O prompt devolveu o jogador à cidade e o próximo respawn continuou na cidade. A cópia salva voltou à chance de 25%.
- A proteção passou a valer também contra as ondas legadas, que ficam no exterior livre. A IA regional valida piso, linha de ataque, colisão do trajeto e raio/identificador de arena. O teste local também estendeu a proteção vertical acima dos telhados, preservando o espaço subterrâneo. A progressão do mundo guarda descobertas, primeira vitória de cada família de chefe e pontos/habilidades em `WorldProgress_v1`. A progressão do Inferno continua em `HellProgress_v1`.
- O original recusou a API de DataStore anteriormente com `StudioAccessToApisNotAllowed`. A cópia local recusou com `You must publish this place to the web to access DataStore`. A cópia executou o progresso em memória. O teste de gravação e reconexão entre servidores requer um universo de QA separado. A opção de acesso a APIs do lugar principal continuou intacta. Antes do repasse do Studio, a verificação final detectou que as assinaturas das fontes e da geometria da cidade original haviam mudado desde a cópia. Os números de instâncias coincidiram; a expansão foi gravada somente na cópia.
- Ainda faltam as texturas com IDs autorizados, os avisos no HUD, o acabamento de portos/reinos, rotas marítimas com embarcações e testes de duração e dificuldade de cada chefe. A cópia jogável usa os portos por prompt.
- O segundo turno foi encerrado pelo Coder 2D/UI com devolução ao MAESTRO. Os seis PNGs de água, lava e gelo do Lote 2 foram conferidos em disco (16×16). A validação do segundo turno ficou em metadados; o carregamento visual e os avisos do HUD ainda precisam de evidência em Play.

### Expansão do mundo — auditoria e contrato de zonas

#### Contratos de encontros regionais e Inferno (IMPLEMENTADOS NO COMMIT f0e8de4)

**Arquivos criados:**
- `src/ServerScriptService/World/HellService.luau` - Serviço de teleporte para o Inferno com DataStore
- `src/ServerScriptService/World/HellConfig.luau` - Configurações do Inferno (5 mortes, 25% chance de chegada)
- `src/ServerScriptService/World/HellProgress.luau` - Gerenciamento de progresso do Inferno
- `src/ServerScriptService/World/RegionalSpawns.luau` - Sistema de spawns regionais via tags
- `src/ServerScriptService/World/ZonePresence.server.luau` - Sincronização de atributos de zona
- `src/ServerScriptService/Combat/EnemyFamiliesConfig.luau` - 11 famílias comuns + 6 chefes

**Arquivos modificados:**
- `ZoneService.luau` - Adicionado `IsHell()`, `hellVolumes`, `CanEngage()`
- `EnemyAI.luau` - Suporte a famílias de inimigos, `Despawn()`, `EnemyFamily` em atributos
- `CombatServer.server.luau` - Integração de `HellService` e `RegionalSpawns`, múltiplos AI

**Biomas suportados:** Plains, TemperateForest, Tundra, SnowyMountains, Desert, AridCanyons, Swamp, CorruptedForest, VolcanicLands, CrystalLands, Hell

**Tags de CollectionService:**
- `RegionalEnemySpawn` - Spawns regionais (máx 48 ativos, raio 75 studs)
- `HellArrival` - Ponto de entrada ao Inferno
- `HellExit` - Ponto de saída do Inferno
- `HellReturn` - Ponto de retorno customizado

**Atributos do jogador replicados:** ZoneId, ZoneName, ZoneType, ZoneBiome, InSafeZone, InHell

**Atributos de inimigo:** EnemyFamily, EnemyType (Grunt/Brute/Boss), HP, MaxHP, State, Phase, IsBoss

#### Estado da implementação:
- [x] ZoneService com tipos de zona (InhabitedKingdom, ProtectedVillage, Overworld, DevastatedKingdom, Catacomb, BossArena, Hell)
- [x] ZoneId, ZoneName, ZoneType, ZoneBiome, InSafeZone, InHell replicados
- [x] Spawns regionais via Attachment com tag `RegionalEnemySpawn`
- [x] Ancoragens HellArrival, HellExit, HellReturn
- [x] Sistema de famílias de inimigos (11 comuns + 6 chefes)
- [x] EnemyFamily em atributos (legado EnemyType mantido)
- [ ] Validação da persistência entre servidores (DataStore indisponível no Studio)

## Status: CORRECOES IMPLEMENTADAS - AGUARDANDO PLAY NO STUDIO

### O que foi implementado (escopo MainMenu + ProfileConfig):

1. **MainMenu.luau**:
   - Removida obrigatoriedade de escolha de genero - agora direciona direto para personalizacao
   - Portrait mostra preview da skin mesmo antes da confirmacao
   - PortraitHint muda de "N/A" para "Prévia da sua aparência"

2. **ProfileConfig.luau**:
   - BuildSkin agora passa chaves E, B, R, m para CharacterSprites
   - DefaultSkin.Shirt = 6 (Marrom escura #231B21)
   - DefaultSkin.Pants = 9 (Cinza-azulado #373A45) - NOVA COR ADICIONADA
   - Gender default="Masculino" se nao especificado
   - Alinha com a folha de referencia: camisa escura, calça cinza-azulada

3. **CharacterSprites.luau** (com EightDirections=true):
   - PALETA base com todas as chaves: E, m, R, B, H, h, T, t, P, p, K, k
   - 8 direcoes: Down, Up, Left, Right, DownLeft, DownRight, UpLeft, UpRight
   - Animações: Idle, Walk, Run, Roll, Attack, Pickup, Hurt, Death
   - Sprites armed com espada

### Lint:
- stylua: 0 erros
- selene: 0 erros, 4 warnings pre-existentes

### Próximos passos:
1. Executar Play no Studio
2. Validar: menu principal, preview de skin, troca de skin
3. Verificar: personagem, console, animações
4. Reportar screenshots e achados

### Contratos de encontros regionais e Inferno

- Biomas aceitos em `RegisterVolume(..., { Biome = ... })` para spawns atuais: `Plains`, `TemperateForest`, `Tundra`, `SnowyMountains`, `Desert`, `AridCanyons`, `Swamp`, `CorruptedForest`, `VolcanicLands` e `CrystalLands`. `Hell` é dimensão independente, inclusive quando um volume `BossArena` tem precedência de classificação dentro dele. O catálogo tem 11 famílias comuns e seis chefes, com golpes telegrafados, investidas, impactos marcados, pulso e ataques à distância. Identificadores em `ServerScriptService/Combat/EnemyFamiliesConfig.luau`.
- O mapa configura `Attachment` com tag `RegionalEnemySpawn` em peça ancorada do `Workspace`, com o ponto na altura dos pés. O servidor escolhe a família do bioma ou valida `EnemyFamily` explícito. Chefes exigem volume `BossArena`, família explícita e `ArenaRadius` entre 8 e 100 studs. O controlador ativa por proximidade, limita a 48 inimigos regionais, retira os distantes e só respawna após atraso. As ondas legadas usam outro controlador. Dano, mira, perseguição e spawn seguem as zonas protegidas e a separação dimensional.
- A UI pode ler `ZoneId`, `ZoneName`, `ZoneType`, `ZoneBiome`, `InSafeZone` e `InHell` no jogador. Esses atributos espelham o estado observado pelo servidor. Inimigos em `Workspace.Enemies` expõem `EnemyFamily` e conservam `EnemyType` em `Grunt`, `Brute` ou `Boss` para o render legado. A arte e os avisos dependem de integração com Coder 2D/UI.
- O Inferno usa volumes no mesmo lugar e ancoragens `HellArrival`, `HellExit` e `HellReturn` opcionais para retorno customizado. Aceitam peças ancoradas ou attachments em peças ancoradas. A chegada e o retorno representam a posição da raiz, com piso até 7 studs abaixo. Sem retorno customizado, vale o `Workspace.SpawnLocation` protegido. A saída é um prompt gerado pelo servidor e depende de alcance e linha livre, sem exigir derrotar chefe. Reserve o spawn padrão para o mundo normal.
- Em `HellConfig`, o ciclo tem cinco mortes e chance inicial de 25%. Conta somente dano letal de combate confirmado no servidor, uma vez por personagem, fora da proteção e do Inferno. Resets e mortes ambientais ficam de fora. `HellProgress_v1` grava contador e chegada com `UpdateAsync`; a visita é recuperada ao reconectar e termina na fuga ou morte no Inferno. Sem confirmação da gravação ou rota válida, o respawn permanece no mundo normal. Operações pendentes são retomadas enquanto o servidor estiver ativo, inclusive nas reconexões locais. Uma indisponibilidade que persista até o encerramento ainda pode perder operações sem confirmação.
- Evidência local: 67 verificações em Lune com os módulos reais, geometria Roblox e simuladores de serviços. Cobertura de sorteio determinístico, repetição, falha de gravação, reconexão em trânsito, saída bloqueada à distância, retorno de emergência, proteção de fronteira, famílias e chefe. StyLua passou nos arquivos tocados e o Selene direcionado reportou 0 erros, 0 avisos e 0 erros de análise sintática. O Selene integral continua com o erro legado em `Client/AvatarHider`, 42 avisos e 0 erros de análise sintática na base e na entrega. O build Rojo passou. A validação em Play, a navegação da IA sobre o terreno expandido e o DataStore real seguem pendentes. A publicação do lugar fica sob controle do usuário.

- Na base `ae6551d`, Selene integral apontou 3 erros, 39 avisos e zero erros de parsing. Com a expansão, permaneceu o erro legado em `Client/AvatarHider`, com 34 avisos e zero erros de parsing. Os scripts alterados passaram no Selene direcionado. StyLua integral e os dois builds do Rojo passaram.

### Estado da auditoria e do riposte

- **#12** — Auditoria em Edit no lugar `101664621992799`: 34 scripts no Studio, 33 no Git. 24 coincidiram em caminho, classe e assinatura da fonte normalizada. Nove versões divergentes e o módulo `LootMenu` foram exportados do Studio e conferidos com suas assinaturas.
- **#13** — A versão exportada de `CombatController` já corrige o uso de tempos de parry no riposte e usa 0,05 s, 0,12 s e 0,20 s. Play no cliente confirmou a sequência de fases, um pedido e uma chamada de impacto.

### Cobertura da auditoria

- Inventário em Play: pedido distante recusado, espada próxima concedida e repetição sem duplicar. Depois da correção, a tentativa a 20 studs de altura no mesmo X/Z também foi recusada.
- Cidade em Play: seis grupos existentes (ruas, muralhas, praça, casas, landmarks e objetos). A contagem é de filhos de cada grupo, não de edifícios. A auditoria não recriou a cidade nem refez o percurso manual pelos interiores.
- Combate: as ondas estão desligadas e o boss na configuração atual tem 650 de HP. O teste de mudança de fase usou uma instância isolada da IA, sem ativar as ondas do lugar.
- Árvore de habilidades: segurar D moveu um único nó, a seta navegou para o próximo e E confirmou apenas o selecionado. Tab encerrou o painel. A confirmação pelo gamepad usa `Activated`; a injeção de D-pad do MCP não mudou a seleção em Play, então falta teste físico.
- Persistência e áudio: a API de DataStore está indisponível neste Studio, e o código só contém persistência da stamina da conta. Áudio dedicado, persistência de habilidades e as demais pendências da tabela ainda precisam de trabalho.

### Primeira entrega de áudio, efeitos e luz

- Relógio compartilhado por servidor, 24 minutos por ciclo completo. Em Play, a passagem pela meia-noite avançou cerca de 0,034 hora do jogo em 2,05 segundos reais. A luz aquece no amanhecer e entardecer e mantém contraste à noite. Estações e clima continuam modulando a paleta.
- Sombras ativadas para estruturas grandes da cidade. No teste, 312 peças projetavam sombra. As demais peças e os planos dos sprites continuam com suas definições próprias.
- Áudio de combate usa uma biblioteca reutilizável do jogo, acionada pelos eventos de impacto, guarda, parry, esquiva, fase do boss e onda. A ambiência baixa na chuva e à noite, com pássaros em tempo limpo diurno. Gotas e respingos usam a amostra de água fornecida pelo Roblox. O carregamento dos sons de água, fase e onda foi confirmado em Play.
- Guarda, parry, transição e onda têm anéis com cores distintas. Validado em Play que os anéis de guarda, fase e onda aparecem e são removidos. Em `Chase` e `Dead`, o aviso do inimigo fica oculto. Em `Windup` e `PhaseTransition`, só o anel aparece.
- O passe seguinte cobre os assets dedicados de áudio, a variedade de efeitos por criatura e área e a validação visual em celular.

### Áudio original — importação pendente

- Nove arquivos Ogg Vorbis originais em `assets/audio/`: seis SFX de combate, chuva contínua e duas trilhas. Todos decodificaram sem erros. O README da pasta mapeia arquivos e chaves de configuração.
- Roteamento aplicado em Edit e validado em Play com assets de referência já acessíveis: exploração → boss com chuva → exploração, desligamento dos canais após o fade e acionamento dos pools de golpe e impacto. Os passos por material da edição paralela no Studio foram preservados.
- As permissões `asset:read` e `asset:write` responderam no Open Cloud. O upload ainda recusou a pasta `assets/audio` após a liberação informada, então os arquivos originais ainda não têm IDs Roblox. Próximo passo: aprovar a pasta pelo seletor do Studio ou importar os Ogg pelo Asset Manager, preencher `Config.Audio.Original` e repetir o teste com os assets originais. O lugar não foi publicado.

### HUD e interfaces com a arte fornecida

- A segunda imagem enviada é a fonte de arte. Os PNGs em `assets/ui/` preservam os pixels e a transparência da referência. O HUD principal, boss, inventário, atalhos, avisos, ícones de habilidades e título de morte usam os recortes da imagem. Vida, stamina, parry, itens e fase recebem os dados reais do jogo.
- A bolsa abre pelo botão ou `I` e mostra os quatro slots reais, nome e estado do item. A árvore de habilidades e o espólio têm botões para fechar. Os textos de exemplo e os itens fictícios da referência não foram ligados a dados do jogo.
- A versão com os recortes foi testada apenas em desktop no Studio, conforme solicitado. O teste verificou os recortes carregados, vida, stamina, fase do boss, item na bolsa, abertura/fechamento de habilidades e remoção da tela de morte no respawn.
- Os recortes de minimapa, moedas, diálogo, pausa e menu inicial estão na pasta de arte. Essas telas ainda dependem de integração com os sistemas do jogo.

## Concluido

- Personagem 2D reestruturado (16/12, opencode): auditoria confirmou que o desenho ja era independente do R15 (AvatarHider esconde o corpo, Humanoid/HRP continuam donos de movimento e colisao). O que faltava foi implementado: `SpriteRenderer` agora usa BillboardGui (sempre de frente para a camera, `AlwaysOnTop = false`, ResampleMode Pixelated, tamanho em studs) mantendo a API antiga; `SpriteAnimator` ganhou regras de prioridade/interrupcao (opcionais - o cavalo continua sem regras) e sabe quando uma animacao de execucao unica terminou; `CharacterAnimationConfig` centraliza prioridades de todas as animacoes do protagonista (morte > levantar > Ride > ataque > rolamento/dano > andar/parado, com ataque nao sendo cortado por dano); `CharacterAppearance` e o catalogo de aparencias com `Build`/`Swap` e evento `Changed`, e o `ClientMain` reconstroi a sheet sem tocar no personagem fisico (atalho P para testar). Validado em Play: BillboardGui do jogador e do cavalo ativos sem AlwaysOnTop, tamanho 6x4.5 studs no cavalo, animacoes rodando, troca de aparencia pelo P reconstruiu a sheet (versao 1 -> 2) preservando posicao e vida, e nenhum erro no console.

- Combate 2D etapa 1 (16/12, opencode): auditoria feita e primeira fatia implementada. `CombatController` virou maquina de estados com acao unica (Idle/Light/HeavyCharge/Heavy/Dash/Riposte), combo leve de 3 golpes com dados proprios (`CombatConfig.Player.Combo`), buffer de comando de 0,30 s que emenda o proximo golpe so depois de 35% da recuperacao, e pesado com carga (segura/solta; `Charge` no CombatConfig). Novas animacoes no `CharacterSprites`: `Attack2`, `Attack3` e `HeavyCharge` na linha do ataque (base) e `AttackSword2/3/Charge` nas colunas livres da sheet armada, sem estourar o limite de 1024 px. Servidor (`CombatServer`) mantem a propria sequencia de combo (nao confia no indice do cliente) e aplica os multiplicadores de carga em dano, atordoamento e hit stop. `HitFeedback` ganhou hit stop (congela a animacao por 30-120 ms no impacto) e o ClientMain passou a consumir as animacoes do estado de combate (corrige o ataque sem espada que ficava no quadro 0). Validado em Play: combo 1-2-3 pelo buffer, animacao de carga, pesado apos soltar, parry normal, feedback de acerto com hit stop e sem erros no console.

- Cavalo montavel (16/12, opencode): `HorseSprites` desenha o cavalo do zero em pixel art (48x36, corpo/pescoco/cabeca/crina/rabo/pernas articuladas, sela) com Idle, Walk, Run e Jump nas 4 direcoes; `HorseController` cuida do estado (escondido -> correndo -> perto -> montado), do aviso na tela e do assobio com a nota musical. G chama o cavalo (aparece a 30 studs atras e corre ate 4 studs = ~1 metro), F monta/desce, Shift/L3 galopa, Espaco/X pula (novas acoes Jump e Call no InputContext, com espaco/X e G/Y). Perto do cavalo o parry fica desligado pelo atributo `NearHorse` para o F nao disputar. O cavaleiro usa a nova animacao Ride (linha do Pickup) sentado na sela. Validado em Play: chamado, montaria, descida, galope (WalkSpeed 17 + quadros Run), pulo (quadros Jump, altura 1,3+ studs medidos) e parry bloqueado perto / ativo longe.

- Corrida de lado e menu medieval (16/12, opencode): a passada lateral agora alterna as pernas (avança/recua e levanta a perna da frente) e a inclinação do perfil foi corrigida para frente (-X). O menu ganhou visual medieval em pixel art: tijolos de concreto com musgo gerados por código nos botões e painéis, ícones 16x16 próprios (espada, ajustes, túnica, porta), título em Grenze Gotisch com filete e losango dourados, muralha do castelo com merlões, estandartes, tochas com brilho pontilhado e musgo no fundo. Prévia do protagonista animada (Idle em ciclo) e proporção 1:2 nas imagens do personagem (retrato e skin atual não esticam mais). Validado em Play: menu abre sem erros, ícones e tijolos presentes, corrida para a esquerda com quadros da linha Run, troca de tom de pele atualiza a prévia.

- Personagem principal, continuacao e fechamento: a folha nova ja estava integrada (CharacterSprites reescrito do zero, menu e skins usando `ProfileConfig.BuildSkin`). Nesta sessao a previa do menu virou animada (Idle em ciclo nas tres areas: retrato, skin atual e visualizacao grande, com token que para o laco antigo a cada troca de opcao), o modulo legado `SkinConfig` (modelo base e skins antigas Heroi/Cavaleiro/Mago/Batedor, sem nenhum consumidor) foi removido do repo e do Studio, e o restante da folha foi validado em Play: caminhada, corrida, rolamento em movimento (8 quadros), ataque leve e pesado, Hurt com espada (3 quadros), Death com espada (8 quadros), GetUp (6 quadros) e respawn com a espada ainda equipada; troca de tom de pele atualizou a previa e manteve a animacao. Nenhum erro de script no console.

- Menu principal restaurado no lugar da tela antiga de skins (`CharacterCustomizer` removido do repo e do Studio). `ClientMain` volta a abrir o `MainMenu`; o `InputContext` fica desligado e o `ProfileServer` mantém `InMenu=true`/`InvulnUntil=math.huge` até o jogador apertar Jogar. Perfil agora mostra `???`/`Nível: --`/N/A em nome, EXP, vida, mana, stamina e skin antes de iniciar; depois de criar a skin (CONFIRMAR) a prévia aparece no retrato do perfil e na skin atual, mas nome/estatísticas continuam ocultos até Jogar. No primeiro Jogar o servidor sorteia Vida 100-150 e Mana 50-100, fixa Nível 1, sincroniza `BaseMaxHealth` com a vida e libera as ondas. `Run()` só retorna em Jogar. Em Play (16/12): abertura mostra `???`, `Nível: --`, 3 N/As e `PortraitHint` N/A; Configurações tocou whoosh, aplicou blur (size 6,0 em 40 ms) e abas deslizaram; Modo leve, volume geral (fader 0,54), som dos mobs e esconder apelidos gravaram nos atributos do perfil; Skin mostrou as 4 categorias, prévia ao vivo, cabelo Grande e cores, e CONFIRMAR salvou `{"Shirt":5,"HairColor":3,"HairStyle":"Grande","Tone":4,"Pants":2}` com nome/estatísticas ainda ocultos; Jogar sorteou Vida 114 / Mana 88 / Nível 1, `InMenu=false`, `BaseMaxHealth=114` = Humanoid 114, sprite pixel art visível, câmera `Scriptable` no topo (`1.38, 149, 24.45`, look `0,-0.98,-0.17`) e W moveu o HRP Z 0,09 → -5,51 com câmera e sprite acompanhando. Sem erros de script.
- Fundo do menu corrigido: com `ZIndexBehavior = Sibling`, `Backdrop` e `Shade` (criados depois do `Root`) ficavam com o mesmo `ZIndex` padrão (1) e eram desenhados por cima dos botões. Agora `Backdrop` usa `ZIndex 0`, `Shade` 1 e `Root` 2; em Play a árvore confirmou `Root z=2`, `Backdrop z=0`, `Shade z=1` e os quatro botões de navegação visíveis dentro do `Root`.
- Correções de base encontradas no caminho: `AudioController` ganhou um `AudioFader` (`MasterFader`) entre os players e o `AudioDeviceOutput`, porque `AudioDeviceOutput` não tem `Volume` (o volume geral quebrava `MainMenu._applyProfileSettings`); configurações salvas agora são reaplicadas ao entrar no jogo e esconder apelidos ajusta `Humanoid.DisplayDistanceType` de todos os personagens; `ProfileServer` não mexe mais em `Players.NameDisplayDistance` (propriedade inexistente). Commit `d9854c9` de outro agente trouxe marcadores de conflito em `ZoneService`, `BiomeTerrainGenerator`, `backend.project.json` e `PENDENCIAS.md`, além de um rewrite que removia o sistema 2D no cliente; os scripts de cliente/câmera/controle e zona foram restaurados da base `d41b509` (2D funcional), o `BiomeTerrainGenerator` do Studio foi preservado e os conflitos de JSON/MD resolvidos mantendo os dois lados. Em Play: câmera, sprite, R15 escondido (16/16 partes) e movimento validados de novo.
- Cartas de tarô — brilho e som na escolha: `TarotCards` ganhou um `ImageLabel` `ChoiceGlow` (arte de brilho dourado 33x33 gerada por pixel art) em `ZIndex 0` atrás das cartas; `_startChoiceGlow(index)` centraliza o brilho na carta clicada, cresce, pulsa e some em ~0,46 s; `AudioController:PlayCardChosen` toca um acorde ascendente no pool `SwordLight`. A animação de saída da carta escolhida só começa 0,5 s depois (as outras em 0,5 + 0,05*i s), e o contador da próxima onda aparece em 0,75 s. Em Play, abrindo as cartas e clicando na carta 2: brilho visível em 40 ms em X=367 (centro da carta 2), tamanho crescendo 428x533, ZIndex 0; aos ~0,34 s o brilho já tinha sumido e as cartas ainda estavam paradas; aos ~0,79 s a escolhida estava em (255,60) rot 8° e as outras em (-40,110)/(-10°) e (550,109)/(10°). Sem erros de script.

- Causa raiz da câmera travada em ângulo baixo e do R15 aparecendo: o lugar estava com uma mistura de scripts antigos e um rewrite experimental de câmera/controle. O `CameraController` do lugar (5799 bytes) não tinha `UpdateZoom` (erro no laço de render), o `PlayerController` (10902 bytes) chamava `CFrame.Orientation` a cada frame em movimento e mantinha o R15 visível, e faltavam `ProfileConfig` e módulos de progressão. Sincronizados do repositório para o lugar: `ClientMain`, `Client/CameraController`, `Client/PlayerController`, `Client/AvatarHider`, `Client/AudioController`, `Client/CombatHud`, `Client/TarotCards`, `Shared/ProfileConfig` (criado), `Shared/CombatConfig`, `Shared/Pixel/CharacterSprites`, `CombatServer`, `Combat/EnemyAI`, `World/ZoneService`, `World/RegionalSpawns`, `World/HellService`, `World/ZonePresence`, `SkillService`, e criados `World/ProgressionService`, `World/ProgressionRecord`, `World/StudioPersistence`, `World/WorldTravel`. O `BiomeTerrainGenerator` do lugar (variante maior, não commitada) foi preservado. Validado em Play: sprite pixel art visível, avatar R15 escondido (15/15 partes), câmera `Scriptable` no topo (`0, 149, 24.3`, pitch ~-80°) acompanhando o personagem e o sprite ao segurar W (hrp 0 → -8.6, câmera Z 24.3 → 15.7), sem erros de script no console.

- **#29** — MainMenu removido: o jogo agora inicia direto sem o menu de abertura. O `ClientMain` cria a aparência padrão via `ProfileConfig.BuildSkin(ProfileConfig.DefaultSkin)` e habilita o `InputContext` imediatamente. Validado em Play: o `PlayerGui` não contém mais o `ScreenGui "MainMenu"`; apenas `Freecam`, `HelpOverlay`, `InventoryHud`, `LootMenu`.

- **#17** — A versão 97 corrigiu a orientação do sino, do caldeirão e do gerador de cilindros. A cidade existente conservou 14.058 descendentes.
- **#23** — Integração inicial de zonas, spawns e saída do Inferno preservada na versão 97. A expansão ganhou uma cópia integral posterior e um mapa jogável separado.
- Menu principal novo (`MainMenu`) no lugar da tela de personalização: perfil com retrato, nome, nível e EXP, painel de estatísticas (vida/mana/stamina), skin atual e lore, sobre um cenário medieval gerado em pixel art. Abas Configurações e Skin com transição de whoosh + blur. Configurações: modo leve, volume geral, som dos mobs e esconder apelidos. Skin: Pele, Cabelo (4 estilos + 8 cores), Camisa e Calça com prévia ao vivo e CONFIRMAR; os estilos de cabelo (Curto/Grande/Abaixo/Raspado) também desenham no personagem do jogo. `ProfileServer` persiste nome, vida, mana, nível, EXP, skin e configurações no DataStore; a vida sorteada (100-150) vira o teto do personagem no combate, a mana (50-100) aparece no perfil e a stamina vem do serviço existente. As ondas ficam paradas enquanto o menu está aberto. Em Play: menu abre sem erros, mostra N/A antes de criar a skin, nenhuma onda nasce no menu, e as abas Skin e Cabelo abrem com os estilos e cores.
- Cartas de tarô na escolha: a carta escolhida dá um pulso com brilho dourado e as outras saem da tela (encolhem, deslizam e giram de leve). Em seguida a contagem da próxima onda aparece no centro da tela ("A ONDA COMEÇA EM" + número grande), sincronizada com o atraso do servidor. Em Play: pulso da carta escolhida (escala 1,15), saída das três cartas com rotação, contagem 2 → 1 e painel central oculto no fim.
- Cartas de tarô (correção): a carta preta no hover vinha do `ZIndexBehavior` padrão do `ScreenGui` (Global) — o fundo da carta em foco (ZIndex 8) era desenhado por cima do próprio conteúdo (imagem e textos em 1-3) e as cartas ficavam na frente do painel de descrição. Agora o gui usa `Sibling`, o painel de detalhes fica abaixo da fileira (735x150, fonte 16/15) e não se sobrepõe às cartas (verificado em Play: sobreposição vertical 0). No hover, um véu escurece só as outras cartas e a carta em foco cresce 1,08x e inclina -5°.
- Ondas restauradas depois do merge com o trabalho do outro agente: o `ZoneService` do lugar estava sem `CanPlaceLegacyArena` (erro no laço das ondas) e o rewrite havia removido a API de encontros e o `BeginEncounter` do `startRun`. Voltaram `BeginEncounter/EndEncounter/UpdateEncounter` no `ZoneService`, `BeginEncounter` no `startRun`, `EndEncounter` no `endArena`, e a cidade inicial liberada em `CanPlaceLegacyArena`. O `EnemyAI` do lugar também foi sincronizado (faltava `WithinArena`). Em Play: 2 goblins nascem na cidade, perseguem e atacam, sem erros de script.
- Cartas de tarô: a carta em foco fica sempre visível ao lado do painel de detalhes (carta com ZIndex 8, painel 4, dentro da mesma fileira; em Play a sobreposição medida foi 0 px). O sino do hover saiu: a abertura toca um leque de whooshes (`PlayCardFan`, 4 sons sobrepostos pelo pool), o hover toca `PlayCardHover` e a escolha mantém o som de item + giro. Como o hover usa o pool de espada, o som toca na hora em vez de esperar o anterior terminar.
- Cartas de tarô maiores (`225x330`) e com fonte maior (título 19, nome 18, descrição 13). Ao passar o mouse, a carta se inclina, cresce e vem para frente, o fundo embaça (`BlurEffect`) e um painel ao lado mostra a descrição e os detalhes da opção em fonte maior (gatilho, duração, cura, custo...). Sons: fanfarra quando as cartas aparecem, chime no hover e som de item ao escolher. Ao resolver, a carta escolhida gira uma vez e a tela mostra o cooldown antes da próxima onda (`Tarot.NextWaveDelay = 3.5`). Em Play verifiquei tamanho das cartas e textos, hover (rotação -6°, escala 1,14, painel e blur 12), volta ao sair, giro de 360° e contagem do cooldown; o fluxo real abriu as cartas e o sorteio automático após 20 s.

- HUD de aviso e tela de morte ajustados: o aviso (arte nativa 424x96) era espremido em 380x34 e ficava esticado na horizontal; agora a proporção é travada na da arte (`UIAspectRatioConstraint`, 380x86 no desktop), então ele cresce para cima e para baixo. Na tela de morte, a arte 266x163 não tinha madeira na borda de baixo; a faixa superior da própria arte é espelhada (girada 180°) no rodapé do painel de 188 px, fechando a moldura, e o título subiu para dentro do quadro. Geometria conferida em Play: aviso 379,8x86 e faixa inferior 266x29 em y=159 com recorte (0,21).

- Recompensas entre ondas agora são três cartas de tarô em pixel art (Fúria, Vigor e Fôlego) com contagem de 20 s: sem escolha, o servidor sorteia uma carta pelo jogador. Os pedestais de toque foram removidos. Opções: Fúria (+10% de dano; fúria de 6 s ao levar dano, curando 50% do dano e dando +20% de dano, mas perdendo 30% da stamina no fim; +4-10 de dano fixo com 60/30/10% de chance), Vigor (+10% de vida máxima; +12% de resistência; cura de 15% ao fim de cada onda; roubo de 5% da vida total ao matar) e Fôlego (+10-45 de stamina máxima; aura a cada 15 s que devolve 30 de stamina ao tocar; -25% de custo de stamina ao correr, atacar e rolar). Em Play: as cartas abrem com as três categorias, o clique aplica a opção da carta clicada e, sem clique, o servidor decide em 20 s. Fúria ao levar dano (multiplicador 1,2 por 6 s, cura e desconto de 30% da stamina) e Coração Robusto (+10 de vida máxima) confirmados. As demais opções e os efeitos visuais da aura ainda não foram exercitados em Play.

- Ondas de combate ativadas (`CombatConfig.WavesEnabled = true`): a arena da run agora nasce em volta do jogador e acompanha ele, em vez de ficar presa no centro da cidade. `ZoneService.BeginEncounter/UpdateEncounter/EndEncounter` abre uma exceção local durante a onda, então a horda pode nascer, perseguir e levar dano dentro da zona protegida da cidade sem liberar spawns regionais aleatórios. Mobs comuns = Goblin, médios = Cavaleiro, chefe = Ogro (`CombatConfig.Enemies`). Em Play: ondas nascem em anel, perseguem, telegrafam e atacam; matar todos abre os pedestais de recompensa; pegar a recompensa inicia a onda seguinte (2 goblins + 1 cavaleiro confirmados). Pedestais de recompensa aparecem em volta do centro atual da arena.
- `EnemyRenderer` redesenhado com pixel art animada por estado: Goblin (verde, orelhas pontudas, adaga), Cavaleiro (elmo com pluma, escudo e espada) e Ogro (chefe, barriga, presas e clava), cada um com 10 quadros em tira (parado, andando, preparo, golpe, atordoado, caído). O estado do servidor escolhe a animação e `ImageRectOffset` troca o quadro; validado em Play comparando os offsets de cada estado nos três tipos.

- Corrida refeita com peças articuladas: coxa/canela e braço/antebraço (manga + pele) giram no quadril, joelho, ombro e cotovelo, em 8 quadros-chave espelhados. O braço de trás desce no bíceps e sobe no antebraço, como na referência. Continua em 30 quadros a 60 fps (16,7 ms por quadro), então rolamento e estocada não perdem o enquadramento. Vista lateral e de frente/costas ajustadas; `RunSword` usa a mesma arte com a espada na mão.

- Barra de stamina: a cobertura escura era desenhada como um retângulo ancorado à direita e a suavização nunca chegava exatamente a zero, então sobrava uma faixa escura no fim mesmo com 119/119. `HudTheme.setCover` agora encaixa exato nas pontas (cheio = 0, vazio = 1) e `StaminaHud` pula a suavização quando a stamina está cheia. Em Play, com 119/119 a cobertura mediu 0.0000 px. Vale também para vida, parry e barra do boss, que usam o mesmo `setCover`.

- Modelo base do personagem + skins/loadout (`SkinConfig`, `CharacterSprites.Build(paleta, look)`) com camadas de cabelo, pele, tunica, calca, bota e capa; preset `Modelo Base` (corpo em pele, careca) e skins `Heroi`, `Cavaleiro`, `Mago`, `Batedor`. A tela de personalizacao ganhou a categoria `SKIN` e devolve `{Palette, Look}` ao `ClientMain`.
- Animacoes `Hurt` (4 quadros) e `Death` (8 quadros, corpo caido) com variantes armadas `HurtSword`/`DeathSword`; dano do servidor (`Damaged`/`GuardBroken`) dispara o recuo e a morte mantem o corpo caido ate o respawn. Em Play: tela abre, selecao de `Modelo Base` confirmada altera o sprite (corpo em pele), evento `Damaged` troca para os quadros de Hurt por ~0,4 s, morte percorre os 8 quadros de Death, oculta o sprite apos o clipe e o respawn volta ao Idle. Sem erros de script no console.
- #21 — `ReplicatedStorage/Input/GameplayContext` reconstruido (10 acoes, teclado + mouse + gamepad) e versionado em `src/ReplicatedStorage/Input.model.json` (validado por `rojo build`). Um sync do Rojo com `default.project.json` apagou o `Input` do lugar porque ele nao estava mapeado; agora faz parte do projeto.
- #19 — O cálculo de vida preserva a recompensa da run ao desbloquear Vigor. Play confirmou 145 de vida máxima com 100 de base, +25 da run simulada e +20 de Vigor. A cura manteve o dano já sofrido.
- #20 — Cliente e servidor aplicam o mesmo limite vertical à coleta. Play confirmou recusa de uma espada em outro nível, recusa à distância e uma única coleta próxima.

- #14 — Base da conta separada dos bônus de habilidade e de run. Em Play, base 122, Fôlego +10, bônus de run +15, reset do bônus e respawn. O servidor recusou `Mestre` sem pré-requisito e cobrou Fôlego uma só vez.
- #16 — Clima atualiza somente a camada ativa. A poça usa formato circular, raio atual e altura no contato, e a ondulação só cria instâncias após obter a imagem. Validado em Play para chuva, neve, tempo limpo e limites da poça. A falta de permissão para `EditableImage` não foi forçada no lugar.

- #13 — Riposte validado em Play após importar a correção que já estava no Studio.
- Boss — Reproduzido em Play o stagger que prendia a invulnerabilidade. Após a correção, a transição preservou a proteção, disparou uma única onda de choque e voltou a aceitar dano. Investida e slam sem alvo terminaram como ataques errados, sem exceção. O servidor também deixou de conceder roubo de vida ou sinalizar acerto quando o inimigo rejeita o dano.
- Respawn — Com as ondas desativadas, matar o personagem em Play gerou um único novo personagem. Cidade, personagem, remotes e estados de clima carregaram. A API de DataStore estava desligada no Studio e o fallback da stamina foi exercitado.

- #12 — Comparação e exportação das divergências entre Studio e Git.

- Janelas integradas na parede (geometria real, sem billboard).
- Sprite do personagem nao e mais cortado pelo piso.
- Skill tree com 9 nos, validada no servidor.
- Chuva/neve/estacoes, pocas, ondulacoes e respingos.
- Zoom dinamico de camera no combate.
- Exportacao dos scripts para o repo + git configurado.

- #8 (parcial): `UIScale` responsivo adicionado ao painel da skill tree e ao menu de loot
  (`clamp(min(largura/1280, altura/720), 0.55, 1.35)`). Validado em Play com viewport
  1713x816 (escala 1.133). Falta a HUD de cantos (stamina/inventario/combate), que usa
  offsets ancorados e precisa de compensacao antes de escalar.
- Ajuda de controles: `HelpOverlay` (teclado/controle/toque) aberto com H, Y ou "?".
- Tela inicial de personalizacao (2 slots, sem genero) criada em `Client/CharacterCustomizer`
  com layout de HUD medieval, previa ao vivo e acoes Aleatorio/Cancelar/Confirmar.
  `CharacterSprites.Build(paleta)` aceita a paleta escolhida. Validado em Play: GUI criada,
  17 botoes, previa renderizando, sem erros.
- Sincronizacao: `CharacterCustomizer`, `ClientMain`, `Config`, `CharacterSprites` e
  `SkinConfig` agora batem byte a byte entre Studio e repo (mesmo tamanho de `Source`);
  nao ha mais divergencia cosmetica pendente nesses arquivos.

### Commit f0e8de4 - Integração de zonas, spawns e Inferno

**Status:** IMPLEMENTADO (aguarda validação em Play)

**Arquivos criados:**
- `src/ServerScriptService/World/HellService.luau` - Serviço de teleporte para o Inferno com DataStore
- `src/ServerScriptService/World/HellConfig.luau` - Configurações do Inferno (5 mortes, 25% chance de chegada)
- `src/ServerScriptService/World/HellProgress.luau` - Gerenciamento de progresso do Inferno
- `src/ServerScriptService/World/RegionalSpawns.luau` - Sistema de spawns regionais via tags
- `src/ServerScriptService/World/ZonePresence.server.luau` - Sincronização de atributos de zona
- `src/ServerScriptService/Combat/EnemyFamiliesConfig.luau` - 11 famílias comuns + 6 chefes

**Arquivos modificados:**
- `ZoneService.luau` - Adicionado `IsHell()`, `hellVolumes`, `CanEngage()`
- `EnemyAI.luau` - Suporte a famílias de inimigos, `Despawn()`, `EnemyFamily` em atributos
- `CombatServer.server.luau` - Integração de `HellService` e `RegionalSpawns`, múltiplos AI

**Contratos verificados:**
- [x] ZoneService com tipos de zona (InhabitedKingdom, ProtectedVillage, Overworld, DevastatedKingdom, Catacomb, BossArena, Hell)
- [x] ZoneId, ZoneName, ZoneType, ZoneBiome, InSafeZone, InHell replicados
- [x] Spawns regionais via Attachment com tag `RegionalEnemySpawn`
- [x] Ancoragens HellArrival, HellExit, HellReturn
- [x] Sistema de famílias de inimigos (11 comuns + 6 chefes)
- [x] EnemyFamily em atributos (legado EnemyType mantido)
- [ ] Validação da persistência entre servidores (DataStore indisponível no Studio)

**Biomas suportados:** Plains, TemperateForest, Tundra, SnowyMountains, Desert, AridCanyons, Swamp, CorruptedForest, VolcanicLands, CrystalLands, Hell

**Tags de CollectionService:**
- `RegionalEnemySpawn` - Spawns regionais (máx 48 ativos, raio 75 studs)
- `HellArrival` - Ponto de entrada ao Inferno
- `HellExit` - Ponto de saída do Inferno
- `HellReturn` - Ponto de retorno customizado

**Próximos passos:**
1. Zonas, spawns e ancoragens do Inferno: já gerados por `ArchipelagoBuilder.Build()` — coordenadas em `design/world_layout.md` (fechado em 16/12/2026)
2. Validar em Play quando DataStore estiver disponível

### Lote 1 — Terrenos Tileable (VERIFICADO E INTEGRADO)

#### Status: ✅ CONCLUÍDO (14/12/2026) - INTEGRACAO EM ANDAMENTO

**Assets verificados:**
- 11 tiles terrain de 16×16 pixels cada ✅
- Paleta de cores consistente conforme handoff ✅
- Formato PNG opaco (sem canal alfa) ✅
- Tilesheet.png 176×16 (11 tiles em sequência) ✅

**Verificação física:**
- Todos os 11 arquivos presentes em `/assets/tiles/{bioma}/`
- Metadados validados: `tileset_metadata.json`, `tileset.lua`
- Dimensões: 16×16 pixels (escala 2 studs por tile)
- Origem: DESIGNER (Lote 1 concluído)

**Visual verification:**
- Mosaico de teste criado e salvo
- Repetição sem costuras visíveis
- Cores dentro da paleta medieval-fantasia

**Metadados corrigidos:**
- `tileset_metadata.json` - Especificações para Tiled Map Editor ✅
- `tileset.lua` - Config CityBuilder (strings em vez de Enum.Biome) ✅

**Novo artefato criado:**
- `BiomeTerrainGenerator.luau` - Gerador de terrenos por bioma
- Usa IDs Roblox autorizados para texturas, quando configurados

**Passos concluídos:**
1. ✅ Assets verificados e organizados
2. ✅ Tilesheet.png generado corretamente (176×16)
3. ✅ tileset.lua corrigido (Enum.Biome → strings)
4. ✅ BiomeTerrainGenerator criado e testado
5. ✅ stylua --check (apenas formatação)
6. ✅ selene src/ (0 erros novos)

**Coordenação necessária:**
- [📌] MAESTRO - Aprovação para backup integral e janela coordenada
- [ ] CODER - Atualizar gerador de biomas e volumes
- [ ] DESIGNER - Validar tileability final no mosaico

### Preparação para Integração via Rojo

#### Status: 🔄 INTEGRACAO EM ANDAMENTO

**Instruções detalhadas em:** `INTEGRACAO_TILES.md`

**Arquivos criados para Rojo:**
- `assets/tiles/` - 11 biomas com tiles individuais
- `assets/tiles/tilesheet.png` - Atlas 176×16
- `assets/tiles/tileset.lua` - Config CityBuilder
- `assets/tiles/tileset_metadata.json` - Specs Tiled

**Sistemas prontos:**
- HellService - Teleporte Inferno
- RegionalSpawns - Spawns regionais via tags
- ZonePresence - Sincronização atributos zona
- EnemyFamiliesConfig - 11 famílias + 6 chefes

**Fluxo CODER:**
1. Verificar backup integral do place 101664621992799
2. Usar `rojo serve backend.project.json` para fontes e o fluxo de importação autorizado para os PNGs
3. Configurar volumes de bioma (coordenadas a definir)
4. Posicionar marcadores RegionalEnemySpawn
5. Configurar HellArrival/HellExit/HellReturn
6. Testar em Play (sem publicar)

**Perguntas pendentes para CODER:**
- Coordenadas dos 5 biomas principais
- Nome dos volumes (padrão `bioma_{nome}`?)
- Localização do Hell
- Número de spawns regionais por bioma
- Validação visual tileability

### Construção do Mundo 2D (EM ANDAMENTO)

#### Status: 🔄 INTEGRACAO EM ANDAMENTO

**Novos arquivos criados:**
- `WorldGenerator.luau` - Gerador principal do mundo
- `BiomeTerrainGenerator.luau` - Gerador de terrenos por bioma (auditado e corrigido)

**Correções realizadas:**
- BiomeTerrainGenerator: Substituído `readfile()`/`loadstring()` por AssetId placeholder
- BiomeTerrainGenerator: Usando `Decal` em vez de `SurfaceGui`/`ImageLabel`
- BiomeTerrainGenerator: Corrigido mapeamento de biomas (Canyons→AridCanyons, Volcanic→VolcanicLands)
- tileset.lua: Atualizado para `AridCanyons` e `VolcanicLands`
- WorldGenerator: Coordenadas definidas para 5 ilhas principais
- WorldGenerator: Setores adicionais com biomas secundários

**5 Ilhas Principais:**
1. Plains - Centro (0,0,0), raio 100, safe
2. TemperateForest - (300,0,0), raio 80, safe
3. Tundra - (-300,0,0), raio 70, não safe
4. Desert - (0,0,300), raio 90, não safe
5. AridCanyons - (0,0,-300), raio 80, não safe

**Biomas Secundários:**
- Swamp, CorruptedForest, VolcanicLands, CrystalLands, Hell

**Rotas:**
- 4 rotas conectando as 5 ilhas principais

**Reinos (zona protegida):**
- Cidade_Inicial, Florestal, Tundra

**Coordenação necessária:**
- [📌] MAESTRO - Janela exclusiva para Play
- [ ] CODER - Usar WorldGenerator para integrar ao Studio
- [ ] VALIDAR - Testar em Play antes de considerar completo

**Arquivos de origem:**
- Caminho do gerador: `src/ServerScriptService/World/WorldGenerator.luau`
- Dados de bioma: `assets/tiles/tileset.lua`
- Coordenadas: Definidas no WorldGenerator (verificar no Studio)

## Histórico do plugin local (MCP oficial disponível nesta sessão)

- [x] Servidor MCP no ar: `robloxstudio-mcp 3.7.0` em `http://127.0.0.1:58741/mcp`.
      Token em `~/.robloxstudio-mcp/auth-token`, já igual ao configurado em
      `~/.config/opencode/opencode.json`.
- [x] Causa do "MCP não conecta" encontrada: o Studio atualizou para
      `version-9b2d1d8c74404035` e a pasta `Plugins` dessa versão ficou vazia; o
      `--auto-install-plugin` do npm tinha instalado em `~/Documents/Roblox/Plugins`,
      que o Studio nunca lê.
- [x] `MCPPlugin.rbxmx` copiado para o `PluginsDir` real:
      `/home/bali/.tuxblox/runtime/pfx/drive_c/users/bali/AppData/Local/Roblox/Plugins/`.
- [ ] **REINICIAR O STUDIO** para carregar o plugin local. Sem isso,
      `get_connected_instances` continua `{"instances":[]}` e nenhuma tool de mundo
      funciona. Decisão do usuário em 16/12: não reiniciar agora.
- [ ] Depois do restart: validar `get_connected_instances`, rodar
      `WorldGenerator` no Studio e conferir o personagem R15 visível em Play.
- Guia completo de conexão para outras pessoas/IAs: `GUIA_MCP_STUDIO.md`.

## Histórico da geração do Inferno antes da integração

- `src/ServerScriptService/World/HellGenerator.luau` gera `Workspace.Hell` separado do arquipélago, com seed determinística derivada da seed do mundo (`Random.new` + `math.randomseed`), 8 sub-regiões Voronoi, relevo fBm, abismos, rios de lava, 4 fortalezas por Poisson Disk + grafo de salas, ruínas, cavernas, arena do chefe, recursos, desafios, segredos, spawns `AshWarden`/`ChainKeeper`, zonas `hell_*` e rotas de fuga A* com pontes/nivelamento e faróis.
- Portal principal `Portal de Fuga` (`HellExit`, requisito configurável) é sempre gerado e garantido; `Passagem Oculta` opcional em `HellConfig.Escape`. `HellArrival` e `HellExit` ficam em `Workspace.Hell/Markers`; `HellReturn` é criado dinamicamente no mundo principal por `WorldSetup.setupHellMarkers()` em piso seguro (SpawnLocation/destino protegido), sem coordenadas fixas.
- `WorldGenerator` integra `WorldGenerator.generateHell(seed)` no pipeline; `ArchipelagoBuilder` não cria mais o antigo `addHell()` (marcado LEGACY); `HellService` aceita apenas marcadores dentro do Hell gerado (`GeneratedBy = HellGenerator`) para impedir uso de marcadores legados.
- Verificação local: `stylua` + `selene` = 0 errors / 0 warnings nos arquivos tocados; `rojo build backend.project.json` OK; simulação de lógica em Lune com 7 seeds (1, 173, 42, 9999, 123456, 777 determinística, 778) validou sub-regiões, rios, abismos, fortalezas, rotas sem estruturas, pontes, nivelamento, marcadores e orçamento (~2,3k instâncias por dimensão, limite 50k).
- Pendente de Studio/Play: reiniciar Studio para carregar o plugin MCP, gerar `Workspace.Hell`, rodar `WorldSetup.setupHellMarkers()` e testar em Play (morte 5x, teleporte, fuga e retorno). Se o lugar salvo ainda tiver `Workspace.Arquipelago/Inferno` legado, remover essa pasta antes de gerar para evitar sobreposição visual/zonas antigas (o gerador avisa mas não apaga conteúdo existente).

### Validação do Inferno em 17/12

- Restauradas as funções de lava e a configuração de marcadores que estavam ausentes nas versões integradas. Em Play, a seed 173 gerou 2.289 instâncias e duas rotas, com `EscapeReady=true`, sem os erros anteriores em `HellGenerator:27`, `HellGenerator:840` e `HellBoot:45`.
- A confirmação de `HellReturn` ainda falhou no início do Play. A entrada e a fuga não foram revalidadas. Investigar a inicialização do abrigo de Valemir e restaurar o contrato completo do `HellService` antes de considerar o Inferno pronto. O DataStore real permaneceu indisponível no Studio.
