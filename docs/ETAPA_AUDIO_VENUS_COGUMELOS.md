# Branch claude/audio-venus-cogumelos
Separada, a partir da 0.21 (`582f970`). Não mexe na branch da forja, na versão do APK, na assinatura nem no formato do save.

## 1. Áudio (primeiro commit)
- `scripts/nucleo/trilha.gd`: escolhe música e fundo pelo lugar, hora e luta; cruza uma com a outra; carrega em segundo plano e solta o que não toca.
- `scripts/nucleo/som.gd`: usa a gravação de `recursos/sons/sfx/NOME_1.ogg` (`_2`, `_3`...) e sorteia sem repetir. Sem arquivo, volta a sintetizar.
- Canais: Música, Ambiente (a rua, que a parede abafa), Dentro e Efeitos, com limite no fim. Opções > Som e jogo: três barras, volume geral e mudo. Mudo também na Pausa e na tecla N.
- Trocar uma música: ponha outro OGG com o mesmo nome em `recursos/sons/musica/`.
- Prova: `testes/filmar.sh som saida.mp4` grava vídeo com som.
- Dois sons que já estavam mudos na 0.21 voltaram: flecha explosiva e acender a lanterna.

### Falta ou é provisório
- As nove músicas são nossas, geradas por código: servem de lugar marcado até chegar trilha gravada.
- O FPS e a memória no S21+ só se medem no aparelho.

## 2. Sombra Romântica (segundo commit)
O Romântico de Vênus já existia na 0.21 (Narciso, no lago). Foi completado, sem criar outro chefe: quem já o venceu mantém o que ganhou.
- Três fases: dança com cortes; ilusões, espinhos, pétalas teleguiadas e perfume; roseira no corpo com o coração petrificado **enraizado no chão** (`coracao_raiz.gd`).
- Ponto fraco: enquanto o coração bate, o corpo sente 40% do golpe. Partido, ele cai por 3,4 s. Outro brota 9 s depois.
- Veneno romântico (`enamorado`): passo 28% mais lento e torto por até 4 s, sem tirar vida, com 5 s de respiro.
- Arena (`arena_romance.gd`): árvores de coração, doces, colunas, cidade grega acesa do outro lado do lago, pétalas e luz rosa e verde.
- Queda: Coração Petrificado; a primeira vez dá a Faca Pétala, depois a faca ou a Floreio. A receita da Floreio libera na bancada.
- Goblin não aparece mais durante luta de chefe.
- Corpo: a mesma base do jogo (Quaternius, CC0). Enfeites da arena são malhas do projeto.

## 3. Campo dos Chapéus, duendes e o back (terceiro commit)
Em Gaia, a sudoeste da forja: a trilha sai de perto do slime e vai até (-30, 76).
- Campo (`campo_cogumelo.gd`): chapéus gigantes, três casas de duende com janela acesa, névoa roxa e verde, esporo. O céu puxa para o roxo a qualquer hora.
- Chapéu Andante (`cogumelo_vivo.gd`): incha por 0,95 s, estoura e solta fumaça. Zonzo: comando invertido, cor trocada, metade dos sons errada e mira tremendo, por até 3,6 s, com 5 s de respiro. Rolar evita. A visão se regula em Opções > Tela > Visão do cogumelo.
- Duendes (`duende.gd`): quatro, com nome e fala. Agachado e com frasco vazio, dá para engarrafar um. Na bolsa, ou no toco da forja (usar a garrafa perto dela), a sorte é pequena: +5% de desvio, +15% na chance de queda, 12% de um item a mais, 7% de subir a qualidade na forja e +3% na lendária.
- Jambo, duende vendedor: cogumelos, erva-risonha, palha, pimenta-da-jamaica, gengibre, tomilho e frasco.
- Back: 2 erva-risonha e 1 palha, na mesa de madeira. 75 s de cor viva, bicho mais alto e brilho no que dá para colher. Não muda nenhum número de luta.
- O save ganha só marcas e itens novos; o antigo abre igual.

### Modelos provisórios
- **Duendes e Jambo**: base de gente do jogo (Quaternius, CC0), encolhida. Falta um modelo de duende com licença.
- **Chapéu Andante**: malha do projeto feita por código. Falta um cogumelo com pernas riggado.
- **Ícones** da erva, palha, temperos, garrafa e back usam ícones que já existiam.


# Parte visual: conto escuro e CRT

As imagens de referência não chegaram; foi feito pela descrição escrita. Aprovação visual é só do Daniel.

