shader_type spatial;
// Modelo pronto (CC0, CC-BY...) trazido para o estilo do jogo: pintura ou cor de vértice passada
// para uma rampa de três cores nossas, menos tons, e a mesma luz de gravura do resto.
render_mode specular_disabled, diffuse_lambert, cull_disabled;

uniform sampler2D pintura : source_color, filter_linear_mipmap;
uniform sampler2D acesa : source_color, filter_linear_mipmap, hint_default_black;
uniform float tem_pintura = 1.0;
uniform vec3 escura : source_color = vec3(0.1);
uniform vec3 media : source_color = vec3(0.5);
uniform vec3 clara : source_color = vec3(0.9);
uniform float tinge = 0.0;      // 0 = cor de origem, 1 = só a nossa rampa
uniform float poupa = 0.0;      // guarda osso, dente e olho (claro e quente) como vieram
uniform float ganho = 1.0;
uniform float meio = 0.35;      // brilho da pintura que vira a cor do meio
uniform float acende = 0.0;
uniform float lampejo = 0.0;
uniform sampler2D paleta : source_color, filter_nearest;   // modelo de base CC0: a peça vem em UV.x, a cor daqui
uniform float tem_paleta = 0.0;
uniform float brasa = 0.0;       // quanto acende o que veio marcado com alfa zero (pinta, olho do gato)

#include "res://recursos/sombreadores/comum.gdshaderinc"

void vertex() { longe = -(MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).z; }

void fragment() {
	vec3 o = mix(COLOR.rgb, texture(pintura, UV).rgb, tem_pintura);
	if (tem_paleta > 0.5) o = textureLod(paleta, vec2(UV.x, 0.5), 0.0).rgb * COLOR.rgb;
	float l = clamp(lum(o) * ganho, 0.0, 1.0);
	vec3 r = l < meio ? mix(escura, media, l / max(meio, 0.01)) : mix(media, clara, (l - meio) / max(1.0 - meio, 0.01));
	float fica = poupa * smoothstep(0.02, 0.10, o.r - o.b) * smoothstep(0.10, 0.30, l);
	vec3 c = mix(o * ganho, r, tinge * (1.0 - fica));
	// Doze degraus por cor, em gama: pintura de poucas tintas, sem faixa dura.
	vec3 g = sqrt(max(c, vec3(0.0)));
	g = mix(g, floor(g * 12.0 + 0.5) / 12.0, 0.6);
	c = g * g;
	ALBEDO = mix(c, vec3(1.0), lampejo);
	ROUGHNESS = 1.0;
	if (!FRONT_FACING) NORMAL = -NORMAL;
	EMISSION = c * lampejo + c * brasa * (1.0 - COLOR.a) * tem_paleta + texture(acesa, UV).rgb * acende + ALBEDO * luz_do_ceu((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz) + luar(ALBEDO, NORMAL, VIEW, (VIEW_MATRIX * vec4(g_sol_dir, 0.0)).xyz, 0.9);
}

#include "res://recursos/sombreadores/luz.gdshaderinc"
