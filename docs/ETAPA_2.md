# Etapa 2: andamento

Pedido: `docs/PROMPT_13_ETAPA_2.md`. O player não muda. Nada de APK antes do sim do Daniel.

| Item | Situação |
|---|---|
| 1. Configurações | feito, falta provar no S21+ |
| 2. Explosão do ataque aéreo | feito |
| 3. Chão, lua, cogumelos | feito |
| 4. Ferreiro contratado | feito |
| 5. Morcego, dente, vampirismo | feito |
| 6. Dicas na forja | feito |
| 7. Modelos baixados | licença pendente |

## 1. Configurações
- `scripts/nucleo/ajustes.gd`: o que se regula, os níveis e os seis degraus do Automático.
- `scripts/nucleo/medidor.gd`: mede o quadro; desce após 3 s lentos, sobe só após 45 s de folga, e espera mais a cada subida que não segura.
- `scripts/input/acoes.gd`: `mapear()` troca o botão; se já era de outra ação, as duas trocam entre si.
- `scripts/ui/editor_toque.gd`: arrastar botões; `scripts/ui/efeitos_tela.gd`: aberração e visão do cogumelo, abaixo do HUD e só quando há efeito.
- O "bloom" é pintado (auréola em volta de cada luz), não é passada de tela. "Textura" reduz o miúdo lido, não a memória.

## 2. Explosão do ataque aéreo
- `scripts/combate/explosao.gd` (desenho e som) e `recursos/sombreadores/{rachadura,pilar}.gdshader`. O dano fica em `Jogador._onda_no_chao`.
- Comum: raio 2,3 m, dano 1,5 vez. Forte: raio 3,6 m, dano 2,6 vezes, quebra defesa.
- Tipos: terra, fogo, veneno, slime, mercúrio, gelo, raio, sagrado, sombra, vento, peso, sono.
- Primeira versão reprovada na foto: rachadura parecia polvo e a poeira saía da cor da relva.

## 3. Chão, lua, cogumelos
- Chão: `terra_nua()` em `chao_cor.gdshaderinc` abre a relva em terra úmida; poça rasa e marca de roda molhada no `chao.gdshader`; em Mercúrio, basalto e líquen roxo.
- `scripts/mundos/enfeites.gd`: pedra torta, ruína caída, árvore morta, flor estranha e raiz. Uma chamada por tipo.
- `bruma.gdshader` (névoa rasteira colorida), `esporo.gdshader`, lua grande no `ceu.gdshader`, noite mais clara.
- Gruta (`Estruturas._gruta`): Gaia em (50,38), Mercúrio em (52,-60). A primeira versão tinha parede de tijolo e foi trocada por pedra bruta. O lado de fora foi refeito: tinha placas verdes lisas; agora a pedra quebra em pedaços menores e o musgo desce do alto.
- Cogumelo-do-Sonho: `coleta.json`, `materiais.json`, `alquimia.json`. Comer entorta cor, som e passo por 20 s; 45% de chance de envenenar, senão devolve magia. O Diário só conta depois.
- `scripts/mundos/canteiro.gd`: planta, pedra e árvore a meia distância desenhadas em grupo. Pior ângulo, antes e depois da etapa: Gaia 182 para 167 chamadas, 179 mil para 242 mil triângulos; Mercúrio 231 para 212 chamadas, 185 mil para 244 mil triângulos.

## 4. Ferreiro contratado
- `scripts/npcs/encomendas.gd` (regras), `scripts/mundos/oficina.gd` (puxado ao lado da forja), `tela_encomenda.gd`, `tela_entrega.gd`. Fichas em `dados/npcs.json`.

| Quem | Nível | Fama | Contrato / dia | Especialidade |
|---|---|---|---|---|
| Nilo (Gaia) | 1 | 0 | 15 / 6 | nenhuma |
| Dora (Gaia) | 2 | 4 | 70 / 18 | lâmina |
| Tales (Mercúrio) | 3 | 9 | 160 / 32 | impacto, escudo, armadura |
| Ismene (Mercúrio) | 4 | 18 | 420 / 55 | lâmina, magia, joia, arco |

