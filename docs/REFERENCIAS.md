# Pacote de referências para Claude melhorar o jogo do ferreiro

Use como referência de pose, tempo, impacto, organização e técnica. Não copie personagem, arte, nome ou layout exato de outro jogo. Asset só entra no jogo se licença permitir; registre fonte/licença em ASSET_CREDITS.

## Animação pronta/base
- Mixamo: buscar e baixar, com conta Adobe gratuita, animações Without Skin, FBX, 30 fps, In Place quando andar/correr. Termos: Sword And Shield Attack, Great Sword Attack, Jump Attack, Roll, Dodge, Running, Jump, Landing, Parry/Block, Hit Reaction, Death, Bow Attack, Magic Attack. Adaptar ao corpo chubby, arma na mão e tempo do jogo; não redistribuir arquivo cru.
- Quaternius Universal Animation Library 1 e 2: pacotes CC0 com idle, walk, jog, sprint, jump, roll, sword attacks/combos, block, hit, death. Boa base leve para Godot/GLB.
- SupaVoxel/Mesh2Motion CC0: https://supavoxel.com/animation-library — 160 clips CC0, combate, espada, dodge, roll, jump/land. Conferir licença na página antes de usar.
- AnimStudio: https://github.com/Sheggyb/AnimStudio — ferramenta para juntar Mixamo/Quaternius e exportar GLB, se ajudar no fluxo.

## Tempo de combate tipo Elden Ring, adaptado
- Parry não é instantâneo: tem startup, janela ativa curta e recuperação. Referência de janela comum 100–200 ms, buckler mais generoso. Para celular/GameSir, usar janela um pouco mais generosa no começo e apertar com proficiência.
- Roll cerca de 0,43 s de referência, invencibilidade na maior parte, recuperação que permite atacar/sair. Nosso desvio/dash precisa jogar corpo, rolar e levantar pronto.
- Combo leve encadeia em 0,3–0,5 s; forte carregado tem antecipação longa e impacto pesado; pulo+ataque e dash+ataque são animações próprias.
- Fontes de timing: https://keymap.io/games/elden-ring/ e https://eldenring.wiki.gg/wiki/Parrying

## Asset CC0 para mob, arma, natureza, vila e UI
- KayKit Adventurers/Skeletons/Forest: personagens e inimigos estilizados com animação, CC0, bons para referência/base leve.
- Quaternius Ultimate Monsters: https://quaternius.com/packs/ultimatemonsters.html — monstros animados CC0, referência de silhueta/mob.
- Quaternius Medieval Weapons/Fantasy Props: armas/props medievais CC0, referência de machado/espada/poção/baú.
- Kenney Fantasy Town/Castle, Nature, Skyboxes, Fantasy UI Borders: vila, natureza, céu e UI leves CC0.
- Lista organizada: https://github.com/mohsen-niksirat/horde_survival_3d_godot/blob/HEAD/docs/PHASE3_GRAPHICS.md e https://github.com/tmhsdigital/free-game-dev-assets/blob/HEAD/catalog/3d/README.md
- Regra: preferir GLB, atlas, triângulo baixo, sem CC-NC, registrar crédito/licença mesmo quando CC0.

## Gráfico Godot moderno leve
- Dreamers Shaders Library: https://github.com/luvrksnskye/GodotResources-ShadersLibrary — shaders MIT de céu, água, folhagem, VFX de corte/impacto, tela e UI. Adaptar só peças leves, medir no S21+.
- Nature Shader Kit Godot: https://spiritlandsonline.itch.io/nature-shader-kit-godot — referência de grama com vento, água, céu, clima; pago e pesado em grama/nuvem, não comprar sem Daniel autorizar, usar só como referência de efeito.
- Godot Asset Library: buscar Simple Grass, Simple Wind Shader, sky, water, lens flare, dithering, retro shader. Testar um por vez, medir chamadas/triângulos/memória.
- Técnica obrigatória: paleta por bioma, luz quente + sombra azul/roxo, rim light, sombra de contato, neblina colorida, bloom falso, LOD/culling/instancing/atlas, qualidade adaptativa.

## Como mandar referência de vídeo/print
Para cada referência, Daniel/Muse indica: link ou imagem, segundo inicial-final, o que copiar — pose, tempo, impacto, câmera, efeito, organização — e o que não copiar — personagem, roupa, cenário, nome, arte.
Exemplo: vídeo de parry, copiar startup/janela/recuperação e flash; não copiar escudo/personagem. Print de inventário Zelda/Genshin, copiar limpeza/leitura; adaptar ferreiro/raridade/relógio.

## Checklist antes de entregar
Vídeo curto provando idle, correr, pular/aterrissar, rolar/dash, combo, pulo+ataque, dash+ataque, parry/contra, forte, arma fogo/veneno/slime/mercurio, HUD sem HP fora do relógio, inventário/menus, gráfico dia/entardecer/noite, mob dia/noite, forja sem crash por modelo. Relatório com fonte/licença de asset, desempenho antes/depois e o que só Daniel confirma no S21+.
