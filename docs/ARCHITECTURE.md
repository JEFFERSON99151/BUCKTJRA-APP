# Arquitetura BUCKTJRA — estado real do repositório

## Estrutura Flutter atual
- `lib/main.dart`: bootstrap do app e tema global.
- `core/models/product.dart`: modelo de produto e variante de cor.
- `core/state/store_controller.dart`: estado atual de carrinho, preferências, pedidos locais e áudio.
- `features/storefront/data/catalog.dart`: catálogo demonstrativo de dez itens.
- `features/storefront/presentation/`: vitrine, detalhes, imagens e showcase de cor.
- `features/cart/`, `features/account/`, `features/seller/`, `features/ai_concierge/` e `features/settings/`: telas separadas por domínio.
- `media_pipeline/`: geração local do banner, fotos WebP e efeitos WAV.

## Funcionalidades implementadas nesta etapa
- Dez produtos de demonstração nos cinco departamentos.
- Cinco variantes de cor nomeadas para cada produto.
- Showcase em tela cheia com perspectiva `Matrix4`, rotação, flutuação, iluminação e colorização.
- Miniatura e nome da variante preservados no carrinho local, inclusive após reabrir o app.
- Imagens locais WebP, com validação e fallback; a aplicação não depende de imagens remotas durante o uso.
- Arpejo de carrinho original de aproximadamente 0,85 s e vibração `mediumImpact`.
- Crédito autoral visível na tela inicial, no menu e nas configurações.

## Limites que permanecem explícitos
- O carrinho, os pedidos e o cadastro Seller ainda são locais; o checkout não confirma pagamento.
- Receita e métricas de vendas reais exigem pedidos pagos registrados por um backend.
- O Copilot atual responde localmente; não é uma integração de IA online.
- Drift/SQLite, Dio, Flutter Secure Storage, Workmanager, FL Chart, pdfrx e Flutter Quill ainda não foram integrados nesta entrega. Não são declarados como ativos só por constarem em uma lista de dependências.
- A sincronização de fundo depende de um endpoint de sincronização autenticado e de um contrato de API implementado no backend.
- As imagens baixadas mantêm a URL de origem em `sources.json`; confirme a licença de cada fonte antes de uso comercial em produção.

## Princípios
1. Não apresentar pedidos de demonstração como vendas pagas.
2. Não incluir chaves ou tokens no aplicativo nem no Git.
3. Validar cada dependência com a versão Flutter/Dart do workflow antes de adotar.
4. Gerar e verificar mídia no CI, sem deixar binários temporários não rastreados no repositório.
5. Só declarar uma integração funcional depois de compilar e testar o fluxo completo.