- Uma bigorna de ajudante; duas com o upgrade Quartos. Fila de quatro pedidos por ferreiro.
- Turno das 6h às 12h e das 13h às 19h. Dormir conta as horas que faltavam. Uma hora do jogo são 30 segundos.
- A matéria sai do estoque quando o serviço começa. Sem matéria, o pedido espera e o próximo passa.
- Capricho, ritmo da casa ou pressa mudam tempo, sorte, cansaço e humor. Folga devolve o braço.
- Teto: Obra-prima. Lendária só na bigorna do jogador.

## 5. Morcego, dente, vampirismo
- `scripts/visual/modelo_morcego.gd` (desenho e poses), `scripts/combate/morcego.gd` (comportamento). Feito por código: os pacotes CC0 da lista não puderam ser baixados daqui.
- Dois em cada gruta, sempre. De noite, até dois em árvore longe da vila; com o Sol vão embora.
- Volta de ataque: rasante, grito, rasante, mergulho. Aparar derruba; mergulho errado o deixa no chão 2,2 s.
- Fogo, sagrado e raio ferem 1,6 vez e derrubam. Perto de lampião ou com lâmina em chama ele não ataca, e desiste depois de 7 s.
- Dente: 16% por morte, e o sétimo morcego sempre dá. Membrana: 70%.
- Vampirismo: dente em lâmina, ponta ou núcleo de adaga, espadas, lança, cajado ou orbe. Um gole cura 25% do dano, com teto de 8 e intervalo de 1,4 s. A ficha e o Diário só explicam depois do primeiro gole.

## 6. Dicas na forja
- `scripts/forja/dicas_forja.gd` e `dados/dicas.json`: vinte dicas de uma frase, no canto de baixo (320 px de 1280). Fica à esquerda no fogo e na bigorna, à direita quando a lista ocupa a esquerda.
- Cada dica pede prática de forja, e às vezes uma matéria à mão ou algo já anotado no Diário. Com prática zero, nenhuma aparece. Quem já fez a peça ou já descobriu o efeito não ouve mais.
- Não pega toque, não para o compasso, some em 5 a 8 segundos, com ao menos 11 entre duas. Cala durante o mergulho da têmpera.
- "Rever dicas da forja" no Diário. Liga e desliga em Configurações.

## 7. Modelos baixados
Nenhum dos três arquivos chegou ao projeto e nenhuma licença foi lida. Situação em `docs/ASSET_CREDITS.md`. Nada deles está no jogo.

## Desempenho da etapa
Qualidade Alta, 11h, vilas, os mesmos quatro ângulos.

| Lugar | Chamadas antes | Chamadas agora | Triângulos antes | Triângulos agora | Vídeo antes | Vídeo agora | Meta de chamadas |
|---|---|---|---|---|---|---|---|
| Gaia, pior ângulo | 182 | 167 | 179 mil | 246 mil | 76 MB | 79 MB | 127 |
| Mercúrio, pior ângulo | 231 | 220 | 185 mil | 257 mil | 85 MB | 88 MB | 180 |
| Forja, fole / martelo / têmpera | 30 / 34 / 44 | 30 / 34 / 44 | | 2,2 / 4,1 / 2,8 mil | | 83 MB | 33 |

O pior ângulo em chamadas e o pior em triângulos não são o mesmo. Metas ainda não alcançadas.

Mercúrio às 22h, por qualidade:

| Qualidade | Chamadas | Triângulos | Escala 3D | Vídeo |
|---|---|---|---|---|
| Baixo | 102 | 120 mil | 0,6 | 83 MB |
| Médio | 141 | 218 mil | 0,8 | 88 MB |
| Alto | 145 | 239 mil | 1,0 | 88 MB |

Medido por contagem, sem placa de vídeo. Quadros por segundo e calor só no S21+.
