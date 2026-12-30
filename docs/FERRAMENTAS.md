# Ferramentas e skills do projeto

Regra do Daniel: gratuito, útil, com fonte e licença anotadas, "não instalar lixo", não apagar nenhuma.

## Já instaladas
| O quê | Fonte | Licença | Serve para |
|---|---|---|---|
| 83 skills de jogo | `gamedev-skills/awesome-gamedev-agent-skills`, commit `07bce98d` (`skills-lock.json`) | Apache-2.0 pela busca; o arquivo LICENSE não veio junto, conferir na página antes de redistribuir | guia de Godot, sombreador, interface, sensação de impacto, desempenho |
| spriteai-skill | `spriteai-org/spriteai-skill`, commit `df169e53` | arquivo em `.agents/skills/spriteai-skill/LICENSE` | ícone 2D; não usada nesta etapa |
| personagem-3d | texto do Daniel | dele | obrigatória antes de mexer em personagem |

Usadas de verdade na etapa 3: `personagem-3d`, `godot-shaders`, `godot-ui-control`, `game-ui-ux`, `game-visuals`, `game-feel`, `camera-systems`, `godot-animation`, `performance-optimization`.

## Nada novo foi instalado na etapa 3
As skills acima já cobrem Godot, modelo, animação, interface e desempenho. As de outros motores (Unity, Unreal, Roblox) ficam, porque nenhuma skill é apagada, mas não ajudam aqui.

## Modelo de IA (Tripo ou parecido) que o Daniel mandar
Ainda não chegou nenhum para esta etapa, então o caminho abaixo **não foi testado com arquivo do Tripo**. Cada passo já foi usado com outros modelos.

1. **Recebe fora do Git.** O arquivo cru fica fora do repositório, que é público. Anota em `ASSET_CREDITS.md`: site, plano usado e o que ele permite. No Tripo a licença depende do plano: ler a página antes.
2. **Limpa.** `ferramentas/preparar_modelos.gd` junta malhas, reduz triângulos (bicho até 5 mil, personagem até 14 mil) e encolhe a pintura para 512. `ferramentas/personagem/simplificar.mjs` serve quando a malha vem com centenas de milhares.
3. **Foto parada**, frente, três quartos, lado e costas, na luz do jogo. Feia, para aqui.
4. **Esqueleto.** Se vier pronto, confere ombro, cotovelo e pé. Se não vier: `aprendiz/rig.py` prende às nossas juntas e `aprendiz/pegada.py` fecha a mão no cabo.
5. **Movimento.** `aprendiz/passar.py` passa os clipes da Universal Animation Library (CC0) para o corpo dele. Reprova: pé deslizando, braço esticando, arma atravessando.
6. **Só no criativo.** Entra com a marca de licença. Vai para o jogo depois de foto aprovada e licença que permita.

O jogo não guarda chave de nenhum serviço.
