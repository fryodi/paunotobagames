# AGENTS.md - instrucoes para agentes

## Idioma
- Fale com o usuario em **portugues do Brasil**.
- Comentarios e strings de jogo tambem em portugues (sem acentos em nomes de
  variaveis/arquivos; acentos sao ok em textos exibidos).

## Contexto
Este diretorio e um espelho dos scripts do lugar Roblox `Local de PEDRODAXxZ:
12122026_1`. O jogo roda no Roblox Studio (via Vinegar, no Linux) e e editado
pelo MCP do Studio.

## Regras
- Preserve o estilo do codigo ao redor: indentacao com tabs, nomes descritivos.
- O servidor e a autoridade de dano, recompensa, progressao e inventario.
  Nunca confie em valores enviados pelo cliente.
- Nao adicione assets de terceiros sem direito de uso; o jogo usa pixel art
  gerada por codigo.
- Nao afirme ter testado algo que nao foi executado no Studio.
- Nao publique o jogo, nao gaste Robux e nao apague conteudo existente sem
  autorizacao.
- Mudancas de mundo (instancias no Workspace) costumam vir do `CityBuilder` ou
  de outros geradores; prefira alterar o gerador e regenerar a mexer em partes
  soltas.
- Configs ajustaveis ficam em `ReplicatedStorage/Shared/*Config.luau`.

## Fluxo de trabalho
1. `git pull --rebase` antes de comecar.
2. Edite os arquivos em `src/`.
3. Aplique no Studio pelo MCP (`Instance.Source = ...`) e teste em Play.
4. Volte o resultado e as correcoes para os arquivos locais.
5. `./sync.sh "mensagem do que mudou"` - o GitHub e a memoria coletiva: nada
   fica so na maquina. Atualize `PENDENCIAS.md` no mesmo commit quando mudar
   algo em aberto.

## Onde cada coisa mora
- Pendencias vivas: `PENDENCIAS.md` (atualizar sempre).
- Guia de conexao/sincronizacao para IAs e pessoas: `PROMPT_GITHUB.md`.

## Onde cada coisa mora
- Combate/inimigos: `src/ServerScriptService/CombatServer.server.luau`,
  `src/ServerScriptService/Combat/EnemyAI.luau`.
- Skill tree: `src/ServerScriptService/SkillService.server.luau`,
  `src/ReplicatedStorage/Shared/SkillTreeConfig.luau`,
  `src/StarterPlayer/StarterPlayerScripts/Client/SkillTreeUI.luau`.
- Cidade: `src/ServerScriptService/World/CityBuilder.luau`.
- Clima/estacoes: `src/ServerScriptService/EnvironmentService.server.luau`,
  `src/StarterPlayer/StarterPlayerScripts/Client/EnvironmentVisuals.luau`.
- Itens/inventario: `src/ServerScriptService/ItemService.server.luau`,
  `src/StarterPlayer/StarterPlayerScripts/Client/InventoryHud.luau`,
  `src/StarterPlayer/StarterPlayerScripts/Client/WorldItems.luau`.
