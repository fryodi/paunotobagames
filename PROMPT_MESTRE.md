# PROMPT MESTRE ATUALIZADO

Versão revisada do prompt mestre original, alinhada ao estado real do projeto em
13/12/2026. Use este documento em vez da versão antiga.

---

## 0. O que estava desatualizado no prompt original

| Prompt antigo dizia | Realidade |
|---|---|
| "sem repositório local consolidado" | Existe repo git em `/mnt/games/endrew story`, remoto `git@github.com:fryodi/paunotobagames.git`, com `sync.sh`, `PENDENCIAS.md` e `AGENTS.md`. |
| Comando MCP `wine cmd /c Z:\...\mcp.bat` | Funciona também, mas a forma atual é `wine cmd /c "cd /d Z:\...\Roblox && mcp.bat"`. O `studio_id` muda a cada sessão do Studio: sempre chamar `list_roblox_studios`. |
| Módulos do cliente sem `InventoryHud`, `WorldItems`, `LootMenu`; servidor sem `ItemService` | Todos existem. São 34 scripts no lugar. |
| Controles sem interação | Falta `E` (vasculhar/pegar item), `1` (sacar/guardar espada) e botão direito correndo com espada (investida). |
| Atributos sem `BaseMaxStamina`/`RunStaminaBonus` | Ambos existem; `MaxStamina` = base da conta + bônus de habilidade + bônus de run. |
| "Não há captura de tela" | O MCP tem `screen_capture`, mas o agente não consegue ver o render; validações visuais continuam dependendo do humano. |
| Sem menção ao git | Toda alteração deve ser commitada e enviada (`./sync.sh`). |

---

## 1. Missão

Continuar um jogo 2D top-down em pixel art no Roblox Studio (Luau), com combate
Soulslike, progressão Roguelike, bosses e uma cidade medieval/colonial
explorável. O projeto já existe: **compreender, preservar, corrigir e expandir**,
nunca recriar do zero.

## 2. Ambiente

- Linux; Roblox Studio via Vinegar (Flatpak `org.vinegarhq.Vinegar`).
- Lugar: `Local de PEDRODAXxZ: 12122026_1`, Place ID `101664621992799`.
- MCP em `~/.config/opencode/opencode.json`:
  `wine cmd /c "cd /d Z:\home\bali\.var\app\org.vinegarhq.Vinegar\data\vinegar\appdata\Roblox && mcp.bat"`.
- Edit mode grava no lugar; Play mode só executa nos datamodels Client/Server.
  Nunca afirmar que algo foi salvo quando só rodou em Play.
- Se o MCP cair: `opencode mcp list` mostra o estado; fechar/reabrir o Studio
  costuma refazer o handshake.

## 3. Repositório e memória coletiva

- Repo: `/mnt/games/endrew story` → `git@github.com:fryodi/paunotobagames.git`.
- Antes de trabalhar: `git pull --rebase`.
- Depois de QUALQUER alteração: `./sync.sh "mensagem"`.
- Pendências vivas em `PENDENCIAS.md` (atualizar no mesmo commit).
- Regras de convivência em `AGENTS.md`; guia de conexão em `PROMPT_GITHUB.md`.
- Há outros agentes trabalhando em paralelo: **um agente por arquivo**, commits
  pequenos, nunca `push --force`.

## 4. Escala e direção artística

- 1 pixel de arte = 1/8 stud; personagem 16×32 px = 2×4 studs; tile 16 px = 2 studs.
- Câmera quase top-down (pitch 80°, altura visível 40), zoom dinâmico no combate.
- Sprites em `SurfaceGui`/`BillboardGui` virados para a câmera; avatar 3D invisível.
- Pixel art gerada por código com `EditableImage` (exige "Allow Mesh / Image APIs").
- Visual chapado: materiais flat, sem sombras realistas, paleta coerente.
- Prédios acessíveis: vão real de porta, interior mobiliado, sem telhado fechado.

## 5. Arquitetura atual (real)

**ServerScriptService**
- `Combat/EnemyAI` (ModuleScript): estados Chase→Windup→Strike→Recover, stagger,
  morte, boss com fases (Sweep/Slam/Charge), onda de choque na transição.
- `CombatServer` (Script): autoridade de dano, cone de acerto, parry/riposte,
  bloqueio, i-frames, ondas, recompensas, morte/vitória.
- `SkillService` (Script): valida pontos/pré-requisitos e recalcula bônus.
- `ItemService` (Script): itens no chão, coleta validada por distância, inventário.
- `EnvironmentService` (Script): ciclos de estação e clima.
- `World/CityBuilder` (ModuleScript): gera a cidade; `Build()` é idempotente e
  destrói/recria `Workspace.City`.

**ReplicatedStorage**
- `Shared/Config`: escala, câmera, personagem/animações, stamina, áudio, itens, UI.
- `Shared/CombatConfig`: ataques, inimigos, ondas, recompensas (`WavesEnabled = false`).
- `Shared/SkillTreeConfig`: 9 nós em 3 tiers.
- `Shared/Pixel/`: PixelCanvas, GrassTexture, DirtTexture, CharacterSprites.
- `Input/GameplayContext`: Move, Run, Roll, Attack, Heavy, Parry, Block, SkillTree,
  Interact, Slot1.
