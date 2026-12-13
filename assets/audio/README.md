# Áudio original de Endrew Story

Estes nove arquivos foram sintetizados para o projeto, sem gravações ou amostras de terceiros. Os três arquivos longos foram preparados para reprodução em loop. Todos são Ogg Vorbis, 44,1 kHz.

| Arquivo | Uso | Chaves em `Config.Audio.Original` |
|---|---|---|
| `corte-leve.ogg` | Golpe leve e esquiva | `SwingLight`, `Dodged` |
| `corte-pesado.ogg` | Golpe pesado e investida | `SwingHeavy` |
| `impacto.ogg` | Acerto e dano recebido | `Hit`, `Damaged` |
| `guarda.ogg` | Bloqueio e quebra de guarda | `GuardHit`, `GuardBroken` |
| `parry.ogg` | Deflexão bem-sucedida | `Parried` |
| `onda-boss.ogg` | Mudança de fase e onda do boss | `BossPhase`, `Shockwave` |
| `chuva.ogg` | Fundo contínuo de chuva, 24 s | `Rain` |
| `praca-e-estrada.ogg` | Trilha de exploração, 46,8 s | `Exploration` |
| `guardiao-do-bosque.ogg` | Trilha do boss, 33,1 s | `Boss` |

Importe os arquivos como assets de áudio para o proprietário do jogo e insira os IDs aprovados em `Config.Audio.Original`, no formato `rbxassetid://ID`. A experiência precisa ter permissão para reproduzi-los. O upload de áudio pelo Asset Manager é separado da publicação do lugar.

Em Play, verifique a transição de exploração para boss ao surgir um inimigo vivo com `IsBoss`, o retorno quando ele é derrotado e a entrada e saída do loop ao alternar `Workspace.Weather` entre `Rain` e `Clear`. Use `SoundService.GameAudio` para verificar `IsReady`, `IsPlaying` e volume dos três canais. A trilha de exploração continua até a de boss estar pronta, e o canal anterior para após a transição.
