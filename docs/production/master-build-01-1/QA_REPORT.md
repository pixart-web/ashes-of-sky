# Validação

Mac Apple Silicon, Godot 4.8 estável, alvo GL Compatibility e viewport
configurado a 1280 × 720. Os testes headless não mediram desempenho gráfico.

- Importação: `godot --headless --path <cópia> --editor --import`, saída 0.
- Doze smoke tests com limite de 60 s por processo em dados isolados.
  Onze passaram de início. O integrado encontrou dois problemas durante a
  introdução das regressões de save e menu. Corrigidos o autosave durante
  restauro e a asserção de disponibilidade. A repetição do teste integrado
  terminou com saída 0, incluindo backup, destino inválido e menus.
- Exportação release com template oficial 4.8: saída 0.
- `unzip -tq`, inspeção Mach-O arm64/x86_64, `codesign --verify --deep --strict`
  e verificação SHA-256 concluídas com sucesso.
- `arch -arm64 <executável exportado> --headless --quit-after 3`: saída 0.
  O pedido ao macOS para abrir a janela também devolveu saída 0.

O percurso gráfico completo, a medição de FPS e o restauro após reabrir
a aplicação exportada estão por validar. O teste integrado usa métodos
internos e não substitui a sessão pelo menu New Journey.
