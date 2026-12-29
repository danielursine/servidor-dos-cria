# Pedido 7 — visual, inventário, HUD e relógio

Claude, não testei a 0.4.1 ainda e não é isso que quero discutir agora. O gráfico continua feio, jogo genérico de IA/mobile. Eu já falei: quero técnicas de jogos modernos tipo Fortnite e Genshin Impact adaptadas ao S21+, com direção de arte Zelda moderno retrô PS1/8-bit e só um pouquinho dark fantasy. Não é só sistema funcionando; tem que parecer jogo bem feito na tela.

Referências que vou mandar: inventário, menus e HUD gerados para inspiração. Inspire-se na organização, limpeza, leitura e qualidade, não copie personagem, layout exato, nome ou arte de outro jogo. Adapte ao nosso ferreiro chubby, forja, raridade e relógio.

Relógio de vida, correção importante:
- Não tem barra de HP fora do relógio.
- Não tem corações soltos na HUD fora do relógio.
- Você vê a vida no relógio.
- Relógio de bolso de latão atrás no cinto sobre a bunda brilha vermelho conforme vida, e na HUD aparece um relógio pequeno legível ou abre maior ao tocar/segurar.
- Dentro do relógio tem números romanos de I a XX, de 1 a 20.
- Ponteiro grande aponta para o coração atual na fileira de corações dentro do relógio.
- Ponteiro pequeno muda conforme a quantidade de vida, apontando para o número romano igual ao HP atual.
- Sem mana, sem gotas azuis, sem horário dentro do relógio de vida. Horário/data/estação/clima só no widget do canto superior direito.
- Ao apanhar, relógio dá clarão/tique, ponteiros giram, coração apaga. Ao curar, ponteiro pequeno sobe e coração acende.

Inventário igual referência:
- Grade limpa com sprite grande legível de arma/armadura/material/poção.
- Borda de raridade em volta do slot: F cinza, S amarelo/dourado, SSR roxo brilhante, cores subindo por raridade.
- Qualidade em estrelas, quantidade, nível pequeno.
- Personagem chubby do lado vestindo item selecionado, girando.
- Carta embaixo/lado com nome, raridade, estrelas, dano, velocidade, recuo, peso, atributo, defeito e comparação com equipado.
- Abas Armas, Armaduras, Materiais, Poções, Diário. Texto sem cortar.

Menus igual referência:
- Pausa, Diário, Opções e Forja no mesmo estilo limpo moderno/retrô, pergaminho escuro translúcido, latão, textura pixel/dithering discreta.
- Diário com Receitas, Explicações, Habilidades/Fusões, Honra/Fama, Conquistas e ? com pista vaga.
- Forja escolhendo modelo/silhueta guia adaga/espada/katana/cimitarra/machado com dimensionamento, sem rabisco.

HUD igual referência:
- Botões em zona de polegar, limpos, Ataque grande, Rolar, Pulo, Aparar, ferramenta, Usar, Itens.
- Joystick sem pesar, minimapa topo esquerdo, relógio do mundo topo direito.
- Roda de armas com sprite grande, borda de raridade, estrelas e nível.
- Nada de HP/coração fora do relógio de vida.

Gráfico moderno tipo Genshin/Fortnite adaptado:
- Paleta controlada, luz quente do sol, sombra azul/roxo, rim light em player/arma/mobs, sombra de contato, bloom falso barato, neblina colorida, céu gradiente com lua/nuvens grandes, pólen/poeira mágica, folhas, vaga-lume, grama com vento em ondas, árvore balançando, água brilhando, vinheta leve.
- LOD, culling, atlas, instancing, textura 512/1024 mipmaps, sombra perto, partícula limitada, shader barato, qualidade adaptativa para S21+ Exynos/Mali.
- Gaia menos verde neon genérico, Mercúrio laranja/prata, mobs legíveis, player/arma iluminados e encaixados.

Entrega fotos/vídeo provando inventário, menus, HUD sem HP fora do relógio, relógio I-XX com ponteiro grande no coração e pequeno no número romano, roda, gráfico dia/entardecer/noite, player/mobs/arma com luz. Relatório com desempenho antes/depois e o que só eu confirmo no S21+.

Correção final do relógio: NÃO mostrar relógio de vida aberto/pequeno na HUD sem abrir. Na gameplay normal, vida se lê só pela intensidade do brilho vermelho do relógio atrás no personagem: forte vida cheia, fraco/pulsando vida baixa, clarão ao apanhar. Para ver número/coração, player abre o relógio; aí sim aparece mão segurando, romanos I-XX, ponteiro grande no coração atual e ponteiro pequeno no número romano do HP. Sem barra HP, sem coração solto, sem relógio de vida permanente na HUD.
