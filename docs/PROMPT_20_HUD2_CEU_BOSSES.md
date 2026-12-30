# Pedido 20: HUD v2, controles, céu com rosto, mundo aberto, bosses

Andamento e divisão em etapas: `docs/ETAPA_20.md`. As duas primeiras seções repetem o pedido 19 (entregue na 0.10; ele testou: "nada a dizer, adicionar mais", crash da forja "não rolou").
Vieram duas imagens com o texto (fora do Git): vila torta de dia com um sol gigante de rosto e boca aberta, e a mesma vila à noite, roxa, com lua crescente gigante de sorriso serrilhado, cogumelos, cristais e fadas acesos.

---

# Prompt performance/crash forja/efeitos qualidade

Teste no celular: jogo continua fechando depois ir pra forja, bem pesado. Prioridade máxima antes feature nova.
1. Crash forja: reproduzir APK atual, log Android, relatório copiar, memória/som/shader Mali, entrar/sair forja 20x, forjar completo, save. Corrigir causa, não esconder. Modo leve forja continua.
2. Otimização real S21+ Exynos/Mali: frustum/occlusion culling só renderizar visão, LOD distância, instancing grama/árvore/pedra, streaming bioma, atlas, textura 512/1024 ETC2/ASTC, sombra perto só, partícula pool, NPC/mob longe dorme, física longe desliga. Medir FPS/frame time/draw calls/triângulos/memória pior ângulo Gaia/Mercúrio/Vênus/forja antes/depois.
3. Config gráfico: Baixo/Médio/Alto/Automático, efeitos faísca/fogo/fumaça/partícula, sombra, distância visão, grama, bloom fake, motion blur desligável, FPS 30/60. Baixo roda qualquer celular fraco, Alto bonito S21+.
4. Gráfico nível Genshin em técnica/sensação, não prometer AAA literal: paleta, luz suave, rim light, céu/nuvem, névoa colorida, grama vento, folha/pólen/vagalume, água brilho, trail/faísca limpa, hitstop, câmera. Efeito bonito barato, pool, sem encher tela.
5. Prova vídeo FPS overlay pior ângulo, entrar forja sem fechar, alternar Baixo/Alto mesma cena.
6. Minério melhorou nas fotos Etapa B; rachadura precisa acompanhar: orgânica irregular ramificada, brilho veio, pedaço solta, nunca quadriculada/pixel quadrado.
# Correções teste Daniel 30 dez — colisão, balanceamento, HUD

1. Colisão: mesa de arquearia atravessa personagem. Auditar todas mesas/bancadas/baús/forja/cama/prateleira/árvore/pedra/casa: colisão sólida, altura certa, sem atravessar, sem prender, pé chão, câmera não entra. Teste vídeo tentando atravessar cada móvel.
2. Balanceamento mobs nível: mob início morrendo fácil demais com martelo inicial. Colocar nível visível discreto nome/HP, escala HP/dano/defesa por bioma/distância, mob comum início exige combo/dodge, elite/boss muito mais. Martelo Hefesto 13 dano continua, não nerfar sensação; ajustar HP mob, defesa, comportamento, dano recebido, recompensa XP/drop por nível. Tabela antes/depois: goblin 15 HP, dodo 19, fraco 20 base, níveis superiores multiplicador claro. Testar tempo matar com arma inicial e arma boa.
3. HUD Zelda/Genshin original: slim, bonito, pergaminho/latão/couro, minimapa, relógio canto, roda arma sprite raridade estrela, poção, botões estilizados zona polegar, sem círculo genérico, sem coração/HP fora relógio costas. Daniel rejeitou referência HUD Muse 30 dez, escura/esquisita. Símbolo aparar/defesa não pode ser escudinho; usar faísca/parry, lâmina cruzada, olho, vento ou outro símbolo. Daniel vai pegar HUD pronta referência; esperar imagem dele antes fechar HUD.
4. Stamina bonita: barra curva moldura latão/folha, segmentos, verde brilha cheio, pulsa baixo, vermelho vazio, anima gastar/recuperar, não barra simples sem graça. Ícone corrida/vento pequeno.
5. Foto HUD parado/combate/roda aberta, vídeo gastar stamina até zerar e recuperar, S21+ legível.

