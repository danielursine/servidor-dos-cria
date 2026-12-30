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
uniform float tamanho = 0.25;       // meia largura da figura
uniform sampler2D face_sol : source_color, filter_nearest;
uniform sampler2D face_lua : source_color, filter_nearest;
varying vec3 dir;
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
	vec2 q = mat2(vec2(cos(gira), sin(gira)), vec2(-sin(gira), cos(gira))) * vec2(-dot(d, u), dot(d, v)) / tamanho;
	float r = length(q);
	float frente = step(0.0, dot(d, astro));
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
	// Auréola larga e a figura por cima. A nuvem passa na frente dela.
	float brilho = (1.0 - smoothstep(0.55, 2.3, r)) * frente;
	c += mix(vec3(0.34, 0.24, 0.62), cor_astro * 0.42, 1.0 - lua) * brilho * brilho * 0.55 * g_brilho;
	if (r < 1.42 && frente > 0.5) {
		vec2 uvq = vec2(q.x, -q.y) * 0.5 + 0.5;
		vec4 fig = lua > 0.5 ? textureLod(face_lua, uvq, 0.0) : textureLod(face_sol, uvq, 0.0);
		fig.a *= step(max(abs(q.x), abs(q.y)), 1.0);
		vec3 cf = fig.rgb * mix(1.0, 1.08, brilho);
		if (lua < 0.5) cf = mix(cf, cf * vec3(1.0, 0.66, 0.50), crepusculo * 0.7);
		c = mix(c, cf, fig.a * (1.0 - massa * mix(0.70, 0.45, lua)) * smoothstep(-0.02, 0.05, d.y));
	}
	ALBEDO = c;
}
