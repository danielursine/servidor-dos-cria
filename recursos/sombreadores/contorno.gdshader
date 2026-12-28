shader_type spatial;
// Traço de nanquim: casca invertida. Usado só em personagens e bichos.
render_mode unshaded, cull_front, shadows_disabled;
uniform float espessura = 0.018;
uniform float por_normal = 0.0; // 1 = malha única com esqueleto
uniform float por_tangente = 0.0; // 1 = direção do traço gravada na tangente (corpo de blocos numa malha só)
uniform vec4 cor : source_color = vec4(0.12, 0.08, 0.06, 1.0);
void vertex() {
	if (por_tangente > 0.5) VERTEX += normalize(TANGENT) * espessura;
	else VERTEX += normalize(mix(VERTEX + NORMAL * 2.0, NORMAL, por_normal)) * espessura;
}
void fragment() { ALBEDO = cor.rgb; }
