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
