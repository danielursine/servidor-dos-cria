# Plano/prompt — mundo aberto conectado rodando no S21+

Decisão de Daniel em 31 dez 2026: por enquanto esquece entidade cósmica/duende. Foco: consertar mão/relógio, tela invertida, armadura legível e depois melhorar o jogo, deixar mundo aberto conectado e rodar no Galaxy S21+ Exynos/Mali com GameSir.

## Resposta técnica curta

Dá, mas não carregando Gaia + Mercúrio + Vênus inteiros com NPC, mob, física, sombra e efeito ao mesmo tempo. Mundo aberto no celular funciona por streaming: só a região perto do player está viva de verdade; longe vira cenário simples, silhueta, névoa e ponto no mapa. O truque é parecer um mundo só sem pagar o custo de um mundo só.

Orçamento prático a partir do estado relatado: Gaia no Alto estava em 319 mil triângulos e 135 chamadas de desenho no pior ângulo. Para conectar biomas sem virar forno, a meta deve ser não passar muito disso no pior ângulo, idealmente reduzir antes de conectar. Se cada bioma novo somar custo, o S21+ esquenta e o FPS cai.

## Como fazer sem quebrar

1. **Procedural por pedaços/chunks**: terreno, árvore, pedra, cristal, cogumelo, ruína pequena e variação de bioma gerados por regra/seed fixa, não colocados um por um na mão. Vilas, forja, boss, caminho principal e pontos importantes continuam desenhados à mão para não virar bagunça aleatória. Chunk perto nasce completo; chunk longe nasce simples ou nem nasce até o player chegar perto.
2. **Renderizar só o que está na frente**: frustum culling para não desenhar atrás da câmera, occlusion culling para não desenhar atrás de montanha/casa quando der, distância de desenho por tipo de objeto e névoa escondendo o corte. Atrás do personagem não precisa de árvore detalhada, NPC animado nem física.
3. **Simulação só perto**: mob, NPC, física, sombra, partícula e som detalhado só num raio útil ao redor do player. Longe, o jogo guarda estado simples: onde estava, vida, rotina resumida e seed do chunk.
4. **Cortar peso antes de conectar**: instancing para árvore/pedra/cristal/cerca, atlas de textura, LOD, culling por distância, sombra só perto, partícula com limite, NPC/mob longe sem animação completa, física desligada fora do raio útil.
5. **Regiões em streaming**: Gaia, estrada/transição, Mercúrio e Vênus como regiões vizinhas. Carregar a próxima antes da fronteira, descarregar a anterior depois de passar. Nada de tela preta/portal entre biomas; portal só caverna da aranha por enquanto.
6. **Transição física legível**: caminho, ponte, rio, montanha, ruína ou passagem de boss. A cor do céu/névoa muda aos poucos; placa/marco mostra que mudou de terra sem menu.
7. **Água antes ou junto da primeira conexão**: rio/lago com profundidade, nadar, sair na margem, mercúrio diferente de água. Água é física e estado novo, então testar separado antes de culpar o mundo aberto.
8. **Casas/taverna depois da conexão estável**: entrar em casa e taverna com bardo é interior carregado por proximidade/porta, sem tela morta longa. Não abrir todas as casas com NPC completo ao mesmo tempo.
9. **Prova no aparelho**: Daniel atravessa Gaia → Mercúrio → Vênus correndo, deslizando, lutando e abrindo relógio, sem tela preta, sem queda feia de FPS e sem calor absurdo em 10–15 min. Teste automático não substitui isso.

## Prompt para o Claude depois de mão/tela/armadura aprovadas

/procedural-gen Faça o mundo aberto procedural por chunks com seed fixa: terreno, árvores, pedras, cristais, cogumelos, ruínas pequenas e variação de bioma nascem por regra perto do player e somem/simplificam longe. Vilas, forja, boss, caminho principal, ponte e pontos importantes são desenhados à mão e não podem ser quebrados pelo procedural. Renderize só o que está na frente da câmera com frustum culling, occlusion culling quando der, LOD e distância por tipo de objeto; atrás do personagem e longe dele não precisa de modelo detalhado, NPC animado, física, sombra nem partícula. Simulação completa só num raio útil ao redor do player; longe guarda estado simples e seed.

/performance-optimization Antes de conectar os biomas, meça e corte o peso atual no pior ângulo de Gaia, Mercúrio e Vênus no Alto. Estado conhecido: Gaia chegou a 319 mil triângulos e 135 chamadas de desenho. Meta: conectar sem passar muito disso no pior ângulo, usando instancing, atlas, LOD, culling, sombra só perto, partículas limitadas, NPC/mob longe sem animação/física completa e qualidade adaptativa para Galaxy S21+ Exynos/Mali. Mostre antes/depois de triângulos, chamadas de desenho, memória e o que foi cortado sem deixar o jogo feio.

/level-design Conecte Gaia, Mercúrio e Vênus num mundo aberto só, sem portal e sem tela preta entre biomas; portal só na caverna da aranha por enquanto. Use streaming por região: carregar a próxima área antes da fronteira e descarregar a anterior depois de passar, com transição física por caminho, ponte, rio, montanha, ruína ou passagem de boss. Céu, névoa e cor do chão mudam aos poucos. Use `/godot-nodes-scenes` para regiões reutilizáveis, `/godot-physics` para colisão de caminho/ponte/telhado/água e `/camera-systems` para a câmera não atravessar montanha/casa na travessia.

/godot-physics Faça a água funda com nadar, flutuar, mergulhar curto e sair na margem; mercúrio líquido continua diferente, perigoso/estranho, não é água prateada. Teste entrar/sair da água correndo, deslizando, com arma dupla e com GameSir. Se a água derrubar desempenho, simplifique shader/reflexo antes de cortar a mecânica.

/godot-captura Grave a prova: Daniel atravessando Gaia → Mercúrio → Vênus sem tela preta, entrando na água, subindo telhado, lutando rápido e abrindo o relógio. Mostre FPS estimado, pior ângulo, triângulos/chamadas e o que só o Daniel confirma no S21+: calor, travamento na fronteira, leitura da transição e se o mundo parece um lugar só.
