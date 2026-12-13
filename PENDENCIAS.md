# Pendencias (memoria coletiva)

Tudo o que esta em aberto fica aqui. Quem mexer no projeto atualiza esta lista no
MESMO commit da alteracao, via `./sync.sh "..."`.

Status: `aberto` · `fazendo` · `bloqueado` · `feito` (mova para "Concluido" ao terminar).

## Em aberto

| # | Item | Area | Status | Dono |
|---|------|------|--------|------|
| 1 | SFX dedicados (impacto, parry, chuva, musica) - hoje se reutilizam IDs existentes | Audiovisual | aberto | - |
| 2 | Som ambiente de chuva | Audiovisual | aberto | - |
| 3 | Neve acumulando no chao | Mundo/clima | aberto | - |
| 4 | Progressao permanente (DataStore) de skill points e metaprogredito | Servidor | aberto | - |
| 5 | Balanceamento do boss e curva de dificuldade | Gameplay | aberto | - |
| 6 | Mais variedade de inimigos, salas e eventos roguelike | Gameplay | aberto | - |
| 7 | Teste em celular real e revisao de UI responsiva | QA | aberto | - |
| 8 | Aspecto 3:4 e adaptacao da interface a outras resolucoes | UI | aberto | - |
| 9 | Zoom dedicado ao "pegar a espada" (evento de equipar) | Camera | aberto | - |
| 10 | Reflexo realista na agua (hoje Glass + Reflectance) | Mundo/clima | aberto | - |
| 11 | Rodar `luau-analyze`/testes de sintaxe no CI | QA | aberto | - |
| 12 | Comparar inventário e conteúdo dos scripts do Roblox Studio com o Git | Integração | bloqueado | - |
| 13 | Corrigir as fases do riposte no cliente e testar em Play | Combate | bloqueado (#12) | - |

### Estado da auditoria e do riposte

- **#12** — Os 33 scripts Luau locais conferem com os caminhos e as classes do manifesto. O MCP já identificou o lugar `101664621992799` em Edit, mas as leituras expiraram. Após reativar o MCP no Studio e testar uma nova ponte Wine, a listagem respondeu sem instâncias. Próximo passo: verificar o indicador de conexão no Studio, confirmar o lugar em Edit e comparar as fontes com o Git.
- **Reteste do #12** — O Codex foi reconfigurado para rodar `cd /d %LOCALAPPDATA%\Roblox && .\mcp.bat` no Wine do Vinegar. O comando passou na inicialização do MCP, mas `list_roblox_studios` retornou que o editor estava inacessível.
- **#13** — Na revisão local, `CombatController:Update` usa `Player.Parry` nas fases do riposte. Essa configuração não define `Windup`, `Active` e `Recover`, o que causa uma comparação com `nil`. Após comparar o script do Studio com o Git, alinhar os tempos do cliente aos do servidor (0,05 s, 0,12 s e 0,20 s). Validar em Play a sequência `Windup → Active → Recover → Idle` e uma única chamada do efeito de impacto. A correção ainda não foi aplicada nem testada no Studio.

## Concluido

- Janelas integradas na parede (geometria real, sem billboard).
- Sprite do personagem nao e mais cortado pelo piso.
- Skill tree com 9 nos, validada no servidor.
- Chuva/neve/estacoes, pocas, ondulacoes e respingos.
- Zoom dinamico de camera no combate.
- Exportacao dos scripts para o repo + git configurado.
