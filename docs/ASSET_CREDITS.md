# Assets de terceiros: fonte e licença

Regra: só entra no jogo com licença lida no arquivo do pacote ou na página do autor. Pago ou assinatura, só depois de o Daniel aprovar preço, renovação e cancelamento.

| Asset | Autor | Licença | De onde veio | Situação |
|---|---|---|---|---|
| Aprendiz de regata e bermuda (escultura do player) | arquivo do Daniel, feito no Meshy | **a confirmar**: depende do plano do Meshy usado na criação | GLB enviado pelo Daniel; esqueleto, pesos e pintura são nossos | **no jogo**: player oficial |
| Universal Base Characters, Standard (corpo Superhero Male) | Quaternius | CC0 1.0, lida em `QUATERNIUS-LICENSE.txt` | cópia pública em github.com/programasweights/avatar | base escolhida, ainda fora do jogo |
| Universal Animation Library, Standard (43 clipes) | Quaternius | CC0 1.0, lida em `License.txt` | zip enviado pelo Daniel | **no jogo**: 33 clipes das duas bibliotecas, passados para o corpo do aprendiz em `recursos/personagem/movimentos.res` |
| Universal Animation Library 2, Standard (43 clipes, manequim feminino) | Quaternius | CC0 1.0, lida em `License.txt` | zip enviado pelo Daniel | **no jogo**, no mesmo arquivo |
| KayKit Adventurers 1.0 (76 clipes, armas) | Kay Lousberg | CC0 1.0, lida em `LICENSE.txt` | github.com/KayKit-Game-Assets (repositório do autor) | só pose e tempo, fora do jogo |
| Modular Character Outfits - Fantasy, Standard (Peasant masculino: camisa, mangas, cinto, calça, botas) | Quaternius | CC0 1.0, lida em `License_Standard.txt` do pacote | zip enviado pelo Daniel; origem quaternius.itch.io/modular-character-outfits-fantasy | reprovado como player; fora do jogo |
| Universal Base Characters, Standard (cabelos: Buzzed como touca, mechas soltas de Buns) | Quaternius | CC0 1.0, lida em `License_Standard.txt` do pacote | zip enviado pelo Daniel; origem quaternius.itch.io/universal-base-characters | reprovado como player; fora do jogo |
| meshoptimizer (só ferramenta, reduz triângulos) | Arseny Kapoulkine | MIT | npm `meshoptimizer` | não vai no jogo |
| Jersey 15 (fonte de pixel da HUD), The Soft Type Project Authors | npm `@fontsource/jersey-15` | SIL OFL 1.1 | no projeto | no jogo |
| Alegreya e IM Fell English (fontes) | ver arquivos | `recursos/fontes/LICENCA-*.txt` | no projeto | no jogo |

Nado (0.17): clipes `Swim_Idle_Loop` e `Swim_Fwd_Loop` da Universal Animation Library 1 (Quaternius, CC0), convertidos por `ferramentas/personagem/aprendiz/passar.py`.


O que a versão gratuita **não** traz, pela prancha oficial: corpo adolescente (só há o adulto atlético) e os outros 15 cabelos. São da versão paga e ficam de fora.

Download daqui (testado em 29/12/2026): quaternius.com abre, mas o arquivo fica no itch.io, que barra acesso automático. kenney.nl e poly.pizza também recusaram. Não contornar: o Daniel baixa e envia. O zip vem do autor, não de cópia de terceiros.

## Etapa 2
Nada de terceiros entrou. Morcego, oficina, gruta, cogumelos, explosões e sons novos são feitos por código do projeto.

Modelos citados pelo Daniel no pedido 13, todos **fora do jogo** até a licença ser lida:

| Modelo | O que se sabe | Falta |
|---|---|---|
| Elemental Swords | uma busca aponta um modelo de mesmo nome no Sketchfab, listado como CC Atribuição; a página não abriu daqui, então a licença **não está confirmada** | arquivo baixado e confirmação de que é esta a página |
| Astral Slime | nenhuma página encontrada com esse nome | arquivo e página de origem |
| Nautilia Evil Cutter | nenhuma página encontrada com esse nome | arquivo e página de origem |

