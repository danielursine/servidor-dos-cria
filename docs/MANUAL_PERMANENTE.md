# Manual permanente do jogo do ferreiro para Claude

Salve este arquivo no projeto e consulte antes de cada etapa. Ele é a direção de arte, animação, combate, HUD, forja e desempenho do jogo. Se uma entrega fugir daqui, corrija antes de dizer pronto.

## Regra de trabalho (vale antes de tudo)
1. Antes de codar cada parte: referência, plano curto, critério de aprovação. Depois: foto/vídeo de prova.
2. Reprovou no critério? Refaz a base. Não remenda.
3. Teste automático não declara pronto. Pronto é foto/vídeo bonito, movimento bom e Daniel testar no S21+ com GameSir.
4. Ordem: player/mão/arma/animação; combate; HUD/inventário/menus/relógio/roda; gráfico/bioma/mobs; forja por modelo; desempenho.
Texto completo em `PROMPT_9_METODO.md`; etapa em andamento em `ETAPA_1_PLAYER.md`.

## Verdade de produção
Não prometa Elden Ring AAA no Galaxy S21+. Meta real: jogo simples com qualidade, identidade e sensação boa, inspirado em Zelda moderno, Monster Hunter, Genshin Impact e Fortnite nas técnicas adaptadas ao celular. Gráfico simples pode ser bonito com direção de arte, luz, cor, animação, som e efeito certos. Genérico de IA/mobile é falha.

## Identidade visual
- Zelda moderno + retrô PS1/8-bit nas texturas/formas + só um pouquinho dark fantasy. Jogo antigo feito hoje.
- Não cartunesco fofo, não grimdark, não verde neon genérico, não plástico brilhante sem paleta.
- Player chubby herói jovem tipo Zelda, bandana azul escura apagada com nó atrás, uma luva marrom, camisa off-white suja, harness/avental, botas volumosas, martelo na cintura, relógio vermelho atrás no cinto sobre a bunda.
- Biomas conectados num mundo aberto grande, não dimensões separadas: Gaia, Mercúrio/Hermes, Vênus, Marte, Júpiter, Saturno, Urano, Netuno, Plutão/Segredo. Caminho, ponte, caverna, rio, montanha, portão ou boss abre passagem.

## Como melhorar o gráfico de verdade
1. Paleta antes de detalhe: cada bioma tem 5 cores principais, luz quente, sombra azul/roxo, cor de destaque. Gaia verde vivo controlado, terra quente, céu azul/roxo; Mercúrio laranja/prata; noite azul profundo com luz quente de lanterna/forja.
2. Luz de leitura: sol principal suave, preenchimento frio, rim light discreto em player/arma/mobs, sombra de contato nos pés/objetos, brilho controlado em metal. Personagem nunca lavado, preto puro ou plástico.
3. Céu e distância: gradiente, nuvens/lua/planeta grandes, montanhas em camadas, neblina colorida por distância, ruína/castelo torto/estátua/vórtice como ponto de interesse. Longe simplifica, perto detalha.
4. Chão vivo: caminho legível, grama com vento em ondas, flores/pedras agrupadas, árvore balançando, folha caindo, pólen/poeira mágica, vaga-lume à noite, água com brilho e margem clara.
5. Textura com intenção: 512/1024, mipmaps, pixel/dithering discreto, atlas, repetição quebrada por variação de cor/escala/rotação. Nada de textura borrada genérica nem detalhe fino que vira ruído no celular.
6. Efeito de tela de sonho leve: cor cinematográfica suave, bloom falso barato em sol/lua/forja/arma mágica, vinheta leve, neblina, partícula barata. Sem aberração cromática pesada, sem profundidade de campo que borra gameplay.
7. Silhueta primeiro: player, mob, arma, árvore, casa e boss reconhecíveis de longe e em miniatura. Se virar mancha, refaça forma/cor antes de adicionar detalhe.
8. Antes/depois no mesmo ângulo: vila, lago, floresta, entardecer, noite, forja, Mercúrio. Foto bonita isolada não prova jogo bonito.

