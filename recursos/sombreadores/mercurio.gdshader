shader_type spatial;
// Mercúrio de fonte: espelho parado (cor branca) ou fio que cai (vermelho = 0).
render_mode unshaded, shadows_disabled;
uniform sampler2D ruido : filter_linear_mipmap, repeat_enable;
#include "res://recursos/sombreadores/comum.gdshaderinc"
#include "res://recursos/sombreadores/mercurio.gdshaderinc"
uniform float agua = 0.0;        // 1 = água clara no lugar do mercúrio
varying vec3 mundo;
void vertex() {
	mundo = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	longe = -(MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).z;
}
void fragment() {
	vec3 olhar = normalize((INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz);
	vec3 n;
	if (COLOR.r > 0.5) ALBEDO = agua > 0.5 ? mercurio(mundo.xz * 1.6, olhar, n) : metal_vivo(mundo.xz * 1.5, olhar, n);
	else {
		float f = texture(ruido, vec2((mundo.x + mundo.z) * 0.5, mundo.y * 0.22 + TIME * 0.9)).g;
		vec3 nw = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz + vec3(f - 0.5, 0.3, f - 0.5));
		ALBEDO = (mix(vec3(lum(espelho(reflect(-olhar, nw)))), vec3(1.0), 0.25) + smoothstep(0.55, 0.8, f) * 0.35) * mix(0.32, 0.95, g_dia);
	}
	if (agua > 0.5) ALBEDO = mix(ALBEDO * vec3(0.70, 0.98, 1.02), vec3(0.30, 0.68, 0.74) * mix(0.4, 1.0, g_dia), COLOR.r > 0.5 ? 0.45 : 0.18);
}
