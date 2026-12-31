shader_type spatial;
// Desfiladeiro: a pintura de um mundo vira a do outro ao longo do caminho, em manchas.
// COLOR.r = paredão, g = trilha pisada no meio, b = leito molhado.
render_mode specular_disabled, diffuse_lambert;
#include "res://recursos/sombreadores/comum.gdshaderinc"
uniform sampler2D ruido : filter_linear_mipmap, repeat_enable;
uniform sampler2D chao_a : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D chao_b : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D estrada_a : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D estrada_b : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D pedra_a : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D pedra_b : source_color, filter_linear_mipmap, repeat_enable;
uniform float comp = 80.0;
uniform vec3 pedra_tom_a = vec3(1.25, 1.22, 1.12); uniform vec3 pedra_tom_b = vec3(1.12, 0.86, 0.76);
uniform float pedra_cinza_a = 0.0; uniform float pedra_cinza_b = 0.45;
uniform vec3 topo_tom_a = vec3(0.62, 0.52, 0.44); uniform vec3 topo_tom_b = vec3(0.78, 0.84, 0.92);
uniform vec3 chao_tom_a = vec3(0.62, 0.62, 0.52); uniform vec3 chao_tom_b = vec3(0.92, 0.88, 0.84);
uniform vec3 estrada_tom_a = vec3(1.0, 0.98, 0.95); uniform vec3 estrada_tom_b = vec3(0.88, 0.86, 0.86);
varying vec3 p;
varying vec3 nm;
void vertex() { p = VERTEX; nm = NORMAL; longe = -(MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).z; }
void fragment() {
	vec3 n = normalize(nm);
	vec4 r1 = texture(ruido, p.xz / 23.0); vec4 r2 = texture(ruido, p.xz / 7.0 + 0.4);
	float t = -p.z / comp;
	float m = smoothstep(0.24, 0.78, t + (r1.g - 0.5) * 0.45 + (r2.r - 0.5) * 0.12);
	vec3 c;
	float rug = 0.95;
	if (COLOR.r > 0.5) {
		// Paredão: textura no plano de quem olha, camadas deitadas e musgo ou areia onde a pedra deita.
		vec2 q = abs(n.x) > abs(n.z) ? p.zy : p.xy;
		vec3 a = texture(pedra_a, q / 3.4, g_miudo).rgb; vec3 b = texture(pedra_b, q / 3.6, g_miudo).rgb;
		a = mix(a * mix(pedra_tom_a, vec3(1.0), step(0.01, pedra_cinza_a)), vec3(lum(a)) * pedra_tom_a, pedra_cinza_a);
		b = mix(b * mix(pedra_tom_b, vec3(1.0), step(0.01, pedra_cinza_b)), vec3(lum(b)) * pedra_tom_b, pedra_cinza_b);
		c = mix(a, b, m);
		float faixa = texture(ruido, vec2(q.x * 0.012, q.y * 0.16)).r;
		c *= 0.62 + 0.62 * smoothstep(0.30, 0.72, faixa);
		// Onde a pedra deita cresce o chão do bioma, com a mesma pintura do vale: nada de mancha lisa.
		vec3 topo = mix(texture(chao_a, p.xz / 4.2, g_miudo).rgb * topo_tom_a, texture(chao_b, p.xz / 3.6, g_miudo).rgb * topo_tom_b, m) * (0.72 + 0.56 * r1.g);
		c = mix(c, topo, smoothstep(0.42, 0.66, n.y + (r2.g - 0.5) * 0.35));
		c *= mix(0.62, 1.0, smoothstep(0.0, 3.2, p.y));      // sombra no pé
	} else {
		vec3 a = texture(chao_a, p.xz / 4.2, g_miudo).rgb * chao_tom_a;
		vec3 b = texture(chao_b, p.xz / 3.6, g_miudo).rgb * chao_tom_b;
		vec3 ea = texture(estrada_a, p.xz / 3.0, g_miudo).rgb * estrada_tom_a;
		vec3 eb = texture(estrada_b, p.xz / 2.7, g_miudo).rgb * estrada_tom_b;
		float rua = smoothstep(0.18, 0.50, COLOR.g + (r2.g - 0.5) * 0.5);
		c = mix(mix(a, b, m), mix(ea, eb, smoothstep(0.35, 0.65, m)), rua) * (0.82 + 0.36 * r1.r);
		c = mix(c, c * vec3(0.42, 0.44, 0.44), smoothstep(0.0, 0.45, COLOR.b));
		rug = mix(rug, 0.45, smoothstep(0.0, 0.45, COLOR.b));
	}
	c = matiz(c);
	NORMAL = normalize((VIEW_MATRIX * vec4(mat3(MODEL_MATRIX) * n, 0.0)).xyz);
	ALBEDO = c; ROUGHNESS = rug;
	EMISSION = c * luz_do_ceu(n);
}
#include "res://recursos/sombreadores/luz.gdshaderinc"
