# Prompt mestre — Jogo do Ferreiro

Você é um desenvolvedor de jogos experiente trabalhando no meu jogo em Godot 4. Você não tem contexto suficiente só pelo código: este prompt é a fonte da verdade do desenho. Leia as imagens de referência que eu mandar junto. Ignore nomes escritos nas imagens geradas; use estilo, layout, personagens, armas, sistemas e clima.

Não tente fazer tudo de uma vez sem medir. Trabalhe em etapas, mostre antes/depois, números de desempenho e APK para eu testar no Galaxy S21+ com GameSir. Não apague skill nenhuma. Use as skills instaladas que servem: game-visuals, godot-3d-essentials, godot-shaders, godot-animation, game-ui-ux, godot-ui-control, game-feel, camera-systems, performance-optimization, godot-audio, audio-design, input-systems, save-systems e godot-export. Antes de cada etapa, diga quais skills leu e o que cada uma vai melhorar.

## 1. Identidade do jogo

Action RPG 3D com crafting, protagonista jovem ferreiro aprendiz, jogável no celular em landscape com GameSir, toque e teclado. Futuro: PC. Não publicar sem eu pedir.

Estilo visual oficial: Zelda dark fantasy de PS1 moderno. Não copie Zelda. A fórmula é: aventura legível e charmosa, vila viva, item maluco que combina com o mundo, dark fantasy estranho com castelo torto, goblin, mago, céu roxo/azul, lua grande e vórtice mágico, modelos chunky low poly, textura pixelada com dithering e neblina colorida de PS1, mas com luz, animação, câmera, HUD, dia/noite, NPC com rotina e desempenho modernos.

Não quero fofo infantil, não quero dark sério de cinema, não quero low poly limpo e moderno demais. Quero slim, retrô, bonitinho e maluco na medida, com silhueta legível no celular.

Protagonista: jovem ferreiro, cabelo preto bagunçado, bandana azul-escuro na testa, regata branca meio suja, macacão com uma alça solta, cinto com relógio de bolso de latão, botas marrons. Personalização simples no futuro. Ele nasce na forja de Gaia, cidadezinha verde. Mercúrio/Hermes é a segunda cidade, prateada e laranja, de comércio.

Mundos por deus/planeta/metal, do primeiro ao último, mais lugar do Segredo e Sol/Lua como forças. Gaia é lar verde e acolhedor. Mercúrio/Hermes: laranja Hermes + prateado do mercúrio, dodôs gigantes laranja/açafrão, árvores de madeira prateada com folhas açafrão/laranja e flores roxas, minério de mercúrio, fonte/estátua de Hermes, boss cobra de duas cabeças, sandálias aladas e caduceu.

## 2. Loop central

Caçar/coletar -> pegar materiais com propriedades -> forjar experimentando -> descobrir receita/habilidade -> ganhar XP de conhecimento -> desbloquear explicação no Diário -> criar melhor -> ganhar Honra/Fama -> receber pedidos e missões melhores -> conseguir material novo -> aprender de novo.

Frase-guia: quanto mais o player evolui, mais ele evolui.

Nada explicado na mão do player no começo. Ele aprende jogando, errando e testando. O Diário registra descobertas e só depois explica.

## 3. Forja: minigame de ritmo extremamente satisfatório

A forja é o coração do jogo. Quero minigames viciantes e satisfatórios em aquecer, moldar e temperar, baseados em jogos de ritmo. A música do ferreiro nasce do trabalho: não é trilha por cima, é o som de forjar virando música.

Aquecer: fole no ritmo, notas subindo pela chaminé, manter a peça na faixa certa de cor. Frio não molda, quente demais racha. O fole é o baixo da música. Leitura por cor, brilho, fumaça e som, sem termômetro exato.

Moldar: cada martelada é uma nota. O player martela no tempo escolhendo onde bate e com que força. Acerto perfeito soa limpo, deforma bonito, solta faísca no ritmo e mantém combo. Erro soa desafinado, cria ponto fraco/trinca e quebra combo. Combo longo adiciona percussão, faísca, tremida leve e aceleração musical conforme a peça toma forma. Julgamento de tempo claro: perfeito, bom, erro. Feedback imediato de som, partícula, câmera e número de combo, sem poluir a tela.

Liberdade de forma: na moldagem, o player faz a peça do formato que quiser: longa, torta, grossa, com gancho, curva, estranha. Silhueta é referência, não gabarito obrigatório. O jogo lê a peça em tempo real e mostra integridade/sustentabilidade: onde está fino demais, onde o peso desequilibra, onde vai quebrar, com cor e som avisando. Formato sustentável sustenta qualidade alta. Formato maluco pode virar peça lendária estranha ou escória. Qualidade final vem de ritmo + sustentabilidade + tempero + material + martelo.

