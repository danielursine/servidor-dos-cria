# Pacote de texturas

Hand-painted low poly, sem foto e sem ruído. Cores e usos em [PALETAS.md](PALETAS.md).

```
gaia/      Mundo 0      mercurio/  Mundo 1      comum/  metais, couro, pedra molhada
camadas.webp            as 31 pinturas usadas nas construções, empilhadas numa tira
```

Nomes: `bioma_categoria_item_variacao.png`. Mapas extras ganham sufixo: `..._01_normal.png` e `..._01_roughness.png`.
Chãos, paredes e telhados têm 1024; o resto, 512. Dentro de `camadas.webp` tudo fica em 512.
Só metal, mercúrio líquido, minério, telhado prateado, garra e pedra molhada têm esses dois mapas.

## De onde veio cada uma

| Textura | Origem |
|---|---|
| `gaia_chao_grama`, `mercurio_chao_terra-pedras`, `mercurio_arvore_folhas-acafrao`, `mercurio_arvore_tronco-prateado` | imagens fornecidas para o projeto (`ferramentas/originais/`), recortadas em uma repetição e com a emenda corrigida |
| `gaia_arvore_folhas`, `gaia_arvore_tronco` | as mesmas pinceladas, com a paleta de Gaia |
| todas as outras | pintadas por código em `ferramentas/pintar_texturas.py` |

`flor-roxa`, `bandeirola`, `placa-estrada` e `garra-pena` são recortes com transparência e não repetem. `prop_bau` foi feita para cobrir uma face inteira.

## Usar no Godot 4

**Importação** (já gravada nos `.import`; para arquivos novos, aba Importar):

| Opção | Valor | Motivo |
|---|---|---|
| Compress > Mode | VRAM Compressed | vira ETC2 no Android; uma 1024 ocupa perto de 0,7 MB na memória, contra 5,3 MB sem compressão |
| Mipmaps > Generate | ligado | sem isso o chão cintila ao longe |
| Normal Map | Enable só nos `_normal` | |
| Roughness/normal/máscaras | sem sRGB | no shader, não use `source_color` neles |

O projeto precisa de `rendering/textures/vram_compression/import_etc2_astc=true` (já está).

**Filtro:** Linear Mipmap. Em `StandardMaterial3D`: Sampling > Filter = *Linear Mipmap*, Repeat = ligado. Nearest quebra as pinceladas; anisotrópico só se sobrar desempenho.

**Material simples:** Albedo = a textura, Metallic = 0, Roughness = 1 (ou o mapa), Specular = 0 a 0,2. Para malha sem UV, ligue UV1 > Triplanar e World Triplanar.

**No jogo** há três caminhos:

1. *Construções e objetos* (`Malha`): escolha a pintura antes da forma. Tudo sai em uma chamada de desenho.
   ```gdscript
   m.tex("gaia_madeira_casa").em(pos).caixa(tam, cor)     # a cor tinge de leve
   m.tex("gaia_prop_bau", 0.0, Vector2(1.1, 0.55))        # a imagem inteira cabe nessa medida
   m.tex()                                                # volta à cor lisa
   ```
2. *Chão*: `dados/mundos.json`, campo `pintura` (`base`, `variacao`, `estrada`, `quanto`).
3. *Recortes*: `Malha.recorte(pai, "mercurio_prop_bandeirola", tamanho, posição)`.

Os mapas `_normal` e `_roughness` ficam prontos para uso, mas os sombreadores do jogo não os leem: a luz em faixas com hachura não usa brilho especular, e isso poupa o celular.

No APK entram `camadas.webp` e só os PNG usados diretamente. Se o jogo passar a carregar outro PNG com `load()`, tire o nome dele de `exclude_filter` em `export_presets.cfg`.

## Fazer uma variação sem perder o estilo

```bash
pip install numpy pillow scipy
python3 ferramentas/pintar_texturas.py telhado --variacao 2   # cria ..._02.png com outro sorteio
python3 ferramentas/conferir_texturas.py                      # nome, tamanho e emenda
python3 ferramentas/juntar_camadas.py                         # se for entrar nas construções
```

Para uma textura nova, copie a função mais parecida em `pintar_texturas.py`. O que mantém o conjunto unido:

- de 3 a 5 tons próximos por material, sempre hex da paleta;
- luz de cima e da esquerda; claro puxa para creme, escuro puxa para roxo (função `tom`);
- formas grandes primeiro (facetas, blocos), depois pinceladas chanfradas, por último poucos brilhos;
- nada menor que uns 4 pixels em 512, senão vira ruído no celular.

As quatro texturas que saem de imagem pronta não têm outro sorteio: `--variacao` nelas repete a mesma pintura. Para variar, troque a imagem em `ferramentas/originais/`.

Se preferir gerar por IA de imagem, um pedido que combina com o pacote:
> seamless tileable texture, hand-painted stylized low poly game art, chunky readable shapes, visible angular brush strokes, warm light from top left, matte, no photorealism, no noise, palette #DC5A28 #C6CCD4 #6A1C16, [material]

Depois recorte, reduza para 512 ou 1024 e passe em `conferir_texturas.py`; se a emenda falhar, a função `emendar` de `pincel.py` resolve.

Ao acrescentar uma camada, ponha no **fim** da lista de `juntar_camadas.py` e aumente `slices/vertical` na importação de `camadas.webp`. O limite é 31.
