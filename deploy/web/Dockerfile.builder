# Imagem que só compila o app para web; o site publicado é servido por um nginx à parte.
# A versão do Flutter acompanha a do CI (wger-flutter/.github/actions/flutter-common/action.yml).
FROM debian:bookworm-slim

ARG FLUTTER_VERSION=3.47.5

RUN apt-get update \
    && apt-get install -y --no-install-recommends ca-certificates curl git unzip xz-utils \
    && rm -rf /var/lib/apt/lists/*

RUN git clone --depth 1 --branch "${FLUTTER_VERSION}" https://github.com/flutter/flutter.git /opt/flutter

ENV PATH=/opt/flutter/bin:/opt/flutter/bin/cache/dart-sdk/bin:$PATH \
    PUB_CACHE=/pub-cache

# O código entra por volume, com dono diferente do usuário do container.
RUN git config --global --add safe.directory '*' \
    && flutter config --no-analytics --enable-web \
    && flutter precache --web

WORKDIR /app
