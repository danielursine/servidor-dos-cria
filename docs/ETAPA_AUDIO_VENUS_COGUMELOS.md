# Branch claude/audio-venus-cogumelos
Separada, a partir da 0.21 (`582f970`). Não mexe na branch da forja, na versão do APK, na assinatura nem no formato do save.

## 1. Áudio (primeiro commit)
- `scripts/nucleo/trilha.gd`: escolhe música e fundo pelo lugar, hora e luta; cruza uma com a outra; carrega em segundo plano e solta o que não toca.
- `scripts/nucleo/som.gd`: usa a gravação de `recursos/sons/sfx/NOME_1.ogg` (`_2`, `_3`...) e sorteia sem repetir. Sem arquivo, volta a sintetizar.
- Canais: Música, Ambiente (a rua, que a parede abafa), Dentro e Efeitos, com limite no fim. Opções > Som e jogo: três barras, volume geral e mudo. Mudo também na Pausa e na tecla N.
- Trocar uma música: ponha outro OGG com o mesmo nome em `recursos/sons/musica/`.
- Prova: `testes/filmar.sh som saida.mp4` grava vídeo com som.
- Dois sons que já estavam mudos na 0.21 voltaram: flecha explosiva e acender a lanterna.

### Falta ou é provisório
- As nove músicas são nossas, geradas por código: servem de lugar marcado até chegar trilha gravada.
- O FPS e a memória no S21+ só se medem no aparelho.

## 2. Sombra Romântica (segundo commit)
O Romântico de Vênus já existia na 0.21 (Narciso, no lago). Foi completado, sem criar outro chefe: quem já o venceu mantém o que ganhou.
- Três fases: dança com cortes; ilusões, espinhos, pétalas teleguiadas e perfume; roseira no corpo com o coração petrificado **enraizado no chão** (`coracao_raiz.gd`).
- Ponto fraco: enquanto o coração bate, o corpo sente 40% do golpe. Partido, ele cai por 3,4 s. Outro brota 9 s depois.
- Veneno romântico (`enamorado`): passo 28% mais lento e torto por até 4 s, sem tirar vida, com 5 s de respiro.
- Arena (`arena_romance.gd`): árvores de coração, doces, colunas, cidade grega acesa do outro lado do lago, pétalas e luz rosa e verde.
- Queda: Coração Petrificado; a primeira vez dá a Faca Pétala, depois a faca ou a Floreio. A receita da Floreio libera na bancada.
- Goblin não aparece mais durante luta de chefe.
- Corpo: a mesma base do jogo (Quaternius, CC0). Enfeites da arena são malhas do projeto.
