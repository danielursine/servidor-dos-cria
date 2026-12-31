shader_type canvas_item;
// Debaixo d'água: banho verde-azul, mais fechado na beirada e embaixo. Sem copiar a imagem: custa quase nada.
render_mode unshaded;
uniform float forca = 1.0;
void fragment() {
	vec2 q = UV - 0.5;
	float r = smoothstep(0.15, 0.85, length(q * vec2(1.1, 0.9)));
	float luz = (1.0 - smoothstep(0.0, 0.9, UV.y)) * (0.5 + 0.5 * sin(UV.x * 9.0 + TIME * 0.7 + UV.y * 3.0)) * 0.10;
	COLOR = vec4(mix(vec3(0.05, 0.34, 0.38), vec3(0.01, 0.09, 0.15), r) + luz, (0.34 + 0.40 * r) * forca);
}
