# RPGenda

<p align="center">
  <img src="wger-flutter/assets/rpgenda/logo.png" alt="Logo do RPGenda" width="350">
</p>

Aplicativo de treinos com quests, desenvolvido sobre o Flutter e o backend Django
do Wger. Este repositorio contem o codigo do aplicativo, do backend e da
infraestrutura Docker. Um clone comum inclui tudo, sem submodulos.

## Telas no Figma

[Abrir o design das telas do RPGenda no Figma](https://www.figma.com/design/weylcyY14ApShovzlavwJc?node-id=307-5581)
— página **Telas front-end**, referência visual do aplicativo.

## Ícone temporário

A fonte do ícone é o [favicon.svg](wger-backend/wger/core/static/images/rpgenda/favicon.svg).
Para trocar a arte, substitua esse arquivo por um SVG pixel art quadrado
exportado como retângulos, com fundo sólido no canto superior esquerdo.
Na raiz do projeto, use um ambiente Python com Pillow e execute
`python wger-flutter/tool/update_app_icon.py`. O comando atualiza as variantes
vetoriais e os PNGs do launcher Android, além do PNG de fallback do favicon.

```text
RPGenda/
├── wger-flutter/                     # App e recursos visuais do RPGenda
├── wger-backend/                     # API e aplicacao Django
│   └── docker/                      # Infraestrutura Docker
├── deploy/web/                       # Publicacao do app web de teste
└── docs/                             # Inventario e fluxo de produto
```

## Baixar em outro computador

```bash
git clone https://github.com/VisualYuriCode/RPGenda.git
cd RPGenda
```

A branch de trabalho e `develop`. Se voce tiver um clone antigo:

```bash
git fetch origin
git switch develop
git pull --ff-only origin develop
```

Antes de atualizar um clone antigo com mudancas locais, faca um backup: a
organizacao anterior continha repositorios Git dentro dessas pastas. Para migrar
sem misturar os estados antigos, prefira um clone novo em outra pasta.

## Aplicativo Flutter

Instale o Flutter stable com Dart compativel com `wger-flutter/pubspec.yaml`
(`>=3.10.0 <4.0.0`) e as ferramentas da plataforma de destino. A configuracao
herdada de CI informa Flutter `3.47.5`; confira a disponibilidade e a
compatibilidade no seu ambiente. Use `flutter doctor` para verificar o SDK,
Android SDK e os dispositivos.

Na raiz do repositorio:

```bash
cd wger-flutter
flutter doctor
flutter pub get
flutter gen-l10n
flutter run
```

O modo local esta ativado por padrao: permite usar o fluxo RPGenda sem login ou
servidor. Os dados ficam no dispositivo e nao sao enviados automaticamente ao
backend. Dependencias e arquivos de plataforma gerados sao recriados no novo
computador; o codigo e os assets estao versionados.

Para verificar o modulo:

```bash
flutter test test/features/rpgenda/
```

Para ativar o caminho de autenticacao e sincronizacao herdado do Wger:

```bash
flutter run --dart-define=WGER_LOCAL_MODE=false
```

Configure no app o endereco de um backend acessivel pelo dispositivo. No
emulador Android, `localhost` aponta para o proprio emulador; o computador host
normalmente e acessivel por `10.0.2.2`. A integracao RPGenda com servidor e
PowerSync ainda precisa de validacao funcional; a presenca dos fontes nao
significa que a sincronizacao esteja homologada.

## Site de teste na web

O app em modo local esta publicado em
<https://rpgenda.177.7.39.108.sslip.io> para validar pelo celular. E o mesmo
Flutter, compilado para web: nao ha login nem backend, e os dados ficam no
navegador de cada aparelho (limpar os dados do site apaga tudo).

Para publicar o que esta na pasta, inclusive alteracoes ainda nao commitadas:

```bash
bash deploy/web/deploy.sh
```

Precisa de Git Bash e de acesso SSH ao VPS. O script envia `wger-flutter/` e
`deploy/web/`, o servidor compila (uns 3 minutos) e troca o site so se o build
terminar bem. A revisao no ar fica em `/revisao.txt`. No celular, basta
recarregar a pagina; nao ha service worker guardando versao antiga.

No VPS, tudo fica em `/root/rpgenda`: um nginx pequeno (`rpgenda-web`) entrega
os arquivos e o nginx compartilhado da maquina cuida do HTTPS. O bloco que foi
acrescentado a ele esta em `deploy/web/vps-nginx-block.conf`; o certificado e
renovado pelo certbot que ja roda la.

## Backend Django para desenvolvimento

Instale Python 3.12 ou superior, compativel com as dependencias de
`wger-backend/pyproject.toml`, e Node.js/npm. O Dockerfile de desenvolvimento
herdado utiliza Node.js 22. Os comandos abaixo usam um shell Linux/macOS, SQLite
e as configuracoes locais existentes no backend.

Na raiz do repositorio:

```bash
cd wger-backend
python3 -m venv .venv
source .venv/bin/activate
python -m pip install --upgrade pip
python -m pip install -e .
npm install
npm install --no-save --package-lock=false sass
npm run build:css:sass
mkdir -p db
wger bootstrap --settings-path settings.local_dev --no-process-static
python manage.py createsuperuser --settings=settings.local_dev
python manage.py runserver 0.0.0.0:8000 --settings=settings.local_dev
```

No Windows, ative o ambiente com `.venv\Scripts\Activate.ps1` no PowerShell e
crie a pasta `db` com `New-Item -ItemType Directory -Force db`.

A aplicacao fica em `http://localhost:8000` e a API em
`http://localhost:8000/api/v2/`. O bootstrap carrega os fixtures iniciais; crie
seu proprio usuario com o comando acima. As configuracoes `settings.local_dev`
e as chaves de exemplo herdadas destinam-se ao desenvolvimento. Para
personalizar a estacao, use `settings/local_dev_extra.py`, ignorado pelo Git.

A infraestrutura Docker tambem esta incluida. Para executar as alteracoes do
RPGenda, use um ambiente Docker de desenvolvimento, que compila o backend deste
checkout. O Compose principal usa a imagem publicada pelo Wger por padrao. Consulte
[o guia Docker](wger-backend/docker/README.md) e
[o ambiente Docker de desenvolvimento](wger-backend/docker/dev/README.md).
O arquivo `wger-backend/docker/dev/.env.example` documenta `WGER_CODEPATH`,
que deve apontar para o caminho absoluto de `wger-backend` no novo computador.
Copie exemplos para arquivos locais antes de configurar credenciais proprias.

## Trabalhar com o Git

Execute os comandos a partir da raiz `RPGenda/`. Backend, Flutter e Docker
pertencem ao mesmo repositorio:

```bash
git status
git add .
git diff --cached --stat
git commit -m "Descreva a alteracao"
git push origin develop
```

Nao execute `git init` nessas subpastas. Builds, dependencias, bancos locais,
credenciais e backups ficam fora do versionamento. Dados de treino de um
dispositivo e bancos de desenvolvimento nao sao transferidos por um clone.

## Origem e licencas

O RPGenda e um fork do Wger sob AGPL-3.0 ou posterior. Esta versao inclui
a identidade RPGenda e a retirada da interface de nutricao e galeria em
30/11/2026. O codigo-fonte e os avisos de autoria estao neste repositorio.

As bases sao [wger](https://github.com/wger-project/wger),
[wger Flutter](https://github.com/wger-project/flutter) e
[wger Docker](https://github.com/wger-project/docker). Os arquivos de licenca e
autoria de cada projeto foram preservados nas respectivas pastas. As fontes
visuais do RPGenda tambem mantem os arquivos de licenca fornecidos.

Veja [o inventario](docs/DOCUMENTACAO_APLICACOES_RPGENDA.md) e
[o fluxo de telas](docs/FLUXO_OITO_TELAS.md) para os detalhes das
alteracoes de produto. O inventario de outubro descreve o estado anterior a
unificacao Git de 28/11/2026; os caminhos das telas acompanham a divisao em um
arquivo por tela feita em 30/12/2026.
