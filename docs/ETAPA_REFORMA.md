# Reforma pedida em `PROMPT_28_REFORMA_FORJA.md`

Cinco prioridades, uma por entrega jogável. Vale acima dos pedidos anteriores.

| Etapa | O quê | Situação |
|---|---|---|
| 1 | Forja nova | 0.21, espera o teste do Daniel |
| 2 | Arma viva, sigilos, encaixes, efeito com nível | a fazer |
| 3 | Classes e acessórios | a fazer |
| 4 | Coop local e versus | a fazer |
| 5 | Interface, objetivo e colisão | a fazer |

## 0.21: forja nova
- **Regras em `scripts/forja/metal_vivo.gd`.** O calor, a trinca e o brilho moram em cada pedaço da peça (40 colunas). Insistir no mesmo lugar estica e afina; mudar de lugar junta e engrossa; a beirada entorta; frio resiste e trinca; trinca quente fecha com pancada leve. O volume nunca muda.
- **Não há mais acerto no tempo.** `Compasso` só rege a música. O golpe é segurar e soltar: quanto mais alto o martelo, mais forte.
- **Passos:** material, fogo, bigorna, têmpera, rebolo, montagem, resultado (`tela_forja.gd`).
- **Giz:** a silhueta aparece sozinha quando a peça começa a parecer algo. Verde encostou, amarelo falta pouco, creme está longe. Quem já fez a arma pode riscá-la antes ("Riscar"). Molde pronto ficou só para armadura.
- **Têmpera:** a parte guarda `tempera` de -1 (flexível) a 1 (dura). Dura: até +14 % de dano, -3 % de ritmo. Flexível: até +10 % de ritmo, mais conforto, -7 % de dano. Item antigo não tem a chave e não muda.
- **Lendária:** exige as cinco etapas em 0,80 ou mais, têmpera em 0,92 ou mais, e depois a sorte (2 % mais até 14 % pelo material, até 6 % pela prática, mais bônus de martelo e trevo). Uma etapa abaixo e o teto é a épica. A lâmina lendária não cai mais por causa do cabo.
- **Diário:** a página "Última forja" é reescrita a cada peça com o motivo e uma dica vaga (`porques` em `dados/forja.json`).
- **Peso da tela, pior de cada passo:** material 49 chamadas e 3.196 triângulos; fogo 34 e 2.444; bigorna 48 e 4.788; têmpera 47 e 2.550.
- **Provas:** teste `metal_vivo` (26 checagens); cenários `forja`, `forja_toque`, `controle`, `forja_ruim`, `forja_estresse`, `forja_leve`, `voltar`, `k1`, `k2`; filmes `r1`, `r2`, `r3`.
- **De fora:** forja a dois; guarda e cabo ainda são escolhidos em lista, não forjados no mesmo passo; o machado é a forma mais difícil de fechar (0,60 de forma no ferreiro automático, contra 0,88 ou mais das lâminas).
