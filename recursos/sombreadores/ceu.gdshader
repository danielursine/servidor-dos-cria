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
uniform vec3 lua_dir = vec3(0.0, 0.4, 0.9);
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
	vec3 astro = normalize(mix(g_sol_dir, lua_dir, lua));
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
	if (lua < 0.5) {
		float disco = smoothstep(0.9988, 0.9992, s);
		c = mix(c, mix(cor_astro, vec3(1.0), 0.75), disco * (1.0 - massa * 0.8));
	} else {
		// Lua grande: mar escuro, cratera de beira clara e um lado que já vai sumindo.
		vec3 u = normalize(cross(vec3(0.0, 1.0, 0.0), astro)); vec3 v = cross(astro, u);
		vec2 q = vec2(dot(d, u), dot(d, v)) / 0.105;
		float r = length(q);
		if (dot(d, astro) > 0.0 && r < 1.0) {
			float mar = texture(ruido, q * 0.22 + 0.41).r * 0.6 + texture(ruido, q * 0.55 + 0.13).g * 0.4;
			float t = mix(1.0, 0.66, smoothstep(0.44, 0.52, mar));
			for (int k = 0; k < 6; k++) {
				vec2 o = vec2(sin(float(k) * 2.4 + 0.6), cos(float(k) * 3.1)) * (0.25 + 0.10 * float(k));
				float e = length(q - o) / (0.10 + 0.045 * float((k * 3) % 4));
				t *= 1.0 - 0.24 * (1.0 - smoothstep(0.80, 0.92, e));
				t += 0.13 * smoothstep(0.84, 0.96, e) * (1.0 - smoothstep(1.02, 1.16, e));
			}
			t *= 1.0 - 0.42 * smoothstep(0.35, 1.25, length(q - vec2(-0.42, 0.30)));
			vec3 lu = mix(vec3(0.62, 0.66, 0.86), vec3(1.0, 0.97, 0.86), clamp(t, 0.0, 1.0)) * (0.35 + 0.70 * t);
			c = mix(c, lu, (1.0 - smoothstep(0.975, 1.0, r)) * (1.0 - massa * 0.55));
		}
		c += vec3(0.30, 0.34, 0.52) * (pot(s, 60.0) * 0.30 + pot(s, 9.0) * 0.16) * smoothstep(0.96, 1.02, r) * g_brilho;
	}
	vec2 g = floor(p * 38.0);
	float e = step(0.9925, fract(sin(dot(g, vec2(12.98, 78.23))) * 43758.5));
	c += e * (1.0 - smoothstep(0.10, 0.32, length(fract(p * 38.0) - 0.5))) * (1.0 - g_dia) * (1.0 - massa) * smoothstep(0.08, 0.4, d.y) * 0.7 * (1.0 - lua * smoothstep(0.991, 0.994, s));
	ALBEDO = c;
}
