class_name Fundir
extends RefCounted
## Junta malhas de mesmo material numa só: muitas chamadas de desenho viram uma.

var _a: Array = [PackedVector3Array(), PackedVector3Array(), PackedColorArray(), PackedVector2Array()]

func somar(m: Mesh, superficie: int, t: Transform3D) -> void:
	var s := m.surface_get_arrays(superficie); var v: PackedVector3Array = s[Mesh.ARRAY_VERTEX]
	var n: PackedVector3Array = s[Mesh.ARRAY_NORMAL]; var c: Variant = s[Mesh.ARRAY_COLOR]; var u: Variant = s[Mesh.ARRAY_TEX_UV]
	if s[Mesh.ARRAY_INDEX] != null and not (s[Mesh.ARRAY_INDEX] as PackedInt32Array).is_empty(): return      # só as nossas, sem índice
	_a[0].append_array(t * v)
	_a[1].append_array(Transform3D(t.basis.orthonormalized(), Vector3.ZERO) * n)
	if c == null: c = PackedColorArray(); c.resize(v.size()); c.fill(Color.WHITE)
	if u == null: u = PackedVector2Array(); u.resize(v.size())
	_a[2].append_array(c); _a[3].append_array(u)

func vazia() -> bool: return _a[0].is_empty()
func pronta() -> ArrayMesh:
	var m := ArrayMesh.new(); var arr := []; arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = _a[0]; arr[Mesh.ARRAY_NORMAL] = _a[1]; arr[Mesh.ARRAY_COLOR] = _a[2]; arr[Mesh.ARRAY_TEX_UV] = _a[3]
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return m
