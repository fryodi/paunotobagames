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
| 14 | Preservar stamina da conta ao desbloquear habilidades e após respawn | Progressão | aberto | - |
| 15 | Corrigir seleção e confirmação da árvore de habilidades por teclado e controle | UI | aberto | - |
| 16 | Corrigir ondulação quando EditableImage falha e evitar atualizar partículas ocultas | Mundo/clima | aberto | - |

### Estado da auditoria e do riposte

- **#12** — Auditoria em Edit no lugar `101664621992799`: 34 scripts no Studio, 33 no Git. 24 coincidiram em caminho, classe e assinatura da fonte normalizada. Nove versões divergentes e o módulo `LootMenu` foram exportados do Studio e conferidos com suas assinaturas.
- **#13** — A versão exportada de `CombatController` já corrige o uso de tempos de parry no riposte e usa 0,05 s, 0,12 s e 0,20 s. Play no cliente confirmou a sequência de fases, um pedido e uma chamada de impacto.

## Concluido

- #13 — Riposte validado em Play após importar a correção que já estava no Studio.
- Boss — Reproduzido em Play o stagger que prendia a invulnerabilidade. Após a correção, a transição preservou a proteção, disparou uma única onda de choque e voltou a aceitar dano. Investida e slam sem alvo encerraram como erro de mira, sem exceção. O servidor também deixou de conceder roubo de vida ou sinalizar acerto quando o inimigo rejeita o dano.
- Respawn — Com as ondas desativadas, matar o personagem em Play gerou um único novo personagem. Cidade, personagem, remotes e estados de clima carregaram. A API de DataStore estava desligada no Studio e o fallback da stamina foi exercitado.

- #12 — Comparação e exportação das divergências entre Studio e Git.

- Janelas integradas na parede (geometria real, sem billboard).
- Sprite do personagem nao e mais cortado pelo piso.
- Skill tree com 9 nos, validada no servidor.
- Chuva/neve/estacoes, pocas, ondulacoes e respingos.
- Zoom dinamico de camera no combate.
- Exportacao dos scripts para o repo + git configurado.
