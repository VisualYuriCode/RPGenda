# RPGenda

<p align="center">
  <img src="wger-flutter/assets/rpgenda/logo.png" alt="Logo do RPGenda" width="350">
</p>

O RPGenda é um aplicativo de treinos com quests, desenvolvido em Flutter sobre o
backend Django do Wger. Este repositório reúne o aplicativo, o backend e a
infraestrutura Docker em um único clone.

## Estado atual

- **Início** mostra o dia selecionado. Setas e gestos alternam as placas de dias,
  com Ontem à esquerda e Amanhã à direita. Em Hoje, é possível retomar a sessão
  ativa ou escolher **Novo treino** depois de salvar uma sessão. Na primeira
  abertura, sem quests, **Criar minha quest** abre o editor.
- **Mochila** reúne calendário e histórico. Toque em uma data para filtrar o
  histórico e toque na caixa da data para voltar à lista completa. Toque em
  uma sessão para ver o resumo, os exercícios e as séries registradas.
  A Agenda começa desligada e o
  histórico continua visível. Ao ligar a Agenda, o RPGenda sugere quests pela
  ordem da rotina, considera os dias de descanso configurados e sugere descanso
  após três dias consecutivos de treino. Várias sessões no mesmo dia aparecem
  separadamente no histórico e contam como um único dia para essa regra.
- **Minhas quests** permite montar e editar treinos. No modo local, o catálogo
  oferece 873 exercícios em português empacotados com o app, com busca por nome
  e filtro por grupo muscular. Quests e sessões antigas mantêm as referências
  aos exercícios que já usavam.
- **Treino ativo** permite editar séries, usar **Cabei**, marcar ou desmarcar
  todas as séries pelo check do exercício, excluir uma série após pressioná-la
  por um segundo e confirmar, e trocar as séries pendentes para outro
  exercício. A troca vale para a sessão atual. Os blocos concluídos mostram o
  nome do exercício e podem ser reabertos pelo botão **Cabado**.

O modo local é o padrão. Quests, sessões e preferências da Agenda ficam neste
aparelho. A integração autenticada com o Wger existe no código. A sincronização
de treinos feitos offline e depois conectados ao servidor pelo celular ainda
precisa de validação de ponta a ponta. A Agenda calcula as sugestões no Flutter.

### Contas

O app pede conta na tela de abertura: **Entrar** ou **Criar conta nova**, com
usuário e senha.

- **Site:** o `deploy/web/deploy.sh` compila com `--dart-define=RPGENDA_API=/api`.
  Um build web sem essa definição fica sem login.
- **APK e demais apps instalados:** já saem com login, sem nenhuma definição
  (`flutter build apk` basta), e usam a API publicada, a mesma do site. O
  endereço é `rpgPublishedApiUrl` em
  [account_api.dart](wger-flutter/lib/features/rpgenda/account/account_api.dart);
  se o endereço do site mudar, mude ali e gere APKs novos. Para apontar um build
  para outra API, passe `--dart-define=RPGENDA_API=<endereço completo>`.

- Os dados seguem no aparelho e o app funciona sem rede. A
  [API de contas](rpgenda-api/app.py) guarda a cópia de cada usuário e a mantém
  igual entre os aparelhos em que ele entra. O que foi alterado sem conexão é
  enviado quando a rede volta.
- Ao criar a primeira conta num aparelho que já tinha treinos do tempo sem
  login, eles passam para essa conta.
- **Configurações** mostra a conta, a situação da sincronização e **Sair da
  conta**.
- Não há recuperação de senha por e-mail. No servidor, em `/root/rpgenda`:
  `docker compose exec api python app.py redefinir-senha <usuário>` (ou
  `excluir-usuario <usuário>`).
- O banco é um arquivo SQLite no volume `rpgenda_api-data`, com uma cópia por
  dia da semana em `/data/backups`. Não há backup fora do servidor.
- Testes da API: `pip install -r requirements-dev.txt && pytest`, dentro de
  `rpgenda-api`.

### Personagem, som e animação

- **Personagem:** o retrato no topo da Home e do treino é escolhido pelo usuário.
  Tocar nele (ou **Configurações > Personagem > Trocar**) abre a tela com as oito
  classes (Ladino, Guerreiro, Mago, Arqueira, Clériga, Bárbaro, Necromante e
  Bardo) e as cores da pele, do cabelo e da roupa. A escolha faz parte da conta e
  aparece em todos os aparelhos.
- **Arte:** os heróis são retratos (rosto e ombros) em pixel art escrita como
  texto em [hero_art.dart](wger-flutter/lib/features/rpgenda/hero/hero_art.dart),
  um caractere por pixel, numa grade de 28x28. Todos vestem a capa do personagem
  original do Figma, e cada classe tem rosto e equipamento próprios. O Ladino
  mantém o capuz do original (com pele Goblin e cabelo e roupa Musgo por padrão)
  sobre um rosto na mesma escala dos outros. Para ver todos, em todas as cores,
  sem compilar o app: `node tool/rpgenda_heroes/preview.mjs heroes.png`, dentro
  de `wger-flutter`. Com `FRAMES=1` na frente, o mesmo comando escreve os quadros
  de animação de cada herói.
