# Etapa 4: andamento

Pedido: `PROMPT_16_MUNDO_ABERTO.md`. Cada parte termina com vídeo e APK.

| Parte | O que é | Situação |
|---|---|---|
| A | equipamento preso no corpo, arco, besta, mira, adaga e bumerangue | animação, adaga que volta e bumerangue aprovados na 0.7 |
| A2 | armadura de ferro nova, pose do arco, faca | aprovada na 0.8 |
| B | móveis, baú que guarda, forja que cresce, minério | entregue na 0.9, espera aprovação |
| C | mundo aberto conectado, streaming, gráfico | a fazer |
| D | missões por vila, goblin e cogumelo à noite em todo bioma | a fazer |
| E | Flow do Ferreiro e NPC com IA, desligado por padrão | a fazer |

## A. Como funciona
- **Peças de vestir:** `ferramentas/preparar_equipamento.gd` corta as peças do KayKit (couro, pele e pano; as de ferro não vêm mais daí), molda em volta do corpo do aprendiz e grava em `recursos/equipamento/`. `scripts/visual/equipo.gd` escolhe a família (metal, couro, pele, pano) pelo material e pinta. O corpo e o rosto não mudam; os pontos do corpo debaixo da peça só recuam (`corpo.json`).
- **Braços:** `scripts/visual/bracos_de_arma.gd` corrige os braços por cima da animação para arco, besta e escudo.
- **Mira:** segurar Aparar com arco ou besta. No toque, um toque curto deixa a mira presa e outro solta; arrastar o dedo em cima de Ataque ou Mirar gira a câmera.
- **Voo:** `scripts/combate/projetil.gd` tem três modos: flecha, adaga (ponta para a frente, vai e volta reto) e bumerangue (gira e faz curva; até 5 no ar).
- **Flecha cravada:** `scripts/combate/flecha_cravada.gd`: fica até 28 s, no máximo 14, e volta para a bolsa ao passar perto.
- **Bumerangue:** saiu do baú inicial. O primeiro vem do chefe Bananarangue, com o projeto. Save que já tinha um continua com ele.

Cenários de foto: `eq0`, `caj0`, `voo0`, `mov0`. Filmes: `a1` a `a4`.

### Medidas (Gaia, mesmo ângulo, renderizador de teste, não é o celular)
| Aprendiz | Chamadas | Triângulos |
|---|---|---|
| sem equipamento | 138 | 191.601 |
| conjunto de metal completo | 163 | 209.011 |
| conjunto de pele completo | 163 | 209.079 |
| túnica, capuz, bota e arco | 161 | 204.951 |
| o mesmo com 14 flechas cravadas | 176 | 206.127 |

### O que ficou de fora ou fraco na parte A
- Manopla de cada material existe em arquivo, mas não é vestida: o jogo não tem casa de luva, e a braçadeira de couro do aprendiz continua.
- Túnica usa o corte do capuz: o manto do mago do pacote tinha bolso e botão soltos e foi reprovado.
- Com arco ou besta o escudo vai para as costas.
- FPS e calor no S21+ não medidos.

## A2. Armadura de ferro, arco e faca (0.8)
Pedido: `PROMPT_17_A2_ARMADURA.md`. Só o conjunto de ferro mudou; couro, pele, túnica e Chipre esperam a aprovação.

- **Armadura de ferro:** `ferramentas/forjar_armadura.gd` gera as quatro peças a partir da superfície do corpo do aprendiz. O pano do gibão são os próprios triângulos dele, com os pesos dele; peitoral, ombreira, braçadeira, joelheira, greva e elmo são cascas medidas pelo raio do corpo em cada altura. Rode depois de `preparar_equipamento.tscn`: ele também grava em `corpo.json` os triângulos do corpo que somem debaixo da peça.
- **Peso:** corpo que sobra (5.418) mais armadura (8.571) dá 13.989 triângulos, dentro dos 14 mil. Cabelo, arma e escudo fora da conta.
- **Arco e besta:** `BracosDeArma._postura` põe os pés na linha do alvo, vira o quadril até 40 graus, os ombros até 58, a coluna reta e a cabeça no alvo. Andando, as pernas seguem a animação aprovada.
- **Faca:** `ModeloArma._faca`: ponta, fio claro, chanfro, nervura, guarda curta e cabo oval. Comprimento, largura e torto ainda vêm da forja. O voo da adaga não foi tocado.

Cenários de foto: `fer0` (`so=semesc` tira o escudo), `arc0`, `fac0`. Filmes: `a8`, `b2`, `b3`.

Gaia, mesmo ângulo, renderizador de teste: sem equipamento 138 chamadas e 191.601 triângulos; ferro 163 e 215.907 (na 0.7 eram 163 e 209.011).

### O que ainda falta na A2
- A franja aparece pouco debaixo do elmo; na referência ela cai na testa.
- As abas de couro do quadril só aparecem de lado e de costas.
- FPS e calor no S21+ não medidos.

## B. Móveis, baú, forja e minério (0.9)
- **Escudo:** placa fina com borda chanfrada e leve curva; o conjunto de ferro não mudou.
- **Móveis:** 46 peças dos pacotes Avramania e Medieval Tavern (CC0), assadas em `recursos/moveis/` e postas por `scripts/visual/moveis.gd` (`Moveis.por`).
- **Forja:** `scripts/mundos/forja_casa.gd` monta três tamanhos a partir de `PLANTA`. Quem manda são as melhorias `oficina` e `grande_forja` (`dados/upgrades.json`). Save antigo com 2 melhorias ganha a oficina, com 5 ganha a grande forja.
- **Baú:** `scripts/nucleo/bau.gd` (regra, 24 casas por baú, dentro do save) e `scripts/ui/tela_bau.gd` (tela).
- **Pedra e minério:** `scripts/visual/rocha.gd` gera a forma; `scripts/coleta/no_coleta.gd` faz a fenda crescer e soltar um naco em 1/3 e em 2/3. De longe (20 m) entra uma malha simples, em `scripts/mundos/canteiro.gd`.
- **Noite:** névoa roxa em `ambiente.gd` e `bruma.gdshader`.
- **Humor:** "Olhar" nos móveis da forja, falas em `forja_casa.gd`.

Cenários de foto: `forn0` (so=0,1,2), `bau0`, `min0`, `mvl0`, `alto`, `angulo`. Filmes: `d1` a `d4`.

### Pior ângulo, 0.8 contra 0.9 (oito direções por ponto, todas as melhorias compradas, renderizador de teste, não é o celular)
| Lugar | 0.8 triângulos | 0.9 triângulos | 0.8 chamadas | 0.9 chamadas |
|---|---|---|---|---|
| Gaia, em frente à forja | 289.549 | 321.003 | 130 | 139 |
| Gaia, (-14, 16) | 272.632 | 297.232 | 128 | 133 |
| Gaia, ao lado da forja | 273.876 | 305.858 | 127 | 131 |
| Gaia, caminho da vila | 248.143 | 260.375 | 131 | 132 |
| Mercúrio, pior dos três | 285.604 | 260.534 | 195 | 200 |

Memória de vídeo: Gaia 94,2 para 100,3 MB; Mercúrio 99,5 para 103,7 MB. FPS e calor no S21+ não foram medidos.
