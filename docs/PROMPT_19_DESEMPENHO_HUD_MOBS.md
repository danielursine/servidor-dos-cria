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
