# Segundo prompt: correção e suco

> O texto chegou cortado no fim, no meio da seção 10.

Claude, testei no celular. O ambiente melhorou, mas agora quero correção e suco, não só sistema. Alvo oficial: Zelda dark fantasy de PS1 moderno. Aventura legível e charmosa, vila viva, item maluco que combina com o mundo, castelo torto, goblin, mago, céu roxo/azul, lua grande, vórtice mágico, modelos chunky low poly, textura pixelada com dithering e neblina colorida, mas luz, animação, câmera, HUD, dia/noite, NPC com rotina e desempenho modernos no Galaxy S21+.

Não apague skill nenhuma. Use game-visuals, godot-3d-essentials, godot-shaders, godot-animation, game-feel, game-ui-ux, godot-ui-control, godot-audio, audio-design, camera-systems e performance-optimization. Se skill/MCP de sprite estiver instalado, use para teste pequeno com custo estimado antes. Não peça nem exponha API key/token.

1. BUG GRAVE: textura preta
Nas minhas fotos, bigorna/bancada de forja, cama, suporte de armas, barril de têmpera, peça na bigorna, relógio de vida e silhueta da espada no resultado aparecem pretos ou quase pretos. NPC à noite também vira silhueta preta sem leitura.
Corrija a causa: material sem textura, normal invertida, shader sem luz, sombra/oclusão exagerada, textura não importada, UV quebrada ou face virada. Prova com fotos nos mesmos ângulos: forja de dia, forja à noite, bancada com peça visível, cama, suporte, relógio aberto e NPC à noite com rosto/roupa legíveis. Nenhum objeto importante pode ficar preto puro.

2. Player novo: proporção Zelda, não chibi, não magro cansado
Refaça sprite/modelo do player pelas referências que eu mandei. Jovem ferreiro herói com proporção tipo Zelda: corpo de aventureiro, cabeça menor que chibi, rosto determinado e saudável, cabelo preto bagunçado, bandana azul escura apagada, camisa off-white suja com manga dobrada, harness/avental de couro marrom gasto, calça escura, botas marrons, uma luva, martelo na cintura.
Não quero fofo demais, não quero magro e cansado, não quero boneco de brinquedo. Silhueta chunky low poly PS1 moderno, textura hand-painted com cor apagada, animação com peso.
Relógio de bolso de latão fica atrás, no cinto sobre a bunda/cintura traseira, brilhando vermelho para ver a vida em terceira pessoa sem abrir o relógio: forte com vida cheia, fraco/pulsante com vida baixa, clarão e tique ao tomar dano.

3. Relógio aberto de verdade
Ao abrir, nada de zoom absurdo com fundo preto. Relógio inteiro visível, caixa de latão, tampa, corrente, mostrador de pergaminho, algarismos, ponteiros, hora do mundo legível, ícone sol/lua e corações de vida. Sem mana no relógio e sem gotas azuis. Conceito idêntico à referência: mão segurando relógio de bolso, mostrador com algarismos romanos, ponteiro apontando para o número da vida no mostrador: os números do relógio são a vida atual, ponteiro gira conforme HP sobe/desce, com coração vermelho marcando o ponto e fileira de corações vermelhos/cinzas como leitura rápida. Mundo ainda aparecendo nas bordas.

4. HUD slim e botões estilizados
Referência aprovada é a HUD slim: minimapa pequeno de pergaminho com bússola, objetivo discreto, poções em losango no canto, arma equipada pequena, stamina fina, prompt de interação, rodapé de botões do GameSir. Horário fica no cantinho em widget parecido com a referência: mostrador sol/lua, hora grande, dia da semana/data, estação e clima, em latão/pergaminho dark fantasy. Não use HUD poluída com painel grande.
Botões da tela estilizados, nada de círculo transparente genérico: losango/círculo de latão e couro, ícone desenhado, rótulo curto quando precisar: Mover, Atacar, Forte, Defender/Aparar, Rolar, Pular, Usar, Mirar, Arma, Diário, Pausa. Estado apertado acende, cooldown mostra preenchimento. Com GameSir conectado, botões de toque diminuem/somem e rodapé mostra botões do controle.

