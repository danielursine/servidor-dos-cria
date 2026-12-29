shader_type spatial;
// Marcas curtas de golpe num quadrado só: 0 risco, 1 estrela, 2 nuvem, 3 onda no chão, 4 raio.
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
uniform int modo = 0;
uniform float t = 0.0;
uniform float angulo = 0.0;
uniform float sorte = 0.0;
uniform vec4 cor : source_color = vec4(1.0);
uniform vec4 cor2 : source_color = vec4(1.0);
void vertex() {
	vec3 o = MODEL_MATRIX[3].xyz;
	float s = length(MODEL_MATRIX[0].xyz);
	vec3 w = modo == 3 ? o + vec3(VERTEX.x, 0.0, VERTEX.y) * s
		: o + normalize(CAMERA_POSITION_WORLD - o) * 0.35 + (INV_VIEW_MATRIX[0].xyz * VERTEX.x + INV_VIEW_MATRIX[1].xyz * VERTEX.y) * s;
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(w, 1.0);
}
void fragment() {
	vec2 q = (UV - 0.5) * 2.0;
	q = mat2(vec2(cos(angulo), sin(angulo)), vec2(-sin(angulo), cos(angulo))) * q;
	float r = length(q);
	float a = atan(q.y, q.x + 0.0001);
	float foge = 1.0 - t;
	float v = 0.0;      // quanto há aqui, de 0 a 1
	float miolo = 0.0;  // 1 = cor clara
	if (modo == 0) {
		float y = q.y + q.x * q.x * 0.16;
		float larg = 0.085 * foge * (1.0 - smoothstep(0.1, 1.0, abs(q.x - (t - 0.5) * 0.5)));
		v = 1.0 - smoothstep(larg * 0.5, larg + 0.012, abs(y));
		v *= step(0.004, larg);
		miolo = 1.0 - smoothstep(0.0, larg * 0.6 + 0.001, abs(y));
	} else if (modo == 1) {
		float ponta = abs(sin(a * 2.0 + sorte)) * 0.55 + abs(sin(a * 3.5 + sorte * 1.7)) * 0.45;
		float raio = mix(0.35, 0.95, sqrt(t)) * mix(0.28, 1.0, ponta * ponta * ponta);
		v = 1.0 - smoothstep(raio - 0.10, raio, r);
		v *= smoothstep(t * 0.75 - 0.18, t * 0.75, r + 0.02);
		miolo = 1.0 - smoothstep(0.1, 0.55, r);
	} else if (modo == 2) {
		// Rolo de fumaça: sete bolas que se afastam; luz vem de cima, sombra embaixo; some furando.
		float luz = 0.0; float abre = 1.0 - foge * foge;
		for (int k = 0; k < 7; k++) {
			float an = float(k) * 2.399 + sorte;
			vec2 c = vec2(cos(an), sin(an) * 0.75) * (0.16 + 0.42 * abre) * (0.55 + 0.45 * fract(sorte * 3.1 + float(k) * 0.37));
			float ra = (0.17 + 0.20 * fract(sorte * 1.7 + float(k) * 0.61)) * (0.62 + 0.48 * abre);
			vec2 d = (q - c) / ra;
			float h = 1.0 - dot(d, d);
			float dentro = smoothstep(0.0, 0.16, h);
			luz = mix(luz, clamp(0.42 - d.y * 0.42 + h * 0.22, 0.0, 1.0), dentro);
			v = max(v, dentro);
		}
		float furo = 0.5 + 0.25 * sin(q.x * 11.0 + sorte + sin(q.y * 7.0) * 1.6) + 0.25 * sin(q.y * 9.0 - sorte * 2.0 + sin(q.x * 13.0));
		v *= smoothstep(t * 1.35 - 0.62, t * 1.35 - 0.30, furo) * 0.90;
		miolo = floor(luz * 4.0 + 0.5) / 4.0;
	} else if (modo == 3) {
		float borda = 0.05 * sin(a * 7.0 + sorte) + 0.035 * sin(a * 13.0 - sorte);
		float raio = 0.88 * (1.0 - foge * foge * foge) + borda;
		float larg = 0.20 * foge + 0.01;
		v = (1.0 - smoothstep(0.0, larg, abs(r - raio))) * foge;
		miolo = 1.0 - smoothstep(0.0, larg * 0.5, abs(r - raio));
	} else {
		float z = (abs(fract(q.x * 2.2 + sorte) - 0.5) - 0.25) * 0.75 + 0.10 * sin(q.x * 21.0 + sorte * 5.0 + floor(t * 4.0) * 2.0);
		float larg = 0.055 * foge * (1.0 - r * 0.8) + 0.004;
		v = (1.0 - smoothstep(larg, larg + 0.03, abs(q.y - z))) * (1.0 - smoothstep(0.7, 1.0, abs(q.x)));
		miolo = 1.0 - smoothstep(0.0, larg, abs(q.y - z));
	}
	ALBEDO = mix(cor2.rgb, cor.rgb, clamp(miolo, 0.0, 1.0));
	ALPHA = clamp(v, 0.0, 1.0) * smoothstep(0.0, 0.25, foge);
}
