# Pendencias (memoria coletiva)

Tudo o que esta em aberto fica aqui. Quem mexer no projeto atualiza esta lista no
MESMO commit da alteracao, via `./sync.sh "..."`.

Status: `aberto` · `fazendo` · `bloqueado` · `feito` (mova para "Concluido" ao terminar).

## Em aberto

| # | Item | Area | Status | Dono |
|---|------|------|--------|------|
| 1 | Importar e validar SFX originais de combate e trilhas de exploração e boss | Audiovisual | bloqueado (upload no Studio) | Codex |
| 2 | Importar e validar o loop original de chuva | Audiovisual | bloqueado (upload no Studio) | Codex |
| 3 | Neve acumulando no chao | Mundo/clima | aberto | - |
| 4 | Progressao permanente (DataStore) de skill points e metaprogredito | Servidor | aberto | - |
| 5 | Balanceamento do boss e curva de dificuldade | Gameplay | aberto | - |
| 6 | Mais variedade de inimigos, salas e eventos roguelike | Gameplay | aberto | - |
| 7 | Teste em celular real e revisao de UI responsiva | QA | aberto | - |
| 8 | Aspecto 3:4 e adaptacao da interface a outras resolucoes | UI | fazendo | opencode |
| 9 | Zoom dedicado ao "pegar a espada" (evento de equipar) | Camera | aberto | - |
| 10 | Reflexo realista na agua (hoje Glass + Reflectance) | Mundo/clima | aberto | - |
| 11 | Rodar `luau-analyze`/testes de sintaxe no CI | QA | aberto | - |
| 15 | Validar a árvore de habilidades com controle físico (D-pad, A, B) | UI / QA | aberto | - |
| 17 | Corrigir o eixo dos cilindros do CityBuilder e aplicar seletivamente às instâncias já geradas | Cidade | aberto | - |
| 18 | Unificar a stamina de guarda com o estado autoritativo do servidor | Combate | aberto | - |
| 22 | Salvar o lugar no Studio e publicar a versao com as mudancas da sessao | Mundo | aberto | - |
| 23 | Validar zonas autoritativas em Play e aplicar ao lugar com cópia recuperável | Servidor / QA | bloqueado (janela compartilhada) | Coder |
| 24 | Registrar volumes da expansão e definir arena externa, spawns regionais e avisos de transição | Mundo / Integração | aberto | - |
| 25 | Definir mortes válidas, persistência e transição recuperável para o Inferno após existir destino e rota de volta | Servidor / Mundo | aberto | - |
| 26 | Validar em Play Hurt/Death com a espada na mao (sheets armadas) | Animacao / QA | aberto | - |

### Expansão do mundo — auditoria e contrato de zonas

- Auditoria MCP em Edit no lugar `101664621992799`, versão `74`. O `Workspace.City` contém os seis grupos persistidos, com 14.229 descendentes nesses grupos. Os centros da muralha estão em X/Z ±165, o spawn existente está na origem do mapa e `StreamingEnabled` está ativo. As sete fontes de servidor conferem com o Git sincronizado `8ef5336` após normalizar quebras de linha e espaços finais. Foram exportadas 88 fontes Luau para recuperação. A cópia integral do lugar e a aplicação no Studio aguardam a janela compartilhada. O gerador atual remove a cidade se `CityBuilder.Build()` for executado de novo, portanto a integração evita chamá-lo.
- O gerador do mundo pode importar `ServerScriptService.World.ZoneService` e chamar `RegisterVolume(id, { Type, CFrame, Size, ZoneId?, Name?, Biome?, Difficulty?, Priority?, AllowPvP? })` no servidor antes de ativar os encontros. `CFrame` e `Size` descrevem uma caixa orientada em três dimensões. `id` identifica um volume até `UnregisterVolume(id)`. Vários volumes podem compartilhar `ZoneId` para descrever a mesma região. Os tipos são `InhabitedKingdom`, `ProtectedVillage`, `Overworld`, `DevastatedKingdom`, `Catacomb`, `BossArena` e `Hell`.
- A proteção inclui a fronteira e prevalece sobre tipos hostis mesmo quando a prioridade deles for maior. Entre volumes de mesma proteção, vence a maior `Priority` e depois o menor identificador de volume em ordem lexicográfica. Sem volume, vale `Overworld`, com PvP desligado. `AllowPvP` é metadado para futura integração. `CanHostileTraverse(origem, destino, folga?)` rejeita trajetos que tocam proteção. A folga opcional descreve as meias-dimensões da entidade no espaço do mundo e é projetada de forma conservadora. O serviço consulta volumes no servidor, independentemente do streaming do cliente. Medir custo antes de registrar muitos volumes.
- A adaptação da cidade persistida usa X/Z de −165 a 165 e Y de −4 a 28, sem alterar geometria. `EnemyAI:Spawn(tipo, posição, arena?)` recebe posição dos pés. Arena de boss requer encontro controlado do servidor com `Center` e `Radius`; fora de arenas, a perseguição se limita à origem do inimigo. A arena legada continua configurada no centro da cidade e com ondas desligadas. Se uma onda for ativada em zona protegida, ela é cancelada sem vitória, recompensa ou respawn próprio da run. O combate existente consulta a proteção nos ataques recebidos, ataques do jogador, investida, área, onda de choque, perseguição, deslocamento e spawn.
- Os 33 cenários executados em Lune usaram as fontes do servidor, tipos geométricos Roblox e substitutos para eventos e instâncias. Cobriram caixas orientadas, precedência, níveis verticais, spawn controlado, alvos e cruzamentos, bloqueios de combate, entrada malformada e cancelamento da onda. Seis verificações da geometria foram executadas em Edit via MCP sobre a cidade aberta, carregando o módulo em memória sem escrever no lugar. Os três arquivos passaram no StyLua e no Selene direcionado. `selene .` apresentou 1 erro legado em `Client/AvatarHider`, 35 avisos e 0 erros de análise sintática. A base sincronizada tinha 2 erros, 37 avisos e 0 erros de análise sintática.
- Faltam validação em Play com jogadores reais, contrato de aviso para a interface e integração de projéteis, efeitos persistentes, invocações e perigos futuros. Antes de expandir ondas e persistência, revisar progressão global por morte de inimigo, recompensa por toque, autoridade de stamina/movimento e a recuperação em caso de desconexão. As regras territoriais usam a posição observada no servidor. A física dos avatares continua com o modelo de rede do jogo atual. A contagem de mortes do Inferno depende de critérios de morte válida, destino, fuga e DataStore validado.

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
