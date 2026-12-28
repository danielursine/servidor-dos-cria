shader_type spatial;
// Chão do bioma: pintura base, pintura de variação e estrada, misturadas por um mapa.
// mapa.r = estrada, mapa.g = variação, mapa.b = margem de riacho e poça.
render_mode specular_disabled, diffuse_lambert;

uniform sampler2D base : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D variacao : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D estrada : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D mapa : filter_linear, repeat_disable;
uniform float tamanho = 160.0;
uniform float metros = 7.0;
uniform float metros_estrada = 4.5;
uniform vec3 margem : source_color = vec3(0.35, 0.12, 0.08);
varying vec3 mundo;

void vertex() { mundo = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }

float lum(vec3 c) { return dot(c, vec3(0.35, 0.5, 0.15)); }

void fragment() {
	vec2 p = mundo.xz;
	vec4 m = texture(mapa, p / tamanho + 0.5);
	vec3 a = texture(base, p / metros).rgb;
	// A mesma pintura, girada e muito maior, quebra a repetição que se veria de longe.
	float longe = lum(texture(base, vec2(p.y, -p.x) / (metros * 4.3)).rgb);
	a *= 0.62 + 0.42 * smoothstep(0.05, 0.5, longe);
	a = mix(vec3(lum(a)), a, 0.88);
	vec3 v = texture(variacao, p / (metros * 1.15)).rgb;
	vec3 e = texture(estrada, p / metros_estrada).rgb;
	// O claro e o escuro da pintura recortam a borda: nada de degradê liso.
	vec3 c = mix(a, v, smoothstep(0.42, 0.58, m.g + (lum(v) - lum(a)) * 0.35));
	c = mix(c, margem * (0.6 + lum(a) * 1.6), smoothstep(0.35, 0.6, m.b + (lum(a) - 0.25) * 0.4) * 0.85);
	c = mix(c, e, smoothstep(0.42, 0.56, m.r + (lum(e) - lum(a)) * 0.45));
	ALBEDO = c * COLOR.rgb * 2.0;
	ROUGHNESS = 1.0;
}

#include "res://recursos/sombreadores/luz.gdshaderinc"