- **Animação:** o herói respira, pisca e pula a cada série concluída. A cada
  poucos segundos, e quando pula, cada classe faz o seu gesto: o Ladino joga uma
  moeda, o Guerreiro ergue a espada, o chapéu do Mago solta faíscas, uma flecha
  passa pela Arqueira e ela pisca, a Clériga abre os olhos sob uma auréola, o
  Bárbaro grita, almas sobem ao lado do Necromante e saem notas da canção do
  Bardo. Os quadros de cada gesto estão no mesmo `hero_art.dart`. Nos cenários,
  as tochas e fogueiras tremulam e soltam faíscas, e cada lugar tem a sua vida:
  morcegos e estrela cadente na abertura, rato e aranha na taverna, vaga-lumes
  no acampamento, goteira na arena, mariposa na vela do escriba, brasas na
  forja, brilhos no arsenal, engrenagens e vapor na oficina. Os botões afundam
  ao toque. O que se move nos cenários está em
  [ambience.dart](wger-flutter/lib/features/rpgenda/widgets/ambience.dart), nas
  mesmas coordenadas de `tool/rpgenda_backgrounds/scenes.mjs`.
- **Som:** efeitos em estilo 8 bits nos botões, ao trocar de aba, ao concluir uma
  série e ao terminar a quest. Os arquivos ficam em `assets/rpgenda/sfx/` e são
  gerados por `node tool/rpgenda_sfx/gen.mjs assets/rpgenda/sfx`, sem nenhum som
  de terceiros. Eles tocam por cima da música do usuário, sem pausá-la.
- **Configurações > Som e animação** desliga os sons e as animações contínuas
  naquele aparelho. A opção de reduzir movimento do sistema também é respeitada.
- Em teste de tela, inclua `quietPrefs` (de `test/features/rpgenda/quiet.dart`)
  nos overrides: com as animações contínuas ligadas, `pumpAndSettle` não termina.

## Rotas em uso

### Navegação do aplicativo

As quatro abas e os fluxos próprios são destinos internos do Flutter. O
[registro de rotas nomeadas](wger-flutter/lib/main.dart) também mantém entradas
herdadas do Wger para telas auxiliares.

| Entrada | Caminho no aplicativo |
| --- | --- |
| `/` e `/dashboard2` | A entrada padrão abre o RPGenda em modo local ou após autenticação. A rota herdada `/dashboard2` também aponta para o RPGenda. |
| **Início**, **Mochila**, **Minhas quests** e **Configurações** | Abas do RPGenda. A Agenda e seu controle ON/OFF ficam na Mochila. |
| **Criar minha quest**, **Editar quest**, **Aceitar quest** e **Retomar treino** | O editor e o treino ativo abrem por navegação interna. A confirmação da quest abre em diálogo. |
| **Todos os Exercícios** e **Trocar exercício** | Abrem o catálogo do RPGenda. O mesmo catálogo atende à escolha de exercícios no editor da quest. |
| `/exercises` → `/exercise-detail` | O caminho nomeado reaproveitado do Wger abre o catálogo integrado e o detalhe de um exercício. O fluxo local usa o catálogo de **Todos os Exercícios**. |
| `/AboutPage`, `/measurement-categories` e `/trophies` | Telas auxiliares acessadas pelas configurações do RPGenda. Medidas e troféus ficam disponíveis no fluxo conectado. |
| `/workout-plans-list`, `/routine-detail`, `/routine-edit`, `/gym-mode` e `/workout-logs` | Rotas registradas das telas herdadas de rotinas, modo de treino e logs do Wger. O treino das quests usa a tela própria do RPGenda. |

### Backend e API

As rotas abaixo correspondem ao Django, normalmente na porta `8000` em
desenvolvimento. O fluxo local do RPGenda roda sem chamar esses endpoints.

