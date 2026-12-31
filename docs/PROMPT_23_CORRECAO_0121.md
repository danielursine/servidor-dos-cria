# Prompt para o Claude — correção 0.12.1 usando as skills úteis baixadas

Enviar na conversa original do jogo, a que gerou o APK 0.12 Parte B com a mesma assinatura e os modelos fora do GitHub. Não gerar APK em conversa nova sem a chave/modelos. Não desinstalar o jogo nem trocar assinatura. Manter save.

Regra de comandos: cada mensagem abaixo começa com o comando da skill útil para aquela parte. Usar as skills baixadas quando ajudarem de verdade; não chamar skill de outro motor/gênero nem encher a etapa de comando sem função.

## Mensagem 1 — juntar ramos, controles e APK

/godot-export Junte o ramo `claude/ferramentas-0.12` ao ramo original do jogo, sem refazer o que já existe. Leia `docs/ETAPA_20.md` parte B e `docs/PROMPT_22_FILA.md`. Preserve nome/fama da forja, mão/relógio, telhados e HUD sem corrente da Parte B; preserve armas duplas com limite de peso do ramo de ferramentas. Resolva o conflito de controles assim, salvo teste contrário do Daniel no GameSir: RT ataca; LT mira arco ou defende/apara; RB trava mira no inimigo; R3 agacha e, correndo, desliza; L3 alterna correr; B só rola, sem correr segurando B; A pula. Rode os testes com os modelos de `recursos/modelos`, gere APK 0.12.1 com a mesma assinatura da 0.11/0.12, confirme que instala por cima e abre o save, envie o APK e pare para o Daniel testar no Galaxy S21+ com GameSir. Não comece mundo aberto conectado nesta etapa.

## Mensagem 2 — conferir mão/relógio no Blender

/blender-asset-qa Confira a mão e o relógio de vida da Parte B antes de corrigir. Veredito do Daniel: mão esquisita, relógio tosco com a bigorna no centro. Problemas visíveis no vídeo: dedos grossos tipo salsicha, polegar e unhas estranhos, corrente com elos hexagonais grandes flutuando, tampa aberta ocupando demais a tela, relógio grande demais, bigorna central parecendo mancha/adesivo e mão/ouro rosados à noite. Liste defeitos de proporção, rig, peso, escala, material e leitura do mostrador. Não considere pronto só porque os testes passaram.

## Mensagem 3 — rig e animação da mão

/blender-character-rigging Refazer/ajustar a mão jovem estilizada proporcional ao aprendiz: dedos separados com unhas discretas, polegar segurando a lateral sem atravessar, braçadeira de couro, corrente menor com queda natural, tampa menor aberta num ângulo que não tape o mundo. Mostrador legível com romanos I–XX, corações claros, ponteiro preto do coração e azul do número bem diferentes; bigorna apenas gravada sutilmente ou removida do centro. Se precisar mexer na animação de abrir/fechar, use também a skill de animação do Blender e a `/godot-animation` no Godot, sem chiclete nos dedos nem tampa atravessando a mão.

## Mensagem 4 — visual e luz da noite

/game-visuals Corrija a apresentação da mão/relógio de dia e de noite no estilo Zelda dark fantasy PS1 moderno do jogo. A mão e o ouro não podem ficar rosados pela luz roxa da noite. Relógio menor na tela, tampa sem dominar a visão, brilho vermelho de vida legível sem virar néon. Se o problema for material/shader, use `/godot-shaders`; se for cena 3D/luz no Godot, use `/godot-3d-essentials`. Mostrar foto de dia, foto de noite e vídeo curto abrindo/fechando.

## Mensagem 5 — orientação da tela

/godot-ui-control Adicione em Configurações a orientação da tela: **Paisagem normal**, **Paisagem invertida** e **Automática**. O Daniel tem um risco no meio da tela e quer virar o celular horizontal para o outro lado. A opção deve aplicar na hora, ficar salva, manter HUD/botões nas zonas certas, respeitar recorte da câmera/áreas seguras e não quebrar GameSir nem toque. Use `/game-ui-ux` para a tela de configuração ficar clara. Testar as três opções e mostrar fotos nas duas paisagens.

## Mensagem 6 — armadura completa compreensível

/game-ui-ux O Daniel está achando muito difícil fazer uma armadura completa e não entendeu como faz capacete, sandálias ou botas. Isso é falha de leitura do sistema, não falta de tentativa dele. Sem entregar receita pronta no menu e sem voltar à forma livre torta, deixe cada peça descobrível por modelo/silhueta guia e quantidade de material: peitoral, capacete, luvas/braçadeiras, perneiras/grevas e botas/sandálias. Capacete nasce de uma cúpula/molde de cabeça na forja, com material suficiente para cobrir a cabeça e abertura para o rosto; sandália é par feito com couro/pena/material leve na mesa de acessórios/carpintaria, podendo receber asa/efeito do material; bota é par de couro com reforço metálico na ponta/canela, feita na mesa e terminada na forja quando houver metal. O par conta como um item equipável. A silhueta guia deve mostrar tamanho esperado, parte que falta e se o material é pouco, suficiente ou demais, sem dizer a receita exata. Depois de ver/fazer uma peça, o Diário registra a descoberta e uma pista vaga para as próximas. No modo criativo, permitir testar o conjunto completo. Se alguma peça ainda não puder ser craftada no build atual, diga isso claramente no relatório em vez de fingir que é só dificuldade do jogador.

## Mensagem 7 — modelo da armadura e prova visual

/blender-hardsurface-modeling Confira capacete, botas/sandálias e o conjunto completo equipado: nada gigante, flutuando, atravessando corpo/cabelo ou com peça quadradona. Use `/blender-game-optimization` se precisar reduzir peso/LOD para o S21+ e `/blender-export-pipelines` ao exportar para o Godot. Depois use `/godot-captura` para gravar vídeo curto fazendo capacete e botas/sandálias do começo ao fim e foto do conjunto equipado.

## Mensagem 8 — desempenho e fechamento

/performance-optimization Meça o pior ângulo de Gaia no Alto depois das correções e compare com a Parte B: 319 mil triângulos e 135 chamadas de desenho. Não deixe mão/relógio, orientação da tela ou armadura derrubarem FPS nem esquentarem o S21+. Se mexer em colisão do conjunto ou câmera do relógio, confira com `/godot-physics` e `/camera-systems`. Registre a etapa com `/game-docs`: o que entrou, o que ficou pendente, branch/commit, testes, peso e o que só o Daniel confirma no S21+/GameSir.

## Critério de pronto

- APK 0.12.1 instala por cima, save abre, assinatura é a mesma.
- Daniel consegue usar paisagem invertida por causa do risco na tela.
- Mão/relógio aprovados em foto/vídeo de dia e noite, sem bigorna tosca no centro.
- Capacete e botas/sandálias têm caminho de craft legível e demonstrado em vídeo.
- Relatório curto, sem fingir que teste automático substitui o teste do Daniel.
