# Etapa 4: andamento

Pedido: `PROMPT_16_MUNDO_ABERTO.md`. Cada parte termina com vídeo e APK.

| Parte | O que é | Situação |
|---|---|---|
| A | equipamento preso no corpo, arco, besta, mira, adaga e bumerangue | em entrega na 0.7 |
| B | móveis, baú que guarda, forja que cresce, minério | a fazer |
| C | mundo aberto conectado, streaming, gráfico | a fazer |
| D | missões por vila, goblin e cogumelo à noite em todo bioma | a fazer |
| E | Flow do Ferreiro e NPC com IA, desligado por padrão | a fazer |

## A. Como funciona
- **Peças de vestir:** `ferramentas/preparar_equipamento.gd` corta as peças do KayKit, molda em volta do corpo do aprendiz e grava em `recursos/equipamento/`. `scripts/visual/equipo.gd` escolhe a família (metal, couro, pele, pano) pelo material e pinta. O corpo e o rosto não mudam; os pontos do corpo debaixo da peça só recuam (`corpo.json`).
- **Braços:** `scripts/visual/bracos_de_arma.gd` corrige os braços por cima da animação para arco, besta e escudo.
- **Mira:** segurar Aparar com arco ou besta. No toque, um toque curto deixa a mira presa e outro solta; arrastar o dedo em cima de Ataque ou Mirar gira a câmera.
- **Voo:** `scripts/combate/projetil.gd` tem três modos: flecha, adaga (ponta para a frente, vai e volta reto) e bumerangue (gira e faz curva; até 5 no ar).
- **Flecha cravada:** `scripts/combate/flecha_cravada.gd`: fica até 28 s, no máximo 14, e volta para a bolsa ao passar perto.
- **Bumerangue:** saiu do baú inicial. O primeiro vem do chefe Bananarangue, com o projeto. Save que já tinha um continua com ele.

Cenários de foto: `eq0`, `caj0`, `voo0`, `mov0`. Filmes: `a1` a `a4`.
