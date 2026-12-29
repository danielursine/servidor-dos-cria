# Etapa 2: andamento

Pedido: `docs/PROMPT_13_ETAPA_2.md`. O player não muda. Nada de APK antes do sim do Daniel.

| Item | Situação |
|---|---|
| 1. Configurações | feito, falta provar no S21+ |
| 2. Explosão do ataque aéreo | a fazer |
| 3. Chão, lua, cogumelos | a fazer |
| 4. Ferreiro contratado | a fazer |
| 5. Morcego, dente, vampirismo | a fazer |
| 6. Dicas na forja | a fazer |
| 7. Modelos baixados | licença pendente |

## 1. Configurações
- `scripts/nucleo/ajustes.gd`: o que se regula, os níveis e os seis degraus do Automático.
- `scripts/nucleo/medidor.gd`: mede o quadro; desce após 3 s lentos, sobe só após 45 s de folga, e espera mais a cada subida que não segura.
- `scripts/input/acoes.gd`: `mapear()` troca o botão; se já era de outra ação, as duas trocam entre si.
- `scripts/ui/editor_toque.gd`: arrastar botões; `scripts/ui/efeitos_tela.gd`: aberração e visão do cogumelo, abaixo do HUD e só quando há efeito.
- O "bloom" é pintado (auréola em volta de cada luz), não é passada de tela. "Textura" reduz o miúdo lido, não a memória.