## Etapa 3 (modelos do pedido 14)
**Nenhum destes arquivos está no repositório**, que é público. Eles ficam em `recursos/modelos/`, pasta fora do Git (`.gitignore`), e o jogo roda sem ela com os modelos feitos por código.

> **Licença pendente.** Decisão do Daniel no pedido 15: o jogo é protótipo privado, então modelo de licença incerta pode ser usado por agora. **Antes de qualquer publicação, APK público ou venda: trocar ou remover** tudo o que estiver marcado PENDENTE abaixo. Para testar o jogo sem nenhum deles, basta esvaziar `recursos/modelos/`.

Como refazer a pasta: descompactar os zips do Daniel numa pasta e rodar `ELENCO=<pasta> godot res://ferramentas/preparar_modelos.tscn` (reduz triângulos, encolhe a pintura para 512 e grava no formato do Godot).

| Modelo | Autor e página | Licença | Situação |
|---|---|---|---|
| Goblin Base HD (4.910 triângulos, Idle, Walk, Run) | Polyfork, polyfork.dev/asset/goblin-base?edition=hd | própria: uso comercial livre, sem crédito; ou CC BY 4.0. Não redistribuir o arquivo | no jogo, aprovado pelo Daniel; arquivo fora do Git |
| Templo, stoa e terraço gregos (7.568 / 7.228 / 4.904) | 1DesignTool, 1designtool.com/3d | uso comercial livre, sem crédito; não revender nem republicar os arquivos. Licença completa ainda não lida | liberado, falta ler a página completa |
| Bestas de 1 e 2 mãos (584 / 792) | Kay Lousberg, KayKit Fantasy Weapons Bits | CC0, pelo texto que veio no zip | liberado; `rogue_texture.png` não veio, pintadas com as nossas texturas |
| Nautilia, The Evil Cutter (16.630) | Sirolalo, sketchfab.com/3d-models/nautilia-the-evil-cutter-84a495be2174490c991937c09909bf16 | CC Atribuição, vista no resultado da busca (a página não abre daqui) | **PENDENTE**: no protótipo privado; crédito obrigatório e página a confirmar |
| Astral Slime (10.234 com pedestal) | Jek (@therealnicolaslaube), sketchfab.com/3d-models/astral-slime-3cdb5a3fd27b4a659bd9bd01713d3a5b | CC Atribuição, vista na busca; o número de triângulos bate com o arquivo | **PENDENTE**: no protótipo privado; crédito obrigatório e página a confirmar |
| Elemental Swords, 7 espadas (77.046 no total) | sketchfab.com/3d-models/elemental-swords-1bcc64c7ee0f48948b80ecd1e72dcdfd, conceito de @kyrin21; autor do modelo a confirmar | CC Atribuição, vista na busca | **PENDENTE**: no protótipo privado, no modo criativo; falta o nome do autor |
| Fantasy Boar (4.584, 7 animações) | não achado | **desconhecida** | **PENDENTE**: no protótipo privado por decisão do Daniel; trocar ou remover antes de publicar |
| Wild Boar, Turok Evolution (860) | parece extraído do jogo comercial | sem direito de uso | **recusado**, não entra nem no criativo |

