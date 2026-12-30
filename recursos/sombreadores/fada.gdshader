shader_type spatial;
// Fadinha: ponto de luz com halo que ronda o cogumelo e o cristal. Só existe à noite.
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
#include "res://recursos/sombreadores/comum.gdshaderinc"
varying vec3 cor;
void vertex() {
	vec3 o = MODEL_MATRIX[3].xyz; vec3 f = INSTANCE_CUSTOM.rgb;
	float noite = 1.0 - smoothstep(0.05, 0.45, g_dia);
	float a = TIME * (0.25 + 0.45 * f.x) * (f.y > 0.5 ? 1.0 : -1.0) + f.z * 40.0;
	float r = 0.9 + 1.7 * f.y + 0.35 * sin(TIME * 0.7 + f.x * 20.0);
	o += vec3(cos(a) * r, 0.5 + 2.3 * f.x + 0.35 * sin(TIME * 1.1 + f.z * 30.0), sin(a) * r);
	longe = distance(CAMERA_POSITION_WORLD, o);
	float pisca = 0.62 + 0.38 * sin(TIME * (2.0 + f.y) + f.x * 50.0);
	cor = COLOR.rgb * noite * pisca * smoothstep(1.0, 3.0, longe);
	float t = (0.20 + 0.14 * f.z) * step(0.01, noite) * (1.0 + 0.012 * longe);
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(o + (INV_VIEW_MATRIX[0].xyz * VERTEX.x + INV_VIEW_MATRIX[1].xyz * VERTEX.y) * t, 1.0);
}
void fragment() {
	float r = clamp(1.0 - length(UV - 0.5) * 2.0, 0.0, 1.0);
	ALBEDO = cor * r * r * 0.7 + mix(cor, vec3(lum(cor)), 0.5) * smoothstep(0.66, 0.80, r) * 1.4;
}