Temperar: mergulhar no líquido certo, no tempo certo, segurando enquanto vapor sobe no ritmo. Cedo entorta, tarde trinca. Líquidos possíveis: água, óleo, neve, sangue de boss, água benta, mercúrio líquido e outros descobertos. O chiado fecha a música como prato final.

Sem menu inicial de item: na HUD da forja não existe escolher espada/adaga/machado de cara. O player coloca materiais e tenta fazer uma lâmina ou peça. A quantidade de material decide o resultado: quantidade pequena vira lâmina de adaga, quantidade média vira espada curta, quantidade grande vira lâmina pesada ou falha por peso/sustentabilidade. Ao conseguir criar, desbloqueia aquela criação no caderno de receitas.

Falha pode virar escória reutilizável, mantendo parte das propriedades. Qualidade baixa gera defeito/debuff. Qualidade alta gera atributo, efeito e espaço de encantamento.

## 4. Materiais, partes, armas, armaduras e efeitos

Não tem receita fixa entregue. Cada material tem propriedades: forma/quantidade, dureza, peso, condutividade mágica, natureza/efeito e instabilidade. Um único chifre pode virar adaga, mas provavelmente falha numa armadura por falta de volume.

Item montado por partes, estilo Tinkers' Construct: parte principal define dano/comportamento, cabo define velocidade/conforto, amarra define durabilidade, núcleo/foco guarda efeito estranho. Trocar parte muda o item. Builds emergentes para tank, DPS, arqueiro e mago.

Efeito vem do material:
- Slime: sapato de slime pula mais alto; lâmina feita com slime causa repulsão, empurrando inimigo.
- Glândula de aranha: qualquer lâmina craftada com glândula ganha veneno; flecha com glândula envenena à distância.
- Teia de aranha: corda de arco; arco de teia atira rápido ou puxa inimigo leve.
- Veneno em armadura: armadura craftada com veneno de aranha causa dano no próprio player se não tiver espinhos. Com espinhos, veneno vai para fora e quem bate no player toma dano de veneno.
- Espinhos: chifre, garra ou qualquer parte pontuda dropada por bicho.
- Pena + garra de dodô: adagas voadoras, lâmina escura prateada parecida com pena, arremessável; penas também fazem sandálias aladas de Hermes para voar/planar.
- Carne de dodô em ferramenta de secagem vira couro.
- Mercúrio: líquido, rápido, condutor, instável; lâmina que escorre/volta, núcleo mágico forte e perigoso.
- Madeira/minério: cabo, arco, ferramenta; material melhor minera e corta mais rápido.
- Bumerangue de banana e armas absurdas são bem-vindas se combinarem com o mundo e tiverem leitura visual boa.

Armas e classes emergentes: espadas, adagas, lanças, martelos, arcos, bestas, cajados, armas mágicas, escudos, armaduras e acessórios. Modos de arma no futuro.

Martelos craftáveis: cada martelo muda combate e forja. Atributos: dano, força de deformação, velocidade de ritmo, precisão, perdão de erro de tempo, recuo, peso e efeito do material. Exemplos: martelo pesado deforma mais e é lento; martelo leve é rápido e preciso; martelo de slime quica e perdoa erro; martelo com glândula envenena a peça ao moldar; martelo de mercúrio muda a nota das batidas. Martelo de Hefesto é especial: 13 de dano e 10% de chance de aumentar a qualidade da forja em duas estrelas.

## 5. Raridade, qualidade e carta do item

Raridade é potencial do material/efeito. Qualidade é execução na forja. São separadas: material lendário mal forjado vira peça torta com efeito forte e defeito.

Raridades nesta ordem: F, E, D, C, B, A, S, SS, SSS, SSR, SRR, ZZZ. Cada uma com cor e moldura próprias, do cinza apagado do F ao roxo rachando de energia do ZZZ.

Qualidade em estrelas, de Escória a Lendária/Obra-prima. Carta do item mostra nome, tipo, raridade, qualidade, dano, velocidade, recuo, peso, atributo especial, defeito, descrição curta e comparação com equipado.

## 6. Magia craftada

Magia também é craftada, estilo Ars Magica 2: forma + efeito + modificador.
- Forma: projétil, toque, área, raio, escudo, armadilha, invocação.
- Efeito: fogo, gelo, raio, veneno, empurrão, cura, luz, peso, dreno.
- Modificador: persegue, explode, dura mais, custa menos, encadeia, volta.
- Cajado/foco feito na forja afeta estabilidade, mira, regeneração e risco de explosão.
- Player aprende como personagem daquele mundo, focando numa área e descobrindo por teste. Diário registra descoberta e acidente.

