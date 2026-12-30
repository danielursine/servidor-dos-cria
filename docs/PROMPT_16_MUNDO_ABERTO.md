# Prompt mestre — mundo aberto vivo, modelos conectados, armas certas

Contexto: jogo do ferreiro em Godot, player oficial aprendiz regata/bermuda, não trocar modelo/roupa/rosto/cabelo. Alvo visual Zelda moderno retrô PS1, pouquinho dark fantasy, bonito e legível no Galaxy S21+ Exynos/Mali com GameSir. Daniel testou e reclamou: armadura feia e não conecta no corpo, móveis ridículos, cajado feio, arco/besta/escudo/capacete não conectam e animação torta, bumerangue/adaga jogados errado, minério quadrado, baú ainda não guarda, mira/flecha esquisita. Corrigir de verdade com foto/vídeo prova, APK no fim de cada etapa grande, não esperar token acabar.

## 1. Mundo aberto de verdade
Transformar biomas em um mundo aberto conectado, não salas separadas: Gaia, Mercúrio/Hermes, Vênus/Afrodite, Ares, Júpiter, Saturno, Urano, Netuno, Plutão/Segredo ligados por caminho, ponte, caverna, rio, montanha, portão e boss que abre passagem. Explorar andando, correndo, pulando, rolando, escalando onde fizer sentido, voando com sandália, atalhos, segredos, vista bonita.

Técnica S21+: streaming por região/chunk, LOD, culling, instancing MultiMesh para grama/árvore/pedra, atlas, textura 512/1024 com mipmap, sombra só perto, qualidade adaptativa nas configurações, distância de visão ajustável. Medir draw calls/triângulos/FPS no pior ângulo de cada bioma. Plugin só se grátis, licença clara e leve; testar em branch separada antes de trocar terreno. Candidatos para avaliar, não comprar: LRD Living World Lite grátis, LiteTerrain, Open World Database da Asset Library. Se plugin pesar/quebrar mobile, fazer streaming próprio simples por região.

Gráfico melhor: paleta por bioma, luz sol/lua, sombra colorida azul/roxo, rim light player/arma/mob, sombra de contato, céu com lua/planeta grande, montanha em camadas, névoa colorida, grama balançando em onda, folha/pólen/vagalume, água brilhando, caminho legível, textura intencional pixel/dithering discreto. Silhueta primeiro: de longe player/mob/arma não vira mancha.

## 2. Tudo conecta no corpo
Regra de rejeição: flutuando, atravessando corpo, mão aberta colada, cabo fora da palma, capacete gigante, armadura caixa, escudo torto, arco sem corda na mão = reprovado.

Cada equipamento tem socket/ponto de encaixe provado em foto frente/lado/costas e vídeo idle/correr/pular/rolar/atacar:
- Armadura: base enviada KayKit Knight e packs novos, peitoral/ombreira/luva/greva separados, adaptados ao player 2, recoloridos por material. Nada de caixa marrom.
- Capacete: tamanho da cabeça, não gigante ridículo, rosto visível quando modelo pede, bandana/cabelo não atravessa.
- Escudo: antebraço, alça na mão, frente para fora, parry/bloqueio com impacto.
- Cajado: cabo longo bonito, núcleo/gema/cogumelo/flor conforme material, mão fecha no cabo, efeito na ponta.
- Arco: mão esquerda segura arco, mão direita puxa corda com flecha encaixada, corda dobra, flecha visível.
- Besta/crossbow: duas mãos, virote visível, recarrega, coice.
- Martelo/espada/adaga/machado/picareta: dedos fecham no cabo, polegar outro lado, martelo na cintura quando outra arma equipada.

## 3. Arco, besta e mira refeitos
Mirar não é só travar em mob. Botão/segurar mira: câmera aproxima sobre ombro, retículo centro, player vira para mira, arco levanta, flecha aparece encaixada, mão puxa corda até bochecha/ombro, corda e arco flexionam, soltar mostra flecha saindo com rastro/efeito do material, som, impacto no alvo/árvore/pedra, flecha finca ou quebra. Mira livre em árvore/minério/mob/objeto. Trava suave opcional, trocar alvo, sem prender câmera.
Besta: mirar, virote visível, tiro reto rápido, recarregar com animação, efeito por ponta/material.
Efeito flecha por material: veneno nuvem roxa, fogo trilha laranja/explosão pequena, slime repulsão, mercúrio faísca prateada, Chipre amizade/dano Ares, cogumelo sono sonolência, pena voo/retorno leve.

