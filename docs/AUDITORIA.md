# Auditoria contra o prompt mestre

Conferida no código em 29/12/2026, já com a HUD nova e a forja intuitiva (`PROMPT_3_HUD.md`). Atualize ao fechar cada etapa.

| Seção | Já existe | Falta |
|---|---|---|
| 3. Forja | Fole, martelo e têmpera no ritmo; música em 5 camadas por combo; forma livre; alvo grosso e colorido, ritmo que começa devagar, régua de calor e de têmpera; bater numa quina só curva a lâmina (katana, cimitarra); leitura viva de sustentação por cor e som; quantidade decide a lâmina; escória reaproveitável; 7 líquidos; receitas no caderno; lenda estranha | Descobrir novos líquidos jogando; explicação e XP depois da peça |
| 3/4. Martelos | Andamento, força, janela de acerto, precisão, quique, natureza e nota saem do material, do peso e do cabo; Hefesto 13 de dano, 10 % de chance de +2 estrelas | Martelos de slime e de glândula (a glândula já existe como item, não como material) |
| 4. Materiais e partes | Propriedades livres, 4 partes por item, troca na bancada, 19 tipos de item | Slime, glândula, teia; espinho que leva o veneno da armadura para fora; elmo e luvas |
| 5. Raridade | Só a **qualidade** (6 graus, de Escória a Lendária) | Raridade F a ZZZ, molduras, ficha com comparação |
| 6. Magia | 5 formas, 8 efeitos e 4 modificadores funcionando | Invocação, armadilha, raio encadeado, peso, "volta" |
| 7. Habilidades | 10 conquistas com efeito real, evolução escondida pelo uso | Constelação, fusão, parry de contra-ataque, nível por habilidade |
| 8. XP e Diário | Caderno por categorias e páginas de receita | XP de conhecimento, "?" com dica vaga, explicações |
| 9. Honra e loja | Reputação, pedidos, vitrine, contratados | Títulos à vista, honra separada da fama |
| 10. Inventário e HUD | Relógio como vida, minimapa do que foi explorado, relógio do mundo com clima, roda de 8 itens, frasco no losango, Diário e equipamento | Mochila com bolsos, silhueta do corpo |
| 11. Mundo | Dia e noite, rotina simples por horário, dodô, javali, cobrinha, mensageiro, serpente de duas cabeças, slime | Aranha, goblin, mago; rotina completa; castelo torto, vórtice |
| 12. Combate | Esquiva com invencibilidade, aparada, combos, golpe forte segurando o ataque, rastro por material, planar, câmera que desvia | Modos de arma |
| 14. Técnica | Qualidade ao vivo de efeitos, sombras e nitidez 3D; multimalha; LOD | Opção de nitidez retrô (pixel e dithering) |

## Decisões da forja de ritmo

- **Errar o tempo não trava a peça**: enfraquece o golpe, cansa o metal, entorta um pouco e zera o combo.
- **Pausa na frase é tempo para mirar.** As frases ficam mais cheias a partir de 8 e de 20 acertos seguidos, e o andamento vai de 80 % a 118 % do martelo.
- **A silhueta só existe para quem já fez**: em "Lembrar" ela volta como referência. Se a peça fugir muito dela, vale o que a peça parece.
- **Partes secundárias** (cabo, guarda, núcleo) podem ser forjadas por "Lembrar" ou encaixadas cruas no acabamento.
- Janelas de acerto: 55 ms para perfeito e 125 ms para bom, ajustadas pelo martelo. No começo da sequência elas são 55 % maiores e apertam até 16 acertos; nas três primeiras peças, mais 15 %. O atraso do aparelho se corrige em Opções.

## Jogo pesado que fecha depois da forja (0.9.1)

- **Causa achada no código do motor:** o jogo usa serrilhado 3D (`msaa_3d=1`). Quando a escala do 3D fica abaixo de 1, o Godot 4.5.2 cria um buffer de vídeo novo **a cada quadro** no Android e nunca solta (`_check_render_buffers` confere `msaa3d.color`, que esse caminho nunca preenche). Medido por terceiros em aparelhos com Mali: 3 a 6 MB por segundo ([godot#124258](https://github.com/godotengine/godot/issues/124258), [godot#126228](https://github.com/godotengine/godot/issues/126228)). Corrigido só no Godot 4.8 ([PR #124643](https://github.com/godotengine/godot/pull/124643)).
- **Por que batia com "depois da forja, bem pesado":** o Automático baixa a escala quando o quadro atrasa, e guarda o degrau. Da primeira queda em diante a memória enche sozinha até o Android fechar o jogo. Baixo e Médio também usavam escala menor que 1; só Alto escapava.
- **Correção:** `Ajustes.tela_3d` é o único lugar que mexe na escala e no serrilhado; os dois nunca ficam ligados juntos. Teste `t_serrilhado`.
- **Também:** com a forja aberta o mundo inteiro dorme (`Mundo.dormir`), antes gente e bicho continuavam pensando e se mexendo escondidos. Relógio e encomendas seguem.
- **Caixa-preta:** anota a memória real do processo, contando a do motorista de vídeo, que os contadores do motor não veem.
- **Conferido aqui:** conteúdo do APK 0.9 com o detector de leitura proibida, em tempo real, laços de música completos: nenhuma queda por som. Vinte entradas e saídas (`forja_vinte`), três peças inteiras e save: +3 MB entre a 4ª e a 20ª volta, nenhum nó sobrando.
- **Não reproduzido aqui:** o vazamento só existe na versão Android do motor; a prova é o código e os relatos. Falta confirmar no S21+.

## Forja fechando sozinha (0.4.1)

- **Causa:** o som contínuo do fogo, o único em laço feito na hora e que só toca na forja, tinha 70.560 bytes sem folga no fim. O motor lê a amostra seguinte à última para suavizar, ou seja, 2 bytes fora do bloco. No Android, bloco acima de 65.552 bytes fica encostado em página proibida: a leitura fecha o jogo quando o fogo completa a primeira volta (cerca de 1,6 s). No PC a mesma leitura passa em silêncio.
- **Reproduzido:** no conteúdo do APK 0.3, com `testes/guarda` (imita essa regra do alocador), o jogo cai com sinal 11 na linha de som, no mesmo endereço que o valgrind apontou como leitura inválida. O motor 4.5.2 tem o mesmo defeito; trocar de motor não resolvia.
- **Correção:** `Som._sintetizar` deixa 32 amostras de folga. O teste `t_sons` confere todos os sons feitos na hora e o laço do fogo.
- **Segundo fechamento, também reproduzido:** o "voltar" do Android encerrava o jogo na hora, sem salvar. Agora recua uma tela.
- **Outras melhorias:** motor 4.5.2, argolas do alvo num sombreador só, mundo escondido com a forja aberta.
- **Caixa-preta:** `scripts/nucleo/vigia.gd` anota cada passo; se o jogo cair, `TelaQueda` abre na volta com o relatório para copiar. Forja em modo leve nas Opções.
- **Pior caso da forja:** 86 → 47 chamadas de desenho, 37,8 mil → 4,5 mil triângulos (cenário `forja_medida`).
- **Não testado:** S21+ de verdade.
