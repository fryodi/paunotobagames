# Mini prompt - GitHub como memoria coletiva

Cole isto no Codex (ou em qualquer outra IA) e mande junto para o seu amigo.
Vale para agentes e para pessoas.

---

Voce esta trabalhando no projeto **Endrew Story**, um jogo 2D no Roblox Studio
(Luau). O repositorio oficial e a memoria coletiva da equipe:

```
git@github.com:fryodi/paunotobagames.git
```

Tudo o que for modificado ou ficar pendente deve ir para esse repositorio.

## 1. Conectar (uma vez)

Com SSH (recomendado):

```sh
# se ainda nao tiver chave:
ssh-keygen -t ed25519 -C "seu-nome"
# cadastre a chave publica em https://github.com/settings/keys (Authentication key)
ssh -T git@github.com   # deve responder "Hi <usuario>!"

git clone git@github.com:fryodi/paunotobagames.git "endrew story"
cd "endrew story"
git config user.name "Seu Nome"
git config user.email "seu@email"
```

Alternativa HTTPS (token):

```sh
git clone https://github.com/fryodi/paunotobagames.git "endrew story"
# usuario: seu usuario do GitHub
# senha: um Personal Access Token (escopo repo), nao a senha da conta
```

## 2. Rotina obrigatoria (atualizacao automatica)

- **Antes de comecar qualquer tarefa:** `git pull --rebase`
- **Depois de QUALQUER alteracao:** `./sync.sh "mensagem curta do que mudou"`

O `sync.sh` puxa o remoto, commita tudo o que mudou e envia. Nada de deixar
alteracao so na maquina: se nao foi enviado, nao existe para a equipe.

Se o trabalho for longo, sincronize a cada etapa concluida, nao so no final.

Regras:
- Nunca use `git push --force` nem reescreva historico.
- Um agente por arquivo. Divida por area para evitar conflito.
- Conflito? `git pull --rebase`, resolva, `git rebase --continue` e `./sync.sh`.
- Toda pendencia nova ou alterada vai para `PENDENCIAS.md` no mesmo commit.
- Antes de aplicar no Roblox Studio, puxe o repo (`git pull --rebase`).

## 3. Estrutura

- `src/` - scripts do jogo (ServerScriptService, ReplicatedStorage, StarterPlayer).
- `PENDENCIAS.md` - lista viva do que falta.
- `SYNC.md` - detalhes do fluxo.
- `AGENTS.md` - regras de codigo.

## 4. Definicao de pronto

Uma tarefa so termina quando: codigo editado, `PENDENCIAS.md` atualizado (se
mudou algo) e `./sync.sh` executado com sucesso.
