shader_type spatial;
// Fumaça de chaminé e poeira que o vento levanta: todas as baforadas do mundo numa chamada só.
// Nada nasce nem morre: cada baforada repete a própria vida no relógio do sombreador.
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;
#include "res://recursos/sombreadores/comum.gdshaderinc"
uniform float fartura = 1.0;   // 0.5 = uma baforada sim, outra não
uniform sampler2D ruido : filter_linear_mipmap, repeat_enable;
varying vec4 cor;
varying float giro;
void vertex() {
	// CUSTOM: r = fase, g = 0 fumaça / 1 poeira, b = tamanho
	float poeira = INSTANCE_CUSTOM.g;
	float t = fract(TIME / mix(6.5, 4.2, poeira) + INSTANCE_CUSTOM.r);
	vec3 o = MODEL_MATRIX[3].xyz;
	vec3 vt = vec3(g_vento.x, 0.0, g_vento.y) * g_vento.z;
	o += mix(vec3(0.0, 3.6 * t, 0.0) + vt * 3.0 * t * t, vec3(0.0, 0.25 + 0.7 * t, 0.0) + vt * 7.0 * t, poeira);
	o.x += sin(INSTANCE_CUSTOM.r * 40.0 + t * 5.0) * 0.2;
	float s = mix(mix(0.30, 1.25, sqrt(t)), mix(0.5, 2.2, t), poeira) * INSTANCE_CUSTOM.b;
	longe = distance(CAMERA_POSITION_WORLD, o);
	giro = INSTANCE_CUSTOM.r * 9.0 + t * 0.8;
	float vis = (1.0 - smoothstep(60.0, 80.0, longe)) * smoothstep(1.5, 5.0, longe) * step(fract(INSTANCE_CUSTOM.r * 3.5), fartura);
	cor = vec4(COLOR.rgb * mix(0.22, 1.0, g_dia), smoothstep(0.0, 0.12, t) * (1.0 - t) * mix(0.72, 0.20, poeira) * vis);
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(o + (INV_VIEW_MATRIX[0].xyz * VERTEX.x + INV_VIEW_MATRIX[1].xyz * VERTEX.y) * s * step(0.01, vis), 1.0);
}
void fragment() {
	vec2 q = UV - 0.5;
	q = mat2(vec2(cos(giro), sin(giro)), vec2(-sin(giro), cos(giro))) * q;
	float n = texture(ruido, q * 0.35 + giro * 0.07).g;
	float r = length(UV - 0.5) * 2.0 + (n - 0.5) * 0.45;
	ALBEDO = cor.rgb * (0.82 + 0.30 * (1.0 - smoothstep(-0.3, 0.2, UV.y - 0.5 + (n - 0.5) * 0.4)));
	ALPHA = cor.a * (1.0 - smoothstep(0.45, 0.92, r));
}
