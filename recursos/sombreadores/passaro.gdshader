shader_type spatial;
// Bando ao fundo: cada ave dá a sua volta no céu e bate asa sozinha.
render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled;
#include "res://recursos/sombreadores/comum.gdshaderinc"
uniform vec3 tinta : source_color = vec3(0.16, 0.18, 0.24);
void vertex() {
	float f = INSTANCE_CUSTOM.r;
	float a = TIME * (0.055 + 0.012 * INSTANCE_CUSTOM.g) + INSTANCE_CUSTOM.b * TAU;
	float r = 52.0 + 22.0 * INSTANCE_CUSTOM.g + sin(TIME * 0.13 + f * 6.0) * 6.0;
	vec3 o = vec3(cos(a) * r, 24.0 + 9.0 * f + sin(TIME * 0.21 + f * 9.0) * 2.5, sin(a) * r);
	vec3 frente = vec3(-sin(a), 0.0, cos(a)); vec3 lado = vec3(cos(a), 0.0, sin(a));
	// Bate, plana, bate.
	float bate = sin(TIME * 9.0 + f * 30.0) * smoothstep(-0.2, 0.4, sin(TIME * 0.7 + f * 20.0)) + 0.25;
	vec3 v = VERTEX;
	v.y += abs(v.x) * bate * 0.7;
	vec3 w = o + (lado * v.x + frente * v.z + vec3(0.0, v.y, 0.0)) * 1.15;
	longe = distance(CAMERA_POSITION_WORLD, w);
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(w, 1.0);
}
void fragment() { ALBEDO = mix(tinta, g_ceu_baixo, 0.35) * mix(0.3, 1.0, g_dia); }
