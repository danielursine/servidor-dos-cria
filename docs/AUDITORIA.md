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

## Forja fechando sozinha (0.4)

- **Reproduzido na 0.3:** o "voltar" do Android (botão ou deslizar da borda) encerrava o jogo na hora, sem aviso e sem salvar, inclusive com a forja aberta. O padrão do motor é sair; agora `quit_on_go_back` está desligado e `Principal.voltar_atras()` recua uma tela.
- **Não reproduzido:** queda do motor ou do vídeo dentro da forja. 14 ciclos completos no conteúdo do APK 0.3 e do 0.4, em dois renderizadores de PC, sem queda nem memória crescendo. No S21+ não foi testado.
- **Prevenção:** motor 4.5.2; argolas do alvo num sombreador só (antes, malha criada e apagada a cada quadro); mundo escondido enquanto a forja está aberta; rebites só mudam quando a nota muda; botão tocado quando a peça racha não reabre o trabalho.
- **Caixa-preta:** `scripts/nucleo/vigia.gd` anota cada passo em disco; se o jogo cair, `TelaQueda` abre na volta com o relatório para copiar. Forja em modo leve nas Opções.
- **Pior caso da forja:** 86 → 47 chamadas de desenho, 37,8 mil → 4,5 mil triângulos (cenário `forja_medida`).