- **Lua e sol**: maiores, piscam, dão piscadela e olham para os lados. A cara muda: chefe em luta (olho aceso), Vênus (olho de coração e bochecha), campo dos cogumelos (espiral), madrugada (sono), resto do tempo (malícia de sempre). `Ambiente.humor()` e `ceu.gdshader`.
- **Olhos no céu**: só no Campo dos Chapéus (`magia`).
- **Vila de Gaia**: calçada de pedra na rua, seis tochas acesas e uma torre torta de telhado pontudo (`noite_da_vila.gd`). A emenda reta que aparecia no céu roxo sumiu.
- **CRT** (Opções, Tela): desligada, leve, média, forte, e curva da tela à parte. Linha, vinheta, brilho quente, grão, cor que escapa, cor cheia, pixel e pontilhado de PS1. Fica abaixo da HUD, dos menus e da ficha. Vem na leve; no gráfico Automático desliga sozinha se o aparelho sofrer. `crt.gd`, `crt.gdshader`.
- **Custo no pior ângulo da vila, à noite**: 159 para 162 chamadas, 171 mil para 188 mil triângulos. CRT forte somou uns 2% no computador de teste, que não tem placa de vídeo. O valor no S21+ só o aparelho diz.

# Música: conto escuro com instrumento gravado

As nove músicas de instrumento sintetizado saíram. Entraram dez, compostas para o jogo e tocadas por gravações CC0 (harpa, alaúde feito com strumstick, saltério, piano velho, sininho, sinos, flauta doce, ocarina, violino, cello). Um tema só, em ré menor, aparece no menu e volta em pedaços nos outros lugares.

| Lugar | Arquivo | O que toca |
|---|---|---|
| Menu | `menu` | caixinha de música sozinha, depois harpa, piano e cello |
| Gaia de dia | `gaia_dia` | harpa, flauta doce, alaúde |
| Gaia de noite | `noite` | piano espaçado, ocarina longe, sino |
| Vila, dia e noite | `vila` | alaúde, saltério, flauta |
| Taverna | `taverna` | alaúde do bardo, depois tambor e flauta |
| Mercúrio | `mercurio` | sinos de mão em cinco tempos |
| Vênus | `venus` | harpa em fá# menor, violino, coração |
| Campo dos Chapéus | `cogumelos` | kalimba e sininho desafinados de propósito |
| Sombra Romântica | `boss_romantico` | valsa triste de piano e violino |
| Outros chefes | `boss` | cello curto, sino, o tema esticado |

- Estéreo, 48 a 90 s cada, laço emendado pela própria cauda. Pico máximo 0,84: não estoura.
- O alaúde é um strumstick, porque as bibliotecas CC0 alcançadas não têm alaúde de verdade.
- Medido por programa: afinação, escala, volume e pico. Ninguém ouviu ainda: gosto e cansaço na repetição só o Daniel julga.

# Modelos: o que o Tripo faria e o que entrou no lugar

**O Tripo não está ligado nesta conversa** (nem ferramenta, nem conector). Crédito gasto: zero. Nada foi assinado. No lugar entraram bases prontas CC0 do Quaternius, adaptadas:

| Peça | Agora | Estado |
|---|---|---|
| Duende (quatro do campo, garrafa da forja) | corpo com esqueleto e 14 clipes, chapéu do feiticeiro, orelha, nariz e barba | no jogo, espera o Daniel |
| Jambo, o duende do caldeirão | o mesmo corpo, caldeirão borbulhando; troca frasco vazio e cogumelo por cura, mana ou elixir | no jogo, espera o Daniel |
| Cogumelo com pernas | corpo com braço e perna, chapéu de pinta que incha antes de estourar | no jogo, espera o Daniel |
| Gato preto de muitos olhos | raposa de focinho encurtado, sete olhos; anda na forja, aceita carinho e encara o bicho que ronda | no jogo, espera o Daniel |
| Sombra Romântica | corpo de gente do jogo, vestido por código | **provisório** |
| Acessório, guarda e cabo, pedra de amolar | malhas do projeto | **provisório** |

Reprovados na foto: goblin e gato feitos de cubos (Quaternius/npm), destoam do jogo.

Se o Tripo for ligado, pedir nesta ordem, um por vez, até 5 mil triângulos, GLB, textura 512:
1. *Sombra Romântica*: "stylized low poly dark fantasy duelist, tall slim man, black tattered tailcoat with crimson rose lining, pale porcelain mask with one crack, long rapier, hand-painted pixel texture, modern PS1 look, clear silhouette, T-pose, game ready".
2. *Pedra de amolar*: "stylized low poly foot-pedal grindstone, crooked wooden frame, worn round stone wheel, iron crank, hand-painted texture, dark fairy tale, game ready".
3. *Guarda e cabo*: "set of three stylized sword guards and wrapped handles, dark fantasy, brass and iron, hand-painted texture, low poly, separated parts".
4. *Acessório*: "stylized low poly amulet with a living eye inside a cracked crystal, brass frame, hand-painted texture".

