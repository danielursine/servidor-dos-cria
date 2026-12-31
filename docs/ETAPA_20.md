# Etapa 20

Uma parte por vez, cada uma com foto, vídeo e APK, na ordem abaixo.

| Parte | O que entra | Situação |
|---|---|---|
| A | Céu: sol e lua com rosto, noite roxa, luz de cogumelo/cristal/fada; mercúrio espelhado; bumerangue na mão; HUD v2; controles do GameSir; barra de vida de boss | 0.11, esperando a palavra do Daniel |
| B | Mão do relógio, nome e fama da forja | |
| C | Mundo aberto conectado, streaming | |
| D | Boss Romântico Sombrio de Vênus | |
| E | Caverna, aranha gigante, conjunto e espada, teia | |
| F | Mel, abelha, fada no jarro, espada Floreio, dificuldade | |

Sol e lua são desenho nosso: da imagem vale a atmosfera, "não personagem/símbolo".

## Parte A, o que mudou
- **Céu:** sol e lua com rosto, noite roxa escura, vila torta na serra; cogumelo, cristal e fada acendem à noite.
- **Mercúrio:** metal espelhado que ondula, faz bolha e reflete o céu, de dia e à noite.
- **Bumerangue:** seguro por um braço, dentro do punho.
- **HUD v2:** um botão de consumível (toque usa, segurar ou arrastar troca); menu, bolsa e hora pequenos à esquerda; relógio da vida à direita, com o brilho do coração igual à vida.
- **Controles:** a tabela nova está no README. Agachar é novo; correndo, vira deslizar.
- **0.11.1, pedido do Daniel:** L3 e R3 agacham, RB trava a mira. Correr saiu do RB: rola no toque do B e, com o B seguro, sai correndo.
- **Chefe:** barra grande no alto, com nome, nível e fases. Serpente e Bananarangue usam a mesma (`placa()` e o grupo "chefe").

### Peso no pior ângulo, com a forja completa, nível Alto
| Lugar | Triângulos 0.10 | 0.11 | Chamadas 0.10 | 0.11 |
|---|---|---|---|---|
| Gaia | 299.530 | 313.165 | 130 | 131 |
| Mercúrio | 253.147 | 261.131 | 179 | 172 |
| Vênus | 295.283 | 309.883 | 132 | 136 |

A HUD inteira custa 24 chamadas de desenho; na 0.10 eram 19. FPS e calor só no S21+.