| Mountain Hare, Pigeon, Sheep (viram lebre 2.975, pomba 2.328, cordeiro 5.540) | Polyfork, polyfork.dev, pelos pacotes npm `pengcut-models-3` e `-4` | CC BY 4.0 | no jogo, recoloridos e com pelo e lã nossos; crédito obrigatório; arquivo fora do Git |
| Yeti (vira o Bananarangue, 7.230) | Quaternius, pelo pacote npm `@netforge/asset-library-files` | CC0 1.0 | no jogo, com cor, orelha, rabo e coroa nossos; este pode ficar no Git (`recursos/modelos/macaco*`) |
| Mushroom King, Wizard (chapéu) e Fox: viram Chapéu Andante (1.662), duendes e Jambo (3.092) e gato da forja (2.548 triângulos) | Quaternius, pelo pacote npm `@netforge/asset-library-files` 0.2.0 | CC0 1.0, pelo NOTICE do pacote (origem poly.pizza/u/Quaternius) | no jogo e no Git, uns 0,7 MB; cor, pinta, orelha, nariz, barba, focinho e olhos nossos, por `ferramentas/preparar_cc0.gd`. Visual espera a palavra do Daniel |

Feitos por código do projeto, sem terceiros: Fofúo, árvore-coração, flor de Vênus, relva rosa.

## Etapa 4 (equipamento, pedido 16)
Os arquivos originais ficam fora do Git. O que está no repositório é a peça já cortada, ajustada ao corpo do aprendiz e recolorida (`recursos/equipamento/*.res`), feita por `ferramentas/preparar_equipamento.tscn`.

| Pacote | Autor e página | Licença | Onde entra |
|---|---|---|---|
| KayKit Adventurers 1.0 (Knight, Barbarian, Rogue, Mage; escudos, cajado, arco, besta, flecha) | Kay Lousberg, github.com/KayKit-Game-Assets/KayKit-Character-Pack-Adventures-1.0 | CC0 1.0 | peitoral, ombreira, greva, elmo e capuz de couro, pele e pano; escudo, cajado, besta, aljava. O conjunto de ferro é próprio desde a 0.8 (`ferramentas/forjar_armadura.gd`) |
| Medieval Free Collection | Avramania | CC0, pelo texto que veio no zip; pede para não republicar o pacote como veio | móveis da forja e da oficina, recoloridos e simplificados em `recursos/moveis/` (o pacote original não está no repositório) |
| Medieval Tavern Kit 1.0 | The Fool's Foundry | CC0, pelo texto que veio no zip | móveis da forja e da oficina, recoloridos e simplificados em `recursos/moveis/` (o pacote original não está no repositório) |
| Food Kit | Kenney | CC0 1.0 | ainda não usado; comida da etapa B |

## Ícone do aplicativo
`recursos/icone/`: arte enviada pelo Daniel em 30/12/2026, só recortada e reduzida. Origem da arte: a confirmar com ele antes de publicar em loja.

## Etapa 20
| Peça | Autor | Licença | Onde |
|---|---|---|---|
| Sol e lua com rosto (`recursos/texturas/ceu/`) | desenho nosso, feito por `ferramentas/pintar_astros.py` | do projeto | céu. As imagens enviadas pelo Daniel serviram só de atmosfera e não estão no repositório |
| Coração, relógio da vida, disco da hora, faísca, agachar, deslizar e moldura de chefe | desenho nosso, `ferramentas/pintar_hud_redonda.py` | do projeto | HUD |
| Agachar, andar agachado e deslizar | Quaternius, Universal Animation Library 1 e 2 | CC0 1.0 | `recursos/personagem/movimentos.res` |
| Mão que segura o relógio (`recursos/personagem/mao_relogio.glb`, 10.833 triângulos, 25 ossos) | MakeHuman, corpo base hm08 com pesos e formas (Data Collection AB, Joel Palmius, Jonas Hauquier); cópia do pacote PyPI `anny` 0.6.2, pasta `data/mpfb2` | CC0 1.0; texto em `docs/licencas/makehuman-CC0.md` | só a mão esquerda, preparada por `ferramentas/preparar_mao.py`: homem jovem, dedos afinados, ossos do jogo e antebraço nu; pintura (`mao_pintura.png`), braçadeira de ferro e pose nossas. Substituiu a generic-hand (MIT), que saiu do jogo |
| PSX FPS Arms Free Hands (`PSX_FPS_Unarmed.glb`), **avaliada, fora do jogo e do repositório** | Fanix Studio | uso pessoal e comercial dentro do jogo; proíbe redistribuir o arquivo, cru ou modificado | só para comparar a mão do relógio: quadrada demais para o estilo. Se um dia entrar, fica em `recursos/modelos/`, fora do Git |
| Relógio de bolso, mostrador, placa da forja, flâmulas, taças | desenho nosso | do projeto | `relogio_bolso.glb` por `ferramentas/relogio_blender.py`, `relogio.gd`, `placa_forja.gd`, `ferramentas/pintar_relogio.py` |

