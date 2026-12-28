shader_type spatial;
// Pintura + gravura antiga: luz em faixas e hachura fina só na sombra.
// Barato de propósito: sem textura, sem especular.
render_mode specular_disabled, diffuse_lambert;

uniform vec4 tom : source_color = vec4(1.0);
uniform float brilho = 0.0;
uniform vec3 cor_brilho : source_color = vec3(1.0, 0.6, 0.2);
uniform float vento = 0.0;
uniform float lampejo = 0.0;

void vertex() {
	if (vento > 0.0) {
		vec3 m = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
		float k = vento * max(VERTEX.y, 0.0);
		VERTEX.x += sin(TIME * 1.9 + m.x * 0.35 + m.z * 0.2) * k;
		VERTEX.z += cos(TIME * 1.5 + m.z * 0.3) * k * 0.6;
	}
}

void fragment() {
	vec3 c = COLOR.rgb * tom.rgb;
	ALBEDO = mix(c, vec3(1.0), lampejo);
	ROUGHNESS = 1.0;
	EMISSION = cor_brilho * brilho + c * lampejo;
}

void light() {
	float l = clamp(dot(NORMAL, LIGHT), 0.0, 1.0) * ATTENUATION;
	float faixa = 0.55 * smoothstep(0.04, 0.10, l) + 0.45 * smoothstep(0.42, 0.52, l);
	// Hachura diagonal na penumbra, em pixels de tela.
	float h = sin((FRAGCOORD.x + FRAGCOORD.y) * 0.75) * 0.5 + 0.5;
	float penumbra = 1.0 - smoothstep(0.30, 0.55, l);
	faixa *= 1.0 - 0.16 * penumbra * step(0.55, h);
	DIFFUSE_LIGHT += faixa * LIGHT_COLOR / PI;
}
