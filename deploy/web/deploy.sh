#!/usr/bin/env bash
# Publica o app (Flutter web) e a API de contas em https://rpgenda.177.7.39.108.sslip.io
#
#   bash deploy/web/deploy.sh
#
# Roda no seu computador (Git Bash no Windows), de qualquer pasta do repositório.
# Manda o código como está na pasta, inclusive o que ainda não foi commitado, e o
# servidor compila e troca o site. Precisa só de git e de acesso SSH ao VPS.
#
# Quanto demora: cerca de 1min30 quando algum arquivo Dart mudou (é o tempo do
# compilador) e uns 15s quando só mudaram imagens, fontes ou a configuração do site.
set -euo pipefail

HOST=${RPGENDA_VPS:-root@177.7.39.108}
REMOTE=/root/rpgenda
URL=https://rpgenda.177.7.39.108.sslip.io

cd "$(git -C "$(dirname "$0")" rev-parse --show-toplevel)"

REV=$(git rev-parse --short HEAD)
if [ -n "$(git status --porcelain -- wger-flutter deploy/web rpgenda-api)" ]; then
    REV="$REV+alteracoes-locais"
fi
REV="$REV $(date -u +%Y-%m-%dT%H:%MZ)"

# O build web não lê as outras plataformas, os testes nem a documentação, e eles são
# quase metade do envio (só a pasta ios tem 3 MB de ícones e capturas de tela).
FORA_DO_ENVIO=(android ios macos windows linux test test_data test_driver integration_test
    fastlane flatpak docs tool .github)
CAMINHOS=(wger-flutter deploy/web rpgenda-api)
for pasta in "${FORA_DO_ENVIO[@]}"; do
    CAMINHOS+=(":(exclude)wger-flutter/$pasta")
done

# Cada envio chega numa pasta própria; o servidor enfileira os deploys (remote-build.sh).
CHEGADA=$REMOTE/src.new.$(date +%s).$$

echo ">> Enviando o código ($REV) para $HOST"
# Arquivos versionados e os novos ainda não ignorados; builds e caches locais ficam de fora.
# Uma conexão só: o servidor desempacota e já começa a compilar.
git ls-files -z --cached --others --exclude-standard -- "${CAMINHOS[@]}" \
    | tar --null --ignore-failed-read -T - -czf - \
    | ssh "$HOST" "mkdir -p $CHEGADA && tar -xzf - -C $CHEGADA \
        && REMOTE=$REMOTE CHEGADA=$CHEGADA REV='$REV' bash $CHEGADA/deploy/web/remote-build.sh"

echo ">> Conferindo $URL"
PUBLICADA=$(curl -fsS "$URL/revisao.txt")
if [ "$PUBLICADA" != "$REV" ]; then
    echo "!! O site respondeu com a revisão '$PUBLICADA', esperava '$REV'" >&2
    exit 1
fi
echo ">> Pronto em ${SECONDS}s: $URL ($PUBLICADA)"
