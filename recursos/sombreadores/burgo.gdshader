shader_type spatial;
// Vila torta ao longe: pedra quase da cor do ar, janela que acende à noite.
render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled;
#include "res://recursos/sombreadores/comum.gdshaderinc"
varying vec4 cor;
varying float alto;
void vertex() {
	cor = COLOR; alto = VERTEX.y;
	longe = 100.0;
	VERTEX.xz += CAMERA_POSITION_WORLD.xz * 0.55 / 0.74;      // quase preso ao céu, como a lua
}
void fragment() {
	vec3 pedra = mix(mix(vec3(0.30, 0.31, 0.36), vec3(0.52, 0.50, 0.50), cor.r), mix(vec3(0.20, 0.24, 0.36), vec3(0.30, 0.36, 0.50), cor.r), cor.g);
	vec3 dia = mix(pedra, g_ceu_baixo, 0.40 + 0.35 * (1.0 - smoothstep(-6.0, 16.0, alto)));
	vec3 noite = mix(vec3(0.045, 0.02, 0.10) + cor.r * vec3(0.03, 0.02, 0.06), g_ceu_baixo * 0.75, 0.75 * (1.0 - smoothstep(-8.0, 12.0, alto)));
	vec3 c = mix(noite, dia, g_dia);
	if (cor.b > 0.2) c = mix(cor.b > 0.7 ? vec3(0.78, 0.45, 1.0) : vec3(1.0, 0.58, 0.18), mix(c, vec3(0.95, 0.62, 0.30), 0.45), g_dia);
	ALBEDO = c;
}
