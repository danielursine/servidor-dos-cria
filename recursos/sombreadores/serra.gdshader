shader_type spatial;
// Serra do fundo: cor pintada por ruído, encosta e altura; quanto mais longe, mais ar na frente.
render_mode unshaded, shadows_disabled, fog_disabled;
#include "res://recursos/sombreadores/comum.gdshaderinc"
uniform sampler2D ruido : filter_linear_mipmap, repeat_enable;
uniform vec3 baixa : source_color;     // mata ou terra do pé
uniform vec3 media : source_color;
uniform vec3 rocha : source_color;
uniform float alto = 40.0;
varying vec3 mundo;
varying vec3 nm;
varying float ar;                      // 0 no anel de perto, 1 no de longe
void vertex() {
	mundo = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	nm = NORMAL; ar = COLOR.r;
	longe = -(MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).z;
}
void fragment() {
	vec2 lado = vec2(atan(mundo.z, mundo.x) * 14.0, mundo.y * 0.11);
	vec4 a = texture(ruido, lado * 0.11); vec4 b = texture(ruido, lado * 0.34 + 0.4);
	float valeta = texture(ruido, lado * vec2(0.9, 0.16)).g;
	vec3 n = normalize(nm + vec3((valeta - 0.5) * 0.55, 0.0, (a.g - 0.5) * 0.5));
	float h = mundo.y / alto + (b.g - 0.5) * 0.24;
	vec3 c = mix(baixa, media, smoothstep(0.05, 0.42, h));
	c = mix(c, rocha, smoothstep(0.34, 0.62, h + (0.55 - n.y) * 0.45));
	c *= (0.80 + 0.40 * smoothstep(0.25, 0.75, a.r * 0.6 + b.g * 0.4)) * (0.86 + 0.28 * valeta);   // clareira grande e valeta que desce
	// Luz em duas faixas, com a sombra puxada para a cor do céu.
	float l = dot(n, g_sol_dir);
	float faixa = 0.5 * smoothstep(-0.05, 0.12, l) + 0.5 * smoothstep(0.30, 0.48, l);
	vec3 sombra = mix(c * 0.42, g_ceu_alto * lum(c), 0.45);
	c = mix(sombra, c * 1.15 * mix(vec3(1.0), g_sol, 0.6), faixa);
	c = mix(matiz(c), vec3(lum(c)) * vec3(0.75, 0.55, 1.5), 0.7 * (1.0 - g_dia)) * mix(0.16, 1.0, g_dia);
	float bruma = mix(0.26, 0.68, ar) + 0.30 * (1.0 - smoothstep(0.0, 0.30, mundo.y / alto));
	ALBEDO = mix(c, mix(g_ceu_baixo, g_ceu_alto, 0.10 + 0.25 * ar), clamp(bruma, 0.0, 0.94));
}
