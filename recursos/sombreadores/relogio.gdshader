shader_type spatial;
// Relógio de bolso, mão e braçadeira, sempre colados no olho. A luz é própria: a do mundo vira roxa de noite e
// pintava ouro e pele de rosa. Só o quanto é dia (g_dia) vem de fora.
// COLOR.rgb = cor da peça; COLOR.a: 1 = metal, 0 = fosco. Na pele (pele = 1) quem pinta é a folha: rgb multiplica o tom, alfa 0 = unha.
render_mode unshaded, fog_disabled;

global uniform float g_dia;
uniform vec4 tom : source_color = vec4(1.0);
uniform float pele = 0.0;
uniform sampler2D pintura : filter_linear_mipmap, repeat_disable;

void fragment() {
	vec3 n = normalize(NORMAL); vec3 v = normalize(VIEW);
	vec4 folha = texture(pintura, UV);
	vec3 c = tom.rgb * mix(COLOR.rgb, folha.rgb * 1.25, pele);
	const vec3 L = vec3(-0.42, 0.68, 0.60);
	vec3 sol = mix(vec3(0.86, 0.79, 0.71), vec3(1.02, 0.98, 0.90), g_dia);
	vec3 ceu = mix(vec3(0.29, 0.29, 0.30), vec3(0.42, 0.45, 0.50), g_dia);
	vec3 chao = mix(vec3(0.27, 0.21, 0.16), vec3(0.30, 0.27, 0.21), g_dia);
	float nl = dot(n, L);
	float cheia = smoothstep(-0.15, 0.85, nl);
	vec3 amb = mix(chao, ceu, n.y * 0.5 + 0.5);
	vec3 fosco = c * (amb + sol * cheia * 0.72);
	float beira = 1.0 - clamp(dot(n, v), 0.0, 1.0);
	// Pele: a passagem da luz para a sombra esquenta, e a beira do dedo escurece um pouco para um não virar o outro.
	float passa = smoothstep(-0.35, 0.15, nl) * (1.0 - smoothstep(0.15, 0.65, nl));
	fosco += pele * c * vec3(0.16, 0.035, 0.015) * passa * mix(0.45, 1.0, g_dia);
	fosco *= 1.0 - pele * 0.42 * beira * beira;
	// Unha: mais clara que a pele à volta e com um brilho macio, mesmo virada para longe da luz.
	float unha = pele * (1.0 - folha.a);
	float macio = smoothstep(0.55, 0.98, dot(reflect(-v, n), normalize(vec3(-0.15, 0.35, 0.90))));
	fosco = mix(fosco, c * (amb + sol * max(cheia, 0.62) * 0.80) + vec3(0.10, 0.09, 0.08) * macio * mix(0.55, 1.0, g_dia), unha);
	// Metal: chão escuro, horizonte claro e céu, lidos pelo reflexo.
	vec3 r = reflect(-v, n);
	float h = r.y * 0.62 + r.x * -0.30 + r.z * 0.12;
	float faixa = mix(0.22, 0.62, smoothstep(-0.65, 0.10, h)) + 0.55 * smoothstep(0.12, 0.34, h) * (1.0 - 0.55 * smoothstep(0.42, 0.75, h));
	float ponto = smoothstep(0.90, 0.99, dot(r, L));
	vec3 forca = mix(vec3(0.74, 0.70, 0.62), vec3(1.0, 0.98, 0.93), g_dia);
	vec3 metal = (c * faixa * 1.35 + mix(c, vec3(1.0, 0.95, 0.82), 0.5) * ponto * 0.55 + c * beira * beira * 0.16) * forca;
	ALBEDO = mix(fosco, metal, step(0.5, COLOR.a) * (1.0 - pele));
}
