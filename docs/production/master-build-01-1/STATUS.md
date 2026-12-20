# Master Build 01.1 — estado

Base: `a47bbb3`. Branch: `codex/master-build-01-1`. Motor: Godot
`4.8.stable.official.6b1d9928d`. As cinco remoções locais de imagens são
anteriores a este trabalho.

## Concluído neste checkpoint

- Settings regressa ao menu que o abriu; Continue mantém o título se o
  carregamento ou o restauro falhar.
- O save confirma o conteúdo do temporário antes da substituição e valida
  a estrutura de topo e as coordenadas do checkpoint.
- O segundo encontro usa a sua posição própria e a derrota do Sentinel
  aplica o mesmo estado visual em jogo e no restauro.
- Importação e smoke test integrado do Capítulo I passaram numa cópia
  isolada com um diretório de dados de teste próprio.

- Combate espacial, carga de Focus, telegraph temporizado e evasão.
- Validação aninhada de campos utilizados no restauro e recuperação de backup.
- Settings sincronizado, foco inicial, acesso explícito ao diário e remoção
  dos eventos de salto e reset da variante release.
- ZIP universal exportado e arranque headless arm64 verificado no Mac.

## Pendente

- Percurso gráfico completo desde New Journey, revisão da leitura e justiça
  dos encontros e validação de Continue após reinício da aplicação exportada.
- Medições gráficas a várias taxas de frames e cobertura dedicada de
  obstrução, carga, evasão e checkpoints durante combate e exploração.

Próximo comando para validar a compilação, a partir da raiz:

```sh
godot --headless --path game --export-release "macOS Playtest" "../exports/master-build-01-1/Ashes_of_the_Sky_MB01_1_macOS.zip"
```

O smoke test usa métodos de desenvolvimento e não comprova o playthrough.
