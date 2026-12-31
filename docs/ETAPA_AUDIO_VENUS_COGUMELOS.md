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
