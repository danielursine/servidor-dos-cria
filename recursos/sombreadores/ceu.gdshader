shader_type spatial;
// Cúpula do céu, presa à câmera: gradiente do bioma, sol (ou lua) com auréola, nuvem pintada, estrela.
// É malha e não Sky para a engine não refazer o mapa de reflexos a cada mudança de cor.
render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled, depth_draw_never;
#include "res://recursos/sombreadores/comum.gdshaderinc"
uniform sampler2D ruido : filter_linear_mipmap, repeat_enable;
uniform vec3 nuvem : source_color = vec3(1.0);
uniform vec3 cor_astro : source_color = vec3(1.0, 0.95, 0.8);
uniform float cobre = 0.5;          // quanto de nuvem
uniform float crepusculo = 0.0;
uniform float lua = 0.0;            // 1 à noite
uniform vec3 lua_dir = vec3(0.0, 0.4, 0.9);      // onde o astro se desenha, de dia e de noite
uniform float tamanho = 0.31;       // meia largura da figura
uniform int humor = 0;              // 0 de sempre, 1 chefe (olho aceso), 2 Vênus (olho de coração), 3 campo mágico (olho em espiral), 4 com sono
uniform float magia = 0.0;          // 0 a 1: olhos que abrem no céu, só em lugar mágico
uniform sampler2D face_sol : source_color, filter_nearest;
uniform sampler2D face_lua : source_color, filter_nearest;
varying vec3 dir;
// O rosto está na pintura; aqui só se mexe no olho: pálpebra que fecha, pupila que anda, humor do lugar.
// o = centro do olho na pintura; m = meio tamanho dele.
vec3 olho(vec3 c, vec2 uv, vec2 o, vec2 m, float fecha, vec3 palpebra, float quem) {
	vec2 e = (uv - o) / m; float r = length(e);
	if (r > 1.25) return c;
	vec2 anda = vec2(sin(TIME * 0.33) * 0.30 + sin(TIME * 0.11) * 0.16, 0.06 * sin(TIME * 0.5));
	vec2 p = e - anda; float ab = 1.0 - smoothstep(0.96, 1.04, r);
	if (humor == 1) { c = mix(c, vec3(1.0, 0.30, 0.12), ab * 0.85); c = mix(c, vec3(0.12, 0.0, 0.03), ab * (1.0 - smoothstep(0.10, 0.17, abs(p.x) + 0.05 * p.y * p.y))); }
	else if (humor == 2) {
		c = mix(c, vec3(1.0, 0.94, 0.97), ab * 0.8); vec2 h = p * 1.9; h.y = -h.y + 0.25; float hy = h.y - 0.62 * sqrt(abs(h.x)); float k = h.x * h.x + hy * hy;
		c = mix(c, vec3(0.92, 0.10, 0.34), ab * (1.0 - smoothstep(0.62, 0.80, k)));
	} else if (humor == 3) { float an = atan(p.y, p.x + 0.0001); c = mix(c, mix(vec3(0.93, 1.0, 0.90), vec3(0.36, 0.10, 0.62), step(0.0, sin(an + length(p) * 13.0 - TIME * 2.2 * quem))), ab); }
	else { c = mix(c, vec3(0.97, 0.94, 1.0), ab * 0.9); c = mix(c, vec3(0.06, 0.02, 0.12), ab * (1.0 - smoothstep(0.36, 0.44, length(p)))); c = mix(c, vec3(1.0), ab * (1.0 - smoothstep(0.09, 0.14, length(p + vec2(0.14, 0.16))))); }
	return mix(c, palpebra * (0.86 + 0.14 * step(e.y, fecha * 2.3 - 1.42)), ab * step(e.y, fecha * 2.3 - 1.25));
}
void vertex() {
	dir = VERTEX;
	longe = 200.0;
	VERTEX = (INV_VIEW_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz + VERTEX;
}
void fragment() {
	vec3 d = normalize(dir);
	float y = max(d.y, 0.0);
	vec3 c = mix(g_ceu_baixo, g_ceu_alto, 1.0 - pot(1.0 - y, 2.6));
	vec3 astro = lua_dir;
	float s = clamp(dot(d, astro), 0.0, 1.0);
	// Calor em volta do sol, que desce até o horizonte.
	c = mix(c, cor_astro, (pot(s, 6.0) * 0.30 + pot(s, 40.0) * 0.45 * g_brilho) * mix(0.35, 1.0, max(g_dia, crepusculo)));
	vec2 p = d.xz / (y + 0.16);
	float a = texture(ruido, p * 0.075 + vec2(TIME * 0.0007, 0.0)).r;
	float b = texture(ruido, p * 0.21 + vec2(TIME * 0.0012, 0.3)).g;
	float n = a * 0.72 + b * 0.36;
	float borda = 1.0 - cobre * 0.55;
	float massa = smoothstep(borda, borda + 0.10, n) * smoothstep(0.02, 0.16, d.y);
	// Barriga da nuvem escura, topo aceso do lado do sol: duas faixas, como o resto do desenho.
	float claro = smoothstep(borda + 0.06, borda + 0.20, n);
	vec3 nv = mix(mix(c, nuvem, 0.55) * 0.97, mix(nuvem, cor_astro, 0.25 + 0.4 * s), claro) * mix(0.22, 1.0, max(g_dia, crepusculo * 0.6));
	c = mix(c, nv, massa * 0.85);
	// O astro é uma figura pintada (sol que ri, lua que espreita): um quadrado de textura preso à direção dele.
	vec3 u = normalize(cross(vec3(0.0, 1.0, 0.0), astro)); vec3 v = cross(astro, u);
	float gira = sin(TIME * 0.21) * 0.035;                    // balança devagar, como quem respira
	vec2 q = mat2(vec2(cos(gira), sin(gira)), vec2(-sin(gira), cos(gira))) * vec2(-dot(d, u), dot(d, v)) / (tamanho * mix(1.28, 1.0, lua));     // o sol tem raio comprido: cresce para a cara caber no olho de quem joga
	float r = length(q);
	float frente = smoothstep(0.0, 0.42, dot(d, astro));     // some aos poucos: sem emenda no céu
	float noite = 1.0 - g_dia;
	if (noite > 0.02) {
		// Redemoinho roxo em volta da lua: ruído enrolado, que gira mais devagar quanto mais longe.
		float an = atan(q.y, q.x + 0.0001) / 6.2832; float lg = log(max(r, 0.05));
		float fio = texture(ruido, vec2(an * 2.0 + lg * 0.55 - TIME * 0.0016, lg * 0.42)).g * 0.62 + texture(ruido, vec2(an * 5.0 + lg * 1.1, lg * 0.9 + 0.3)).r * 0.38;
		float perto = smoothstep(0.55, 1.10, r) * (1.0 - smoothstep(1.6, 5.2, r)) * frente;
		vec3 gal = mix(vec3(0.10, 0.03, 0.26), vec3(0.40, 0.17, 0.72), smoothstep(0.42, 0.72, fio));
		c = mix(c, gal, smoothstep(0.40, 0.62, fio) * (0.10 + 0.72 * perto) * noite * smoothstep(0.02, 0.22, d.y));
	}
	vec2 g = p * 38.0; vec2 ig = floor(g);
	float sorte = fract(sin(dot(ig, vec2(12.98, 78.23))) * 43758.5);
	float ponto = 1.0 - smoothstep(0.10, 0.34, length(fract(g) - 0.5));
	vec3 tom = sorte > 0.996 ? vec3(0.45, 0.95, 1.0) : sorte > 0.992 ? vec3(1.0, 0.62, 0.92) : vec3(1.0, 0.96, 0.88);
	c += step(0.986, sorte) * ponto * tom * noite * (1.0 - massa) * smoothstep(0.08, 0.4, d.y) * (0.55 + 0.35 * sin(TIME * 1.6 + sorte * 900.0));
	if (magia > 0.02) {
		// Olhos soltos no céu: poucos, abrem e fecham devagar, e olham para o mesmo lado.
		vec2 w = p * 2.3 + vec2(3.7, 1.2); vec2 iw = floor(w); float sw = fract(sin(dot(iw, vec2(41.3, 17.9))) * 9631.7);
		vec2 e = (fract(w) - 0.5) * vec2(1.0, 2.1); float abre = smoothstep(-0.15, 0.55, sin(TIME * 0.35 + sw * 30.0)) * magia * step(0.55, sw) * smoothstep(0.16, 0.30, d.y) * (1.0 - smoothstep(2.0, 3.2, length(p)));
		float am = e.y / max(0.30 * abre * (1.0 - e.x * e.x * 6.2), 0.0001); float dentro = (1.0 - smoothstep(0.86, 1.0, abs(am))) * step(abs(e.x), 0.40) * step(0.05, abre);
		vec2 pu = e - vec2(sin(TIME * 0.27) * 0.10, 0.0); vec3 co = mix(vec3(0.80, 0.70, 1.0), vec3(0.42, 0.95, 0.72), step(0.8, sw));
		co = mix(co, vec3(0.30, 0.08, 0.55), 1.0 - smoothstep(0.13, 0.15, length(pu))); co = mix(co, vec3(0.03, 0.0, 0.08), 1.0 - smoothstep(0.02, 0.035, abs(pu.x) + 0.10 * abs(pu.y)));
		c = mix(c, co, dentro * 0.9);
	}
	// Auréola larga e a figura por cima. A nuvem passa na frente dela.
	float brilho = (1.0 - smoothstep(0.55, 2.3, r)) * frente;
	c += mix(vec3(0.34, 0.24, 0.62), cor_astro * 0.42, 1.0 - lua) * brilho * brilho * 0.55 * g_brilho;
	if (r < 1.42 && frente > 0.5) {
		vec2 uvq = vec2(q.x, -q.y) * 0.5 + 0.5;
		vec4 fig = lua > 0.5 ? textureLod(face_lua, uvq, 0.0) : textureLod(face_sol, uvq, 0.0);
		fig.a *= step(max(abs(q.x), abs(q.y)), 1.0);
		vec3 cf = fig.rgb * mix(1.0, 1.08, brilho);
		// Pisca a cada poucos segundos; de vez em quando é só um olho. Com sono, fica a meio pau.
		float ciclo = TIME * 0.19; float vez = fract(sin(floor(ciclo) * 12.9) * 43758.5); float f = fract(ciclo);
		float pisca = smoothstep(0.0, 0.016, f - 0.05) * (1.0 - smoothstep(0.030, 0.050, f - 0.05)); float so_um = step(0.62, vez) * (1.0 - smoothstep(0.10, 0.12, f - 0.05)) * smoothstep(0.0, 0.016, f - 0.05);
		float base = humor == 4 ? 0.52 + 0.06 * sin(TIME * 0.4) : humor == 3 ? 0.0 : humor == 2 ? 0.16 : 0.37;
		if (lua > 0.5) { cf = olho(cf, uvq, vec2(0.582, 0.578), vec2(0.052, 0.036), max(base, pisca), vec3(0.44, 0.40, 0.64), 1.0); cf = olho(cf, uvq, vec2(0.793, 0.512), vec2(0.050, 0.035), max(base, max(pisca, so_um)), vec3(0.48, 0.44, 0.68), -1.0); }
		else if (humor != 0 && humor != 4 || pisca + so_um > 0.02) {
			// O olho pesado já vem na pintura: aqui só a piscada e o humor do lugar.
			vec3 pp = vec3(0.90, 0.62, 0.15); cf = olho(cf, uvq, vec2(0.416, 0.466), vec2(0.046, 0.031), max(0.42, pisca), pp, 1.0); cf = olho(cf, uvq, vec2(0.571, 0.466), vec2(0.046, 0.031), max(0.42, max(pisca, so_um)), pp, -1.0);
		}
		if (humor == 1) cf = mix(cf, cf * vec3(1.15, 0.72, 0.80), 0.55);
		if (humor == 2) cf += vec3(0.28, 0.02, 0.10) * (1.0 - smoothstep(0.02, 0.09, min(distance(uvq, vec2(0.60, 0.66)), distance(uvq, vec2(0.86, 0.60)))));
		if (lua < 0.5) cf = mix(cf, cf * vec3(1.0, 0.66, 0.50), crepusculo * 0.7);
		c = mix(c, cf, fig.a * (1.0 - massa * mix(0.70, 0.45, lua)) * smoothstep(-0.02, 0.05, d.y));
	}
	ALBEDO = c;
}
