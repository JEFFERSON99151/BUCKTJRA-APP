# Pipeline de mídia BUCKTJRA

O pipeline gera mídia local e reproduzível para que a vitrine funcione sem depender de imagens remotas durante o uso do aplicativo.

## Imagens

- `output/bucktjra_hero_4k.webp`: banner 3840×2160.
- `output/images/products/*.webp`: dez imagens quadradas em 1400×1400, uma para cada item do catálogo.
- `output/images/products/sources.json`: URLs de origem e estado de cada download.

As imagens são obtidas de URLs diretas de fontes públicas e convertidas para WebP. O script valida a abertura e decodificação antes de salvar. Se uma fonte estiver indisponível, cria uma arte local de contingência com identificação do produto; assim, nenhum asset fica ausente ou quebrado. Antes de publicar comercialmente, confira os direitos de uso e os termos de cada fonte de imagem.

## Áudio

`output/sounds/cart_add_chime.wav` é um arpejo original de três notas, com duração de aproximadamente 0,85 s, frequência de amostragem de 44,1 kHz e cauda curta de reverberação. `cart_add.wav` é mantido como alias de compatibilidade. Os demais sons de interface também são sintetizados localmente.

## Build

O GitHub Actions instala Pillow e NumPy, gera a mídia, copia os arquivos para `android_app/assets/`, valida os dez WebP e os WAV e só então executa o Flutter. Os binários gerados permanecem no runner e no artefato do build; não são adicionados ao Git.

A tela usa `Image.asset` e um `errorBuilder` de segurança. O catálogo e o carrinho não fazem requisições de imagem em tempo de execução.