## 0.18
| Peça | Autor | Licença | Onde |
|---|---|---|---|
| Alaúde de Gaia e de Mercúrio (`recursos/sons/alaude_*.ogg`) | melodia e som nossos, corda dedilhada gerada por conta (Karplus-Strong) | do projeto | bardos |
| Móveis das casas e tavernas | os mesmos de `recursos/moveis/`, já creditados acima | CC0 1.0 | `sala.gd` |

## 0.20
- **Nada novo de fora.** Narciso (corpo de `corpo.gd`, base Quaternius CC0 já registrada), floretes, Faca Pétala, roseira, colmeia, favo e fadas são malhas feitas por código neste projeto. A abelha é a da Polyfork (CC BY 4.0), já registrada.

## 0.19
| Peça | Autor | Licença | Onde |
|---|---|---|---|
| Tarantula Base (vira aranha, filhote e Aranha Rainha, recoloridas, com coroa de cristal nossa) | Polyfork, polyfork.dev/asset/tarantula-base | CC BY 4.0, crédito obrigatório; não redistribuir o arquivo | caverna; arquivo fora do Git |
| Honeybee Base (vira abelha, recolorida) | Polyfork, polyfork.dev/asset/honeybee-base | CC BY 4.0, crédito obrigatório; não redistribuir o arquivo | Vênus; arquivo fora do Git |
| Caverna, teias, ovos, lanterna | do projeto | do projeto | `caverna.gd`, `teia.gd`, `ovo.gd` |

## Áudio (branch claude/audio-venus-cogumelos)
Origem arquivo por arquivo em `recursos/sons/origem.json`. Baixados do pacote npm `game-sound-effects` 0.2.6 (repositório ChrisWu132/game-sfx), que reúne os três acervos abaixo em CC0; cortados, somados e nivelados por `ferramentas/preparar_audio.py`.
| Peça | Autor | Licença | Onde |
|---|---|---|---|
| Impact Sounds, Interface Sounds, RPG Audio | Kenney, kenney.nl | CC0 1.0 (texto da licença conferido no pacote dele) | passos, pancadas, metal, porta, moeda, interface |
| 83 gravações do OpenGameArt | autores no OpenGameArt; o nome da página e do arquivo está em `origem.json` | CC0 1.0 segundo o acervo; página de cada um não aberta daqui (site bloqueado neste ambiente) | vento, floresta, grilos, rio, fogueira, conversa, lâmina no ar, flecha, vapor |
| 10 gravações do Freesound | pelo número em `origem.json`, via FSD50K | CC0 1.0 segundo os metadados do FSD50K | gotas, fritura da têmpera, isqueiro, coruja, louça |
| Dez músicas (`recursos/sons/musica/`) | composição do projeto (`ferramentas/compor_amostras.py`), tocada por instrumentos gravados: [VCSL](https://github.com/sgossner/VCSL) (`7f9e4b5`; harpa folk, strumstick no papel do alaúde, saltério, piano de armário, glockenspiel, sinos de mão, sino tubular, kalimba, ocarina, flauta doce, tambor de aro) e [VSCO 2 CE](https://github.com/sgossner/VSCO-2-CE) (`52ceb82`; violino, violinos, cello) | CC0 1.0 nas duas bibliotecas; composição do projeto | as gravações ficam fora do jogo, só a música pronta entra. O som espera o ouvido do Daniel |
