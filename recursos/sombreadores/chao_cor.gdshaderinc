// Cor de base do chão num ponto do mundo. A grama usa a mesma conta e por isso some no terreno.
uniform sampler2D ruido : filter_linear_mipmap, repeat_enable;
uniform sampler2D mapa : filter_linear, repeat_disable;
uniform float tamanho = 160.0;
uniform vec3 viva : source_color = vec3(0.35, 0.55, 0.16);
uniform vec3 seca : source_color = vec3(0.62, 0.62, 0.22);
uniform vec3 funda : source_color = vec3(0.15, 0.32, 0.13);

vec3 tinta_do_chao(vec2 p, float sombra) {
	float g = textureLod(ruido, p / 61.0, 0.0).r;
	float f = textureLod(ruido, p / 19.0 + 0.31, 1.0).g;
	vec3 c = mix(viva, seca, smoothstep(0.46, 0.86, g * 0.72 + f * 0.34));
	c = mix(c, funda, (1.0 - smoothstep(0.10, 0.42, g * 0.62 + f * 0.40)));
	return mix(c, funda, clamp(sombra * 0.9, 0.0, 0.8));
}
