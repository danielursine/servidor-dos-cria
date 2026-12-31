# Mundo aberto, andamento

Plano geral: `PROMPT_25_PLANO_MUNDO_ABERTO.md`.

## 0.20: Vênus vivo (etapa 5 do `PROMPT_27_CINCO_ETAPAS.md`)
- **Narciso, o Romântico Sombrio** (`romantico.gd`, `modelo_romantico.gd`, `ilusao.gd`, `espinho.gd`): lago novo a leste do templo. Fase 1 dança e reflexos; fase 2 (62%) pétalas teleguiadas e roseira que prende; aos 28%, golpe com Chipre encerra em conversa e dá a Floreio; sem Chipre vem a fase 3, corpo de raiz e coração à mostra. Pela força bruta caem o Coração Petrificado e a Faca Pétala (certa na primeira vez, metade das vezes depois). Volta em 4 dias.
- **Floreio:** receita na bancada depois da vitória (3 ferrões, 2 Chipre, 1 rosa carmim). Quem morre por ela chama 3 abelhas aliadas; o pesado chama 2.
- **Abelhas** (`abelha.gd`): enxame reaproveitado, no máximo 10, cinco prontas no carregamento. Quatro colmeias (`colmeia.gd`): frasco vazio vira mel (cura, fôlego, tira veneno), pancada solta favo, agachado ou de noite ninguém acorda. Enchem no dia seguinte.
- **Fadas** (`fadas.gd`, `fada_solta.gd`): duas chamadas e uma luz para o bando todo. Jarro de mel prende uma, que vale lanterna no cinto; usar solta ali, chamar traz de volta.
- **Noite** mais escura nos três mundos; cogumelo e cristal acendem mais.
- **Testes que não rodavam:** `agua`, `casas` e `toca` estavam escritos e fora da lista desde a 0.17. Entraram agora. Acharam uma coluna no meio da galeria da toca e cinco pessoas em casa de três camas; os dois corrigidos.
- **Peso no pior ângulo de Vênus, Alto (triângulos / chamadas):** 0.15 217.825/109, 0.16 214.414/106, 0.20 211.792/113. Lago com o chefe 104.576/109. Quatro abelhas chamadas de uma vez: 0,5 ms aqui.
- **Provas:** `cenario=narciso`, `romantico` (`so=chipre`), `noite5` (`so=gaia|mercurio|venus`), `colmeia`; filmes `q1` a `q7`; teste `venus_vivo`.
- **De fora:** abelha não poliniza nem constrói; o lago não reflete o Narciso de verdade.

## 0.19: caverna da aranha (etapa 4 do `PROMPT_27_CINCO_ETAPAS.md`)
- **Entrada:** `BocaCaverna` no buraco da serpente de duas cabeças, só depois dela morta. É o único portal: fade curto, como porta de casa. `Caverna` estende `Sala` e fica 200 m abaixo de Mercúrio.
- **Forma:** salões e galerias num campo de distância (`medir`), chão e teto numa malha em cinco pedaços. `chao()`, `teto()` e `beira()` saem da mesma conta que a malha. Na beira a malha pode dobrar e por isso é pintada dos dois lados.
- **Luz:** `Ambiente.na_caverna` (1 breu, 2 com luz) e `LuzDeMao` (lanterna de cinto, 45 de ouro com Dolon; acende sozinha, também de noite na rua).
- **Bichos:** `Aranha` (pendurada no teto, cospe teia, morde com veneno), `Filhote` (ninhada de no máximo 8, reaproveitada; gruda até três, solta rolando ou batendo), `Ovo` (acorda a 7 m, choca em 6,5 s), três goblins. O dia guarda o que já foi colhido e morto (`Jogo.d.toca`).
- **Aranha Rainha:** duas fases; chão, parede, teto, chuva de teia, ovo que cura, queda com aviso. Tiro certeiro derruba do teto. Teia aparada volta e prende. Fugir devolve a vida a ela.
- **Tesouro:** seis veios de Chipre entre o salão e o fundo, Espada Senhor das Aranhas e couro cifrado. Decifrar na bancada (3 sedas) dá o lança-teias e o projeto do Colar da Aranha.
- **Peso dentro (triângulos / chamadas):** até 90.766/103. Fora nada mudou.
- **De fora:** armadura da Aranha Rainha que invoca filhotes (precisa passar pelo método da armadura) e subir parede com o colar.
- **Provas:** teste `toca`; `cenario=toca`, `aranhas`, `rainha`, `teiavolta`; filmes `l1`, `l2`, `l3`.

