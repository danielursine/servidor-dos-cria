---
name: godot-captura
description: Gravar foto e vídeo do jogo em Godot 4 (GDScript) com quadro fixo, por --write-movie e ffmpeg. Use ao preparar as provas de cada etapa.
license: MIT
---

# Captura em Godot

Leia só a seção `Capture` de `references/godot-gdscript.md` (htdt/godogen, commit 07eaa1d, MIT).

Neste projeto valem, acima do texto original:

- O jogo já tem roteiro de captura em `testes/`. Use-o; `--write-movie` serve quando precisar de quadro fixo ou de som em sincronia.
- O renderizador é GL Compatibility. Não troque para Vulkan nem troque a física por causa do guia.
- As cenas existentes não são regeneradas por script.
- Vídeo gravado com quadro fixo não mede FPS. FPS e calor só no S21+.
