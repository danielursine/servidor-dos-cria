# Pedido 4 — player chubby e fechamento da 0.4

ATENÇÃO referência da roda: copie SOMENTE a roda de armas da última imagem de referência — equilíbrio moderno/retrô 8-bit/PS1, sprite da arma grande e legível, borda de raridade colorida, estrelas de qualidade e nível pequeno. NÃO copie o resto da imagem: não copie cenário, personagem, botões, minimapa, relógio, joystick, corações nem layout geral. HUD/botões/mundo continuam a partir do APK 0.3 e das correções deste prompt. Claude, antes de trocar o player no jogo, tenta consertar o modelo player-chubby-blacksmith.glb que eu vou mandar. Ele veio do Tripo H2.5 a partir de imagem única de frente, então perdeu coisas importantes. Não aceita o GLB cru sem ajuste e não volta para o aprendiz magro/anime atual.

O que está errado no GLB cru, vendo frente/costas/lado:
- Cabeça grande demais, meio chibi/brinquedo.
- Bandana/faixa azul do cabelo quase sumiu e se confundiu com o cabelo preto.
- Não tem relógio de bolso vermelho atrás no cinto sobre a bunda.
- Corpo está chubby, isso é bom, mas precisa parecer herói jovem tipo Zelda, não boneco cabeçudo.
- Luva marrom em uma mão está boa, avental/harness estão bons, martelo no quadril está bom.

Conserta assim, mexendo no modelo/textura/rig no Godot ou na malha se precisar:
1. Diminui a cabeça um pouco e alonga tronco/pernas só o suficiente para sair do chibi, mantendo corpo chubby, barriguinha, braços/pernas grossos e botas volumosas. Não deixa magro, não deixa cansado.
2. Recria a bandana azul escura apagada bem visível: faixa na testa, nó/cauda atrás, separada do cabelo preto bagunçado. Nas costas precisa ver o nó da bandana.
3. Adiciona relógio de bolso de latão atrás, preso no cinto sobre a bunda, com brilho vermelho forte com vida cheia, fraco/pulsando com vida baixa, clarão/tique ao apanhar. Em terceira pessoa tem que dar para ver a vida sem abrir menu.
4. Mantém uma luva marrom, outra mão livre, camisa off-white suja manga dobrada, harness/avental couro marrom, calça escura, botas marrons, martelo preso na cintura quando outra arma estiver equipada.
5. Rig/animação com peso: idle, andar, correr, pular, rolar sem afundar, ataque leve, carregar/soltar forte, aparar, cortar, minerar, coletar, forjar, dano, cair. Arma sem atravessar corpo.
6. Otimiza para Galaxy S21+ Exynos/Mali sem perder silhueta chubby. Não apague skill nenhuma, não compre nada, não peça nem exponha API key/token.

Prova com fotos frente/costas/lado do modelo consertado dentro do jogo, costas mostrando nó da bandana e relógio vermelho na bunda, corrida, rolamento e ataque com rastro. Se não der para consertar direito esse GLB, fala claramente o que travou e o que precisaria gerar de novo, em vez de entregar estranho.


document:
Claude, li o relatório do APK 0.3, commit 2420da1, e vi as pranchas. Boa parte da prioridade já entrou: HUD nova, botões em zona de polegar, roda de 8 itens com tempo a 28%, mirar árvore/minério com contorno/placa/progresso, segurar Ataque para forte 50 contra 17 do leve, rastro da ponta da lâmina, forja com alvo grosso e têmpera ensinada, lâminas com forma própria, javali mais claro e slime perto do lago.

Não refaça o que já funciona. Preserve HUD/botões/roda/mira/forte/rastro/forja e corrija o que as fotos ainda mostram errado, depois feche os sistemas que ficaram de fora. Não apague skill nenhuma. Não compre nada, não peça nem exponha API key/token. PixelLab: autorizado gastar no máximo 3 das 40 gerações grátis só para testar ícone de adaga, minério e runa, com foto e custo real no relatório. Se passar disso, pare e pergunte.

