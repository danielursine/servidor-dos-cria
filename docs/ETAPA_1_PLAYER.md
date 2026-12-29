# Etapa 1: player, mão, arma e animação

Situação: player oficial é o aprendiz de regata e bermuda (escolha "2" do Daniel). Rig, mão e movimentos prontos, com vídeo, **aprovado pelo Daniel "por enquanto"; "Não troca player." (docs/PROMPT_13_ETAPA_2.md)**. O estado atual está na última seção; o resto é histórico.

## Por que trocar a base
O modelo Tripo é uma peça só: mão sem dedos separados, cabo atravessando o punho, manga soldada na camisa.
Pele e pesos já foram remendados (`ferramentas/personagem/pele.py`), e a mão continua sem ter como fechar no cabo.

## Base escolhida
Corpo do pacote Universal Base Characters, de Quaternius, edição Standard. A licença que vem junto do arquivo é CC0 1.0.
Esqueleto espelhado, clavícula, três juntas por dedo, 12.566 triângulos no corpo (os cobertos por roupa saem).
KayKit Adventurers (CC0) fica como fonte de tempo e pose: 76 clipes, que precisam ser convertidos para o esqueleto novo. A mão dele é uma bola: não serve de corpo.
O modelo Tripo vira só referência de cor, roupa e rosto.

## Passos, um de cada vez, cada um com foto antes do próximo
1. Corpo chubby em massa cinza: frente, lado, costas.
2. Roupa em peças separadas sobre o corpo: camisa, manga arregaçada, harness, avental, calça, botas, uma luva, bandana com nó, cabelo.
3. Mão e arma: punho fechado, ponto de pegada em cada arma, soquetes direito e esquerdo, martelo na cintura, relógio atrás.
4. Animação: parado, correr, parar, pular, rolar, combo, forte, aéreo, dash, aparar, dano, cair.

## Aprova se
- Silhueta reconhecível a 96 px de altura; cabeça entre 1/5,5 e 1/6 do corpo; barriga aparece de lado.
- Quatro dedos na frente do cabo, polegar fechando do outro lado, cabo na palma, em foto de frente, lado e cima, para espada, martelo, adaga, machado e arco.
- Braço levantado não move a lateral da camisa; nenhuma peça de roupa rasga nas 12 ações.
- Pé de apoio não desliza no vídeo.
- Relógio visível em idle, corrida e rolamento vistos de trás; martelo da cintura fora do corpo.
- Até 14 mil triângulos e 3 materiais no player com roupa.

## Reprova se
Arma flutuando, cabo fora da palma, mão atravessando o cabo, braço chiclete, manga puxando a camisa,
martelo da cintura dentro do corpo, relógio sumindo. Reprovou: volta ao passo 1 ou 2, sem remendo.

## Aprovação da base e condições do Daniel (palavras dele)
"Pode. Refaz o player sobre o corpo do Quaternius, começando pelo corpo chubby em massa cinza." Condições:
- Boneco pelado/magro é só esqueleto/massa, não é o visual final.
- Corpo final chubby herói jovem tipo Zelda, cabeça 1/5,5 a 1/6 da altura, barriga aparece de lado, braço/perna grossinhos, bota volumosa.
- Roupa em peças separadas: camisa off-white suja manga curta arregaçada, harness, avental, calça, botas, uma luva marrom, bandana azul escura apagada com nó atrás, cabelo preto bagunçado, relógio vermelho atrás no cinto sobre a bunda, martelo na cintura fora do corpo.
- Pegada aprovada só se dedo enrola cabo e polegar fecha outro lado em martelo, espada, adaga, machado, picareta e arco, foto frente/lado/cima.
- Nada de manga chiclete, camisa puxando, arma flutuando, cabo atravessando punho, pé deslizando, relógio sumindo.
- Entrega passo 1 massa cinza frente/lado/costas e espera minha aprovação antes de roupa/animação.
- KayKit só pose/tempo, Quaternius base, Tripo só referência cor/roupa/rosto.

