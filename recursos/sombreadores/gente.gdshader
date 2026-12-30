shader_type spatial;
// Moradores: roupa, cabelo e pele em cinza pintado, tingidos pela cor do vértice; mãos e botas são as do
// aprendiz, com a pintura dele. COLOR.a = camada: até 30 objeto (gravura.gdshader), 40 a 44 roupas.png,
// 50 pele do aprendiz, 51 couro do aprendiz, 200 brasa, 255 só a cor.
render_mode specular_disabled, diffuse_lambert;

uniform float brilho = 0.0;
uniform vec3 cor_brilho : source_color = vec3(1.0, 0.6, 0.2);
uniform float lampejo = 0.0;
uniform sampler2DArray camadas_pintadas : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2DArray roupas : filter_linear_mipmap, repeat_enable;
uniform sampler2D pintura : source_color, filter_linear_mipmap;
varying flat float camada;

#include "res://recursos/sombreadores/comum.gdshaderinc"

void vertex() {
	camada = floor(COLOR.a * 255.0 + 0.5);
	longe = -(MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).z;
}

void fragment() {
	vec3 c = COLOR.rgb;
	if (camada < 31.0) c *= texture(camadas_pintadas, vec3(UV, camada), g_miudo).rgb * 2.0;
	else if (camada < 45.0) c *= texture(roupas, vec3(UV, camada - 40.0), g_miudo).r * 2.0;
	else if (camada < 52.0) c *= camada < 50.5 ? clamp(lum(texture(pintura, UV).rgb) / 0.55, 0.60, 1.6) : min(lum(texture(pintura, UV).rgb) / 0.36, 1.6);
	// A pele do aprendiz é clara e quente; a dos moradores acompanha, seja qual for o tom.
	if (camada == 43.0 || camada == 50.0) c = min(c * vec3(1.17, 1.13, 1.08), vec3(1.0));
	c = matiz(c);
	ALBEDO = mix(c, vec3(1.0), lampejo);
	ROUGHNESS = 1.0;
	EMISSION = cor_brilho * brilho + c * lampejo + ALBEDO * luz_do_ceu((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz) + luar(ALBEDO, NORMAL, VIEW, (VIEW_MATRIX * vec4(g_sol_dir, 0.0)).xyz, 1.0);
	if (camada > 199.5 && camada < 200.5) { EMISSION = COLOR.rgb; ALBEDO = vec3(0.0); }
}

#include "res://recursos/sombreadores/luz.gdshaderinc"