Etapa B aprovada visualmente pendente Daniel. Não começar couro ainda. Prioridade crash forja/performance, HUD redondo referência Daniel, colisão mesa arquearia, mob nível balanceamento. Depois couro um conjunto foto.
# Fila jogo ferreiro 30 dez

Criativo já funciona bem segundo Daniel.
Agora: performance/qualidade/crash forja, HUD redondo, colisão, mob nível.
Depois: resto Vênus/vampiro/goblin/comestíveis/builds conferir e completar, mundo aberto conectado/streaming/missões, conjuntos armadura, ícone.
Novo protagonista/feminina/customização guardado plano B, não agora.
# HUD v2 aprovada + nome/fama forja
HUD v2 aprovada Daniel. Consumível botão único lateral, toque usa, segurar/arrastar troca consumível, quantidade/raridade, roda pequena. Inventário/menu/tempo pequeno cima esquerda, relógio vida cima direita, parry faísca, sem pena.
Mão relógio: trocar modelo quadrado. Usar mão/luva riggada player ou base CC0 mão, adaptar referência Muse, dedos naturais segurando relógio, animação abrir/fechar, foto/vídeo. Não sculpt zero feio.
Nome forja: player nomeia forja/loja, placa madeira entalhada, nome em mapa/menu/diário/pedidos. Fama/honra forja separada player: qualidade peças, pedidos, clientes, aldeões comentam nome, placa evolui, decoração/troféu, clientes melhores. Futuro multiplayer amigo ajudar na forja nomeada, deixar arquitetura save/ID forja preparada, não implementar multiplayer agora.
# Boss/vida/modelo/visão Terraria 3D
Boss barra vida grande topo centro, nome/nível, fases, dano branco/vermelho, some fora combate. Mob normal nível/HP discreto.
Modelo boss/mob feio não aprovar: referência, silhueta, base CC0/Tripo candidato, foto antes entrar, animação peso. Mais boss/miniboss depois mundo aberto, um por bioma, sem derrubar performance streaming/LOD/culling.
Visão final Daniel: Terraria 3D ferreiro sai mundo psicodélico maluco, testa, aprende, descobre, forja qualquer coisa, bioma conectado, boss/material/build emergente.
# Skill boss/mob bonito
Estilo bonitinho stylized, não realista, não quadradão duro. Referência primeiro, silhueta grande legível, forma redonda/orgânica, olho/expressão, cor bioma, material simples, animação peso antecipação impacto recuperação.
Claude não esculpe zero se ficar feio: base CC0, modelo baixado licença registrada, ou Tripo candidato Muse/Daniel, Claude limpa/rig/anima/reduz. Foto frente/lado/costas e vídeo idle/ataque/dano/morte antes entrar. Rejeitar quadrado, duro, genérico, textura suja, animação robô.
Performance+qualidade equilíbrio: triângulo/textura orçamento, LOD, culling, streaming, efeito pool, medir pior ângulo S21+.
Macaco miniboss árvore desvia ataca boomerang, só ranged, mecânica aprovada. Modelo gorila estilizado parecido energia, não copiar Donkey Kong literal pra publicar. Cobra duas cabeças sono/veneno mecânica aprovada.

