# Arte do HUD

`referencia.png` é a imagem RGBA enviada pelo usuário. Os outros PNGs são recortes da própria imagem, com transparência preservada.

O HUD em jogo usa o retrato, o painel de recursos, a caveira do boss, os quatro atalhos, a moldura do inventário, os ícones de habilidades, o aviso e o cabeçalho de morte. Os valores exibidos vêm dos sistemas do jogo. Os painéis de referência adicionais permanecem disponíveis nesta pasta.

`Client/HudRaster` contém os recortes usados em tempo de execução, em RGBA comprimido sem perdas. `HudTheme` monta cada imagem com `EditableImage` e guarda o resultado em cache.
