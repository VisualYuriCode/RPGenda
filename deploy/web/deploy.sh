#!/usr/bin/env bash
# Publica o app (Flutter web, modo local) em https://rpgenda.177.7.39.108.sslip.io
#
#   bash deploy/web/deploy.sh
#
# Roda no seu computador (Git Bash no Windows), de qualquer pasta do repositório.
# Manda o código como está na pasta, inclusive o que ainda não foi commitado, e o
# servidor compila e troca o site. Precisa só de git e de acesso SSH ao VPS.
set -euo pipefail

HOST=${RPGENDA_VPS:-root@177.7.39.108}
REMOTE=/root/rpgenda
URL=https://rpgenda.177.7.39.108.sslip.io

cd "$(git -C "$(dirname "$0")" rev-parse --show-toplevel)"

REV=$(git rev-parse --short HEAD)
if [ -n "$(git status --porcelain -- wger-flutter deploy/web)" ]; then
    REV="$REV+alteracoes-locais"
fi
REV="$REV $(date -u +%Y-%m-%dT%H:%MZ)"

echo ">> Enviando o código ($REV) para $HOST"
# Arquivos versionados e os novos ainda não ignorados; builds e caches locais ficam de fora.
git ls-files -z --cached --others --exclude-standard -- wger-flutter deploy/web \
    | tar --null --ignore-failed-read -T - -czf - \
    | ssh "$HOST" "rm -rf $REMOTE/src.new && mkdir -p $REMOTE/src.new && tar -xzf - -C $REMOTE/src.new"

ssh "$HOST" "REMOTE=$REMOTE REV='$REV' bash $REMOTE/src.new/deploy/web/remote-build.sh"

echo ">> Conferindo $URL"
PUBLICADA=$(curl -fsS "$URL/revisao.txt")
if [ "$PUBLICADA" != "$REV" ]; then
    echo "!! O site respondeu com a revisão '$PUBLICADA', esperava '$REV'" >&2
    exit 1
fi
echo ">> Pronto: $URL ($PUBLICADA)"