## Estado
- **Massa cinza: reprovada pelo Daniel** ("abaixo de amador", sem referência, silhueta e gosto). Voltou à silhueta. Gerador: `ferramentas/personagem/corpo.py` (proporção pelos ossos), `corpo_escultura.py` (barriga, membros, rosto), `volumes.py` (bota, short e cabelo só como guia de silhueta, opção `--volumes`). O modelo ainda não entrou no jogo.
- Medidas: altura 1,72 m; cabeça 0,31 m (1/5,55, sem cabelo). Pele, olhos e sobrancelhas somam 14.318 triângulos: no passo 2, a pele escondida pela roupa sai para caber em 14 mil com tudo.
- Animação: Universal Animation Library Standard, Quaternius, CC0 1.0 (`License.txt` dentro do zip enviado pelo Daniel). 43 clipes com os mesmos nomes de osso; as rotações entram direto.

## Volta à silhueta (skill `personagem-3d`)
- Regra do Daniel: "referência aprovada, 3 opções de silhueta A/B/C, forma grande, rosto jovem/cabelo/bandana cedo, roupa em peças, rig limpo, mão/arma socket, animação com peso, luz de jogo na apresentação, critério de reprovação. Se foto parada estiver feia, não avança."
- **Agora: A (Zelda jovem), B (chubby fofo) e C (ferreiro forte) entregues para o Daniel escolher.** Gerador: `ferramentas/personagem/opcoes.py` e `rosto.py`; medidas em `docs/REFERENCIAS_HEROI.md`.
- São modelos parados, só para escolha: sem pesos de osso, sem animação e fora do jogo. Cada um tem 16.972 triângulos; o limite final é 14 mil.
- Depois da escolha: acertar o rosto e as emendas da opção, cortar triângulos, ligar ao esqueleto, provar a pegada das seis armas, animar em vídeo.

## Troca de método (decisão do Daniel, `PROMPT_10_GRATUITO.md`)
As silhuetas A/B/C esculpidas em `opcoes.py` ficam só como estudo de proporção. As novas A/B/C saem de peças prontas: corpo, cabelo e roupa modular do Quaternius (CC0), recoloridos, mais relógio, martelo e bandana nossos.

Roupa escolhida como base para A/B/C: **Peasant masculino claro** (camisa clara de manga arregaçada, cinto, calça larga, bota de cano dobrado). Plano: tirar o cadarço/cinto que não servem, recolorir calça para azul-carvão, somar X de couro, avental, luva esquerda, bandana, relógio atrás e martelo. A = cabeça maior e perna curta; B = A com barriga e bochecha; C = ombro e antebraço largos. Risco a provar em foto: o rosto da base é adulto; se não ficar jovem com olho, sobrancelha e proporção, troca a cabeça ou a base, sem remendo.

## Estado em 29/12/2026, plano definitivo recebido
- Silhuetas A/B/C já mostradas (estudo de proporção). **Reprovadas pelo Daniel** (ver abaixo).
- Movimentos separados por ação em `docs/MAPA_MOVIMENTOS.md`, com vídeo no manequim. Nada disso está no jogo.

## Decisão do Daniel depois do vídeo de movimentos
- "Silhuetas A/B/C reprovadas, horrorosas. Não usa nenhuma como visual final." `opcoes.py` e `rosto.py` não são mais base de nada visual.
- "Animação UAL2 aprovada no peso/tempo/mão."
- "Luva na esquerda dele por enquanto."
- "Monta player da base pronta vestida, sem esculpir silhueta feia, recolorindo para nosso ferreiro chubby Zelda moderno retrô, e mostra foto frente/três quartos/lado/costas antes de animar."
- O anexo com Peasant masculino, texturas, cabelos e licenças chegou na mensagem seguinte.

