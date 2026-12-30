// Mercúrio líquido: prata derretida que ondula devagar. Precisa de comum.gdshaderinc e de "ruido".
vec3 mercurio(vec2 p, vec3 olhar, out vec3 n) {
	vec4 a = textureLod(ruido, p * 0.060 + vec2(TIME * 0.008, -TIME * 0.011), 1.0);
	vec4 b = textureLod(ruido, p * 0.031 - vec2(TIME * 0.006, TIME * 0.004), 1.5);
	vec2 f = vec2(a.g + b.r - 1.0, a.r + b.g - 1.0) * 2.4;
	n = normalize(vec3(f.x * 0.22, 1.0, f.y * 0.22));
	vec3 d = reflect(-olhar, n);
	d.y = abs(d.y);
	vec3 c = espelho(d);
	c = mix(vec3(lum(c)), c, 0.40);
	// Encosta virada para o sol clareia, a outra escurece: volume de metal, sem risca.
	float l = dot(normalize(f + 0.001), normalize(g_sol_dir.xz + 0.001)) * min(length(f), 1.0);
	vec3 prata = vec3(0.60, 0.63, 0.69) * (1.0 + 0.42 * l);
	c = mix(prata, c * vec3(0.92, 0.95, 1.0), 0.42);
	c *= 1.0 - 0.20 * smoothstep(0.26, 0.34, -l);
	c += smoothstep(0.38, 0.44, l) * 0.24 * (0.25 + g_dia);
	return c * mix(0.30, 1.0, g_dia);
}

// Mercúrio de verdade: espelho grosso que ondula, dobra o céu em faixas escuras e claras e solta bolha.
vec3 metal_vivo(vec2 p, vec3 olhar, out vec3 n) {
	vec2 torce = (textureLod(ruido, p * 0.045 + vec2(TIME * 0.010, -TIME * 0.007), 1.0).rg - 0.5) * 5.0;
	vec2 w = p + torce; float t = TIME;
	vec2 f = vec2(0.86, 0.51) * cos(dot(w, vec2(0.86, 0.51)) * 1.35 + t * 0.95)
		+ vec2(-0.42, 0.91) * cos(dot(w, vec2(-0.42, 0.91)) * 2.10 - t * 1.20) * 0.75
		+ vec2(0.97, -0.26) * cos(dot(w, vec2(0.97, -0.26)) * 3.70 + t * 1.70) * 0.42;
	f *= mix(0.30, 0.07, smoothstep(5.0, 34.0, longe));       // de longe vira espelho liso, sem zebra
	// Bolha gorda, uma por casa: nasce, incha e estoura num anel.
	vec2 casa = floor(p / 1.9); vec2 r = fract(sin(vec2(dot(casa, vec2(127.1, 311.7)), dot(casa, vec2(269.5, 183.3)))) * 4375.85);
	float vida = fract(t * (0.16 + 0.12 * r.x) + r.y);
	vec2 o = p - (casa + 0.35 + 0.3 * r) * 1.9; float l = length(o);
	float raio = (0.12 + 0.26 * r.y) * smoothstep(0.0, 0.55, vida);
	float bolha = (1.0 - smoothstep(raio * 0.94, raio, l)) * step(vida, 0.80) * step(0.35, r.x);
	float anel = smoothstep(0.80, 0.82, vida) * (1.0 - vida) * 5.0 * (1.0 - smoothstep(0.0, 0.07, abs(l - raio - (vida - 0.80) * 3.0))) * step(0.35, r.x);
	f = mix(f * 0.30, o / max(raio, 0.02) * 1.25, bolha) + o / max(l, 0.02) * anel * 0.9;
	n = normalize(vec3(f.x, 1.0, f.y));
	vec3 d = reflect(-olhar, n); d.y = abs(d.y);
	vec3 ceu = espelho(d); ceu = mix(vec3(lum(ceu)), ceu, 0.55);
	// As faixas do cromo: horizonte escuro, clarão logo acima, céu no alto.
	float y = d.y + (f.x - f.y) * 0.05;
	float faixa = smoothstep(0.05, 0.26, y) * (1.0 - 0.58 * smoothstep(0.36, 0.52, y) * (1.0 - smoothstep(0.62, 0.84, y)));
	vec3 c = mix(vec3(0.17, 0.18, 0.23), mix(vec3(0.84, 0.87, 0.93), ceu * 1.2, 0.45), faixa);
	float sol = clamp(dot(d, g_sol_dir), 0.0, 1.0);
	c += g_sol * (pot(sol, 90.0) * 1.3 + pot(sol, 14.0) * 0.18);
	c += (1.0 - smoothstep(0.0, raio * 0.26 + 0.001, length(o + raio * vec2(0.32, 0.30)))) * bolha * 0.9;
	// De noite o espelho pega a lua: fundo quase preto, onda com risco de prata lilás.
	float lua_nela = smoothstep(0.55, 0.95, faixa) * smoothstep(0.30, 0.75, 0.5 + 0.5 * (f.x + f.y) * 1.6);
	vec3 escuro = c * vec3(0.44, 0.38, 0.68) + vec3(0.72, 0.66, 0.95) * lua_nela * 0.75;
	return mix(escuro, c, g_dia);
}
