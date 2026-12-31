# Mundo aberto, andamento

Plano geral: `PROMPT_25_PLANO_MUNDO_ABERTO.md`.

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