## 0.18: casas, taverna e bardos (etapa 3 do `PROMPT_27_CINCO_ETAPAS.md`)
- **Entrar:** as 8 casas fechadas de Gaia e Mercúrio têm porta. `PortaCasa` ergue a sala em etapas quando o jogador chega a 15 m e a solta a 28 m; entrar é um piscar de 0,14 s. `Sala` fica 200 m abaixo da rua, no mesmo x e z, uma malha só e três luzes sem sombra. Dentro, a rua não é desenhada; `Mundo.sala` diz onde o jogador está. O save guarda a calçada, nunca o lado de dentro.
- **Gente:** `dentro` em `dados/npcs.json` ([das, até, casa]). Almoço, taverna à noite, cama às 22h30. Só quem está na sala aberta existe; os outros são um nome de casa. Quem chega entra pela porta, um por vez.
- **Tavernas:** Zefa e Lino no Javali Manco (Gaia), Ênio e Melina no Sino Rouco (Mercúrio). Comer cura por 6 de ouro, rodada por 20 melhora a relação. Alaúde: duas canções nossas, geradas por conta (corda dedilhada), ouvidas também na praça das 14h às 18h e baixinho pela porta.
- **Roubo e briga:** o rótulo diz se alguém está vendo. Visto, cada um reage pelo seu jeito e o guarda espera na rua; escondido, o dono só dá falta. Cada gaveta uma vez por dia (`gavetas` no save). Dono com relação -60 tranca a porta.
- **Câmera:** dentro de casa ela não gira sozinha, só sobe e se aproxima.
- **Provas:** `cenario=furto` (entrar, dormir, roubar, brigar, desmaiar, sair), `cenario=casa` com `so=<sala>,<hora>`, filme `kd`, `t_casas`.
- **De fora:** Vênus não tem casa fechada; vizinho não entra na casa do outro; sem porta de quarto.

## 0.17: água funda e nado (etapa 2 do `PROMPT_27_CINCO_ETAPAS.md`)
- **Água:** `dados/mundos.json`, chave `aguas` (nível, trechos com raio e fundo, trapiches, o que nasce no leito). `Agua.cavar` abre o leito no próprio terreno; `Agua` faz a lâmina numa malha só. Gaia ganhou um lago de 5 m de fundo a oeste e um rio que sai dele. Quadras, enfeites e plantas desviam sozinhos.
- **Nado (`jogador.gd`, `_ver_agua` e `_nadar`):** passou de 1,25 m, boia. Segurar Rolar ou Agachar mergulha; Pulo sobe ou salta para o trapiche. Fôlego volta em cima, gasta só embaixo (uns 15 s) e, no fim, o corpo sobe sozinho, sem dano. Clipes de nado do UAL1 (CC0) somados a `movimentos.res`.
- **Câmera:** a lente fica ou acima ou abaixo da lâmina, nunca cortando, e sempre a 0,3 m do leito.
- **Bicho e gente a pé** param na margem (`Mundo.alaga`).
- **Mercúrio líquido** segue em `pocas`/`riachos`: não boia, queima e envenena.
- **Provas:** `cenario=nado` com `so=0` e `so=1` (18 travessias), `cenario=agua` (fotos), filmes `kb` e `kc`, `t_agua`.

## 0.16: Mercúrio → Vênus a pé (etapa 1 do `PROMPT_27_CINCO_ETAPAS.md`)
- **Ligação:** segunda entrada em `dados/terra.json`. `Terra.passos` guarda todos os desfiladeiros de pé desde o começo; `_escolher` diz qual vale (o da boca mais perto). A saída de Mercúrio é pelo norte, atrás da torre; o requisito continua sendo a Serpente. Nenhum portal entre planetas.
- **Chamadas:** desfiladeiro numa malha só, enfeites assados em três, e `Vulto` junta cada vila vista de longe numa malha. No caminho Gaia → Mercúrio o pior caiu de 172 chamadas (ver medida abaixo).
- **Forja:** ao soltar Gaia, a forja sai da árvore inteira (`Terra.guardar`) e volta pronta (`devolver`). Quem começa em outro mundo já a ergue com a tela coberta. O tranco de 90 ms sumiu da lista de etapas.
- **Peso no pior ângulo, Alto (triângulos / chamadas), 0.15 → 0.16:** Gaia 169.386/105 → 170.667/106. Mercúrio 175.590/123 → 167.975/134. Vênus 217.825/109 → 214.414/106. Desfiladeiro novo: até 182.825/146.
- **Provas:** `cenario=terra` com `so=venus,0..2`, `cenario=anda2`, filme `ka`.

