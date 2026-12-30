# Etapa 3: andamento

Pedido em andamento: `PROMPT_15_ETAPA_3_APROVADA.md`; detalhe de cada item em `PROMPT_14_ETAPA_3.md`. HUD primeiro, depois o resto, com vídeo curto de cada sistema. Parar para aprovação antes do APK.

| Parte | Itens do pedido | Situação |
|---|---|---|
| A. Foto de grupo NPC, mobs, Vênus e armas | base de 2, 4, 6, 9, 12 | **aprovada**: goblin, slime, Vênus; Fofúo B, com A e C raros; javali Fantasy Boar no protótipo privado |
| B. Criativo: opção no novo save, catálogo, spawn, clima e hora | 1, 4 | feito |
| C. NPC reagindo, com memória e dados prontos para IA futura (sem chave no jogo) | 2 | feito, com rostos e corpos novos |
| D. HUD e mapa grande com névoa | 5 | feita; foto pelo cenário `hud` |
| E. Mesa de madeira, arco, besta, pontas de flecha; atalho de arma aprendida | 7, 8 | feito, com dado de 20 lados |
| F. Vênus: cidade, cobre de Chipre, Fofúo, amantes | 9 | feito; cenários `af1` e `af2` |
| G. Bananarangue | 10 | feito; cenário `af3` |
| H. Desvio, sorte e coelho | 11 | feito; cenário `ag1` |
| I. Goblin da noite e mobs neutros | 6, 12 | feito; cenário `ag3` |
| J. Colar vampírico | 13 | feito; cenários `ag2`, `ag4`, `ag5`, `ag6` |
| K. Pássaros e borboletas, desempenho no pior ângulo, entrega | 3 | |

## H. Desvio e sorte
- `scripts/combate/sorte.gd`. O jogador novato desvia sozinho em 4% dos golpes; treinar soma até 10%, roupa leve e colar da sorte somam mais; o teto, com tudo, é 40%. Depois de um desvio há 2,4 s sem outro (bicho: 1,8 s). Golpe que não se apara também não se desvia.
- Bicho: coelho e lebre 38%, goblin 34%, javali 5%; nunca acima de 50%.
- Coelho sempre deixa a pata. Pata + corrente, na mesa de madeira, vira o colar da sorte: +20% de desvio, o bicho desvia 20% menos, +30% na chance de cada queda, 1 chance em 4 de item a mais, 18% de a peça da forja subir uma qualidade.

## I. Goblin da noite
- 15 de vida, bate e recua. Aparece fora da luz em qualquer mundo, no máximo dois, e vai embora de manhã.
- Se mata o jogador, leva de 1 a 4 coisas soltas da bolsa: nunca o que está vestido, a ferramenta de Hefesto ou o que está na vitrine. Fica escondido, marcado no mapa, também depois de salvar e voltar. Morto, devolve tudo.
- Faca do Goblin: a primeira é certa, depois 30%. Cinco cortes curtos; segurando, um bote.
- "Player 20 HP": a conta interna do jogo é 60 desde a etapa 1, e o mostrador já divide por 3. Um golpe do goblin tira perto de 2,7 dos 20.

## J. Colar vampírico
- Circe, bruxa da vila de Gaia, vende o frasco vazio e poções. Matar bicho com frasco vazio na bolsa enche com o que ele tem: sangue de morcego, gosma viva, veneno puro ou néctar de Fofúo.
- Presa + sangue + corrente. Vestiu, não sai (no criativo sai).
- De noite: mais veloz, mais dano, golpe próprio, plana na queda, vê o coração de quem está atrás de parede a 16 m, vira morcego por 14 s.
- De dia: o Sol queima. Sombra de casa, de árvore, neblina, elmo ou capuz seguram. Fogo e sagrado doem mais.
- Sede: 20 minutos; depois sangra até beber de alguém. Criança nunca. Quem é mordido perde 24 de relação, quem vê perde 14.
- Elmo e capuz são peça nova, na cabeça, da mesa de ferro e da mesa de madeira.

## Parte A
Como os modelos ganham o nosso estilo: `recursos/sombreadores/base.gdshader` passa a pintura de origem por uma rampa de três cores nossas, reduz os tons e usa a mesma luz de gravura do resto. A malha e o esqueleto ficam como vieram.
As fotos de aprovação saíram de cenas soltas já removidas: tudo aprovado mora agora no jogo.

Proporção mexida: goblin com cabeça 22% e mãos 25% maiores; javali com cabeça 12% maior e 2 m de comprimento; slime sem pedestal e com 0,95 m.

O que ainda falta nos modelos:
- Aldeões: seguem os atuais, só para comparar. O corpo com cabelo do Quaternius é o estilo já reprovado no player, então não foi reaproveitado. Falta a base CC0 (Kenney Mini Characters).
- Espadas elementais e Nautilia pesam de 4,9 a 21 mil triângulos cada: reduzir para perto de 3 mil antes de ir para a mão.
- Templo, stoa e terraço já viram uma malha só cada. Vênus será medida quando for um mundo de verdade; a cena da prancha está por cima de Gaia e não serve de medida.