Contexto para não perder: jogo 3D ação/RPG/crafting mobile landscape, Galaxy S21+ Exynos/Mali com GameSir, toque e teclado futuro. Ferreiro aprendiz, forja sem receita pronta, material com propriedade, experimentar/errar/descobrir/Diário. Biomas de deus/planeta/metal, Gaia depois Mercúrio/Hermes. Visual alvo: Zelda dark fantasy de PS1 moderno, não verde moderno genérico: aventura legível e charmosa, vila viva, item maluco, castelo torto, goblin, mago, céu roxo/azul, lua grande, vórtice, chunky low poly, textura pixelada/dithering, neblina colorida, luz/animação/câmera/HUD/dia-noite/NPC modernos.

1. Trocar player pelo chubby do GLB — prioridade máxima
O aprendiz atual nas pranchas continua magro/anime. Eu vou mandar player-chubby-blacksmith.glb, gerado no Tripo H2.5 a partir da frente, e referências frente/costas/lado.
Novo player: mais chubby, herói jovem tipo Zelda, não magro, não cansado, não chibi de brinquedo. Cabelo preto bagunçado, bandana azul escura apagada, camisa off-white suja manga dobrada, harness/avental couro marrom, calça escura, botas marrons, uma luva marrom, martelo na cintura.
Como GLB veio de imagem única de frente, confira costas/lado pelas referências. Se faltar luva, bandana, avental, martelo ou relógio, corrija no jogo. Relógio de latão atrás no cinto sobre a bunda, brilho vermelho forte com vida cheia, fraco/pulsando com vida baixa, clarão/tique ao apanhar.
Rig/animação com peso e silhueta chubby: idle, andar, correr, pular, rolar sem afundar, ataque leve, carregar forte, soltar forte, aparar, cortar, minerar, coletar, forjar, dano, cair. Arma na mão sem atravessar corpo; martelo preso na cintura quando outra arma estiver equipada.
Otimize GLB para S21+ sem perder leitura. Prove frente/costas/lado, costas com relógio na bunda, corrida, rolamento, ataque com rastro e forte carregando.

2. Corrigir relógio de vida
Na prancha ele está grande demais e ainda mistura horário/sol-lua dentro. Relógio aberto menor, mão segurando inteiro com tampa/corrente/algarismos romanos, mundo nas bordas, sem fundo preto. Ponteiro aponta para o número da vida no mostrador e gira quando HP sobe/desce. Corações vermelhos/cinzas leitura rápida. Sem mana, sem gotas azuis, sem horário dentro do relógio. Horário/data/estação/clima só no widget do canto superior direito.

3. Polir HUD sem desfazer o acerto
Botões estão na zona certa; mantenha Ataque grande canto inferior direito, Rolar à esquerda/abaixo, Pulo acima de Rolar, Aparar acima de Ataque, ferramenta à esquerda de Aparar, Usar à esquerda de Pulo, Itens acima de Usar.
Ajustes: joystick menos pesado/opaco, corações/frasco sem invadir joystick, minimapa e relógio do canto com respiro, roda de itens mantendo 8 casas e tempo a 28%, ícones grandes legíveis, nome/quantidade/raridade. Com GameSir, toque some/diminui e rodapé mostra X/A/B/Y/LB sem sobrepor.
Inventário: texto da carta não pode cortar embaixo; rolagem clara se precisar. Mostrar raridade F a ZZZ, qualidade em estrelas, dano, velocidade, recuo, peso, atributo, defeito, comparação com equipado. Martelo de Hefesto continua 13 de dano e 10% de chance de qualidade +2 estrelas.

4. Mundo menos verde moderno, mais PS1 dark fantasy
Gaia nas fotos está bonita, mas clara/verde demais e moderna. Sem apagar a vila/árvores/lago que funcionam, puxe paleta: grama menos neon, sombras azul/roxo, neblina colorida, céu com gradiente estranho, lua/planeta grande, montanhas em camadas, ruína, estátua quebrada, árvore morta, corvos, castelo/torre torta longe, fumaça de vila, vórtice roxo discreto. Textura com pixel/dithering legível, silhueta grossa. Noite legível, nenhum objeto importante preto puro, NPC com rosto/roupa visíveis e luz fraca de lua/lanterna.
Mercúrio mantém laranja/prata de Hermes, cidade prateada, árvores casca prateada/folha açafrão/flor roxa, minério/poça de mercúrio, dodô gigante laranja.

