shader_type spatial;
// Auréola pintada de brasa, vela, janela e magia: o "bloom" só onde há luz, sem passada de tela.
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
#include "res://recursos/sombreadores/comum.gdshaderinc"
uniform float forca = 1.0;
uniform bool solto = false;       // quadrado avulso (magia): não depende da hora
uniform vec4 tinta : source_color = vec4(1.0);
varying vec3 cor;
void vertex() {
	vec3 o = MODEL_MATRIX[3].xyz;
	float t = length(MODEL_MATRIX[0].xyz);
	vec3 f = CAMERA_POSITION_WORLD - o;
	longe = length(f);
	float noite = 1.0 - g_dia;
	// CUSTOM: r = brilho de dia, g = brilho à noite, b = tremor de fogo, a = fase
	float k = solto ? 1.0 : mix(INSTANCE_CUSTOM.r, INSTANCE_CUSTOM.g, noite);
	k *= 1.0 - (solto ? 0.0 : INSTANCE_CUSTOM.b) * (0.18 + 0.12 * sin(TIME * 9.0 + INSTANCE_CUSTOM.a * 40.0) + 0.10 * sin(TIME * 23.0 + INSTANCE_CUSTOM.a * 9.0));
	k *= smoothstep(0.8, 3.0, longe);
	cor = (solto ? tinta.rgb : COLOR.rgb) * k * forca * g_brilho;
	vec3 w = o + f / longe * min(0.35, longe * 0.3) + (INV_VIEW_MATRIX[0].xyz * VERTEX.x + INV_VIEW_MATRIX[1].xyz * VERTEX.y) * t * step(0.01, k);
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(w, 1.0);
}
void fragment() {
	float r = clamp(1.0 - length(UV - 0.5) * 2.0, 0.0, 1.0);
	ALBEDO = cor * (r * r * 0.55 + r * r * r * r * 0.6);
}
