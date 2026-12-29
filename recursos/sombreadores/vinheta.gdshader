shader_type canvas_item;
// Cor de cinema barata: um véu que multiplica. Meio limpo, cantos na cor do bioma.
render_mode blend_mul, unshaded;
uniform vec3 canto : source_color = vec3(0.6, 0.5, 0.45);
uniform float forca = 1.0;
uniform vec3 centro : source_color = vec3(1.0);
void fragment() {
	vec2 q = (UV - vec2(0.5, 0.47)) * vec2(1.0, 0.9);
	COLOR = vec4(mix(vec3(1.0), mix(centro, canto, smoothstep(0.40, 1.0, length(q) * 1.12)), forca), 1.0);
}
