shader_type spatial;
// Textura pintada + luz de gravura antiga.
// COLOR.a diz a camada da textura (255 = sem textura, só a cor do vértice);
// com textura, COLOR.rgb vira tinta: 0.5 deixa a pintura como está.
// Camada 200 = brasa: a cor acende sozinha (fendas do martelo, gema da adaga).
render_mode specular_disabled, diffuse_lambert;

uniform vec4 tom : source_color = vec4(1.0);
uniform float brilho = 0.0;
uniform vec3 cor_brilho : source_color = vec3(1.0, 0.6, 0.2);
uniform float vento = 0.0;
uniform float lampejo = 0.0;
uniform sampler2DArray camadas_pintadas : source_color, filter_linear_mipmap, repeat_enable;
varying flat float camada;

void vertex() {
	camada = floor(COLOR.a * 255.0 + 0.5);
	if (vento > 0.0) {
		vec3 m = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
		float k = vento * max(VERTEX.y, 0.0);
		VERTEX.x += sin(TIME * 1.9 + m.x * 0.35 + m.z * 0.2) * k;
		VERTEX.z += cos(TIME * 1.5 + m.z * 0.3) * k * 0.6;
	}
}

void fragment() {
	vec3 t = texture(camadas_pintadas, vec3(UV, min(camada, 30.0))).rgb;
	vec3 c = COLOR.rgb * tom.rgb * mix(vec3(1.0), t * 2.0, step(camada, 99.0));
	ALBEDO = mix(c, vec3(1.0), lampejo);
	ROUGHNESS = 1.0;
	EMISSION = cor_brilho * brilho + c * lampejo;
	if (camada > 199.5 && camada < 200.5) { EMISSION = COLOR.rgb; ALBEDO = vec3(0.0); }
}

#include "res://recursos/sombreadores/luz.gdshaderinc"