## 4. Adaga voadora diferente de bumerangue
Adaga: vai reta, ponta para frente, gira pouco ou nada, acerta, volta reta para mão com curva satisfatória curta, som corte/retorno, pega na mão. Não mesma animação do bumerangue.
Bumerangue: gira rápido no próprio eixo, trajetória curva ampla, volta girando, pode acertar vários no caminho. Modelo 3D bonito, banana/madeira/material legível.
Bumerangue NÃO vem com personagem. Só desbloqueia depois de matar boss macaco bananarangue no topo da árvore grande, que joga bananarangues e só morre com arco/arma à distância. Depois desbloqueia projeto bumerangue de outros materiais. Se tiver vários bumerangues, jogar vários ao mesmo tempo, máximo 5 voando.

## 5. Móveis, forja, baú, minério
Móveis ridículos fora. Usar pack medieval grátis CC0 enviado/baixado: mesa, cadeira, banco, cama, baú com tampa abrindo na dobradiça, estante, vela/lanterna, caldeirão, bigorna, bancada, tapete, barril/caixa. Recolorir nosso estilo, escala certa, colisão, pé no chão.
Baú guarda coisa de verdade: abrir, depositar, retirar, organizar aba, buscar, raridade/qualidade, save persiste. Upar forja aumenta tamanho físico da forja, quantidade de baús e espaço. Nível muda por fora e por dentro.
Minério/pedra: nada quadrado mal feito. Rocha irregular, veio/cristal do material brilhando, rachadura cresce a cada picaretada, faísca, pedaço cai, som pedra/metal. Árvore treme, folha cai, tronco corta em partes.

## 6. Noite em todos biomas
Goblin noturno e cogumelo alucinógeno spawnam à noite em todos os biomas, com variação de cor/material por bioma. Goblin rápido, desvio maior, 15 HP, se mata player rouba 1-4 itens, se player mata dropa faca rápida. Cogumelo alucinógeno brilha, efeito confusão/cor/pista, não só enfeite.

## 7. Missões por vila com contexto
Cada vila missão diferente fazendo sentido:
- Gaia: forja, madeira, slime, javali, primeiro pedido cliente.
- Hermes/Mercúrio: entrega rápida, dodô, pena, comércio, corrida, caduceu/cobra.
- Vênus: flor para amante, Fofúo, Chipre, ciúme, doce, pombo/cordeiro/lebre.
- Ares: guerra, escudo, javali forte, honra, ferido.
- Júpiter: raio, altura, sino/templo, estanho.
- Saturno: tempo, chumbo, velho, relógio, paciência.
- Netuno: mar, peixe, tempestade, neptúnio.
- Plutão/Segredo: morto, sombra, plutônio, medo.
Missão mostra objetivo, recompensa, relação NPC, honra/fama. NPC reage se apanhar com item da profissão, criança foge, amante segue/ajuda.

## 8. IA no jogo — Flow do Ferreiro e NPC, etapa separada
Não encher agora se travar resto. Desenhar arquitetura e modo teste:
- Flow do Ferreiro: jogo normal, mas na forja player pede para IA a arma que quiser em texto/voz, IA propõe nome, forma, material, efeito, defeito e custo dentro das regras do jogo. Player ainda forja no ritmo; IA não entrega arma pronta de graça. Se pedido absurdo, vira defeito/escória/efeito engraçado com explicação.
- NPC IA: personalidade, memória, relação, profissão, poder/vida, conversa, comércio/acordo, ação no mundo. Começar com NPC roteirizado inteligente e chave API opcional nas configurações, sem chave no código/save público, sem custo escondido, fallback offline com falas locais.
Entregar primeiro desenho e protótipo pequeno atrás de opção nas configurações, desligado por padrão.

## 9. Modelos, skills e plugins
Baixar mais modelos grátis com licença clara e registrar fonte/licença: móveis medievais, armas/arco/besta/escudo/cajado, armadura/capacete, animais, monstros, comida/material. Recolorir/proporção nosso estilo, reduzir triângulo/textura, foto grupo antes de pôr no jogo.
Instalar skills/plugins úteis no Claude se grátis e seguro: Awesome Gamedev Agent Skills bundle Godot, skills de personagem/animação já enviadas, Tripo CLI quando Daniel mandar modelo. Não instalar 60 skills inúteis, não apagar skills existentes sem Daniel mandar, não comprar plugin/modelo/assinatura.
Plugin Godot só grátis/licença clara/leve mobile: terreno/streaming, grama, céu/água, partículas, inventário se ajudar. Testar branch separada, medir S21+, remover se pesar.

## Entrega por etapa, APK sempre
Etapa A: equipamento conectado no corpo + arco/besta/mira + adaga/bumerangue. Vídeo e APK.
Etapa B: móveis/baú/forja upando/minério. Vídeo e APK.
Etapa C: mundo aberto conectado/streaming/gráfico. Vídeo travessia Gaia-Hermes-Vênus e APK.
Etapa D: missões por vila, goblin/cogumelo noite todos biomas. Vídeo e APK.
Etapa E: Flow do Ferreiro/NPC IA protótipo desligado por padrão. Vídeo e APK.
Nunca terminar token sem mandar APK da etapa pronta.
