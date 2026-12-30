#!/usr/bin/env bash
# Roda NO SERVIDOR, chamado pelo deploy.sh depois de o código chegar em /root/rpgenda/src.new.
# Compila o app para web num container com limite de CPU e memória (o VPS divide a máquina
# com sites em produção) e só troca o site publicado se o build terminar bem.
set -euo pipefail

REMOTE=${REMOTE:-/root/rpgenda}
FLUTTER_VERSION=${FLUTTER_VERSION:-3.47.5}
REV=${REV:-desconhecida}
BUILDER=rpgenda-flutter-builder:$FLUTTER_VERSION

cd "$REMOTE"

# Aproveita os caches do build anterior e passa a usar o código novo.
if [ -d src.new ]; then
    for cache in .dart_tool build; do
        if [ -d "src/wger-flutter/$cache" ]; then
            mv "src/wger-flutter/$cache" "src.new/wger-flutter/$cache"
        fi
    done
    rm -rf src
    mv src.new src
fi

if ! docker image inspect "$BUILDER" >/dev/null 2>&1; then
    echo ">> Montando a imagem do Flutter $FLUTTER_VERSION (só na primeira vez, demora alguns minutos)"
    docker build -t "$BUILDER" --build-arg "FLUTTER_VERSION=$FLUTTER_VERSION" \
        -f src/deploy/web/Dockerfile.builder src/deploy/web
fi

echo ">> Compilando o app para web (revisão $REV)"
docker run --rm --cpus 2 --memory 6g \
    -v "$REMOTE/src/wger-flutter:/app" \
    -v rpgenda_pub_cache:/pub-cache \
    "$BUILDER" bash -euc '
        flutter pub get
        # Baixa o sqlite3.wasm e o worker que o banco local (PowerSync) usa no navegador.
        dart run powersync:setup_web
        # Sem service worker: o celular sempre busca a versão publicada.
        flutter build web --release --pwa-strategy=none
    '

echo ">> Publicando"
mkdir -p www
rm -rf www/site.new
cp -r src/wger-flutter/build/web www/site.new
printf '%s\n' "$REV" > www/site.new/revisao.txt
chmod -R a+rX www/site.new
if [ -d www/site ]; then
    mv www/site www/site.old
fi
mv www/site.new www/site
rm -rf www/site.old

# cp por cima mantém o mesmo arquivo que o container já tem montado.
cp src/deploy/web/docker-compose.yml docker-compose.yml
cp src/deploy/web/nginx.conf nginx.conf
docker compose up -d
docker compose exec -T web nginx -t
docker compose exec -T web nginx -s reload

echo ">> No ar: revisão $(cat www/site/revisao.txt)"
