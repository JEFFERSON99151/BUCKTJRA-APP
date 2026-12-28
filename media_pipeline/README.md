# Pipeline de mídia

O CI gera assets originais durante o build:

- `output/bucktjra_hero_4k.webp`: imagem de destaque 3840×2160, copiada para `android_app/assets/images/`.
- `output/sounds/*.wav`: efeitos curtos de interface gerados sem dependências externas, copiados para `android_app/assets/sounds/`.

O Flutter declara ambos os diretórios no `pubspec.yaml`; a tela inicial carrega a imagem com `Image.asset` e os sons são acionados pelos controles de navegação e pesquisa.

Os arquivos são gerados no runner e empacotados no APK, sem versionar binários grandes no Git. Vídeos em loop, texturas adicionais e modelos 3D não são gerados nesta versão: exigem fontes, pipeline de renderização e orçamento de armazenamento/transferência próprios. Não há pacote lossless ou vídeo 4K ficticiamente incluído.

## Memória e permissões Android

A imagem 4K é decodificada com limite de largura para reduzir o consumo de RAM em aparelhos móveis. O app declara apenas a permissão INTERNET nesta etapa; reproduzir áudio de assets locais não exige permissões de microfone ou armazenamento, e câmera só será declarada quando existir uma funcionalidade que a utilize. Multidex é ativado no scaffold Android gerado pelo Flutter. `largeHeap` não é habilitado: ele não corrige vazamentos nem substitui otimização de memória.
