# Mão que segura o relógio

Base: `generic-hand/left.glb` do pacote npm `@webxr-input-profiles/assets` 1.0.20, licença MIT (Amazon, 2019; texto ao lado). Não foi esculpida: a pose saiu das juntas do próprio modelo. Unhas, braçadeira e pulso são nossos.

1. `npm pack @webxr-input-profiles/assets` e guarde o caminho do `left.glb` em `MAO_GLB`.
2. `python ajusta.py` (precisa de `bpy`, `scipy`) encosta as pontas dos dedos na borda do relógio e grava `pose.json`. `pose.json` também se mexe à mão, em graus.
3. `python exportar.py` grava `mao.json` (não vai para o Git).
4. `godot --headless --script ferramentas/assar_mao.gd` grava `recursos/personagem/mao_relogio.res`.