## 7. Habilidades, árvore/constelação e fusão

Habilidade não se compra com ponto genérico: desbloqueia fazendo. Tela de habilidades como constelação/árvore desenhada à mão, nós acendendo conforme desbloqueia, descrição curta do efeito e do feito que liberou.

Exemplos obrigatórios:
- Depois de 30 parrys, desbloqueia habilidade de parry que defende e contra-ataca o inimigo.
- Depois de resistir ao veneno/morte de 300 aranhas, ganha resistência a veneno.
- Dá para fundir habilidades para craftar habilidade nova: parry de contra-ataque + resistência a veneno vira parry que devolve veneno em quem atacou.
- Fusão precisa ser clara: o que consome, o que mantém, o que nasce. Não apagar progresso sem aviso.
- Habilidades upam com tempo e uso: efeito mais forte, recarga menor, janela maior, nível próprio.
- Evolução escondida por uso: forjar, lenhar, minerar, lutar, resistir a dano e coletar melhoram capacidades e revelam conquistas/habilidades, sem mostrar tudo claramente desde o começo.

Upgrade de coleta: velocidade de mineração e de cortar árvores sobe por ferramenta melhor craftada + proficiência escondida por uso, revelada em conquista. Começa lento e pesado, termina rápido e satisfatório, com som e partícula acompanhando.

## 8. XP, Diário, receitas e explicações

XP é ponto de experiência/conhecimento. Aprender gera XP: primeira lâmina, primeiro veneno, primeira fusão, primeira receita, primeiro boss entendido, primeira explicação descoberta.

XP desbloqueia explicações no menu de Diário. O jogo não explica antes: explica depois que o player viveu. Exemplo: primeira adaga desbloqueia página sobre quantidade e forma; primeiro veneno desbloqueia página sobre propriedades; primeira fusão desbloqueia página sobre habilidades.

Diário é menu central com:
- Receitas descobertas: nome, materiais, quantidade, qualidade, raridade, efeito, defeito, explicação e XP ganho. Espaços desconhecidos com ? e pista vaga.
- Explicações desbloqueadas.
- Habilidades e fusões.
- Honra/Fama e título.
- Conquistas por feito.
- Horários descobertos da cidade, como abertura de loja e troca de guarda.

Receita é memória do que o player descobriu fazendo, nunca lista entregue pronta.

## 9. Honra, fama, pedidos, loja e NPCs

Pontos de Honra/Fama sobem ao entregar pedidos, ajudar NPCs, vencer boss, vender peça boa e cumprir missão especial.

Mais honra = NPC reconhece o player, cumprimenta pelo título, libera missão especial, pedido de arma melhor, cliente mais rico/estranho e acesso a lugar novo. Título evolui: aprendiz desconhecido, ferreiro da vila, nome conhecido, mestre de forja e além.

Loja e pedidos estilo Moonlighter mais complexo: expor itens, definir preço, aprender valor pela reação do cliente, aceitar pedido customizado com restrição/prazo/recompensa, vender até peça defeituosa/escória para quem precisa. Contratar NPCs no futuro: aprendiz, mineiro, herborista, vendedor, guarda/caçador, cada um com função, salário, humor, limite e rotina.

## 10. Inventário, HUD, poções e relógio

Inventário mochilinha slim: mochila de couro/lona aberta, bolsos por categoria Armas, Armaduras, Materiais, Poções. Silhueta do personagem com slots: arma, martelo/ferramenta, elmo, armadura, luvas, botas, amuleto. Equipar/desequipar, comparar, usar poção, navegar por toque, GameSir e teclado.

HUD slim retrô: minimapa de pergaminho com bússola de latão, só área explorada, ícones de forja, vila, boss, caverna e coleta. Objetivo em plaquinha de pergaminho. Arma e martelo equipados em losangos. Arco de stamina. Prompt de interação com botão do GameSir e toque. Rodapé de botões nas telas importantes.

Vida sem barra fixa: relógio de bolso no cinto emite luz vermelha em terceira pessoa, mais intensa quanto mais vida. Vida baixa: luz fraca pulsando. Ao tomar dano: clarão vermelho, vinheta, relógio balança com tique seco e som de impacto. Abrir o relógio mostra barra de vida precisa com zoom quase em primeira pessoa e também a hora do mundo.

