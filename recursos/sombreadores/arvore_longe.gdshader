shader_type spatial;
// Árvore distante: dois triângulos virados para a câmera. Perto dela quem aparece é a malha.
render_mode specular_disabled, diffuse_lambert, cull_disabled, shadows_disabled;
#include "res://recursos/sombreadores/comum.gdshaderinc"
uniform sampler2D imagem : source_color, filter_linear_mipmap, repeat_disable;
uniform float inicio = 58.0;
varying vec2 uv_i;

void vertex() {
	vec3 o = MODEL_MATRIX[3].xyz;
	float t = length(MODEL_MATRIX[1].xyz);
	vec3 f = CAMERA_POSITION_WORLD - o;
	longe = length(f);
	vec3 l = normalize(vec3(f.z, 0.0, -f.x));
	float s = longe < inicio ? 0.0 : t;
	vec3 w = o + (l * VERTEX.x + vec3(0.0, VERTEX.y, 0.0)) * s;
	uv_i = vec2(INSTANCE_CUSTOM.x + UV.x * 0.25, UV.y);
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(w, 1.0);
	VERTEX = w - o;
	NORMAL = normalize(f + vec3(0.0, longe * 0.7, 0.0));
}

void fragment() {
	vec4 c = texture(imagem, uv_i);
	ALBEDO = c.rgb;
	ALPHA = c.a;
	ALPHA_SCISSOR_THRESHOLD = 0.4;
	vec3 n = normalize(g_sol_dir + vec3(0.0, 0.4, 0.0) + (uv_i.y - 0.5) * vec3(0.0, -1.2, 0.0));
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
	ROUGHNESS = 1.0;
	EMISSION = c.rgb * luz_do_ceu(n);
}
#include "res://recursos/sombreadores/luz.gdshaderinc"
