class_name Movimentos
extends Resource
## Clipes do Quaternius (UAL1 e UAL2, CC0) já passados para o corpo do aprendiz.
## Gerado por ferramentas/personagem/passar.py e guardar_movimentos.gd.

@export var ossos: PackedStringArray
@export var fps := 30.0
@export var clipes := {}      ## nome -> {dur, n, laco, raiz, quad, q}

func duracao(nome: String) -> float: return clipes[nome].dur

## Escreve em `pose` as rotações locais no instante t e devolve a posição do quadril.
func ler(nome: String, t: float, pose: Array[Quaternion]) -> Vector3:
	var c: Dictionary = clipes[nome]
	var f: float = (fposmod(t, c.dur) if c.laco else clampf(t, 0.0, c.dur)) * fps
	var n: int = c.n
	var a := mini(int(f), n - 1)
	var b := mini(a + 1, n - 1)
	var k := f - a
	var q: PackedVector4Array = c.q
	var m := ossos.size()
	for i in m:
		var x := q[a * m + i].lerp(q[b * m + i], k)
		pose[i] = Quaternion(x.x, x.y, x.z, x.w).normalized()
	return (c.quad[a] as Vector3).lerp(c.quad[b], k)

## Quanto o corpo avança entre dois instantes do clipe, em metros.
func avanco(nome: String, de: float, ate: float) -> float: return _raiz(nome, ate) - _raiz(nome, de)

func _raiz(nome: String, t: float) -> float:
	var c: Dictionary = clipes[nome]
	var voltas := floorf(t / c.dur) if c.laco else 0.0
	var f: float = (fposmod(t, c.dur) if c.laco else clampf(t, 0.0, c.dur)) * fps
	var a := mini(int(f), int(c.n) - 1)
	var r: PackedFloat32Array = c.raiz
	return lerpf(r[a], r[mini(a + 1, int(c.n) - 1)], f - a) + voltas * r[-1]
