# Aprendiz de Hefesto

RPG de ação 3D em terceira pessoa em que **a forja é o centro do jogo**. Você começa como aprendiz de ferreiro nos Campos de Gaia, com um martelo do deus Hefesto, e descobre sozinho o que cada material faz quando vai ao fogo.

Feito em **Godot 4.5** (GDScript, renderizador Compatibility). Cenário, bichos, itens e sons são gerados por código e vestidos com um pacote de texturas pintadas à mão; o aprendiz é uma escultura 3D com esqueleto.

## Como rodar

1. Instale o [Godot 4.5.2](https://godotengine.org/download) (versão padrão, sem .NET).
2. Abra o Godot, clique em **Importar** e escolha o arquivo `project.godot`.
3. Aperte **F5**.

**No celular Android:** em *Projeto > Exportar*, escolha o perfil **Android** (já configurado: 64 bits, paisagem). O Godot pede, uma vez só, o Java 17 e o Android SDK em *Editor > Configurações do Editor > Exportar > Android*. O mínimo desejado é um aparelho médio com OpenGL ES 3.0.

**Se ficar pesado no celular:** em *Opções*, baixe "Efeitos e grama", depois "Sombras", depois a "Nitidez 3D". As três mudam na hora, sem reiniciar.

## Controles

| Ação | GameSir / controle | Teclado e mouse | Toque |
|---|---|---|---|
| Andar | Analógico esquerdo | W A S D | Arrastar no lado esquerdo |
| Câmera | Analógico direito | Mouse ou setas | Arrastar no lado direito |
| Atacar / bater o martelo | RT | Clique ou J | Atacar |
| Golpe forte | X | Clique direito ou K | Segurar Atacar |
| Mirar o arco / aparar | LT | Q | Aparar |
| Pular / confirmar | A | Espaço | Pular |
| Rolar / voltar | B | C ou Ctrl | Rolar |
| Agachar; correndo, deslizar | L3 ou R3 | Z | Agachar |
| Correr | Segurar B (rola e sai correndo) | Shift | Puxar o analógico além da borda |
| Usar, falar, coletar | Y | E | Usar (aparece perto de algo) |
| Poder da arma ou magia (segurar troca) | LB | F | Poder |
| Trocar arma (segurar abre a roda) | Direcional para baixo | 1 | Arma |
| Consumível (toque usa, segurar troca) | Direcional para a direita | 2 | Frasco |
| Relógio (sua vida) | Direcional para cima | R | Coração no alto à direita |
| Inventário e caderno | Direcional para a esquerda | Tab ou I | Bolsa |
| Mapa | Select | M | Mapa |
| Travar a mira no inimigo | RB | T ou botão do meio | Mirar |
| Pausa | Start | Esc | Pausa |

Segurar o pulo no ar faz as Sandálias Aladas voarem. Os botões na tela mudam sozinhos conforme o que você está usando.

## Estrutura do projeto

```
cenas/        uma cena por sistema (mundo, jogador, forja, mob, chefe, NPC, interface...)
dados/        TUDO que se ajusta sem programar: materiais, armas, bichos, mundos, preços...
recursos/     fontes, ícone, sombreadores (o visual de gravura antiga)
  texturas/     pacote por bioma, com README e PALETAS
  personagem/   o aprendiz: malha, pintura e juntas
ferramentas/  scripts Python que pintam as texturas e preparam o personagem
scripts/
  input/        camada de ações: o único lugar que conhece botões
  nucleo/       estado da partida, leitura dos dados, som, troca de telas e mundos
  save/         gravação dos três slots
  personagem/   jogador, câmera, relógio de vida, evolução pelo uso
  forja/        regras do minigame (sessao_forja) separadas da tela (tela_forja)
  materiais/    propriedades, mistura e afinidade entre naturezas
  itens/        monta o item a partir das partes: nome, atributos, efeitos
  magia/        palavras de magia, lançamento e encantamento
  alquimia/     mistura sem receita
  combate/      golpes, estados, bichos, projéteis e o chefe
  loja/  npcs/  vitrine, clientes, pedidos, contratados
  coleta/  mundos/  recursos do cenário, terreno, construções, forja
  conquistas/   conquistas com habilidade real e o caderno do ferreiro
  visual/       escultor low poly, bonecos, bichos, armas, partículas
  ui/           telas, HUD e controles de toque
testes/       regras (testes.tscn) e partida automática com fotos (roteiro.tscn)
```

A forja não tem tabela de receitas nem menu de itens. O jogador põe matéria na bigorna; a **quantidade** e a **forma** dizem o que ela virou, e a nota sai de ritmo, sustentação, têmpera, calor e saúde da peça.

| Arquivo em `scripts/forja/` | Papel |
|---|---|
| `sessao_forja.gd` | A peça: 40 colunas de matéria, calor, golpes, trincas, têmpera, resultado |
| `compasso.gd` | O tempo: frases, janelas de acerto, combo. Sem tela e sem som, testável sozinho |
| `leitura.gd` | Olha a peça: aguenta? onde cede? o que ela parece? |
| `martelo.gd` | O que cada martelo muda (andamento, força, perdão, precisão, nota) |
| `musica_forja.gd` | Camadas que entram com o combo; corrige o relógio pelo som |
| `receitas.gd` | As páginas do que já foi feito |
| `tela_forja.gd` | Só mostra e recebe a mão do jogador |
| `alvo_forja.gd` | A argola que fecha (verde, amarelo, vermelho) e a régua de calor e têmpera |

Frases, janelas e quantidades ficam em `dados/forja.json` (`ritmo`, `quantidade_lamina`). Os sons nascem de `ferramentas/compor_forja.py` (numpy e scipy); `--demo arquivo.wav` grava uma amostra.

O desenho completo do jogo está em [docs/PROMPT_MESTRE.md](docs/PROMPT_MESTRE.md), e o que já existe contra ele em [docs/AUDITORIA.md](docs/AUDITORIA.md).

## Como adicionar conteúdo

Os arquivos ficam em `dados/`, em JSON. Copie um item parecido, mude a chave e os números e rode o jogo. Depois rode os testes, que acusam referências quebradas.

### Material: `dados/materiais.json`

| Campo | O que faz |
|---|---|
| `nome`, `curto`, `g`, `cor` | Nome completo, nome dentro do item, gênero (`m`/`f`) e cor |
| `tipo` | `metal`, `madeira`, `osso`, `pena`, `couro`, `cristal`, `pedra`, `carne`, `pele`, `planta`, `liquido`... |
| `forma` | Tamanho em cm (`comp`, `larg`, `esp`), `ponta` e `curva`. É isso que cobre, ou não, a silhueta |
| `flex`, `dureza`, `resistencia`, `peso`, `condutividade`, `instabilidade` | De 0 a 1. Decidem como ele se comporta na forja e no item |
| `calor` | Faixa certa de temperatura `[mínimo, máximo]` |
| `natureza` | Ex.: `{"fogo": 0.9}`. As naturezas e seus conflitos estão em `naturezas.json` |
| `alquimia` | O que ele solta no caldeirão |
| `seca_em` | Opcional: no que vira no secador |

Para o material aparecer no mundo, ponha-o na `queda` de um bicho (`mobs.json`) ou de um recurso (`coleta.json`).

### Arma ou armadura: `dados/tipos_item.json`

- `partes`: as três primeiras valem desde o início; a quarta abre com a bancada melhorada. `perfil` é a meia-largura da peça em cm, do cabo à ponta: é a silhueta que aparece na bigorna.
- `classe` de cada parte define onde o efeito vai: `principal` (no golpe), `ligacao` (reage quando você se defende), `contato` (afeta quem segura) e `nucleo` (acumula).
- `movimento` aponta para `movimentos.json`, onde ficam os combos: duração, janela de acerto, avanço e dano. Cada movimento tem `modos`; hoje só `base` é usado, e é ali que entram os modos de arma futuros.

### Bicho: `dados/mobs.json`

Mude `vida`, `dano`, `vel`, `visao`, `queda` e as `cores`. `comportamento` aceita `territorial`, `bobo` ou `medroso`; `ataque` aceita `investida`, `bote` ou vazio. `modelo` reaproveita um corpo pronto (`javali`, `dodo`, `cobrinha`, `passaro`). Para um corpo novo, crie um caso em `scripts/visual/modelo_bicho.gd`. Para o bicho nascer, inclua-o em `mobs` do mundo desejado.

### Bioma: `dados/mundos.json`

Cada mundo descreve cores, `pintura` do chão (nomes das texturas em `recursos/texturas/<mundo>/`), céu, relevo, estradas, líquidos, construções, coleta, bichos, runas e passagens. Vênus, Marte, Júpiter, Saturno, Urano, Netuno, Plutão e "o Segredo" já têm ficha, com `"implementado": false`. Para abrir um deles: complete os campos usando `mercurio` como modelo, troque para `true` e confira se há uma entrada em `passagens` do mundo anterior. Construções novas entram em `scripts/mundos/estruturas.gd`. As cores e os materiais planejados de cada mundo estão em `recursos/texturas/PALETAS.md`; como pintar e aplicar uma textura, em `recursos/texturas/README.md`.

### Outros ajustes

| Quero mudar | Arquivo |
|---|---|
| Qualidades, líquidos de têmpera, item inicial | `forja.json` |
| Melhorias da forja e preços | `upgrades.json` |
| Conquistas e o que elas dão | `conquistas.json` |
| Palavras de magia | `magia.json` |
| Moradores, falas, contratados | `npcs.json` |
| Pedidos dos clientes | `pedidos.json` |
| Botões | `scripts/input/acoes.gd` |

## Testes

```
godot --headless res://testes/testes.tscn
godot --fixed-fps 60 res://testes/roteiro.tscn -- cenario=forja saida=/pasta/das/fotos
```

O primeiro confere as regras e termina com erro se algo falhar. O segundo joga sozinho e tira fotos. Cenários: `menu`, `gaia`, `forja`, `forja_ruim`, `forja_toque`, `paineis`, `mercurio`, `luta`, `serpente`, `poderes`, `toque`, `dedos`, `roda`, `recurso`, `forte`, `laminas`, `controle`, `loja`, `desempenho`, `cena_gaia`, `cena_mercurio`, `cena_noite` (câmeras fixas; `so=vila,serra` tira só essas), `opcoes` (qualidade, limite de luzes e reaproveitamento de partículas), `vila_gaia` e `vila_mercurio` (pior ângulo, com chamadas e triângulos). Com `filme` no fim da linha, grava quadros numerados (20 por segundo) em vez de fotos. Ele usa o terceiro slot de save; rode em um computador onde esse slot esteja livre.

## Luz, chão e ambiente

- `scripts/mundos/ambiente.gd`: céu, sol, neblina, serra, luzes, fumaça, ar, pássaros e vinheta. Tudo vem do bloco `ambiente` de cada mundo em `dados/mundos.json`. Uma construção chama `acender()` e `fumegar()`; no máximo 2, 4 ou 6 lâmpadas ficam acesas de verdade, conforme a opção de efeitos.
- `scripts/mundos/chao.gd`: um mapa de 512² pintado por código diz onde há estrada, terra gasta, líquido e sombra de contato. A grama e as miudezas são duas grades que seguem a câmera.
- `scripts/visual/natureza.gd`: árvores, pedras, minérios e plantas. **Mudou a árvore? Abra `ferramentas/assar_arvores.tscn` com o Godot** para refazer a imagem usada de longe (`scripts/mundos/bosque.gd`).
- `ferramentas/pintar_relevo.py` refaz os mapas de relevo, brilho e ruído em `recursos/texturas/comum/`.
- Cor do bioma, vento e hora do dia são variáveis globais de sombreador (`g_...`, em `project.godot`), preenchidas pelo `Ambiente`.

- **Objeto preto no celular?** A GPU Mali transforma potência de zero, `smoothstep` com limites trocados e divisão por quase zero em número inválido. Use `pot()` de `comum.gdshaderinc` no lugar de `pow()`; o teste `sombreadores` acusa o resto.
- `scripts/personagem/relogio.gd` é o relógio aberto (romanos de I a XX, um por coração; a mão está em `mao_do_relogio.gd`) e `relogio_cinto.gd`, a luz de vida nas costas. O mostrador sai de `ferramentas/pintar_relogio.py`.

## O que está pronto e o que é só estrutura

**Pronto para jogar:** menu e 3 slots, Campos de Gaia, forja completa, combate com esquiva e aparada, coleta, secador, evolução pelo uso, conquistas, caderno, Mercúrio com a cidade de prata, dodôs, a serpente de duas cabeças, encantamento, magia inicial, alquimia, loja, pedidos, contratados e melhorias da forja.

**Só a estrutura:** os sete mundos restantes, os modos de arma e o Segredo. O arco depois do Mercúrio acende, mas ainda não leva a lugar nenhum.

## Licenças

Fontes IM Fell English e Alegreya, licença SIL Open Font (textos em `recursos/fontes/`).
