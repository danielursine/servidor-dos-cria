shader_type spatial;
// Fundo do mundo: três camadas de morro e montanha em facetas, sem textura. Fica sempre atrás de tudo
// e quase acompanha a câmera, então nunca chega perto nem atravessa o mapa.
render_mode unshaded, shadows_disabled, fog_disabled, cull_disabled;
#include "res://recursos/sombreadores/comum.gdshaderinc"
uniform vec3 baixa : source_color;     // mata ou terra do pé
uniform vec3 media : source_color;
uniform vec3 rocha : source_color;
varying vec3 nm;
varying vec3 q;                        // r = camada (0 perto, 1 longe), g = sorteio da faceta, b = altura na camada
void vertex() {
	nm = NORMAL; q = COLOR.rgb;
	vec3 w = VERTEX + vec3(CAMERA_POSITION_WORLD.x, 0.0, CAMERA_POSITION_WORLD.z) * mix(0.62, 0.94, q.r);
	longe = 200.0;
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(w, 1.0);
	POSITION.z = -POSITION.w * (0.99995 - 0.00005 * (1.0 - q.r));   // GL Compatibility: -1 é o fundo. Fica entre o domo do céu e a terra
}
void fragment() {
	vec3 n = normalize(nm);
	float h = q.b + (q.g - 0.5) * 0.30;
	vec3 c = mix(baixa, media, smoothstep(0.10, 0.60, h));
	c = mix(c, rocha, smoothstep(0.45, 0.85, h) * smoothstep(0.1, 0.5, q.r));
	c *= 0.82 + 0.34 * q.g;
	float l = dot(n, g_sol_dir);
	float faixa = 0.45 * smoothstep(-0.10, 0.05, l) + 0.55 * smoothstep(0.25, 0.42, l);
	vec3 sombra = mix(c * 0.45, g_ceu_alto * lum(c), 0.50);
	c = mix(sombra, c * 1.12 * mix(vec3(1.0), g_sol, 0.6), faixa);
	c = mix(matiz(c), vec3(lum(c)) * vec3(0.75, 0.55, 1.5), 0.7 * (1.0 - g_dia)) * mix(0.16, 1.0, g_dia);
	// O ar engrossa no pé e a cada camada: é isso que dá a distância.
	float bruma = mix(0.32, 0.64, q.r) + 0.34 * (1.0 - smoothstep(0.0, 0.62, q.b));
	ALBEDO = mix(c, mix(g_ceu_baixo, g_ceu_alto, 0.12 + 0.30 * q.r), clamp(bruma, 0.0, 0.95));
}
