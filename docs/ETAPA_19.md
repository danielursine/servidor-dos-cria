# Pedido 19: crash, desempenho, HUD redonda, colisão, nível dos bichos (0.9.1 e 0.10)

Pedido: `PROMPT_19_DESEMPENHO_HUD_MOBS.md`. Entregue na 0.10, espera o teste no S21+.

## Crash e peso
- **Causa encontrada:** o Godot 4.5.2 recria a memória do serrilhado a cada quadro no Android quando a escala de render é menor que 1. A memória da placa enche até o sistema fechar o jogo. Corrigido no motor só na 4.8; aqui o jogo nunca mais junta as duas coisas (`Ajustes.tela_3d`, teste `serrilhado`). Não ligar ajuste de cor nem brilho do Environment: cai no mesmo defeito.
- O mundo dorme enquanto a forja está aberta. Modo leve da forja continua.
- `scripts/nucleo/sono.gd`: gente e bicho longe rodam menos quadros; `Ajustes.vista` corta por distância.
- Opções: qualidade Baixo/Médio/Alto/Automático, visão, grama, sombra, fumaça, efeitos, 30/60. Não existe borrão de movimento no jogo.
- "Mostrar FPS" agora mostra também milissegundos, chamadas, triângulos e memória de vídeo.

### Pior ângulo, antes e depois (renderizador de teste, não é o celular)
| Lugar | Nível | Triângulos antes | depois | Chamadas antes | depois |
|---|---|---|---|---|---|
| Gaia | Baixo | 183.501 | 163.869 | 78 | 69 |
| Gaia | Alto | 317.429 | 299.530 | 137 | 130 |
| Mercúrio | Baixo | 133.034 | 111.556 | 98 | 83 |
| Mercúrio | Alto | 249.902 | 253.147 | 174 | 179 |
| Vênus | Baixo | 151.657 | 143.991 | 76 | 68 |
| Vênus | Alto | 300.820 | 295.283 | 136 | 132 |

Mercúrio no Alto ficou igual: os bichos andam e a conta varia de uma volta para outra.

## HUD
Pintada em `ferramentas/pintar_hud_redonda.py` pela imagem do Daniel: mapa redondo, relógio com ponteiro do dia, meia-lua de seis itens, discos com rama de latão, fôlego em arco de dez gomos. Aparar é faísca com lâminas. Sem coração, sem barra de vida do jogador.

A primeira versão dela custava 140 chamadas de desenho por quadro (a HUD da 0.9.1, 45). `scripts/ui/tracado.gd` junta fio, faixa e arco numa malha só: agora são 17. Cenário `c_tela19`.

## Colisão
Mesa de arquearia: só o tampo tinha colisão. Cada cavalete, painel e tábua ganhou a sua caixa. Cenários: `c_colisao19` (procura o que se vê e não barra) e `c_empurra19` (231 empurrões nos três tamanhos da forja, 0 ruins).

## Nível dos bichos (`scripts/combate/nivel.gd`)
Gaia 1 a 4, Mercúrio 5 a 8, Vênus 9 a 12, conforme a distância de onde o jogador nasce. Longe, 8% nascem veteranos: dois níveis a mais, 2,2 vezes a vida, o dobro da queda. O martelo continua com 13 de dano; a base de `mobs.json` não mudou. Caça miúda (coelho, lebre, pomba) não ganhou casca. O bicho engole três pancadas leves (duas do nível 6 em diante) e ataca por cima do combo.

Tempo de um robô que só bate, sem esquivar, média de três:

| Bicho | Nível | Vida antes | depois | Martelo antes | depois | Montante bom antes | depois |
|---|---|---|---|---|---|---|---|
| Slime | 1 | 16 | 54 | 1,0 s | 3,0 s | 0,5 s | 1,0 s |
| Javali | 1 | 20 | 68 | 0,8 s | 3,6 s | 0,5 s | 1,9 s |
| Javali | 3 | 20 | 88 | 0,7 s | 5,9 s | 0,5 s | 2,0 s |
| Goblin | 1 | 15 | 51 | 3,5 s | 5,8 s | 0,5 s | 5,6 s |
| Cobrinha | 5 | 20 | 108 | 1,3 s | 11,5 s | 0,5 s | 4,3 s |
| Cordeiro | 9 | 18 | 133 | 0,8 s | 15,5 s | 0,5 s | 4,9 s |
| Javali veterano | 3 | 20 | 194 | 0,8 s | 22,3 s | 0,5 s | 4,8 s |

O dodô (19 para 103 no nível 5) foge quando alguém chega perto, então o tempo do robô não diz nada. Chefes: Bananarangue 170 para 374, Serpente 190/170 para 323/289.

## Minério
`Rocha.rachadura`: quatro braços desiguais, galhos dos dois lados, beira partida, luz do veio por dentro; lascas pulam da própria fenda.

## Luz
Contorno de sol em gente, bicho e peça (`luar` em `comum.gdshaderinc`) e vagalume à noite (`ar.gdshader`), sem chamada nova. O teste `sombreadores` agora compila cada sombreador.

## Ícone
Arte enviada pelo Daniel, em `recursos/icone/`.
