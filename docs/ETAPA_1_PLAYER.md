# Etapa 1: player, mão, arma e animação

Situação: base proposta, aguardando o sim do Daniel. O player que está no jogo hoje está REPROVADO.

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