| Rotas | Uso no projeto |
| --- | --- |
| `/{idioma}/`, `/{idioma}/dashboard`, `/{idioma}/routine/` e `/{idioma}/exercise/` | Interface web herdada do Django, com caminhos localizados para a página inicial, o painel, as rotinas e os exercícios. |
| `/api/v2/`, `/api/v2/schema` e `/api/v2/schema/ui` | Índice da API REST, esquema OpenAPI e interface Swagger. |
| `/api/v2/version/`, `/api/v2/min-app-version/` e `/api/v2/min-server-version/` | Identificação do servidor e verificação de compatibilidade no fluxo conectado. |
| `/allauth/app/v1/auth/login`, `/allauth/app/v1/auth/signup`, `/allauth/app/v1/auth/2fa/authenticate` e `/allauth/app/v1/tokens/refresh` | Autenticação herdada do Wger, incluindo cadastro, segundo fator e renovação. O perfil é acessado em `/api/v2/userprofile/`. |
| `/api/v2/routine/`, `/api/v2/day/`, `/api/v2/slot/` e `/api/v2/slot-entry/` | Estrutura de rotinas. Uma quest corresponde a um dia da rotina. Cada exercício na quest tem uma entrada com prescrição própria. |
| `/api/v2/sets-config/`, `/api/v2/repetitions-config/` e `/api/v2/weight-config/` | Séries, repetições e carga da prescrição no fluxo conectado. |
| `/api/v2/routine/{id}/structure/`, `/api/v2/routine/{id}/date-sequence-display/` e `/api/v2/routine/{id}/date-sequence-gym/` | Carregamento da estrutura da rotina e das sequências do Wger. A Agenda local usa o histórico do próprio aparelho. |
| `/api/v2/exerciseinfo/` e `/api/v2/exercisecategory/` | Consulta e classificação do catálogo Wger. As rotas herdadas `/api/v2/exercise/` e `/api/v2/exercise-submission/` também estão registradas no backend. |
| `/api/v2/workoutsession/` e `/api/v2/workoutlog/` | API REST de sessões e séries registradas. O caminho de gravação do RPGenda conectado usa Drift e a fila do PowerSync. |
| `/api/v2/powersync-token`, `/api/v2/powersync-keys` e `/api/v2/upload-powersync-data` | Credencial de sincronização, chaves públicas para o serviço e envio da fila de alterações. |
| `/api/v2/measurement/`, `/api/v2/measurement-category/`, `/api/v2/trophy/` e `/api/v2/user-trophy/` | Recursos auxiliares de medidas e troféus do modo conectado. |

Consulte o [roteamento Django](wger-backend/wger/urls.py) e o
[adaptador do RPGenda](wger-flutter/lib/features/rpgenda/providers/wger_gateway.dart) para
ver as chamadas por fluxo. **Agenda ON/OFF**, **Mochila** e **Novo treino** são
recursos do aplicativo, acessíveis pela navegação descrita acima.

### Organização das telas

O módulo Flutter segue a organização por funcionalidade usada no Wger.
Em `wger-flutter/lib/features/rpgenda/`, cada área mantém suas telas em
`screens/` e seus componentes próprios em `widgets/` quando necessário.

| Área | Pasta |
| --- | --- |
| Início | [`home/screens/`](wger-flutter/lib/features/rpgenda/home/screens/) |
| Mochila e detalhes do treino salvo | [`bag/screens/`](wger-flutter/lib/features/rpgenda/bag/screens/) |
| Quests, edição e prescrição | [`quests/screens/`](wger-flutter/lib/features/rpgenda/quests/screens/) |
| Catálogos local e integrado ao Wger | [`catalogue/screens/`](wger-flutter/lib/features/rpgenda/catalogue/screens/) |
| Treino ativo | [`workout/screens/`](wger-flutter/lib/features/rpgenda/workout/screens/) |
| Configurações | [`settings/screens/`](wger-flutter/lib/features/rpgenda/settings/screens/) |

`rpgenda_app.dart` coordena a abertura e as abas. Os modelos, providers e
widgets compartilhados ficam respectivamente em `models/`, `providers/` e
`widgets/` na raiz do módulo.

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

Para abrir a prévia web local, execute estes comandos dentro de
`wger-flutter/`. O servidor deve continuar ativo enquanto você usa a página.

```bash
flutter build web --no-web-resources-cdn --no-wasm-dry-run
python -m http.server 8766 --bind 127.0.0.1 --directory build/web
```

Acesse `http://127.0.0.1:8766/`. Essa prévia serve o app Flutter. O Django usa
a porta `8000` quando iniciado pelos comandos abaixo.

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

Precisa de Git Bash e de acesso SSH ao VPS. O script envia `wger-flutter/`
(sem as pastas de outras plataformas, testes e documentacao) e `deploy/web/`,
o servidor compila e troca o site so se o build terminar bem. Leva cerca de
1min30 quando algum arquivo Dart mudou e uns 15s quando so mudaram imagens,
fontes ou a configuracao do site. Dois deploys ao mesmo tempo entram em fila.
A revisao no ar fica em `/revisao.txt`. No celular, basta recarregar a pagina;
nao ha service worker guardando versao antiga.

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

O [inventário da implementação](docs/DOCUMENTACAO_APLICACOES_RPGENDA.md) e o
[registro do fluxo e das decisões de produto](docs/FLUXO_OITO_TELAS.md) preservam o
contexto das etapas anteriores. O estado atual está resumido neste README.
