# Etapa 20

Uma parte por vez, cada uma com foto, vídeo e APK, na ordem abaixo.

| Parte | O que entra | Situação |
|---|---|---|
| A | Céu: sol e lua com rosto, noite roxa, luz de cogumelo/cristal/fada; mercúrio espelhado; bumerangue na mão; HUD v2; controles do GameSir; barra de vida de boss | 0.11, esperando a palavra do Daniel |
| B | Mão do relógio, nome e fama da forja | 0.12: relógio e mão reprovados, refazer; correções em `PROMPT_23_CORRECAO_0121.md` |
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

## 0.12.1, mensagem 1 do pedido 23: ramos juntos e controles
O ramo `claude/ferramentas-0.12` entrou inteiro no histórico. Onde os dois fizeram a mesma coisa (nome e fama, placa, mão do relógio), ficou a versão que o Daniel já tinha no APK 0.12; a outra está no ramo.
- **Veio do ramo:** telhados sólidos (`Obra._agua`, grupo "telhado"; casa fechada tem sótão maciço, a forja só a casca, chaminé barra), HUD sem o fio entre os botões, armas duplas (`scripts/combate/duplas.gd`), skills de Blender e `godot-captura`.
- **Armas duplas:** adaga, espada curta, espada e machado, pela soma da carga (tamanho x material). Até 1,4 não atrasa; em 2,9 o ritmo cai para 0,78; acima não deixa. Montante, martelo, lança e arco pedem as duas mãos. Ocupa a mão do escudo.
- **Controle:** RT ataca, LT mira ou apara, RB trava, R3 agacha e desliza, L3 alterna correr (soltar o analógico desliga), B só rola, A pula. Troca antiga que usava L3, R3 ou RB volta ao padrão (`Acoes.migrar_mapa`).
- **Provas:** `cenario=gamesir` (só eventos de botão), `duplas`, `telhados` (192 provas; `so=gaia,par`, `so=gaia,impar`, `so=mercurio` dividem). No GameSir de verdade, só o Daniel confirma.
- **Links de outros motores:** o ramo desligou os atalhos de Unity, Unreal e three.js em `.claude/skills`; as skills continuam em `.agents/skills`.

## 0.12.1, mensagens 2, 3 e 4 do pedido 23: mão, relógio e noite
**Defeitos achados na versão reprovada:** dedos encobertos pela caixa, só com a ponta gorda à vista; polegar reto por cima do aro; unha enfiada na carne; corrente de anéis de seis lados soltos no ar; tampa do tamanho do relógio aberta de frente para o olho; relógio facetado; bigorna chapada no miolo; ouro e pele pintados de rosa pela luz roxa da noite.
- **Mão:** a mesma base MIT, agora alisada e com unhas pousadas na pele. `ferramentas/pose_da_mao.py` resolve a pose: ponta de cada dedo no aro, polegar na lateral.
- **Relógio, corrente e braçadeira:** modelados no Blender por `ferramentas/relogio_blender.py`. Elo oval encadeado que cai pelo peso; tampa com dobradiça embaixo, quase de perfil quando aberta, martelo gravado por fora. Sem bigorna.
- **Mostrador:** I a XX, corações sobre louça clara, ponteiro preto curto no coração, azul comprido no número.
- **Luz:** `relogio.gdshader` tem luz própria; do mundo só vem o quanto é dia. A lâmpada extra da noite saiu.
- **Movimento:** ao soltar, a tampa fecha e só depois a mão desce. Pancada larga na hora.
- **Tamanho:** 16% menor na tela.
- **Peso com ele aberto:** 13.120 triângulos e 20 chamadas a mais; guardado, nada. FPS e calor só no S21+.
- **Provas:** `cenario=mao20` (fotos), filmes `g1` e `g3`, `peso_relogio`, `testes/prova_relogio.tscn` (só o relógio, 4 s), teste `relogio`.

