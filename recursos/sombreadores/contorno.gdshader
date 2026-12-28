shader_type spatial;
// Traço de nanquim: casca invertida. Usado só em personagens e bichos.
render_mode unshaded, cull_front, shadows_disabled;
uniform float espessura = 0.018;
uniform float por_normal = 0.0; // 1 = malha única com esqueleto
uniform vec4 cor : source_color = vec4(0.12, 0.08, 0.06, 1.0);
void vertex() { VERTEX += normalize(mix(VERTEX + NORMAL * 2.0, NORMAL, por_normal)) * espessura; }
void fragment() { ALBEDO = cor.rgb; }
