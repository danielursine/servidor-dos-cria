shader_type spatial;
// Água rasa do desfiladeiro: espelha o céu pintado e corre; na cascata o risco desce.
render_mode specular_disabled, diffuse_lambert, cull_disabled, shadows_disabled;
#include "res://recursos/sombreadores/comum.gdshaderinc"
uniform sampler2D ruido : filter_linear_mipmap, repeat_enable;
varying vec3 p;
varying vec3 nm;
void vertex() { p = VERTEX; nm = NORMAL; longe = -(MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).z; }
void fragment() {
	float cai = 1.0 - smoothstep(0.75, 0.95, nm.y);
	vec2 corre = mix(vec2(p.x * 0.10 - TIME * 0.10, p.z * 0.22), vec2(p.z * 0.45, p.y * 0.08 + TIME * 0.45), cai);
	float a = texture(ruido, corre).g; float b = texture(ruido, corre * 2.3 + 0.3).r;
	vec3 olhar = normalize((INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz);
	vec3 n = normalize(vec3((a - 0.5) * 0.5, 1.0, (b - 0.5) * 0.5));
	vec3 r = reflect(-olhar, n); r.y = abs(r.y);
	vec3 c = mix(vec3(0.05, 0.24, 0.28) * mix(0.4, 1.0, g_dia), espelho(r), 0.35);
	float espuma = smoothstep(0.56, 0.70, a * 0.6 + b * 0.4 + cai * 0.10);
	c = mix(c, vec3(0.80, 0.92, 0.92) * mix(0.25, 1.0, g_dia), espuma * mix(0.35, 0.85, cai));
	ALBEDO = vec3(0.0); EMISSION = c; ROUGHNESS = 1.0;
}