## 0.12.1, pedido 24: mão do relógio sobre outra base (espera a palavra do Daniel; sem APK)
**Defeitos da mão reprovada:** ponta cilíndrica de fim redondo, sem nó nem três segmentos visíveis; todos os dedos da mesma grossura; unha desenhada por cima e virada para o lado; polegar em tubo reto, sem pinça; palma longe da caixa; e as pontas pousavam na tampa, que passava por dentro delas ao abrir.
- **Base trocada:** mão esquerda do corpo do MakeHuman (CC0), que já tem nós, três falanges, comprimentos diferentes e unha modelada. `ferramentas/preparar_mao.py /pasta/mpfb2 saida.glb` separa a mão, rejuvenesce, afina o dedo até a ponta e põe os ossos do jogo. A generic-hand (MIT) saiu do jogo e dos créditos.
- **Pega:** `ferramentas/pose_da_mao.py` mede na pele. A palma encosta atrás, os dedos passam por trás e só a ponta volta sobre o aro, o polegar faz a pinça do outro lado.
- **Movimento:** três poses, fechada, solta e aberta. Os dedos largam o aro, a tampa passa, eles voltam a segurar; ao fechar, o contrário.
- **Relógio:** conjunto 14% menor na tela, tampa de perfil (81°), corrente pelo vão do polegar e por trás da mão, braçadeira nas medidas do pulso novo. Mostrador igual.
- **Peso com ele aberto:** 11.517 triângulos e 20 chamadas a mais (antes 13.120 e 20). FPS e calor só no S21+.
- **Provas:** `cenario=mao20` (agora com `lado`), filmes `g1` e `g3`, `testes/prova_relogio.tscn` (com `filme`: de perto, abre, vira de lado, fecha). O teste `relogio` mede na pele: dedo encosta no aro, não tapa número, unha virada para o olho, tampa não atravessa a mão em 21 pontos do caminho.

## 0.12.1, pedido 25: mão pronta avaliada e mão nova (espera a palavra do Daniel; sem APK)
- **Mão baixada (PSX FPS Arms):** posta no relógio com a pega resolvida e o tom do aprendiz. Reprovada: palma e dedos são caixas soltas, dois segmentos por dedo, nenhuma unha virada para a câmera. A licença também proíbe publicar o arquivo, mesmo adaptado.
- **O que ela ensinou:** unha e vinco pintados. `ferramentas/preparar_mao.py` agora pinta `mao_pintura.png` (768 x 1152) pelo lugar de cada ponto na mão: unha com meia-lua, beira e cutícula numa ilha própria por dedo, vincos no nó, tendões, dobras do pulso.
- **Dedo:** cintura entre as juntas e ponta a 70% da base, em vez de cilindro.
- **Antebraço nu**, como a regata pede. Braçadeira de aço só com peitoral de ferro vestido (o único com braçadeira no corpo), nas cores da peça; tirou, volta o braço nu.
- **Relógio, corrente e tampa:** iguais (tampa a 81°).
- **Peso com ele aberto:** 9.661 triângulos e 19 chamadas a mais (antes 11.517 e 20). FPS e calor só no S21+.
- **Provas:** `cenario=mao20`, filmes `g1` e `g3`, `testes/prova_relogio.tscn` (ganhou a foto `ferro` e `mao=/pasta/outra.glb` para comparar), teste `relogio`.
- **Depois do sim dele, nesta ordem:** tela invertida, armadura completa legível, APK com a mesma assinatura, mundo conectado (`docs/PROMPT_25_PLANO_MUNDO_ABERTO.md`), água e nado, casas e taverna.

## 0.13, pedido 23 mensagens 5 a 8: tela invertida e armadura legível (espera o teste do Daniel)
- **Mão do relógio:** aceita só como provisória. Volta depois, estilizada.
- **Lado do celular** (Opções, Tela): Normal, Invertida ou Automática. O recuo da câmera do aparelho é relido quando a tela vira.
- **Por que faltava elmo:** ele era listado na mesa sem botão de fazer, e a leitura da forma livre nunca devolvia elmo. Não havia como craftar.
- **Moldes na bigorna:** cabeça, tronco, canela e ponta do pé (par). O risco mostra tamanho e abertura do rosto, a peça azul mostra o alvo, a régua diz pouco, na medida ou demais, sem número de receita. A forma livre continua igual para armas.
- **Mesa de madeira:** sandália (par), botas (par) e capuz com a mesma régua por parte. Pena na sandália dá asa e planar.
- **Bota com metal:** couro na mesa, reforço no molde de canela, botão "Prender nas botas". Um item só.
- **Sandália:** agora tem malha de sandália, com o pé à mostra; antes aparecia como bota. A de metal segue como greva.
- **Diário:** guarda a descoberta e uma pista vaga da próxima peça.
- **Criativo:** filtro Conjuntos veste ferro, couro com botas ou couro com sandália de pena.
- **Não existe:** luva como peça separada. A braçadeira vem com o peitoral. Conjunto inteiro é cabeça, tronco, pés e escudo.
- **Peso, pior ângulo de Gaia no Alto:** 320.226 triângulos e 136 chamadas (antes 319 mil e 135). FPS e calor só no S21+.
- **Provas:** `cenario=lado`, `k1` (elmo), `k2` (sandália e botas), `k3` (conjuntos no corpo), testes `orientacao` e `moldes`.
