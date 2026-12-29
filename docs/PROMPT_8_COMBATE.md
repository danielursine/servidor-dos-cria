# Pedido 8 — mundo aberto, combate e proficiência

Claude, adiciona isso ao desenho do jogo e já implementa a base jogável nesta etapa de qualidade. Quero action RPG com ação complexa, exploração e batalha divertidas de verdade, qualidade de animação/efeito digna de jogo grande tipo Monster Hunter, mesmo com gráfico simples. Não quero só apertar Ataque e ver número subir.

Mundo e biomas:
- Quando eu falo mundos é só para separar por tema. Não são outras dimensões separadas sem conexão.
- Quero biomas num mundo aberto grande, o maior que der sem travar e sem esquentar o Galaxy S21+ Exynos/Mali.
- Gaia, Mercúrio/Hermes, Vênus, Marte, Júpiter, Saturno, Urano, Netuno, Plutão/Segredo como biomas/regiões conectadas por caminho, ponte, caverna, rio, montanha, portão ou boss que abre passagem.
- Mundo grande com streaming/LOD/culling/instancing/atlas/qualidade adaptativa. Longe simplifica, perto bonito. Vila, forja, lago, floresta, ruína, castelo torto, montanha, caverna e pontos de interesse visíveis de longe para explorar.
- Exploração divertida: subir, pular, rolar/desviar, nadar raso se der, coletar, mirar árvore/minério, segredo, atalho, NPC com rotina, dia/noite mudando perigo/oportunidade.

Combate complexo e combos:
- Combo leve no chão com variação por tempo do toque: 1 golpe, 2 golpes, finalizador diferente. Segurar Ataque carrega forte. Soltar no tempo certo muda finalizador.
- Pular + atacar dá animação diferente: golpe aéreo descendente, com rastro, impacto no chão, poeira/onda pequena, dano/recuo próprios. Pular + forte vira mergulho pesado com tremida leve e área pequena.
- Desvio/rolada de verdade: personagem se joga, rola, levanta pronto, com invencibilidade curta e recuperação justa. Botão de desvio/dash separado ou mesmo botão com toque/direção; se desviar/dash + atacar, sai ataque com dash: avanço rápido, corte atravessando, rastro longo, som de vento, termina atrás/lado do inimigo se acertar.
- Aparar no tempo certo abre contra-ataque manual apertando Ataque na janela. Depois de conseguir contra-atacar 30 vezes, desbloqueia habilidade: aparar perfeito já contra-ataca automaticamente. Isso entra no Diário/constelação, com progresso escondido revelado em conquista.
- Travar/mirar inimigo opcional sem prender câmera, troca de alvo, inimigo piscando/recuando/caindo/virando drop, número de dano, crítico, veneno contínuo, cura, repulsão, hitstop curto, tremida leve, som de impacto por material.
- Cada arma muda combo/efeito: espada arco limpo, katana corte rápido fino, cimitarra giro curvo, espada larga lenta pesada, adaga rápida curta, machado impacto/lasca, picareta perfuração/faísca, martelo esmagamento/onda, arco flecha com rastro, adaga voadora volta, bumerangue de banana gira e volta.
- Efeito por material/atributo já na base, mesmo simples: fogo rastro laranja e explosãozinha de fogo no impacto; veneno roxo/verde e nuvem pequena; slime verde repulsão elástica; mercúrio prateado instável com faísca; gelo azul cristal; raio amarelo choque curto; sagrado branco/dourado; sombra roxo escuro. Efeito bonito, legível e barato, sem encher tela.

Proficiência pelo uso:
- Quanto mais pula, corre, desvia/dash, apara, contra-ataca, corta, minera, forja, luta e resiste, mais eficiente fica naquela ação.
- Exemplos: correr muito aumenta fôlego/velocidade um pouco; pular muito melhora altura/controle aéreo; desviar muito reduz recuperação e aumenta distância; aparar muito abre janela de contra-ataque; 30 contra-ataques desbloqueia contra automático; resistir a veneno/aranhas desbloqueia resistência; forjar muito melhora chance de qualidade.
- Progressão escondida, revelada em conquista/Diário, sem barra chata na HUD. XP é conhecimento: aprender/desbloquear gera XP e explicação depois.

Animação/efeito qualidade:
- Esqueleto/movimento sem boneco cagado: antecipação, impacto, recuperação, peso, pé plantando, corpo inclinando, arma encaixada na mão, objeto sem atravessar chão/corpo, relógio na bunda visível, bandana balançando.
- Efeitos dignos de AAA adaptados ao celular: rastro da ponta da lâmina, partículas de impacto, poeira, faísca, folha, onda no chão, flash de parry, brilho carregando forte, som por material, hitstop, tremida leve, câmera acompanhando sem enjoar.
- Se eu mandar exemplos de animação depois, use como referência de pose/tempo/impacto, sem copiar personagem/arte de outro jogo.

Desempenho:
- Mundo grande sem travar/esquentar S21+: streaming por região, LOD, culling, instancing grama/árvore/pedra, atlas, textura 512/1024 mipmaps, sombra perto, partícula limitada, shader barato, qualidade adaptativa.
- Relatório com chamadas/triângulos/memória no pior ângulo de Gaia, Mercúrio, forja e combate com vários mobs. Não declare FPS/calor sem medir no S21+.

Prova obrigatória em vídeo curto: explorar bioma aberto, correr/pular/rolar/dash, combo chão, pular+atacar, dash+atacar, aparar+contra manual, forte carregado, arma de fogo com rastro/explosãozinha, arma veneno/slime/mercurio com efeito diferente, mob reagindo/morrendo/drop, Diário mostrando habilidade/proficiência desbloqueada.
Prioridade: combate divertido e animação primeiro, mundo/bioma grande sem travar depois, efeitos por arma junto. Não quebre forja, HUD, relógio de vida sem HP fora, roda com raridade e inventário/menus das referências.
