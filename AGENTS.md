# DIRETRIZES PERMANENTES DE ENGENHARIA — JEFFERSON99151

## 1. ESCALA TOTAL E PROIBIÇÃO DE CORTES
- Nunca resuma código, nunca omita funções e nunca use placeholders como `// TODO` ou implementações vazias.
- Não existe limite de tamanho de arquivo ou quantidade de linhas. Escreva o código completo, detalhado e pronto para produção.
- Sempre que um arquivo Dart ultrapassar 600 linhas, divida-o automaticamente em módulos limpos dentro de `android_app/lib/` (`core/`, `features/`, `widgets/`, `services/`, `models/`), preservando 100% das funcionalidades anteriores.

## 2. LIBERDADE DE EXECUÇÃO E AUTO-CORREÇÃO
- Você tem autorização total para criar pastas, adicionar pacotes reais no `pubspec.yaml`, editar workflows em `.github/workflows/` e expandir scripts Python em `media_pipeline/`.
- Antes de concluir qualquer tarefa, rode obrigatoriamente `dart format .` e `flutter analyze` e corrija todos os erros até o log ficar limpo.

## 3. ASSINATURA OBRIGATÓRIA
- Preserve sempre visível no aplicativo o crédito autoral: **"Desenvolvido por Jefferson Rhuan de Andrade"**.

## 9. Arquitetura BUCKTJRA OVERLORD (3 Pilares Integrados)
- **Pilar 1 — Hot-UI Remota (`live_config.json`):** O app deve sincronizar periodicamente `https://githubusercontent.com` (com cache local) para atualizar cores de destaque, faixas promocionais e anúncios em tempo real sem recompilar APK.
- **Pilar 2 — Console Secreto Overlord & Ponte Termux (`127.0.0.1:8765`):** Tocar 5 vezes no título `BUCKTJRA` na barra superior abre a `OverlordConsolePage`, que conecta via HTTP/WebSocket ao nó local do Termux (`termux_node/termux_bridge.py`), exibe o status do GitHub Actions via API pública do GitHub e permite disparar Issues/comandos para a IA usando um GitHub Token salvo localmente no aparelho.
- **Pilar 3 — Auto-Atualizador In-App (OTA via GitHub Releases):** O app consulta `https://github.com`, compara a versão com a instalada e permite baixar e abrir o instalador do APK diretamente dentro do aplicativo (com permissão `REQUEST_INSTALL_PACKAGES` no AndroidManifest).
