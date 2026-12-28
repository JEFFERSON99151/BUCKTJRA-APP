# BUCKTJRA APP

Plataforma Android de comércio eletrônico com arquitetura Flutter + API FastAPI.

## Estrutura

- `android_app/`: aplicativo Flutter Android.
- `backend_cloud/`: API FastAPI e integrações opcionais.
- `media_pipeline/`: geração reprodutível de assets locais.
- `automation_n8n/`: documentação e fluxos de automação.
- `docs/`: arquitetura, segurança e operação.
- `.github/workflows/`: CI para análise e APK.

## Desenvolvimento

O aplicativo pode ser compilado em `android_app/` com Flutter stable. O backend pode ser executado localmente com Python 3.11+.

## Escopo e segurança

Integrações externas exigem credenciais próprias em secrets/variáveis de ambiente. Nenhuma chave deve ser versionada. Modelos de IA e mídia pesada são opcionais e distribuídos separadamente; não são baixados silenciosamente durante o build do APK.

## Licenças

Cada dependência e componente de terceiros deve manter seus avisos e cumprir sua licença. A lista de repositórios de referência não concede direitos adicionais de redistribuição.