## 0.15: faixa verde, biomas maiores e duas adagas (pedido em `PROMPT_26_MUNDO_GRANDE.md`, espera o teste do Daniel)
- **Faixa verde, causa:** a parede do desfiladeiro terminava no ar a 13 m do caminho, sem nada atrás. Vista da vila era uma fita esticada. Agora o morro é fechado e desce até o chão dos dois lados (`passo.gd`), e a terra continua fora do mapa (`Chao.arredor`). O teste `terra` reprova beirada no ar e triângulo com mais de 20 m no desfiladeiro.
- **Tamanho:** Gaia 160 para 280 m, Mercúrio 190 para 300, Vênus 180 para 280. O desenhado à mão ficou onde estava; em volta, `regioes.gd` sorteia por semente mata, clareira, pedreira, roda de pedra, cogumelal, ruína e cristais, com vereda até cada um. O mapa explorado do save antigo é reposicionado.
- **Horizonte:** três camadas de silhueta com névoa (`Ambiente._serra`), mata em imagem do outro lado da beira. A montanha não cerca mais a vila.
- **Textura:** escala por material no chão e no desfiladeiro, segunda leitura virada para quebrar repetição, ladeira pintada pelo lado, sem a rachadura preta gigante de Mercúrio.
- **Peso no pior ângulo, Alto (triângulos / chamadas):** Gaia (0, 14) 167.532/103 para 169.386/105. Mercúrio (0, -12) 165.974/113 para 175.590/123. Vênus (20, 10) 212.703/104 para 217.825/109.
- **Carregamento:** terreno e enfeites viraram etapas menores. A obra da forja ainda é uma etapa só, de uns 90 ms aqui; por isso `SOLTA` foi de 92 para 150 m, e ir à vila vizinha e voltar não a reconstrói.
- **Duas adagas:** cada mão tem dano, natureza, óleo, desgaste e rastro próprios. No golpe das duas juntas a esquerda bate por si, com metade do dano (a conta que já valia). O primeiro óleo vai na direita, o segundo na esquerda. Duas adagas arremessadas saem juntas e cada uma volta para a sua mão; a trajetória aprovada não mudou.
- **Medido aqui, não no celular:** maior etapa por quadro 40 ms na ida e 4 ms na volta.
- **Provas:** `cenario=belo` (`so=gaia`, `mercurio`, `venus`, com `noite`), `cenario=maos`, `cenario=anda`, filmes `k7`, `k8`, `k9`, testes `terra` e `regioes`.
- **De fora:** Mercúrio → Vênus ainda por portal; chamadas do desfiladeiro não baixaram; a obra da forja em etapas.

## 0.14: Gaia mais leve e travessia Gaia → Mercúrio (espera o teste do Daniel)
- **Peso no pior ângulo, Alto:** Gaia (0, 14) de 319 mil a 323 mil triângulos e 135 a 138 chamadas para 167.532 e 103. Mercúrio (0, -12) de 274 mil a 293 mil e 140 a 151 para 165.974 e 113. Vênus (20, 10) de 321.594 e 149 para 212.703 e 104. No desfiladeiro, até 131 mil triângulos e 173 chamadas.
- **De onde saiu o peso:** cenário só perto e na frente da câmera, sombra curta, bicho e gente longe com malha simples.
- **Como liga:** `scripts/mundos/terra.gd` segura o mundo de agora, o vizinho e o desfiladeiro (`passo.gd`, 80 m). O mundo de agora fica sempre no zero: ao passar o arco, tudo se desloca de uma vez, câmera e rastro inclusive.
- **Carrega** o vizinho a 64 m da boca, em etapas curtas por quadro (`Mundo.adiantar`); pintura, estátua e gruta em segundo plano (`Obrando`). **Solta** a 92 m, poucos nós por quadro, guardando lugar e vida de cada bicho e o que já foi colhido.
- **Procedural:** pedaços de 16 m, cada um com a semente dele, em `dados/terra.json`. A mesma semente dá o mesmo caminho dos dois lados. Ponte, riacho e arco em ruína são à mão.
- **Porta:** a barreira de madeira de Gaia abre com a primeira peça forjada, como antes. Quem já esteve em Mercúrio passa sempre.
- **Medido aqui, não no celular:** maior etapa por quadro cerca de 33 ms no carregamento, menos de 10 ms ao cruzar.
- **Provas:** teste `terra`; `cenario=terra` (`so=0`, `1`, `2`: fotos e peso no caminho), `cenario=anda` (ida, salvar no meio, continuar e voltar), filmes `k4`, `k5`, `k6`.
- **De fora:** Mercúrio → Vênus continua por portal com tela escura. No desfiladeiro não há bicho nem minério. Mapa grande ainda é por mundo.
- **Para ligar o próximo:** nova entrada em `dados/terra.json`. `Terra` hoje usa uma ligação por vez (`liga`): com duas, precisa escolher a mais próxima do jogador.
