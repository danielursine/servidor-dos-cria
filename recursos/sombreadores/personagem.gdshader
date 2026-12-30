shader_type spatial;
// Aprendiz: uma pintura só, com pele, cabelo, faixa e jardineira tingidos pela máscara.
render_mode specular_disabled, diffuse_lambert;

uniform sampler2D pintura : source_color, filter_linear_mipmap;
uniform sampler2D mascara : filter_linear_mipmap;
uniform vec3 pele : source_color = vec3(0.85, 0.64, 0.49);
uniform vec3 cabelo : source_color = vec3(0.1, 0.09, 0.13);
uniform vec3 cor_faixa : source_color = vec3(0.17, 0.27, 0.52);
uniform vec3 cor_roupa : source_color = vec3(0.29, 0.26, 0.24);
uniform float brilho = 0.0;
uniform vec3 cor_brilho : source_color = vec3(1.0, 0.6, 0.2);
uniform float lampejo = 0.0;

#include "res://recursos/sombreadores/comum.gdshaderinc"

void vertex() { longe = -(MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).z; }

void fragment() {
	vec3 c = texture(pintura, UV).rgb;
	vec4 m = texture(mascara, UV);
	// Essas regiões foram pintadas em cinza 150 (0.305 linear).
	vec3 tinta = (pele * m.r + cabelo * m.g + cor_faixa * m.b + cor_roupa * m.a) / 0.36;
	c *= mix(vec3(1.0), tinta, clamp(m.r + m.g + m.b + m.a, 0.0, 1.0));
	ALBEDO = mix(c, vec3(1.0), lampejo);
	ROUGHNESS = 1.0;
	EMISSION = cor_brilho * brilho + c * lampejo + ALBEDO * luz_do_ceu((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz) + luar(ALBEDO, NORMAL, VIEW, (VIEW_MATRIX * vec4(g_sol_dir, 0.0)).xyz, 1.0);
}

#define CLARO 0.62
#include "res://recursos/sombreadores/luz.gdshaderinc"
