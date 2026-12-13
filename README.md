# Endrew Story

Jogo 2D top-down em pixel art feito no Roblox Studio (Luau), com combate
soulslike, estrutura roguelike, uma cidade medieval/colonial explorável e uma
arvore de habilidades.

Este workspace guarda uma **copia dos scripts** do lugar do Roblox. O jogo em si
(instancias, mundo, GUI, assets) vive no lugar `Local de PEDRODAXxZ: 12122026_1`
(placeId `101664621992799`) e e editado pelo Studio.

## Estrutura

```
src/
  ServerScriptService/      scripts de servidor (autoridade do jogo)
  ReplicatedStorage/        modulos compartilhados (configs, pixel art)
  StarterPlayer/
    StarterPlayerScripts/   scripts do cliente (hud, controles, render)
scripts.manifest.json       mapa caminho no jogo -> arquivo local
default.project.json        mapeamento para uso com Rojo, se instalado
```

Convencao de nomes (compativeis com Rojo):
- `*.server.luau` -> `Script` (roda no servidor)
- `*.client.luau` -> `LocalScript` (roda no cliente)
- `*.luau` -> `ModuleScript`

## Arquitetura em uma olhada

- **Servidor autoritativo**: dano, parry, recompensas, progressao e skill tree
  sao validados em `ServerScriptService` (`CombatServer`, `SkillService`,
  `ItemService`, `StaminaService`, `EnvironmentService`).
- **Cliente so desenha e pede**: `StarterPlayerScripts/ClientMain` liga os
  modulos do cliente; pedidos vao por `RemoteEvent` (`ReplicatedStorage/Combat/Remotes`).
- **Estado do jogador em atributos**: `MaxStamina`, `ParryUntil`, `InvulnUntil`,
  `Blocking`, `SkillPoints`, `Skill_<Id>`, `SkillDamageMul`, etc.
- **Pixel art gerada por codigo** com `EditableImage` (`Shared/Pixel/PixelCanvas`).
  A experiencia precisa de "Allow Mesh / Image APIs" ligado.
- **Escala**: 1 pixel de arte = 1/8 stud; personagem 16x32 px = 2x4 studs.

## Controles

- WASD mover, Shift correr, Espaco rolar
- J / clique esquerdo ataque leve, K / clique direito pesado
- F parry, Q bloquear, E interagir/pegar item
- Tab abre a arvore de habilidades
- Gamepad: analogico, A rolar, R1 leve, R2 pesado, L1 parry, L2 bloqueio, Select skill tree
- Toque: botoes na HUD para celular

## Sincronizacao com o Studio

Este repo e a fonte para revisao/edicao. Para aplicar no jogo, as mudancas sao
enviadas de volta ao lugar pelo MCP do Roblox Studio (executando codigo no
datamodel de Edit). Fluxo sugerido:

1. Editar os arquivos locais.
2. Revisar e testar localmente o que der (por exemplo, checagem de sintaxe).
3. Aplicar no Studio (`Instance.Source = arquivo`).
4. Testar em Play e voltar para o repo com o resultado.

Nunca edite `scripts.manifest.json` a mao: ele e gerado pela exportacao.

## Estado atual

- Cidade medieval densa com 130 casas, muralha, praca e 6 predios essenciais
  com interior acessivel (igreja, prefeitura, taverna, ferraria, boticario, estalagem).
- Combate soulslike: ataques leve/pesado/investida, stamina, rolamento com
  i-frames, parry/riposte, bloqueio, bosses com fases.
- Ondas de inimigos do modo roguelike desligadas por `CombatConfig.WavesEnabled = false`.
- Skill tree com 9 nos, clima/estacoes (chuva, neve, pocas, ondulacoes), zoom
  dinamico de camera e VFX/SFX de combate.
