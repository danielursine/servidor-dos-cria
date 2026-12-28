shader_type spatial;
// Flor, bandeirola e placa: imagem recortada, vista dos dois lados.
render_mode specular_disabled, diffuse_lambert, cull_disabled;
uniform sampler2D imagem : source_color, filter_linear_mipmap;
uniform float vento = 0.0;

void vertex() {
	vec3 m = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	VERTEX.z += sin(TIME * 2.4 + m.x * 1.7 + m.z) * vento * UV.y;
}

void fragment() {
	vec4 c = texture(imagem, UV);
	ALBEDO = c.rgb;
	ALPHA = c.a;
	ALPHA_SCISSOR_THRESHOLD = 0.5;
	ROUGHNESS = 1.0;
}

#include "res://recursos/sombreadores/luz.gdshaderinc"
