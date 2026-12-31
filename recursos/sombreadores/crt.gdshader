shader_type canvas_item;
// TV de tubo sobre a imagem do mundo. A leve lê a tela uma vez; média e forte, sete (duas da cor que escapa, quatro do brilho).
render_mode unshaded;
uniform sampler2D tela : hint_screen_texture, repeat_disable, filter_linear;
uniform float linha = 0.1; uniform float grao = 0.01; uniform float escapa = 0.0; uniform float satura = 1.1;
uniform float quente = 0.0; uniform float canto = 0.1; uniform float linhas = 0.0; uniform float ponto = 0.3; uniform float curva = 0.0;
float bayer(vec2 p) { int k = (int(p.x) & 3) + (int(p.y) & 3) * 4; const float B[16] = float[16](0.0, 8.0, 2.0, 10.0, 12.0, 4.0, 14.0, 6.0, 3.0, 11.0, 1.0, 9.0, 15.0, 7.0, 13.0, 5.0); return B[k] / 16.0 - 0.47; }
void fragment() {
	vec2 q = SCREEN_UV - 0.5;
	vec2 uv = SCREEN_UV; float fora = 0.0;
	if (curva > 0.0) { uv = 0.5 + q * (1.0 + curva * dot(q, q) * 4.0) / (1.0 + curva * 1.0); fora = step(0.5, max(abs(uv.x - 0.5), abs(uv.y - 0.5))); }
	vec2 px = SCREEN_PIXEL_SIZE; vec2 cel = FRAGCOORD.xy;
	if (linhas > 0.0) {
		// Pixel grande de console: cada célula lê o próprio centro.
		float t = max(1.0, floor(1.0 / (px.y * linhas) + 0.5)); cel = floor(uv / (px * t)); uv = (cel + 0.5) * px * t;
	}
	vec3 c = texture(tela, uv).rgb;
	if (escapa > 0.0) { vec2 e = q * escapa * px * 2.0 + vec2(escapa * px.x * 0.5, 0.0); c.r = texture(tela, uv + e).r; c.b = texture(tela, uv - e).b; }
	if (quente > 0.0) {
		vec3 g = vec3(0.0); vec2 r = px * 7.0;
		g += texture(tela, uv + vec2(r.x, r.y * 0.4)).rgb; g += texture(tela, uv - vec2(r.x, r.y * 0.4)).rgb; g += texture(tela, uv + vec2(-r.x * 0.4, r.y)).rgb; g += texture(tela, uv + vec2(r.x * 0.4, -r.y)).rgb;
		c += max(g * 0.25 - 0.42, vec3(0.0)) * vec3(1.15, 0.86, 0.62) * quente;
	}
	c = mix(vec3(dot(c, vec3(0.299, 0.587, 0.114))), c, satura);
	c = floor(clamp(c, 0.0, 1.0) * 31.0 + 0.5 + bayer(cel) * ponto * 1.6) / 31.0 * step(0.001, ponto) + c * step(ponto, 0.0);
	// A linha escurece menos no claro: tocha e janela continuam acesas.
	float passo = max(3.0, floor(1.0 / (px.y * 360.0) + 0.5)); float l = 0.5 + 0.5 * cos(6.2832 * FRAGCOORD.y / passo);
	c *= 1.0 - linha * l * (1.0 - 0.55 * max(c.r, max(c.g, c.b))); c *= 1.0 + linha * 0.42;
	c += (fract(sin(dot(FRAGCOORD.xy + fract(TIME) * 61.0, vec2(12.9898, 78.233))) * 43758.5453) - 0.5) * grao;
	c *= 1.0 - canto * smoothstep(0.30, 0.78, length(q * vec2(1.0, 0.92)));
	COLOR = vec4(mix(c, vec3(0.01, 0.0, 0.02), fora), 1.0);
}
