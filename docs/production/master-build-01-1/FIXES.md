# Correções da Master Build 01.1

| Problema | Correção | Verificação |
| --- | --- | --- |
| Pulse e Focus acertavam sem prova espacial | Validação de cone, distância e obstrução; carga mínima de Focus | Smoke test cobre alcance; restantes condições requerem regressão dedicada |
| Ataques inimigos dependiam de janelas por frame | Temporizador por delta, aviso, zona de impacto e evasão | Requer percurso gráfico e medição a diferentes taxas de frames |
| Segundo Skimmer continuava no primeiro local | Cada encontro repõe localização e estado | Smoke test integrado |
| Sentinel derrotado reaparecia noutra altura | Estado visual comum à derrota e ao restauro | Smoke test integrado |
| Substituição apagava primeiro o save | Temporário verificado, backup validado e recuperação | Smoke test com save corrompido e destino inválido |
| Continue saía do título antes do restauro | Mantém pausa e mostra erro em caso de falha | Smoke test integrado |
| Settings regressava sempre à pausa | Regresso baseado na origem; controlos sincronizados | Smoke test de ambos os menus |
| Atalhos de desenvolvimento ativos | A variante exportada de release remove os eventos de salto e reset | Verificar na aplicação exportada |
