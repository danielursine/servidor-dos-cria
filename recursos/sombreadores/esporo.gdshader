shader_type spatial;
// Esporos que sobem dos cogumelos que brilham: pontinhos numa chamada só, a vida corre no relógio.
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
#include "res://recursos/sombreadores/comum.gdshaderinc"
varying vec3 cor;
void vertex() {
	float t = fract(TIME * (0.10 + 0.07 * INSTANCE_CUSTOM.g) + INSTANCE_CUSTOM.r);
	vec3 o = MODEL_MATRIX[3].xyz;
	float a = INSTANCE_CUSTOM.b * TAU + t * 3.0;
	o += vec3(cos(a) * (0.18 + 0.5 * t), 0.15 + 1.5 * t, sin(a) * (0.18 + 0.5 * t));
	o += vec3(g_vento.x, 0.0, g_vento.y) * g_vento.z * t * t * 0.5;
	longe = distance(CAMERA_POSITION_WORLD, o);
	float k = sin(t * PI) * (1.0 - smoothstep(16.0, 26.0, longe)) * (0.6 + 0.4 * sin(TIME * 3.0 + INSTANCE_CUSTOM.g * 20.0));
	cor = COLOR.rgb * k * mix(1.0, 0.7, g_dia);
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(o + (INV_VIEW_MATRIX[0].xyz * VERTEX.x + INV_VIEW_MATRIX[1].xyz * VERTEX.y) * 0.10 * step(0.01, k), 1.0);
}
void fragment() {
	float r = clamp(1.0 - length(UV - 0.5) * 2.0, 0.0, 1.0);
	ALBEDO = cor * (r * r * 1.6);
}
