shader_type spatial;
// Mercúrio líquido: prata que ondula em faixas, sem reflexo real.
render_mode unshaded, shadows_disabled;
varying vec3 mundo;
void vertex() { mundo = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	float a = sin(mundo.x * 1.3 + TIME * 0.8 + sin(mundo.z * 1.7 + TIME * 0.6) * 1.4);
	float b = sin(mundo.z * 2.1 - TIME * 0.5 + a);
	float f = smoothstep(0.1, 0.2, a * b) * 0.5 + smoothstep(0.55, 0.62, a * b) * 0.5;
	vec3 c = mix(vec3(0.36, 0.42, 0.50), vec3(0.78, 0.84, 0.90), f);
	ALBEDO = mix(c, vec3(1.0, 0.72, 0.42), 0.22 * smoothstep(0.4, 0.9, b));
}