5. Música e som
Coloque música de verdade: vila/campo calma, noite misteriosa, forja com música do ferreiro nascendo das marteladas, combate com tensão curta, jingle de descoberta/receita/XP/honra e som de UI. Sons: passo, pulo, rolamento, ataque cortando ar, acerto, dano, parry, coleta, mineração, lenha, fole, martelada perfeita/boa/erro, têmpera chiando, poção, NPC cumprimentando. Loop limpo, volume ajustável, transição dia/noite/forja/combate.

6. Animação e combate com suco
Animação está sem graça. Melhore personagem, NPC e mobs com antecipação, peso, recuperação e gesto legível.
Combate: rastro de ataque na lâmina/martelo com cor do material/efeito; efeito de acerto com faísca/corte/respingo; hitstop curtinho; número de dano subindo; crítico maior; veneno contínuo roxo/verde; cura verde; repulsão empurrando; parry com clarão e som metálico; inimigo piscando, recuando, caindo e virando drop; combo com variação de golpe.

7. Mobs, slime e armas
Melhore modelos/sprites dos mobs: silhueta reconhecível, cor do bioma, animação própria. Javali não pode ser vulto preto. Dodô, aranha, goblin, slime e boss com leitura imediata.
Ainda não achei o slime. Coloque slimes visíveis no mundo 1 perto de água/grama úmida, pulando e brilhando um pouco, drop claro. Diário registra depois que eu encontrar/matar.
Armas com fio, guarda, cabo, pomo, material e efeito legíveis na mão, inventário e carta do item. Nada de barra preta torta.

8. Forja: ritmo + variações de lâmina, não forma livre torta
Forja como minigame de ritmo satisfatório: aquecer com fole no ritmo e cor da peça; moldar com cada martelada como nota, julgamento perfeito/bom/erro, combo, faísca, som limpo/desafinado, música acelerando; temperar no tempo certo com vapor no ritmo.
Não deixe a lâmina totalmente moldável pelo player, porque fica tudo torto. Use liberdade guiada por variações legíveis. Sem menu inicial de espada/adaga/katana. Resultado nasce de quantidade/material + desempenho no ritmo + força/ponto das marteladas + têmpera + martelo usado.
Variações: pouca quantidade vira adaga/faca de garra/tantô; equilibrado vira espada curta/reta; martelada longa, fina e precisa com óleo vira katana sem querer; curva/rápida/material leve vira cimitarra; pesado/forte vira espada larga; desempenho ruim vira lâmina torta/mole/rachada/cega com defeito; excelente vira variação rara com atributo especial.
Peça visível na bigorna mudando com modelos bonitos, integridade/sustentabilidade como leitura de risco, resultado com raridade F a ZZZ, qualidade em estrelas, dano, velocidade, recuo, peso, atributo e defeito. Diário registra variação descoberta e pista da causa, sem receita pronta antes.
Martelo equipado muda forja e combate. Martelo de Hefesto: 13 de dano e 10% de chance de qualidade +2 estrelas.

9. Têmpera clara jogando
Água esfria rápido, endurece muito, fio forte, risco maior de trinca/entortar. Óleo esfria devagar, menos trinca, lâmina flexível, favorece katana/cimitarra. Neve dá dureza com fragilidade. Sangue de boss dá efeito estranho e risco. Água benta limpa impureza e pode apagar veneno. Mercúrio é instável/mágico/perigoso.
Na tela, leitura simples por cor/vapor/som/risco. Depois de usar, Diário desbloqueia explicação curta. Se trincou, mostra por quê.

10. Materiais, inventário, Diário, XP, habilidades e Honra
Prove funcionando: slime em sapato pula mais alto; lâmina com slime empurra; glândula de aranha envenena lâmina/flecha; teia vira arco/corda; armadura com veneno sem espinhos machuca o player, com espinhos devolve veneno; pena+garra de dodô faz adaga voadora; mercúrio instável/condutor.
Inventário mochilinha slim em landscape, GameSir/toque/teclado, silhueta com slots, abas Armas/Armaduras/Materiais/Poções, carta com raridade/qualidade/dano/velocidade/recuo/peso/atributo/defeito/comparação, equipar e usar poção.
Diário central: Receitas, Explicações, Habilidades/Fusões, Honra/Fama, Conquistas. XP é conhecimento e desbloqueia explicação depois da descoberta. Constelação: 30 parrys desbloqueia parry de contra-ataque; resistir a 300 aranhas/veneno desbloqueia resistência; fundir cria parry que devolve veneno; habilidade upa com uso. Honra sob
