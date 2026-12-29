# Personagem

**Em uso: pasta `aprendiz/`** (aprendiz de regata e bermuda, player oficial). Precisa da pasta `$TRABALHO` com `arte/mesh.npz` e `arte/seg.npy`
(saída de `1_curvatura.py` e `partes.py`), `vers/53f8e02` e `vers/57199ee` (cópias desses commits), os zips UAL abertos e uma subpasta `rig/`. Ordem:
`dedos.py` (juntas dos dedos), `rig.py` (esqueleto e pesos), `pegada.py` (dedos em volta do cabo, rode sempre depois do rig),
`passar.py` (clipes UAL no corpo dele) e, no Godot, `guardar_movimentos.gd -- $TRABALHO/rig/movimentos.json`. Os zips não ficam no repositório.

**`chubby.py` (ferreiro da 0.4, saiu do jogo).** Lê o GLB cru do ferreiro (fora do repositório, 19 MB) e grava `recursos/personagem/ferreiro.*`:
recorta o martelo soldado, acerta a proporção, amarra a bandana, limpa a pintura, reduz de 408 mil para 11 mil triângulos e prende às 18 juntas.

    pip install numpy scipy pillow fast-simplification xatlas
    python3 chubby.py /caminho/player-chubby-blacksmith.glb

Ajustes rápidos no topo de cada passo: `CAB` (tamanho da cabeça), `ESTICA` (pernas e tronco), `ALT`/`INCL`/`MEIA` (altura, inclinação e largura da bandana), `TRIS`.

O que vem abaixo é o caminho do aprendiz antigo, que saiu do jogo na 0.4 (os arquivos dele estão no histórico, commit 2420da1).

# Da escultura do Meshy ao aprendiz animado

O GLB original tem 979 mil triângulos, sem cor, sem UV e sem esqueleto, e por isso não fica no repositório.
Estes passos o transformaram em `recursos/personagem/` (9 mil triângulos, pintura 1024, 11 ossos).

```bash
pip install numpy scipy pillow fast-simplification xatlas
cd ferramentas/personagem
export APRENDIZ_GLB=/caminho/do/arquivo.glb
python3 1_curvatura.py   # grava mesh.npz (intermediário)
python3 partes.py        # separa em partes numeradas; abra cab.png, cor.png e per.png
python3 assar.py         # pinta, reduz, prende aos ossos e exporta
```

`python3 vestir.py ENTRADA SAIDA` veste a saída de assar.py (calça comprida, manga, avental, luva). Rode uma vez só, com a entrada fora da pasta de saída.

Para outra escultura, os números das partes mudam: olhe os três mapas e ajuste as linhas `p('material', números...)`
e as cores em `COR` (arquivo `cor.py`), depois as listas `sup` e `per` (braços e pernas) em `assar.py`.
A escultura precisa vir em pé, de frente para +Z, com os braços abaixados e afastados do corpo.
