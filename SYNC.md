# Como sincronizar (você, seu amigo e as IAs)

O repositorio e a fonte da verdade dos **scripts**. O lugar do Roblox continua
sendo onde o jogo roda; um agente com acesso ao MCP do Studio aplica as mudancas
do repo no lugar e traz de volta o que mudou no Studio.

## Primeiro envio para o remoto

```sh
cd "/mnt/games/endrew story"
git remote add origin <URL_DO_REPO>      # GitHub/GitLab/Bitbucket
git push -u origin main
```

Se preferir SSH: use `git@github.com:usuario/endrew-story.git` e configure a
chave com `ssh-keygen` + `ssh-add`.

## Seu amigo entra

```sh
git clone <URL_DO_REPO> "endrew story"
cd "endrew story"
```

## Rotina de trabalho

```sh
git pull --rebase            # antes de comecar, sempre
# ... edita os arquivos em src/ (Codex, OpenCode, voce) ...
git status                  # confere o que mudou
git add -A
git commit -m "mensagem curta do que mudou"
git push
```

## Regras para varias IAs/pessoas ao mesmo tempo

- **Um agente por arquivo.** Se duas IAs abrirem o mesmo arquivo, o conflito e
  garantido. Dividam por area (ex.: Codex na cidade, OpenCode no combate).
- **Pull antes de editar**, sempre.
- Prefira commits pequenos e frequentes.
- Se quiser isolar experimentos: `git switch -c feature/minha-ideia` e depois
  `git merge` na main.
- Ao aplicar no Studio, **uma pessoa por vez** (o lugar e um so): evita alguem
  sobrescrever o trabalho do outro sem ver.
- Antes de aplicar no Studio, `git pull` no repo tambem.

## O que NAO vai para o git

Assets do jogo (meshes, sons, imagens) e instancias do mundo vivem no lugar do
Roblox, nao no repo. O repo guarda o codigo e as configs; o `CityBuilder` e
outros geradores reconstroem o mundo a partir do codigo.

`scripts.manifest.json` e gerado pela exportacao: nao edite a mao.
