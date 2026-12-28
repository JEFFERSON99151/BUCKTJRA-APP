# Arquitetura inicial

## Componentes
- Android: Flutter, Material 3 e Riverpod.
- API: FastAPI com endpoints versionados.
- Persistência: futura integração Supabase/PostgreSQL.
- IA: adaptador LiteLLM opcional, isolado no backend.
- Mídia: geração local reproduzível; assets grandes fora do Git.

## Decisões
1. O APK não deve carregar modelos GGUF/ONNX gigantes por padrão.
2. Conteúdo 4K é baixado sob demanda ou distribuído como pacote opcional.
3. Segredos ficam em variáveis de ambiente e GitHub/Render secrets.
4. Integrações só são declaradas funcionais após testes reais.
5. Repositórios externos são referências; cada dependência exige auditoria de licença, versão, manutenção e compatibilidade.

## Próximas etapas
Catálogo persistente, autenticação, carrinho, pedidos, checkout com gateway real, painel vendedor, testes e observabilidade.