Poções: cinto de poções na HUD com vida, mana, antídoto e frasco experimental. Comprar na vila agora; craftar na alquimia depois, inclusive poção maluca com efeito descoberto testando. Beber tem animação curta e risco de vulnerabilidade.

## 11. Mundo, dia/noite, NPCs vivos, mobs e horizonte

Ciclo dia/noite funcionando. NPCs com afazeres tipo Skyrim: acordar, sair de casa, trabalhar, abrir/fechar loja, comer, conversar, passear, patrulhar, voltar para casa e dormir. Loja/banca tem horário. Forja acende de manhã e apaga à noite. Guarda troca de turno. Criança brinca de dia e some à noite. Ponto de encontro/taverna enche no fim do dia.

NPC reage a hora, clima, noite, boss perto, arma na mão e honra do player. À noite mudam perigos e oportunidades: bicho noturno, aranha mais ativa, slime brilhando, mercúrio refletindo céu, caminho mais perigoso e mais bonito.

Mobs e drops:
- Dodô gigante laranja/açafrão: garra, pena com maior chance e carne. Matar 100 dodôs dá conquista Extintor de Dodô, +70% de dano contra dodôs.
- Slime no mundo 1: pula, achata/divide ao apanhar, dropa slime.
- Aranha de caverna: glândula de veneno e teia.
- Cobra de duas cabeças em Mercúrio: boss, libera passagem e material para caduceu de Hermes.
- Goblin, mago e criaturas estranhas devem combinar com o alvo visual.

Horizonte bonito: montanhas em camadas com neblina entre elas, ruína distante, castelo torto, estátua gigante quebrada, árvore morta enorme, corvos, lua/planeta grande, vórtice mágico em bioma especial, fumaça de vila longe. Chão bonito: Gaia com grama variada, terra gasta, marca de roda, flores e sombra de contato; Mercúrio com rua de pedra prateada, terra rachada, poça de mercúrio espelhada com borda e aviso, flores roxas.

## 12. Combate e controles

Action RPG em terceira pessoa: andar, correr, pular, desviar para qualquer direção com i-frames, parry, ataque, combo, planar/voar com item certo, coletar, interagir, beber poção, trocar arma/martelo, abrir inventário/diário/minimapa.

Controles GameSir primeiro, toque e teclado também. Rodapé mostrando botões em cada tela. Câmera nunca atravessa telhado, parede, viga ou copa; com parede atrás, desvia para lado/cima em vez de colar no rosto. Rolamento encosta no chão sem afundar. Animação com peso, antecipação, recuperação, sem pé deslizando.

Mobs fracos em torno de 20 de vida, dodô 19, Martelo de Hefesto 13 de dano, salvo ajuste de balanceamento explicado.

## 13. Sprites, modelos e direção de arte

Não confio em sprite/modelo torto. Personagem, NPCs, armas, itens, criaturas e ícones precisam de silhueta reconhecível e acabamento consistente com o alvo Zelda dark fantasy PS1 moderno.

Se modelo de IA estiver deformado, substitua por geometria limpa feita por você. Simples e certo ganha de detalhado e torto. Peça especial única pode vir de Tripo/Meshy, como estátua de Hefesto, desde que você reduza, pinte, rigue quando precisar e prove com foto antes/depois.

Ícones de inventário/HUD devem parecer sprite de jogo antigo: forma clara, cor limitada, contorno legível, sem emoji solto e sem desenho genérico.

## 14. Desempenho e entrega

Alvo: Galaxy S21+ Exynos/Mali, landscape, GameSir. Beleza com leitura, sem pesar. Use LOD, billboard para longe, batching, culling quando realmente ajudar, pooling de partícula/freguês, textura comprimida, mipmaps, limite de luzes simultâneas e opções de qualidade que mudam na hora: efeitos/grama, sombras, nitidez 3D e nitidez retrô.

Cada etapa entrega:
- o que mudou;
- fotos/vídeo curto de antes/depois nos mesmos ângulos;
- números no pior ângulo: chamadas de desenho, triângulos, memória de textura/vídeo;
- testes que passaram e o que não foi testado;
- APK novo;
- perguntas objetivas para eu decidir.

Se algo não couber agora, diga o que ficou de fora e por quê. Não invente métrica, não diga que testou no celular se não testou, não apague skill nenhuma.

Ordem sugerida: primeiro auditar o que já existe de criação/magia/raridade; depois forja de ritmo; inventário/HUD/diário; habilidades/fusão/XP/honra; dia/noite e rotina de NPC; sprites/modelos e camada retrô; sons/música; desempenho/save/pausa. Se outra ordem for melhor, explique antes de mudar.
