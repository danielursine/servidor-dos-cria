shader_type spatial;
// Névoa colorida rente ao chão: panos em pé que olham a câmera, todos numa chamada só.
// Some de perto, para nunca cobrir a tela inteira (é o que pesaria no celular).
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
#include "res://recursos/sombreadores/comum.gdshaderinc"
uniform sampler2D ruido : filter_linear_mipmap, repeat_enable;
uniform float forca = 1.0;
varying vec4 cor;
varying vec2 anda;
void vertex() {
	// CUSTOM: r = fase, g = largura/20, b = altura/6, a = quanto resta de dia
	vec3 o = MODEL_MATRIX[3].xyz;
	o.x += sin(TIME * 0.05 + INSTANCE_CUSTOM.r * 30.0) * 1.6;
	vec3 f = CAMERA_POSITION_WORLD - o; f.y = 0.0;
	longe = length(f);
	vec3 lado = normalize(vec3(f.z, 0.0, -f.x) + vec3(0.0001));
	float vis = smoothstep(4.0, 12.0, longe) * (1.0 - smoothstep(58.0, 84.0, longe));
	float k = mix(1.0, INSTANCE_CUSTOM.a, g_dia) * vis * forca;
	cor = vec4(mix(mix(COLOR.rgb * 0.55, vec3(0.36, 0.17, 0.62), 0.72), COLOR.rgb, g_dia), k);
	anda = vec2(TIME * 0.012 + INSTANCE_CUSTOM.r * 7.0, INSTANCE_CUSTOM.r * 3.0);
	vec3 w = o + (lado * VERTEX.x * INSTANCE_CUSTOM.g * 20.0 + vec3(0.0, VERTEX.y + 0.42, 0.0) * INSTANCE_CUSTOM.b * mix(8.4, 6.0, g_dia)) * step(0.01, k);
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(w, 1.0);
}
void fragment() {
	vec2 q = (UV - 0.5) * 2.0;
	float n = texture(ruido, UV * vec2(0.55, 0.16) + anda).g * 0.65 + texture(ruido, UV * vec2(1.3, 0.4) - anda * 1.7).r * 0.35;
	float corpo = (1.0 - smoothstep(0.35, 1.0, abs(q.x))) * (1.0 - smoothstep(-0.2, 0.95, -q.y + (n - 0.5) * 0.9)) * smoothstep(-1.0, -0.55, -q.y);
	ALBEDO = cor.rgb * (0.86 + 0.3 * n);
	ALPHA = clamp(corpo * smoothstep(0.30, 0.72, n) * cor.a, 0.0, 1.0);
}
