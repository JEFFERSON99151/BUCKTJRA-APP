# BUCKTJRA APP — Mapa Vivo da Arquitetura

## Módulos Dart (`android_app/lib/`)
- `android_app/lib/main.dart`
- `android_app/lib/core/models/product.dart`
- `android_app/lib/core/state/store_controller.dart`
- `android_app/lib/features/account/presentation/account_pages.dart`
- `android_app/lib/features/ai_concierge/presentation/copilot_page.dart`
- `android_app/lib/features/cart/presentation/cart_page.dart`
- `android_app/lib/features/cart/presentation/checkout_page.dart`
- `android_app/lib/features/seller/presentation/seller_page.dart`
- `android_app/lib/features/settings/presentation/settings_page.dart`
- `android_app/lib/features/storefront/data/catalog.dart`
- `android_app/lib/features/storefront/presentation/product_color_showcase.dart`
- `android_app/lib/features/storefront/presentation/product_image.dart`
- `android_app/lib/features/storefront/presentation/storefront_pages.dart`
- `android_app/lib/services/local_orders_service.dart`
- `android_app/lib/services/order_receipt_service.dart`

## Ativos (`android_app/assets/`)
- `android_app/assets/models/.gitkeep`
- `android_app/assets/models/catalog_terms.json`
- `android_app/assets/sounds/.gitkeep`
- `android_app/assets/videos/.gitkeep`
- `android_app/assets/videos/README.txt`


## Infraestrutura V4.1
- `backend/main.py` — FastAPI, estado global, checkout transacional e rastreamento.
- `backend/requirements.txt` — dependências Python do serviço.
- `backend/Dockerfile` — imagem de produção.
- `render.yaml` — serviço web Render e banco PostgreSQL.
- `store_config/live_store_state.json` — snapshot público sem credenciais.
- `android_app/lib/services/store_sync_service.dart` — API, snapshot e cache SQLite.
- `android_app/lib/services/hot_ui_service.dart` — aplicação do estado visual e catálogo remoto.
- `android_app/test/store_sync_test.dart` — testes de estado global, cupom, carrinho, checkout local e AdminPage.
- `.github/workflows/android.yml` — validação e publicação do APK oficial.
