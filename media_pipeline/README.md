# Pipeline de mídia BUCKTJRA

O pipeline gera mídia local para a vitrine Flutter, sem depender de imagens remotas durante o uso do aplicativo.

## Fotografias de produtos

- São geradas **240 fotografias reais** obtidas do Wikimedia Commons.
- Destino usado pelo Flutter: `android_app/assets/products/*.webp`.
- Cada arquivo é convertido para WebP em **900×900**, com tamanho superior a 15 KB.
- Manifesto de origem: `android_app/assets/product_photo_sources.json`, com 240 registros, URL HTTPS, título do Wikimedia Commons e caminho do asset.
- O gerador `scripts/generate_assets.py` escreve diretamente no diretório de assets do app e valida as imagens antes de concluir.
- O pipeline não usa imagens sintéticas como substituição silenciosa de fotografias reais.

## Áudio

`media_pipeline/generate_sfx.py` sintetiza nove efeitos sonoros originais em WAV mono, PCM de 16 bits e 44,1 kHz. Por padrão, grava diretamente em `android_app/assets/sounds/`; o workflow passa esse destino explicitamente. Os nomes gerados são `tap.wav`, `menu.wav`, `cart_add.wav`, `cart_add_chime.wav`, `success.wav`, `alert.wav`, `checkout_success.wav`, `color_whoosh.wav` e `ui_tap.wav`.

## Verificação e build

O GitHub Actions instala Pillow e NumPy, gera as 240 fotografias e os nove sons, e executa `python media_pipeline/verify_assets.py`. O verificador confirma quantidade, formato, dimensões, tamanho, manifesto e integridade dos WAVs. Em caso de falha, imprime o caminho exato e a causa antes de retornar código diferente de zero.

Não há dependência de `bucktjra_hero_4k.webp`: a tela inicial Flutter usa o asset `assets/images/logo_bucktjra.png`, e os produtos usam `assets/products/`. Os assets gerados são incluídos no APK pelo `pubspec.yaml`.

Antes de publicar comercialmente, confira os direitos e os termos de uso das fotografias de terceiros.