Correção Daniel HUD: abertura consumíveis antiga boa, manter roda/abertura lateral, botão único troca. Tempo/dia pequeno manter perto menu/inventário. Cima direita relógio vida coração, brilho intensidade = vida, pulsa fraco vida baixa, clique abre mão relógio HP certinho. Batalha não precisa olhar relógio costas toda hora.
# Controles GameSir + mundo aberto + boss Vênus Romântico Sombrio
Daniel testou 0.10, nada a dizer, adicionar mais.
Controles: RT atacar, LT mirar arco/defender-aparar, B rolar, A pular, deslizar, agachar. D-pad baixo roda armas, direita roda consumíveis, cima relógio vida. Pause menu, Select mapa.
Mundo aberto conectado streaming performance.
Boss Vênus arquétipo Romântico Sombrio, sombra romântico quebrado, Narciso floresta reflexo lago. 3 finais, lutar sem ferramenta minério Vênus força bruta 3 fases. Elfo loiro belo idealizado pele clara, camisa imagem preta mais aberta, faixa vermelha intensa olhos, rosas cabelo, duas espadas finas guarda rosas desabrochando. Ataques passos dança ilusões flores.
Fase2 espinhos, rosas escuras lâminas/facas pétala teleguiadas várias, prende player dano+veneno romântico dano/prende espinhos roseira.
Fase3 corpo raízes espinhos flores mortas carne cristalizada, coração exposto vazio/petrificado, ataques agressivos descontrolados destrutivos.
Drop chance faca pétala teleguiada várias menor dano maior DPS ou espada. Ferreiro aprende arma nova matando boss/experiência, desfazer mesa ferramentas aprender tecnologia, assim boomerang/faca.
Barra vida boss topo nome/fase.
# Nova fase: caverna aranha, Vênus, teia, fada, lua, combate difícil
Minério Vênus difícil superfície, fácil caverna buraco sob cobra duas cabeças. Caverna escura goblins, aranha veneno/teia gruda, todos minérios até Vênus concentração sala boss.
Boss aranha gigante ovos quebráveis tempo justo, mini aranhas grudam player dano, boss teia prende player, refletir prende boss, dano alto sobe parede/teto joga ovos cura, bater derruba, veneno. Player aprende precisa imunidade veneno.
Matar conquista Senhor das Aranhas, armadura Aranha Rainha invoca mini aranhas pouca vida/dano veneno, respawn uma a uma 5s após todas morrem 5-10s, imunidade veneno. Atrás buraco minérios Vênus/próximo, baú Espada Senhor das Aranhas greatsword média, pulo+ataque teia espectral chão gruda perto, ataques veneno. Animação espada grande diferente, espada gigante Guts outro movimento lento dano bruto pesado puxar costas.
Baú receita criptografada lança-teias descrição grandes poderes grandes responsabilidades, descriptografar bancada, balançar/subir prédios, grudar mob, mecânica divertida Homem-Aranha. Cidade Fortuna deusa Fortuna prédios altos futura.
Receita colar aranha subir paredes imunidade veneno.
Caverna escura necessidade luz. Mel/doces Vênus, abelhas/colmeia minerar mel, abelha veneno drop ferrão espada. Romântico derrotado desbloqueia receita espada Floreio, ferrão abelha floreio forte invoca abelhas veneno cada mob mata, abelha menor menos dano/lag, otimizar pool/instância.
Romântico com minério Vênus derrota segunda fase diálogo outro drop, força bruta 3 fases.
Combate difícil complexo combos aprendizado, build ruim início não mata boss, otimizar sistema dificuldade.
Mel engarrafar sistema garrafa, vampiro sistema pendente conferir. Fada mob luminoso prender jarro mel levar, soltar brilha voa mesmo lugar, brilho colorido simples mistério. Noites mais escuras, cogumelos/cristais/fadas brilham. Lua Zelda antigo dark fantasy TikTok vibe.
Referências imagens atmosfera roxo névoa esqueleto xícara, mago pistola pixel, mago vórtice roxo, goblin bandana, Link guitarra humor música, copiar atmosfera não personagem/símbolo.

Lua tem rosto estilo Zelda antigo dark fantasy.

Teste Daniel 0.10 crash forja não rolou, manter monitor memória. Boomerang errado mão corrigir grip/socket rotação. Mercúrio líquido não parece líquido: metal prateado espelhado ondula bolha reflexo movimento, não lago cinza fosco. HUD v2 já prompt, implementar.

Visual alvo lua/céu: jogo ainda não está assim. Noite escura roxa névoa, lua gigante rosto sorrisão, vila torta silhueta, cogumelo/cristal/fada brilho, contraste claro/escuro, Zelda dark fantasy PS1 moderno. Foto antes/depois mesmo lugar dia/noite.
