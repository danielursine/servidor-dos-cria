# Etapa 20

Uma parte por vez, cada uma com foto, vídeo e APK, na ordem abaixo.

| Parte | O que entra | Situação |
|---|---|---|
| A | Céu: sol e lua com rosto, noite roxa, luz de cogumelo/cristal/fada; mercúrio espelhado; bumerangue na mão; HUD v2; controles do GameSir; barra de vida de boss | 0.11, esperando a palavra do Daniel |
| B | Mão do relógio, nome e fama da forja | 0.12, esperando a palavra do Daniel |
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

## Parte B, o que mudou
- **Mão do relógio:** saiu a mão de blocos. Entrou uma mão de licença livre com ossos: palma atrás, quatro dedos sobre o aro, polegar na frente, unhas e braçadeira de couro. A cor da pele é a do aprendiz.
- **Relógio:** a tampa abre e fecha junto com os dedos. Romanos de I a XX; ponteiro grande no coração atual, pequeno (azul) no número da vida, um número por coração de dez. Saíram a hora e o sol/lua.
- **Nome:** escolhido no jogo novo e trocado na pausa ou na bancada. Aparece na placa, no mapa, na pausa, no diário e nos pedidos.
- **Fama:** é da forja (`d.forja.fama`), separada da honra da pessoa (`d.reputacao`). Sobe com peça boa, preço justo e pedido entregue; cai com pedido esquecido e ajudante sem salário. São seis níveis, em `dados/fama.json`.
- **O que a fama muda:** a placa em cada nível, flâmulas, a melhor peça exposta na parede, taças, fregueses de bolsa maior, falas da vila e dos fregueses com o nome.
- **Pronto para mais de uma pessoa, sem multiplayer:** a forja tem número único que não muda com o nome, dono, e os feitos de cada pessoa separados. Todo o jogo a lê por `Fama.atual()`. Save antigo ganha o bloco e a fama que já tinha.

### Peso no pior ângulo, forja completa, nível Alto
| Lugar | Triângulos 0.11 | 0.12 | Chamadas 0.11 | 0.12 |
|---|---|---|---|---|
| Gaia, fama zero | 313.165 | 318.527 | 131 | 135 |
| Gaia, fama máxima | não existia | 319.100 | | 135 |
| Vênus | 309.883 | 303.889 | 136 | 130 |

O sorteio de bichos e plantas faz o número variar entre uma medida e outra. FPS e calor só no S21+.
