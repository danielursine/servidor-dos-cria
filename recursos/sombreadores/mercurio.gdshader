shader_type spatial;
// Mercúrio líquido: a pintura prateada escorre em duas direções e se espelha em si mesma.
render_mode unshaded, shadows_disabled;
uniform sampler2D pintura : source_color, filter_linear_mipmap, repeat_enable;
uniform vec3 luz : source_color = vec3(1.0);
varying vec3 mundo;
void vertex() { mundo = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec2 p = mundo.xz * 0.22;
	float desvio = texture(pintura, p * 0.6 + vec2(TIME * 0.012, -TIME * 0.02)).g;
	vec3 c = texture(pintura, p + desvio * 0.22 + vec2(-TIME * 0.018, TIME * 0.026)).rgb;
	// Reflexo quente do céu laranja nas ondas viradas para o horizonte.
	float rasante = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.0);
	ALBEDO = mix(c, vec3(1.0, 0.62, 0.30), 0.35 * rasante * desvio) * luz;
}
