# Etapa 20

Uma parte por vez, cada uma com foto, vídeo e APK, na ordem abaixo.

| Parte | O que entra | Situação |
|---|---|---|
| A | Céu: sol e lua com rosto, noite roxa, luz de cogumelo/cristal/fada; mercúrio espelhado; bumerangue na mão; HUD v2; controles do GameSir; barra de vida de boss | 0.11, esperando a palavra do Daniel |
| B | Fio da HUD fora, telhados sólidos, mão do relógio, nome e fama da forja | 0.12: código pronto; falta APK assinado e a palavra do Daniel |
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
- **Controles:** a tabela nova está no README. Agachar (L3) é novo; correndo, vira deslizar.
- **Chefe:** barra grande no alto, com nome, nível e fases. Serpente e Bananarangue usam a mesma (`placa()` e o grupo "chefe").

### Peso no pior ângulo, com a forja completa, nível Alto
| Lugar | Triângulos 0.10 | 0.11 | Chamadas 0.10 | 0.11 |
|---|---|---|---|---|
| Gaia | 299.530 | 313.165 | 130 | 131 |
| Mercúrio | 253.147 | 261.131 | 179 | 172 |
| Vênus | 295.283 | 309.883 | 132 | 136 |

A HUD inteira custa 24 chamadas de desenho; na 0.10 eram 19. FPS e calor só no S21+.

## Parte B (0.12), o que mudou
O pedido está em `docs/PROMPT_21_CONTINUACAO.md`.
- **HUD:** saiu o fio com folhas que ligava os botões, no jogo e no editor de toque.
- **Telhados:** o corpo bate na inclinação pintada (`Obra._agua`, grupo "telhado"). Casas fechadas têm sótão maciço; a forja só tem a casca, porque se vê por dentro. Chaminé também barra. Toldo de pano continua sem colisão.
- **Relógio:** mão pronta e riggada, licença MIT (`ferramentas/mao/LEIAME.md`), com dedos e tampa que abrem e fecham. Mostrador de I a XX, um coração por número; a janela mostra a vida exata e não a hora (manual: "sem horário dentro").
- **Forja:** nome, fama e `id` próprios em `Jogo.d.forja` (`scripts/nucleo/fama_forja.gd`), separados da reputação do ferreiro. Placa com cinco níveis de enfeite; nome na pausa, no mapa, no mural, no diário e na fala de moradores e fregueses. Sem rede. Save antigo abre com metade da reputação como fama, até 39.

- **Controle:** R3 agacha e desliza, RB trava a mira, L3 corre (um clique liga; soltar o analógico desliga). LT continua mirar com arco e aparar. Troca de botão feita na 0.11 é mantida, menos nas que usavam L3, R3 e RB (`Acoes.migrar_mapa`).
- **Armas duplas** (`scripts/combate/duplas.gd`): adaga, espada curta, espada e machado, uma em cada mão, pela soma da carga (tamanho x material). Até 1,4 não atrasa; em 2,9 o ritmo cai para 0,78; acima não deixa. Montante, martelo, lança e arco pedem as duas mãos. Ocupa a mão do escudo. O golpe da esquerda é o mesmo clipe espelhado e usa dano, efeito e desgaste da arma da esquerda.

### Provas
- Controle e duplas: `cenario=gamesir` (só eventos de botão, 10 de 10) e `cenario=duplas`.
- `testes.tscn`: 3.088 verificações, 0 falhas.
- `roteiro.tscn cenario=telhados`: 192 provas de andar, correr, pular e deslizar em todos os formatos de casa e nos três tamanhos de forja, 0 falhas. Outros cenários: `mao`, `placa`, `t1` (filme).
- `camera` e `camera_casas`: nenhuma posição atravessando.

### Peso, `cenario=vila_*`, pior das quatro direções, mesma máquina, sem os modelos de terceiros
| Lugar | Triângulos 0.11 | 0.12 | Chamadas 0.11 | 0.12 |
|---|---|---|---|---|
| Gaia | 279.630 | 272.322 | 201 | 202 |
| Mercúrio | 277.005 | 273.805 | 246 | 221 |
| Vênus | 308.824 | 319.543 | 198 | 205 |

A cena varia um pouco de uma medida para outra (gente e bicho andando). Memória de textura em Gaia: 68,3 para 70,4 MB.
Feito num ambiente sem a chave de assinatura e sem `recursos/modelos/` (fora do Git): o APK sai de onde os dois existem.
