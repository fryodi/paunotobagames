#!/usr/bin/env bash
# Sincroniza o repositorio com o GitHub: puxa o que ha de novo, guarda tudo o que
# mudou e envia. Use sempre depois de terminar uma alteracao:
#
#   ./sync.sh "mensagem do que mudou"
#
# Sem argumento, usa uma mensagem com a data/hora.
set -e
cd "$(dirname "$0")"

branch="$(git rev-parse --abbrev-ref HEAD)"
message="${1:-sync automatico: $(date '+%Y-%m-%d %H:%M')}"

echo "[sync] puxando $branch..."
git pull --rebase --autostash origin "$branch"

git add -A

# Nao commita marcadores de conflito de merge (ex.: <<<<<<< Updated upstream).
if git diff --cached -G'^<<<<<<< ' --name-only | grep -q .; then
	echo "[sync] ERRO: arquivos com marcadores de conflito estao no stage; resolva antes:" >&2
	git diff --cached -G'^<<<<<<< ' --name-only >&2
	exit 1
fi

if git diff --cached --quiet; then
  echo "[sync] nada novo para enviar."
else
  git commit -m "$message"
fi

echo "[sync] enviando para origin/$branch..."
git push origin "$branch"
echo "[sync] pronto."