# Arma viva

O jogo já tinha desgaste, quebra, encaixe e troca de parte. Entrou o que faltava, em `scripts/itens/arma_viva.gd`. No save são chaves opcionais do item (`uso`, `nivel_uso`, `refino`, `remendos`, `duende`): arma antiga abre no nível 1 com o mesmo dano.

- **Nível por uso, 1 a 10**: acerto, golpe forte e abate somam. Cada nível soma 2% de dano e 6% de efeito. O 3 e o 7 abrem um encaixe.
- **Bancada**: *Refinar* até +5 (material, carvão, ouro; 100% a 55% de chance; a falha gasta 25% da vida, nunca destrói; depois do +5, mais um sobe a qualidade até Obra-prima). *Amolar* com pedra. *Remendar* levanta até a quebrada, mas cada remendo tira 7% da vida máxima, e são só quatro.
- **Descuido**: bater com arma quebrada perde refino ou trinca a lâmina.
- **Encaixes** (mesa de encantamento): pedra, cristal, olho, penas, minério de mercúrio, gosma, runas, gemas e o duende engarrafado, que dá sorte e faz a arma aprender mais rápido.
- **Efeito em três graus**: a força sai de material, nível, refino e cristal. Fogo I esquenta por 1,6 s; II queima por 3 s; III por 4,6 s, passa para quem está perto e explode gosma e óleo. Mesmo esquema para gelo, veneno, raio, sono, vento, peso e gosma. A ficha diz grau, duração, força e de que material vem.
- **Balanço de 0 a 100**: conforto do cabo, peso perto do justo, lâmina reta, penas e refino. Muda o fôlego de atacar, rolar, deslizar e emendar golpe, de 130% a 70%. Peça bem forjada de ferro fica em 49, sem mudança; improviso com material cru cobra mais.
- **Ficha**: nome, raridade, qualidade, nível, refino, dano, ritmo, peso, balanço, efeitos, encaixes, defeitos, estado e remendos.

Falta para uma próxima etapa: tirar sigilo já preso, fogo que acende tocha e mato, e modelo próprio para a pedra de amolar.

# Conferência desta entrega

- Suíte: 4.169 verificações, 0 falhas. Vídeo: `testes/filmar.sh noite SAIDA.mp4` (69 s, pico −2,4 dB).
- `export_presets.cfg` e `project.godot` não mudaram: a assinatura do APK continua a mesma quando a conversa original gerar.
- Para juntar: `git fetch origin claude/audio-venus-cogumelos` e merge na branch do jogo; depois abrir o projeto uma vez (`--import`) antes de exportar.

# Revelação da peça pronta

`scripts/forja/revelacao.gd`. A tela escurece, a peça surge parada e grande como sombra contra a luz, acende, e só depois escorrega para a esquerda e a ficha entra. Tocar na tela pula a espera. A escória não tem festa.

- **F e B**: halo na cor da raridade, som curto. **A e S**: halo mais forte, doze raios parados, poeira de metal. **SSR**: fio de luz, clarão, anel que corre, vinte raios, partículas, sino, vibração e 3,6 s até a ficha.
- Efeito com força de 45% ou mais dá a cor da luz (fogo, veneno, sono, vento, mercúrio, raio, gelo); a raridade fica nos outros raios.
- Ficha: nome, raridade, nível, dano, ritmo, peso, conforto, vida, balanço, efeitos com grau, encaixes, defeitos e como foi cada etapa. O porquê, com dica vaga, continua no Diário.

# Sol novo

`ferramentas/pintar_astros.py sol`, desenho do projeto: cara de latão, dezesseis raios triangulares (longo e curto), olho pesado, sorriso com dente e um losango na testa. Pisca e muda de olho como a lua. A imagem de referência não chegou à conversa: foi feito pela descrição escrita. A lua não mudou.

# Pendências desta entrega

- **Música pelos vídeos**: os vídeos não chegaram. Nada foi trocado; as dez faixas atuais ficam até eles virem.
- **APK 0.22 (código 26)**: a branch do jogo está pronta. Falta gerar na conversa que tem a chave e os modelos de terceiros.
- **Versão PC cancelada**: não está no repositório nem nesta conversa. Quem a tem deve guardá-la numa branch própria, com o nome `claude/pc-cancelada-nao-testada`, sem juntar ao jogo.
