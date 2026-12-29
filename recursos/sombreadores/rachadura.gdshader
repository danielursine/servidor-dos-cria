shader_type spatial;
// O chão depois da pancada: placas quebradas (borda de célula, não risco solto), luz na fenda e anel que corre.
// Um pano só, moldado no terreno (Explosao), então as três coisas custam uma chamada.
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;
uniform float t = 0.0;            // 0 a 1, a vida inteira
uniform float sorte = 0.0;
uniform float forca = 1.0;        // forte racha mais
uniform vec4 luz : source_color = vec4(1.0);
uniform vec4 luz2 : source_color = vec4(1.0);
uniform vec4 terra : source_color = vec4(0.40, 0.26, 0.15, 1.0);
vec2 sorteio(vec2 c) { c = vec2(dot(c, vec2(127.1, 311.7)), dot(c, vec2(269.5, 183.3))) + sorte; return fract(sin(c) * 4375.85); }
void fragment() {
	vec2 q = (UV - 0.5) * 2.0;
	float r = length(q);
	// Células maiores longe do centro: perto da arma o chão esfarela, na beira abre em placa.
	vec2 p = q * mix(5.4, 2.9, smoothstep(0.05, 0.75, r)) + sorte;
	vec2 b = floor(p); vec2 f = fract(p);
	float d1 = 8.0; float d2 = 8.0; vec2 dono = vec2(0.0);
	for (int j = -1; j <= 1; j++) for (int i = -1; i <= 1; i++) {
		vec2 g = vec2(float(i), float(j));
		vec2 o = g + sorteio(b + g) - f;
		float d = dot(o, o);
		if (d < d1) { d2 = d1; d1 = d; dono = b + g; } else if (d < d2) d2 = d;
	}
	float fenda = sqrt(d2) - sqrt(d1);
	vec2 placa = sorteio(dono + 3.7);
	// Cada placa racha até onde a sorte dela deixa: a beira fica quebrada, não redonda.
	float alcance = (0.46 + 0.20 * forca) * smoothstep(0.0, 0.07, t);
	float vai = smoothstep(alcance + 0.16, alcance - 0.10, r + (placa.x - 0.5) * 0.34);
	float some = 1.0 - smoothstep(0.62, 1.0, t);
	float larg = mix(0.17, 0.035, smoothstep(0.0, 0.62, r)) * (0.65 + 0.35 * forca) * vai;
	float aberta = 1.0 - smoothstep(larg * 0.75, larg + 0.02, fenda);
	aberta *= step(0.004, larg);
	float labio = (1.0 - smoothstep(larg, larg + 0.13, fenda)) * vai;
	// Terra revirada: cada placa com o seu tom, mais escura no miolo.
	vec3 c = terra.rgb * (0.62 + 0.42 * placa.y) * mix(0.62, 1.0, smoothstep(0.0, 0.4, r));
	float al = (0.80 * (1.0 - smoothstep(alcance * 0.35, alcance * 0.85, r + (placa.x - 0.5) * 0.3)) + 0.30 * labio) * vai;
	c = mix(c, terra.rgb * 0.13, aberta);
	al = max(al, aberta * 0.94);
	float quente = (1.0 - smoothstep(0.0, larg * 0.62 + 0.002, fenda)) * vai * (1.0 - smoothstep(0.08, 0.50, t));
	c = mix(c, mix(luz2.rgb, luz.rgb, quente), clamp(quente * 1.5, 0.0, 1.0));
	al *= some;
	// Anel de luz: rápido no começo, some antes da rachadura.
	float ta = clamp(t * 3.4, 0.0, 1.0);
	float raio = 0.14 + 0.80 * (1.0 - (1.0 - ta) * (1.0 - ta) * (1.0 - ta));
	float la = mix(0.24, 0.05, ta);
	float dentro = clamp((r - raio + la * 2.0) / (la * 2.0), 0.0, 1.0) * step(r, raio);
	float anel = (dentro * dentro * 0.7 + (1.0 - smoothstep(0.0, la * 0.35, abs(r - raio)))) * (1.0 - ta * ta);
	c = mix(c, mix(luz2.rgb, luz.rgb, 0.6), clamp(anel, 0.0, 1.0));
	ALBEDO = c;
	ALPHA = clamp(max(al, anel), 0.0, 1.0) * (1.0 - smoothstep(0.93, 1.0, r));
}
