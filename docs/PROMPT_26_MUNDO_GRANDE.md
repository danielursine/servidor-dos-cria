# Pedido 26: faixa verde, beleza, biomas maiores e duas adagas (0.15)

Testei a 0.14 no S21+: não travou. Agora corrige o bug da foto anexada, essa faixa verde gigante de terreno/montanha esticada atravessando Gaia, deixa o jogo mais bonito e continua adicionando as paradas que já falei, em etapas que terminem com APK jogável porque meus tokens estão acabando.

Prioridade desta etapa, usando `/procedural-gen`, `/level-design`, `/performance-optimization`, `/game-visuals`, `/godot-3d-essentials`, `/godot-shaders`, `/game-feel` e `/godot-captura`:

1. Bug do terreno: nenhum chunk/LOD pode nascer como faixa esticada, parede lisa gigante ou montanha atravessando o caminho. Prove com foto no mesmo tipo de lugar e travessia Gaia → Mercúrio sem esse defeito.

2. Beleza/textura no estilo Zelda dark fantasy PS1 moderno: corrija textura esticada e repetida no chão, principalmente o chão laranja de Mercúrio, pedra de caminho gigante e montanha lisa com textura borrada. Use escala de textura certa por material, variação por seed, atlas/instancing e LOD para não pesar. Chão, caminho, pedra, madeira, grama, cristal, cogumelo e mercúrio precisam parecer do mesmo jogo: formas grandes e legíveis, cor de bioma, sombra/contato barato, névoa colorida e luz dia/noite sem lavar tudo. Nada de realismo errado nem textura genérica de asset solto.

3. Biomas maiores e sensação de lugar grande: aumente Gaia, Mercúrio e Vênus com chunks procedurais ao redor dos pontos desenhados à mão, mais caminhos, clareiras, ruínas pequenas, minérios, árvores/pedras/cristais/cogumelos e pontos de interesse por seed. Eu me sinto cercado pelas montanhas, então afaste/abaixe a parede de montanha perto da vila, abra o horizonte com camadas longe, névoa e silhuetas, e deixe montanha alta só como fundo/limite distante, não como cerca colada no jogador. Renderize/simule só perto e na frente da câmera para continuar sem travar no S21+.

4. Duas adagas de verdade: com uma adaga em cada mão, o efeito das duas tem que funcionar no ataque, cada uma com seu dano/efeito/desgaste/rastro. Se as duas forem adagas voadoras e eu tacar, as duas voam retas e voltam, uma de cada mão, sem uma cancelar a outra. Prove com vídeo curto: duas adagas com efeitos diferentes atacando e duas adagas voadoras sendo tacadas.

5. Se sobrar fôlego na mesma etapa, conecte Mercúrio → Vênus sem portal/tela preta reaproveitando o streaming da 0.14 e baixe as chamadas do desfiladeiro. Se não sobrar, pare no APK com bug corrigido, jogo mais bonito, biomas maiores/horizonte aberto e duas adagas funcionando.

Gere APK com a mesma assinatura, relatório curto com peso antes/depois no pior ângulo, o que entrou, o que ficou de fora e o que só eu confirmo no S21+. Portal só na caverna da aranha por enquanto. Depois desta etapa, a fila continua: água funda/nadar, casas/taverna/bardo, caverna da aranha, Vênus Romântico/abelha/fada/mel e o resto já registrado.