5. Desempenho: cortar o peso que subiu
APK 0.3 ficou mais pesado: Gaia 172 chamadas/171 mil triângulos/76 MB; Mercúrio 228/165 mil/85 MB; Forja 75/37 mil/80 MB. Antes era Gaia 127, Mercúrio 180, Forja 33 chamadas.
Meta desta etapa sem empobrecer a tela: voltar perto ou abaixo do anterior no pior ângulo, principalmente Mercúrio e Forja. Junte malha/material, reduza textura repetida, LOD/culling, partícula e sombra onde não aparece, reaproveite atlas. Não declare FPS/calor sem medir no S21+. Entregue tabela antes/depois chamadas/triângulos/memória e diga o que cortou.

6. Forja: manter acerto, melhorar peça e leitura
Alvo grosso/colorido e ritmo devagar→rápido estão certos. Peça na bigorna ainda parece placa laranja; mostre forma legível mudando: adaga, espada curta, katana, cimitarra, larga, montante, torta. Bater no meio expande, quina quebra, reheating quando esfria. Erro mostra motivo. Têmpera água/óleo/ar com risco e consequência claros; quente mole não segura fio, banho endurece/trava forma. Resultado com raridade/qualidade/atributos/defeito e Diário registrando descoberta/pista sem receita antes.
Prove katana/cimitarra/torta/escória e água vs óleo.

7. Fechar sistemas que ficaram de fora
- Diário central com abas Receitas, Explicações, Habilidades/Fusões, Honra/Fama, Conquistas e espaços ? com pista vaga.
- XP é conhecimento: aprender/desbloquear gera XP e abre explicação depois da descoberta, nunca antes.
- Raridades nesta ordem: F, E, D, C, B, A, S, SS, SSS, SSR, SRR, ZZZ. Raridade é potencial do material/efeito; qualidade é execução em estrelas.
- Constelação de habilidades por uso: 30 parrys desbloqueia parry de contra-ataque; resistir a 300 aranhas/veneno desbloqueia resistência; fundir cria parry que devolve veneno; habilidade upa com uso; progressão escondida revelada em conquista/Diário.
- Honra sobe com pedido entregue, ajuda a NPC, boss derrotado e peça boa. Título evolui, NPC reconhece e cumprimenta pelo título, libera pedido/missão especial, cliente melhor e acesso novo. Era isso que faltava depois de “Honra sob”.
- Materiais provados: slime em sapato pula mais alto; lâmina com slime empurra; glândula de aranha envenena lâmina/flecha; teia vira arco/corda; armadura com veneno sem espinhos machuca player, com espinhos devolve veneno; pena+garra de dodô faz adaga voadora; mercúrio instável/condutor; dodô 19 HP, mob fraco 20 HP, 100 dodôs dá Extintor de Dodô +70% dano contra dodô.
- Música/som: vila/campo calma, noite misteriosa, forja com música do ferreiro nascendo das marteladas, combate tensão curta, jingle descoberta/receita/XP/honra, UI, passo/pulo/rolamento/ataque/acerto/dano/parry/coleta/mineração/lenha/fole/martelada perfeita-boa-erro/têmpera/poção/NPC.

8. Entrega
APK 0.4 instalável por cima, mesmo certificado se possível. Fotos/vídeo curto provando player chubby frente/costas/lado, relógio na bunda e aberto sem horário/mana, HUD toque e GameSir, roda, árvore/minério, forte/rastro, forja peça legível e têmpera, inventário sem corte, Diário/XP/constelação/Honra, Gaia menos neon e Mercúrio, NPC noite legível, ícones PixelLab se usar.
Relatório honesto: o que fez, o que não fez, testes, desempenho antes/depois, créditos PixelLab gastos, e o que só eu consigo confirmar no S21+ com GameSir: preto, trava, calor, FPS, som e sensação dos botões.
Prioridade se não couber tudo: player chubby, desempenho, relógio corrigido, Diário/XP/Honra, música. Não sacrifique HUD/roda/forja que já acertaram.
