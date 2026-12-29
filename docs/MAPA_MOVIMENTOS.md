# Movimento de cada ação (Quaternius UAL1 e UAL2, CC0)

**Aprovado pelo Daniel em peso, tempo e mão (UAL2).** Vídeo de prova no manequim do autor: `ferramentas/personagem/movimentos_ual.gd`. O deslocamento vem do próprio clipe (versão com movimento de raiz), então o pé não precisa ser ajustado no olho.

| Ação | Clipe | Duração | Avanço |
|---|---|---|---|
| Parado com arma | Sword_Idle | 1,67 s | 0 |
| Correr | Jog_Fwd_Loop | 0,93 s | 5,0 m por ciclo |
| Disparar | Sprint_Loop | 0,67 s | 5,5 m por ciclo |
| Pular, cair, aterrissar | Jump_Start, Jump_Loop, Jump_Land | | arco feito no código |
| Pular e atacar | Jump_Start + Sword_Attack, **montado por nós** | | |
| Rolar | Roll | 1,47 s; usado 1,35x mais rápido | 5,0 m |
| Leve 1, 2, 3 | Sword_Regular_A, B, C (e _Rec para parar no meio) | 0,43 / 0,53 / 2,00 s | 2,3 m no total |
| Forte | Sword_Attack | 1,53 s | 1,5 m |
| Combo forte | Sword_Heavy_Combo | 4,33 s | 5,3 m |
| Correr e atacar | Sword_Dash | 1,57 s | 3,7 m |
| Aparar e contra | Sword_Block + Sword_Regular_B | | |
| Pancada e levantar | Hit_Knockback + LayToIdle | 0,83 + 1,53 s | -3,0 m |
| Morrer | Death01 | 2,40 s | |
| Cortar árvore | TreeChopping_Loop | 0,97 s | |

Sem clipe pronto nos dois pacotes: **arco, picareta de cima para baixo, mergulho forte, esquiva lateral, martelar na bigorna**. Procurar no Mixamo (grátis, conta Adobe do Daniel; arquivo cru não entra no repositório).

A adaptar depois do boneco escolhido: segurar o forte (parar na antecipação do Sword_Attack), rolamento mais curto, cabelo e bandana reagindo, freada ao parar.
