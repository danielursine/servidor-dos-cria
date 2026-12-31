shader_type spatial;
// Por cima da peça da forja: a brasa de cada pedaço, a trinca antes de partir e o brilho do rebolo.
// dados: uma coluna por pedaço. R = calor já em degraus de cor, G = trinca, B = quanto passou no rebolo.
render_mode unshaded, blend_mix, depth_draw_never, shadows_disabled;

uniform sampler2D dados : filter_linear, repeat_disable;
uniform sampler2D cru : filter_nearest, repeat_disable;
uniform float largura = 1.62;             // metros da bigorna que a textura cobre
uniform float colunas = 40.0;
uniform float pulso = 0.0;
varying vec3 onde;

vec3 brasa(float t) {
	vec3 c = mix(vec3(0.16, 0.02, 0.01), vec3(0.62, 0.05, 0.01), smoothstep(0.08, 0.26, t));
	c = mix(c, vec3(1.0, 0.27, 0.03), smoothstep(0.26, 0.44, t));
	c = mix(c, vec3(1.0, 0.68, 0.16), smoothstep(0.50, 0.74, t));
	return mix(c, vec3(1.0, 0.97, 0.84), smoothstep(0.78, 0.96, t));
}

void vertex() { onde = VERTEX; }

void fragment() {
	float u = onde.x / largura + 0.5;
	vec3 d = texture(dados, vec2(u, 0.5)).rgb;
	float t = d.r;
	vec3 cor = brasa(t);
	float a = smoothstep(0.07, 0.40, t) * 0.92;
	// Trinca: risco em ziguezague no pedaço que sofreu; engrossa e lateja quando está para partir.
	for (int k = -1; k <= 1; k++) {
		float col = floor(u * colunas) + float(k);
		float f = texture(cru, vec2((col + 0.5) / colunas, 0.5)).g;
		if (f > 0.05) {
			float centro = ((col + 0.5) / colunas - 0.5) * largura;
			float zig = sin(onde.z * 95.0 + col) * 0.007 + sin(onde.z * 41.0 + col * 2.0) * 0.010;
			float dist = abs(onde.x - centro - zig);
			float grossa = 0.0025 + 0.011 * f;
			float borda = (1.0 - smoothstep(grossa, grossa * 2.6, dist)) * smoothstep(0.05, 0.2, f);
			float lateja = f > 0.6 ? 0.55 + 0.45 * pulso : 0.55;
			cor = mix(cor, vec3(1.0, 0.16, 0.06), borda * lateja);
			a = max(a, borda * lateja);
			float miolo = 1.0 - smoothstep(grossa * 0.7, grossa, dist);
			cor = mix(cor, vec3(0.02, 0.01, 0.01), miolo);
			a = max(a, miolo);
		}
	}
	// Rebolo: fosco vira espelho; demais, a cor da têmpera foge para o azul.
	float l = d.b * 2.5;
	float brilha = smoothstep(0.35, 1.0, l) * (1.0 - smoothstep(0.1, 0.3, t));
	float faixa = smoothstep(0.75, 1.0, sin(onde.x * 26.0 + onde.z * 40.0) * 0.5 + 0.5);
	cor = mix(cor, vec3(0.86, 0.92, 1.0), brilha * step(a, 0.5));
	a = max(a, brilha * (0.20 + 0.45 * faixa));
	float azul = smoothstep(1.75, 2.3, l);
	cor = mix(cor, vec3(0.12, 0.20, 0.62), azul);
	a = max(a, azul * 0.8);
	ALBEDO = cor;
	ALPHA = a;
}
