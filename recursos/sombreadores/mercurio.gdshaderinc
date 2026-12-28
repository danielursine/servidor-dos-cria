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