## Ferreiro montado na base pronta (aguardando o sim do Daniel, sem animação ainda)
- Gerador: `ferramentas/personagem/montar.py` (peças, rosto, proporção), `montar_cabelo.py`, `montar_acessorios.py`, `montar_cor.py`, `simplificar.mjs`, `gltf_pecas.py`.
- Pronto do Quaternius (CC0): cabeça, mãos, camisa, mangas, cinto, calça, botas, mechas do cabelo. A luva é a mão da base, com punho nosso.
- Nosso, peças simples: X de couro, avental, fivelas, bandana com nó, bolsa, punho da luva, relógio, martelo da cintura, remendo.
- Proporção por escala dos ossos, sem girar juntas: os clipes do UAL entram direto. Rosto: a cabeça pronta deformada (olho maior, nariz menor, bochecha), não esculpida.
- Medidas: 1,70 m com cabelo; cabeça 1/5,8; 13.999 triângulos; 6 materiais (a meta é 3: juntar na próxima etapa).
- Conferido só em foto parada de três poses (corrida, golpe, rolamento): roupa e acessórios acompanham. Avental entra na coxa quando o joelho sobe muito. Mão com arma e vídeo ainda não provados.
- Falta melhorar: manga curta por cima da manga dobrada (vem da roupa pronta), bota mais alta que a da referência, sem fivela, cabelo quase sem brilho.

## Ferreiro Quaternius vestido: REPROVADO pelo Daniel (`PROMPT_12_PLAYER_ORIGINAL.md`)
Parado. `montar*.py` não é mais base de nada visual. A base oficial volta a ser o primeiro player do jogo, sem trocar modelo, roupa, rosto ou cabelo.
Versões que já estiveram no jogo (dá para recuperar todas do histórico): `98875eb` blocos; `53f8e02` aprendiz de regata e bermuda (`57199ee`: mesmo visual, esqueleto novo); `2420da1` aprendiz de calça e manga; `141edf8` ferreiro chubby.
O Daniel respondeu **"2"**: aprendiz de regata e bermuda (`53f8e02`).


## Aprendiz de regata e bermuda de volta (29/12/2026)
Mesmo modelo, roupa, rosto, cabelo e pintura de `53f8e02`. Só mudou o que não se vê parado: esqueleto (53 ossos, 5 dedos por mão), pesos, e um remendo na bermuda atrás do martelo, que antes era soldado ao corpo e agora é peça separada.
- Tamanho: 8.846 triângulos no corpo, 282 no martelo da cintura (limite: 14 mil).
- Movimento: 33 clipes UAL1/UAL2 em `movimentos.res`, tocados por `scripts/visual/animador_clipes.gd`. Pé de apoio travado no chão por IK. Sem clipe, ainda na pose antiga: arco, relógio, bigorna e voo.
- Quem leva o corpo no golpe e no rolamento é o próprio clipe. O golpe para na frente do bicho em vez de atravessá-lo.
- Pancada leve dobra o tronco. Golpe com empurrão 8 ou mais (chefe, pesado) derruba: 1,85 s, sem levar dano no chão, e dá para sair rolando a partir de 0,95 s. Isso é regra nova de jogo, a confirmar com o Daniel.
- Mão: dedos resolvidos em volta do cabo para martelo, espada, adaga, machado, picareta e arco (`testes/boneco.tscn -- mao`).
- Martelo na cintura some quando o martelo está na mão; relógio vermelho atrás; relógio dourado da frente faz parte do modelo e ficou.
- Vídeo: cenários `prova1` e `prova2` de `testes/roteiro.gd`.

Testes que mudaram de limite, porque o corpo e o método mudaram: deslize do pé medido pela sola (média até 10 mm por quadro de apoio, antes a conta era pela pose escrita); pele até 11,5 cm de esticão ou 3 vezes (era 9 cm); rolamento até 5 cm, porque o martelo na mão raspa a grama por 3 quadros (o corpo fica em 1 cm); mergulho até 0,50 m por quadro.

Medido aqui, mesma cena e ângulos: Gaia de 157–180 para 151–172 chamadas, e cerca de 10 mil triângulos a menos. Mercúrio e forja não foram medidos nesta entrega. Nada foi medido no S21+.

Ainda feio: emenda visível na barra direita da bermuda, onde ficava o martelo soldado; peitoral equipado parece um bloco; na guarda bem baixa o cabo do martelo fica na horizontal; correndo no máximo o pé ainda desliza um pouco na chegada.
