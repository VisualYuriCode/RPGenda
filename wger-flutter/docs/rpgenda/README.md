# RPGenda — revisão das dez telas

Capturas da implementação Flutter em 402 × 900 px, geradas em 27/10/2026 por `test/features/rpgenda/flow_test.dart`. Os dados são criados pelo teste, sem acesso à rede. O teste também verifica o catálogo em 320 × 568 px.

| Tela | Captura |
| --- | --- |
| Abertura | [Abrir](screenshots/01-splash.png) |
| Home no primeiro acesso | [Abrir](screenshots/02-home-empty.png) |
| Minhas quests | [Abrir](screenshots/03-quests.png) |
| Confirmar quest | [Abrir](screenshots/04-confirmation.png) |
| Treino ativo | [Abrir](screenshots/05-active.png) |
| Criar quest | [Abrir](screenshots/06-create-quest.png) |
| Criar exercício | [Abrir](screenshots/07-create-exercise.png) |
| Catálogo | [Abrir](screenshots/08-catalogue.png) |
| Editar quest | [Abrir](screenshots/09-edit-quest.png) |
| Editar exercício | [Abrir](screenshots/10-edit-exercise.png) |

As telas são o fluxo principal do aplicativo. O modo local é o padrão, com quests, exercícios, sessão ativa e histórico persistidos. O APK instalado anteriormente é de outra etapa; estas capturas não são fotos do celular.

Validações: 12 testes do módulo aprovados, bundle Flutter e APK debug ARM64 compilados. APK em `../../build/app/outputs/flutter-apk/app-debug.apk` (aproximadamente 131 MiB), modo local, com assinatura e integridade verificadas. Integração real com backend/PowerSync e instalação desta versão no celular ainda não foram verificadas. Agenda automática, descanso e regras de XP/vidas/recompensas aguardam definição.