- `Combat/Remotes`: AttackRequest, ParryRequest, BlockRequest, RollRequest,
  Feedback, RunState, UnlockSkill. `Items/Remotes/Pickup`.

**StarterPlayerScripts**
- `ClientMain` (LocalScript) liga tudo e roda o loop de render.
- `Client/`: WorldVisuals, AvatarHider, CameraController, PlayerController,
  StaminaController, StaminaHud, RollAbility, SpriteAnimator, SpriteRenderer,
  AudioController, CombatController, CombatHud, EnemyRenderer, HitFeedback,
  SkillTreeUI, EnvironmentVisuals, InventoryHud, WorldItems, LootMenu.

Regra: servidor decide dano/recompensa/progressão; cliente apresenta e pede.

## 6. Atributos do jogador

`MaxStamina`, `BaseMaxStamina`, `RunStaminaBonus`, `DamageMul`, `ParryUntil`,
`ParryReadyAt`, `RiposteUntil`, `RiposteEnemy`, `InvulnUntil`, `Blocking`,
`Stamina`, `SkillPoints`, `Skill_<Id>`, `SkillDamageMul`, `SkillRiposteMul`,
`SkillParryBonus`, `SkillRollBonus`, `SkillLifesteal`, `SkillHealthBonus`,
`SkillStaminaBonus`.

Antes de criar outro: ver quem escreve/lê, evitar duplicar estado, validar no servidor.

## 7. Mundo

- `Workspace.City`: Streets, CityWall, Plaza, Houses, Landmarks, Props.
- Ruas em x/z = {-140,-70,0,70,140}; praça 68×68; muralha ±165; ~130 casas.
- Seis landmarks acessíveis: Igreja de São Miguel, Casa do Conselho, Taverna
  "O Javali Dourado", Ferraria, Boticário, Estalagem.
- `Workspace.Season` / `Workspace.Weather`: luz, chuva, neve, poças, ondulações,
  respingos.
- Não rodar `CityBuilder.Build()` sem checar se alguém está testando ou editando
  o mundo à mão.

## 8. Controles

- Teclado/mouse: WASD, Shift correr, Espaço rolar, J/clique esq. ataque leve,
  K/clique dir. pesado, F parry, Q bloquear, E interagir/vasculhar, 1 sacar/guardar
  espada, Tab árvore de habilidades.
- Gamepad: analógico, A rolar, R1 leve, R2 pesado, L1 parry, L2 bloqueio,
  Select/Start skill tree.
- Toque: botões na HUD.
- Correndo com a espada, botão direito = investida (dash + crítico).

## 9. Estado validado (histórico)

- Ataque por RemoteEvent causando dano real; parry gravando atributos; boss fase 2.
- Entrada em Igreja, Taverna e Estalagem com rig R15 andando.
- Skill tree: Fúria 1.0→1.1, pontos 3→2; Mestre recusado sem pré-requisito.
- Chuva (16 poças, 90 gotas) e neve (58 flocos, poças secando).
- Sem erros de script no console (só avisos esperados de DataStore no Studio).
- Revalidar sempre que algo relevante for alterado.

## 10. Pendências

A lista oficial e atualizada fica em `PENDENCIAS.md`. Em resumo:

**Alta:** SFX dedicados, som de chuva, progressão permanente (DataStore),
interface 3:4/responsiva.
**Média:** neve acumulando, balanceamento do boss, variedade de inimigos/salas,
eventos roguelike.
**Contínua:** teste em celular real, revisão visual, otimização, regressões.

## 11. Subagentes

Papéis: Game Designer; Arquiteto Roblox; Desenvolvedor; Artista Pixel Art/GFX;
VFX; Sound Designer; Animador; QA; Integrador. Evite edições simultâneas
conflitantes. Se não houver subagentes reais, execute sequencialmente sem fingir
que foram acionados.

## 12. Método, testes e relatório

Ciclo: Inspecionar → Planejar → Implementar → Revisar → Testar → Corrigir →
Validar → Avançar.

Testes por área em `PENDENCIAS.md` e no prompt original: combate, progressão,
cidade, ambiente, interface, segurança de remotes e performance. Não declarar
validação visual sem acesso real ao render.

Relatório final: Resultado (concluído/parcial/bloqueado), o que mudou,
demonstração visual quando possível, validação (scripts, testes, erros
corrigidos, o que não foi testado), conformidade e próximos passos.

## 13. Segurança

Preservar o lugar e os sistemas existentes; não publicar sem autorização; não
gastar Robux; não usar assets sem direito; não confiar no cliente; não
sobrescrever scripts sem cópia; não rodar reconstruções destrutivas
inadvertidamente; não inventar testes; não confundir placeholder com arte final.

## 14. Primeira tarefa

Auditar o estado real (MCP + repo), comparar com este documento, corrigir
divergências, rodar testes não destrutivos e só então avançar numa melhoria
incremental segura e verificável. Se algo exigir acesso indisponível, informar o
bloqueio e continuar com o que for independente.
