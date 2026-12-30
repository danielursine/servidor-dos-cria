shader_type canvas_item;
// Pedaço do mapa pintado do chão, a guache, sobre pergaminho. Só aparece o que já foi andado.
uniform sampler2D mapa : filter_linear, repeat_disable;
uniform sampler2D explorado : filter_linear, repeat_disable;
uniform sampler2D ruido : filter_linear_mipmap, repeat_enable;
uniform vec2 centro = vec2(0.5);
uniform float janela = 0.5;
uniform float redondo = 0.0;       // 1 = papel recortado em círculo
uniform vec2 razao = vec2(1.0);   // tela mais larga que alta mostra mais mundo para os lados
uniform vec4 mato : source_color = vec4(0.42, 0.50, 0.26, 1.0);
uniform vec4 mata : source_color = vec4(0.27, 0.36, 0.19, 1.0);
uniform vec4 trilha : source_color = vec4(0.82, 0.70, 0.48, 1.0);
uniform vec4 agua : source_color = vec4(0.16, 0.38, 0.45, 1.0);
uniform vec4 papel : source_color = vec4(0.80, 0.66, 0.45, 1.0);
void fragment() {
	vec2 u = centro + (UV - 0.5) * janela * razao;
	vec4 m = texture(mapa, u);
	float n = texture(ruido, u * 5.0).r;
	float f = texture(ruido, u * 17.0).g;
	vec3 c = mix(mata.rgb, mato.rgb, smoothstep(0.30, 0.62, n));
	c = mix(c, trilha.rgb, m.g * 0.35);
	c = mix(c, mata.rgb * 0.72, m.a * 0.55);
	float r = m.r + (f - 0.5) * 0.18;
	c = mix(c, vec3(0.24, 0.17, 0.10), smoothstep(0.14, 0.30, r) * 0.65);
	c = mix(c, trilha.rgb, smoothstep(0.30, 0.46, r));
	float l = m.b + (f - 0.5) * 0.18;
	c = mix(c, vec3(0.10, 0.14, 0.15), smoothstep(0.16, 0.32, l) * 0.8);
	c = mix(c, agua.rgb, smoothstep(0.32, 0.46, l));
	c *= 0.86 + 0.28 * f;
	vec3 p = papel.rgb * (0.80 + 0.40 * n);
	vec2 b = step(vec2(0.0), u) * step(u, vec2(1.0));
	float e = texture(explorado, u).r * b.x * b.y + (f - 0.5) * 0.22;
	c = mix(p, mix(p * 0.45, c, smoothstep(0.44, 0.58, e)), smoothstep(0.32, 0.46, e));
	vec2 q = abs(UV - 0.5) * 2.0;
	float raio = mix(max(q.x, q.y), length(q), redondo);
	c *= 1.0 - 0.30 * smoothstep(0.72, 1.0, raio);
	COLOR = vec4(c, mix(1.0, 1.0 - smoothstep(0.985, 1.0, raio), redondo));
}