## Animação nível jogo grande, adaptada
- Toda ação tem antecipação, impacto e recuperação. Peso vem de tempo, não de velocidade alta.
- Pé planta no chão, sem deslizar. Corpo inclina ao correr/virar, braço acompanha, cabeça/bandana reagem, arma encaixa na mão e não atravessa corpo/chão.
- Idle respira; andar/correr têm passo com peso; parar tem freio; pular tem preparação/subida/queda/aterrissagem; rolar/desviar se joga, rola e levanta pronto; dano recua; cair tem corpo mole.
- Ataque leve combo varia por tempo; segurar carrega forte com tensão/brilho; pular+atacar é golpe aéreo descendente; dash/desvio+atacar é ataque com avanço e rastro longo; aparar perfeito abre contra manual e, após 30 contra-ataques, contra automático.
- Efeito acompanha animação: rastro da ponta da lâmina, poeira, faísca, folha, onda no chão, flash de parry, hitstop curto, tremida leve, som por material, câmera suave sem enjoar.
- Cada arma muda pose/tempo/efeito: espada arco limpo, katana corte fino rápido, cimitarra giro curvo, larga lenta pesada, adaga rápida, machado impacto/lasca, picareta faísca, martelo esmagamento/onda, arco flecha com rastro, adaga voadora volta, banana gira/volta.
- Material muda efeito: fogo rastro laranja/explosãozinha, veneno roxo/verde nuvem, slime repulsão elástica, mercúrio faísca prateada instável, gelo cristal azul, raio choque curto, sagrado dourado, sombra roxo escuro.
- Referência de animação enviada pelo Daniel serve para pose/tempo/impacto, sem copiar personagem/arte de outro jogo.

## Combate e proficiência
- Action RPG complexo e divertido: combo chão, forte carregado, aéreo, dash attack, parry/contra, alvo opcional, troca de alvo, crítico, veneno, cura, repulsão, número de dano, mob reagindo/morrendo/drop.
- Usar melhora: correr, pular, desviar, aparar, contra-atacar, cortar, minerar, forjar, resistir. Progressão escondida revelada em conquista/Diário, sem barra chata na HUD. XP é conhecimento, explicação depois da descoberta.

## HUD, inventário, menus e relógio
- HUD limpa moderna/retrô, botões em zona de polegar: Ataque grande canto inferior direito, Rolar esquerda/abaixo, Pulo acima de Rolar, Aparar acima de Ataque, ferramenta esquerda de Aparar, Usar esquerda de Pulo, Itens acima de Usar. Joystick sem pesar, minimapa topo esquerdo, relógio do mundo topo direito.
- Sem barra HP, sem coração solto, sem relógio de vida permanente na HUD. Vida normal se lê pela intensidade do brilho vermelho do relógio atrás no personagem. Abrir relógio mostra mão segurando, romanos I-XX, ponteiro grande no coração atual, ponteiro pequeno no número romano do HP. Sem mana, sem horário dentro.
- Roda de armas: sprite grande legível, borda de raridade F cinza, S dourado, SSR roxo brilhante, estrelas de qualidade, nível pequeno. Copiar só a roda da referência, não o resto da imagem.
- Inventário: grade limpa, sprite grande, raridade/estrelas/quantidade, personagem vestindo selecionado, carta com atributos/defeito/comparação, abas claras, texto sem cortar.
- Menus pausa/Diário/opções/forja no mesmo estilo pergaminho escuro translúcido, latão, pixel/dithering discreto.

## Forja
- Crash é prioridade zero. Reproduzir, corrigir causa, provar vídeo, deixar relatório de erro se voltar.
- Escolher intenção/modelo como silhueta guia, não receita pronta. Bater meio expande/alonga, quina/borda corta/apara/molda/exclui. Mostrar verde aproxima, amarelo passa, vermelho estraga.
- Dimensionamento importa: adaga com dente de serra falha/defeito explicado. Resultado arma 3D legível, sprite/carta combinando, nada de rabisco.
- Ritmo intuitivo alvo grosso, anel fechando, começo devagar, erro com motivo. Têmpera água/óleo/ar ensinada jogando.

## Desempenho S21+
- Mundo grande sem travar/esquentar: streaming por região, LOD, culling, instancing grama/árvore/pedra, atlas, textura 512/1024 mipmaps, sombra perto, partícula limitada, shader barato, bloom falso, qualidade adaptativa.
- Medir pior ângulo Gaia/Mercúrio/forja/combate: chamadas, triângulos, memória. Não declarar FPS/calor sem S21+.
- Se bonito pesar, corte detalhe longe/partícula/sombra antes de cortar leitura do player/arma/mob/HUD.

## Entrega
- Vídeo curto provando movimento/combate/forja/HUD/gráfico, não só foto/teste.
- Relatório honesto: o que fez, o que não fez, causa de bug, desempenho antes/depois, créditos gastos, o que só Daniel confirma no S21+ com GameSir.
- Não apague skill, não compre nada, não peça/exponha API key/token. PixelLab só até 3 gerações grátis autorizadas para ícone adaga/minério/runa, com custo real.
