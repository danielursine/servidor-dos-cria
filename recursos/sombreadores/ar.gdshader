shader_type spatial;
// O que anda no ar em volta da câmera: pólen, pó dourado, folha caindo. A caixa acompanha quem olha
// e cada grão reaparece do outro lado. Opaco e minúsculo: quase não custa tinta de tela.
render_mode unshaded, cull_disabled, shadows_disabled;
#include "res://recursos/sombreadores/comum.gdshaderinc"
uniform vec3 caixa = vec3(26.0, 9.0, 26.0);
uniform vec3 cor_po : source_color = vec3(1.0, 0.93, 0.6);
uniform vec3 folha_a : source_color = vec3(0.55, 0.62, 0.2);
uniform vec3 folha_b : source_color = vec3(0.85, 0.6, 0.2);
uniform float ligeiro = 1.0;
varying vec3 cor;
varying float redondo;
void vertex() {
	// CUSTOM: rgb = lugar na caixa, a < 0,8 grão, acima disso folha
	bool eh_folha = INSTANCE_CUSTOM.a > 0.8;
	float f = INSTANCE_CUSTOM.a * 40.0;
	vec3 vt = vec3(g_vento.x, 0.0, g_vento.y) * g_vento.z * ligeiro;
	vec3 anda = eh_folha ? vt * 0.8 * TIME + vec3(sin(TIME * 0.9 + f) * 0.7, -0.75 * TIME, cos(TIME * 0.7 + f) * 0.7)
		: vt * (0.35 + 0.5 * fract(f)) * TIME + vec3(sin(TIME * 0.5 + f), sin(TIME * 0.37 + f * 2.0) * 0.8, cos(TIME * 0.43 + f)) * 0.5;
	vec3 cam = CAMERA_POSITION_WORLD;
	vec3 r = fract((INSTANCE_CUSTOM.rgb * caixa + anda - cam) / caixa + 0.5) - 0.5;
	vec3 o = cam + r * caixa + vec3(0.0, 1.0, 0.0);
	float some = (1.0 - smoothstep(0.38, 0.5, max(max(abs(r.x), abs(r.z)), abs(r.y))));
	longe = distance(cam, o);
	// De noite dois grãos em cada cinco viram vagalume: baixa para o mato, cresce e pisca devagar.
	float vaga = eh_folha || fract(f * 7.0) > 0.62 ? 0.0 : 1.0 - smoothstep(0.05, 0.35, g_dia);
	float pisca = smoothstep(0.1, 0.9, sin(TIME * 1.3 + f * 9.0));
	o.y -= vaga * (r.y * caixa.y * 0.55 + 1.6);
	float s = some * (1.0 + vaga * (0.5 + 1.3 * pisca)) * smoothstep(2.2, 4.5, longe) * (eh_folha ? 0.085 : 0.016 + 0.012 * fract(f * 3.0));
	vec3 v;
	redondo = eh_folha ? 0.0 : 1.0;
	if (eh_folha) {
		float a = TIME * 2.3 + f; float b = TIME * 1.4 + f * 1.7;
		vec3 x = vec3(cos(b), sin(a) * 0.6, sin(b)); vec3 y = normalize(cross(x, vec3(sin(a), 0.7, cos(a))));
		v = (normalize(x) * VERTEX.x + y * VERTEX.y * 0.55) * s;
		cor = mix(folha_a, folha_b, fract(f * 5.0)) * (0.75 + 0.35 * sin(a)) * mix(0.25, 1.0, g_dia);
	} else {
		v = (INV_VIEW_MATRIX[0].xyz * VERTEX.x + INV_VIEW_MATRIX[1].xyz * VERTEX.y) * s;
		cor = cor_po * (0.95 + 0.25 * sin(TIME * 1.7 + f * 3.0)) * mix(0.35, 1.0, g_dia);
		vec3 bicho = fract(f * 11.0) < 0.55 ? vec3(0.28, 0.92, 1.0) : fract(f * 11.0) < 0.78 ? vec3(0.85, 0.48, 1.0) : vec3(1.0, 0.86, 0.36);
		cor = mix(cor, bicho * (0.35 + 0.85 * pisca), vaga);
	}
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(o + v, 1.0);
}
void fragment() {
	if (redondo > 0.5 && length(UV - 0.5) > 0.5) discard;
	ALBEDO = cor * (redondo > 0.5 ? mix(1.15, 0.45, smoothstep(0.12, 0.5, length(UV - 0.5))) : 1.0);
}
