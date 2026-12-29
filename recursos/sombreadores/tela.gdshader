shader_type canvas_item;
// Efeitos que mexem na imagem pronta do mundo. O meio da tela nunca entorta: quem joga precisa
// enxergar o alvo. O nó só existe na tela enquanto há efeito, porque copiar a imagem custa.
render_mode unshaded;
uniform sampler2D tela : hint_screen_texture, repeat_disable, filter_linear;
uniform float aberra = 0.0;       // 0 a 1: cores que se separam na beirada (pancada)
uniform float sonho = 0.0;        // 0 a 1: cogumelo
uniform float t = 0.0;            // relógio próprio, para parar junto com a pausa
void fragment() {
	vec2 q = SCREEN_UV - 0.5;
	float r = length(q * vec2(1.05, 0.95)) * 2.0;
	float beira = smoothstep(0.42, 1.25, r);
	vec2 onda = vec2(sin(SCREEN_UV.y * 9.0 + t * 1.1), cos(SCREEN_UV.x * 8.0 + t * 0.9)) * 0.011 * sonho * beira;
	vec2 uv = clamp(SCREEN_UV + onda, vec2(0.001), vec2(0.999));
	vec2 ab = q * beira * (0.020 * aberra + 0.016 * sonho);
	vec3 c = vec3(texture(tela, uv - ab).r, texture(tela, uv).g, texture(tela, uv + ab).b);
	if (sonho > 0.0) {
		// A cor passeia devagar, mais na beirada; no meio só um banho leve.
		float g = (0.5 + 0.5 * sin(t * 0.55 + r * 2.4)) * sonho * mix(0.16, 0.62, beira);
		c = mix(c, vec3(c.b * 0.9 + c.r * 0.35, c.g * 0.78 + c.b * 0.12, c.r * 0.75 + c.b * 0.65), g);
		vec3 aro = mix(vec3(0.42, 0.16, 0.72), vec3(0.08, 0.55, 0.62), 0.5 + 0.5 * sin(t * 0.8 + atan(q.y, q.x + 0.0001) * 2.0));
		c = mix(c, c * 0.45 + aro * 0.55, smoothstep(0.75, 1.45, r + 0.06 * sin(t * 1.6)) * 0.75 * sonho);
	}
	COLOR = vec4(c, 1.0);
}
