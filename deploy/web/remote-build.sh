#!/usr/bin/env bash
# Roda NO SERVIDOR, chamado pelo deploy.sh depois de o código chegar em $CHEGADA.
# Compila o app para web num container com limite de CPU e memória (o VPS divide a máquina
# com sites em produção) e só troca o site publicado se o build terminar bem.
set -euo pipefail

REMOTE=${REMOTE:-/root/rpgenda}
CHEGADA=${CHEGADA:-$REMOTE/src.new}
FLUTTER_VERSION=${FLUTTER_VERSION:-3.47.5}
REV=${REV:-desconhecida}
BUILDER=rpgenda-flutter-builder:$FLUTTER_VERSION

cd "$REMOTE"

# Um deploy por vez: dois builds na mesma pasta estragam o cache e o resultado um do outro.
exec 9> "$REMOTE/.deploy.lock"
if ! flock -n 9; then
    echo ">> Outro deploy está em andamento; este começa quando ele terminar"
    flock 9
fi

# Aproveita os caches do build anterior e passa a usar o código novo.
if [ -d "$CHEGADA" ]; then
    for cache in .dart_tool build; do
        if [ -d "src/wger-flutter/$cache" ]; then
            mv "src/wger-flutter/$cache" "$CHEGADA/wger-flutter/$cache"
        fi
    done
    rm -rf src
    mv "$CHEGADA" src
fi
# Sobras de envios que caíram no meio do caminho.
find "$REMOTE" -maxdepth 1 -name 'src.new*' -mmin +120 -exec rm -rf {} +

# Antes do app: se a API não montar, o site publicado fica como está.
echo ">> Montando a API de contas"
docker build -q -t rpgenda-api:latest src/rpgenda-api

if ! docker image inspect "$BUILDER" >/dev/null 2>&1; then
    echo ">> Montando a imagem do Flutter $FLUTTER_VERSION (só na primeira vez, demora alguns minutos)"
    docker build -t "$BUILDER" --build-arg "FLUTTER_VERSION=$FLUTTER_VERSION" \
        -f src/deploy/web/Dockerfile.builder src/deploy/web
fi

echo ">> Compilando o app para web (revisão $REV)"
INICIO=$SECONDS
docker run --rm --cpus 2 --memory 6g \
    -v "$REMOTE/src/wger-flutter:/app" \
    -v rpgenda_pub_cache:/pub-cache \
    "$BUILDER" bash -euc '
        flutter pub get
        # Baixa o sqlite3.wasm e o worker que o banco local (PowerSync) usa no navegador.
        dart run powersync:setup_web
        # --pwa-strategy=none: sem service worker, o celular sempre busca a versão publicada.
        # --no-wasm-dry-run: por padrão o Flutter compila o app inteiro uma segunda vez, para
        #   Wasm, só para sugerir o uso de --wasm. Isso custava uns 30s por build e rodava
        #   sempre, inclusive quando nenhum arquivo Dart tinha mudado (caso em que o build
        #   reaproveita o resultado anterior e termina em segundos).
        # --no-pub: o pub get já rodou ali em cima.
        # RPGENDA_API liga o login: o app passa a pedir conta e a guardar os dados de cada
        #   usuário na API, que o nginx do site atende em /api.
        flutter build web --release --pwa-strategy=none --no-wasm-dry-run --no-pub \
            --dart-define=RPGENDA_API=/api
    '
echo ">> Build em $((SECONDS - INICIO))s"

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

echo ">> Conferindo a API de contas"
for tentativa in $(seq 30); do
    if docker compose exec -T web wget -qO- http://rpgenda-api:8000/api/health >/dev/null 2>&1; then
        break
    fi
    if [ "$tentativa" = 30 ]; then
        echo "!! A API de contas não respondeu; veja 'docker compose logs api' em $REMOTE" >&2
        exit 1
    fi
    sleep 1
done

echo ">> No ar: revisão $(cat www/site/revisao.txt)"
