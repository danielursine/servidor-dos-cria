shader_type spatial;
// Poça no chão: crosta escura rachada com o quente correndo por baixo. Beira mordida, não redonda.
// Moldada no terreno pelo mesmo pano da rachadura; uma chamada.
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;
uniform float t = 0.0;            // 0 a 1, a vida inteira
uniform float sorte = 0.0;
uniform vec4 luz : source_color = vec4(1.0, 0.75, 0.30, 1.0);
uniform vec4 luz2 : source_color = vec4(0.90, 0.25, 0.08, 1.0);
uniform float casca = 0.0;        // 0 = crosta de pedra queimada, 1 = líquido borbulhando
vec2 sorteio(vec2 c) { c = vec2(dot(c, vec2(127.1, 311.7)), dot(c, vec2(269.5, 183.3))) + sorte; return fract(sin(c) * 4375.85); }
void fragment() {
	vec2 q = (UV - 0.5) * 2.0;
	float r = length(q);
	float a = atan(q.y, q.x + 0.0001);
	float beira = 0.80 + 0.09 * sin(a * 3.0 + sorte) + 0.06 * sin(a * 7.0 - sorte * 2.0) + 0.03 * sin(a * 13.0 + TIME);
	beira *= smoothstep(0.0, 0.06, t) * (1.0 - 0.45 * smoothstep(0.75, 1.0, t));
	// As placas boiam devagar em volta do miolo.
	float g = TIME * 0.10 * (1.0 - 0.6 * r);
	vec2 p = mat2(vec2(cos(g), sin(g)), vec2(-sin(g), cos(g))) * q * 3.4 + sorte;
	vec2 b = floor(p); vec2 f = fract(p);
	float d1 = 8.0; float d2 = 8.0; vec2 dono = vec2(0.0);
	for (int j = -1; j <= 1; j++) for (int i = -1; i <= 1; i++) {
		vec2 c = vec2(float(i), float(j));
		vec2 o = c + 0.5 + 0.42 * sin(TIME * 0.5 + 6.28 * sorteio(b + c)) - f;
		float d = dot(o, o);
		if (d < d1) { d2 = d1; d1 = d; dono = b + c; } else if (d < d2) d2 = d;
	}
	float fenda = sqrt(d2) - sqrt(d1);
	float esfria = smoothstep(0.55, 1.0, t);
	float larga = mix(0.30, 0.05, esfria) * mix(1.25, 0.65, clamp(r, 0.0, 1.0));
	float quente = 1.0 - smoothstep(larga * 0.35, larga, fenda);
	vec3 crosta = luz2.rgb * mix(mix(0.10, 0.30, sorteio(dono + 3.7).y), 0.62, casca);
	vec3 c = mix(crosta, luz2.rgb, smoothstep(0.0, 0.5, quente));
	c = mix(c, luz.rgb, smoothstep(0.55, 1.0, quente) * (0.85 + 0.15 * sin(TIME * 3.0 + r * 6.0)));
	// Lábio aceso na margem e um halo no capim em volta.
	float labio = 1.0 - smoothstep(0.0, 0.09, abs(r - beira + 0.05));
	c = mix(c, mix(luz2.rgb, luz.rgb, 0.45), labio * (1.0 - esfria));
	float cheio = 1.0 - smoothstep(beira - 0.015, beira + 0.015, r);
	float halo = (1.0 - smoothstep(beira, beira + 0.20, r)) * 0.38;
	ALBEDO = mix(luz2.rgb, c, cheio);
	ALPHA = clamp(max(cheio * 0.97, halo), 0.0, 1.0) * (1.0 - smoothstep(0.88, 1.0, t)) * (1.0 - smoothstep(0.96, 1.0, r));
}
