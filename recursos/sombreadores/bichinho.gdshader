shader_type spatial;
// Passarinho e borboleta: a asa (UV.y = 1) gira no ombro. INSTANCE_CUSTOM = quanto voa, fase.
render_mode specular_disabled, diffuse_lambert, cull_disabled, shadows_disabled;
uniform float ritmo = 26.0;
uniform float abre = 1.0;
uniform float aceso = 0.0;   // fada: a cor é luz própria
varying vec3 tinta;
#include "res://recursos/sombreadores/comum.gdshaderinc"

void vertex() {
	float voa = INSTANCE_CUSTOM.r; float fase = INSTANCE_CUSTOM.g * TAU;
	if (UV.y > 0.5) {
		float a = sin(TIME * ritmo + fase) * 0.95 * voa + 0.25 * voa + (1.0 - voa) * abre * (0.75 + 0.55 * sin(TIME * 1.9 + fase));
		float lado = sign(VERTEX.x);
		// Pousada, a asa do passarinho dobra para trás e gruda no corpo.
		float x = abs(VERTEX.x) * mix(1.0 - 0.72 * (1.0 - abre), 1.0, voa);
		VERTEX.z += abs(VERTEX.x) * 0.75 * (1.0 - voa) * (1.0 - abre);
		VERTEX.x = lado * x * cos(a); VERTEX.y += x * sin(a);
		NORMAL = normalize(vec3(-lado * sin(a), cos(a), 0.0));
	}
	// COLOR já vem com a cor do bicho; barriga, bico e olho puxam para a cor fixa guardada no UV.x.
	tinta = UV.x < 0.1 ? COLOR.rgb : UV.x < 0.3 ? mix(COLOR.rgb, vec3(0.95, 0.88, 0.74), 0.72) : UV.x < 0.5 ? COLOR.rgb * 0.42 : UV.x < 0.7 ? vec3(0.93, 0.60, 0.18) : vec3(0.07, 0.06, 0.08);
	longe = -(MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).z;
}

void fragment() {
	vec3 c = matiz(tinta);
	vec3 n = FRONT_FACING ? NORMAL : -NORMAL;
	NORMAL = n;
	ALBEDO = c; ROUGHNESS = 1.0;
	EMISSION = c * luz_do_ceu((INV_VIEW_MATRIX * vec4(n, 0.0)).xyz) + luar(c, n, VIEW, (VIEW_MATRIX * vec4(g_sol_dir, 0.0)).xyz, 0.5) + tinta * aceso;
}
#include "res://recursos/sombreadores/luz.gdshaderinc"
