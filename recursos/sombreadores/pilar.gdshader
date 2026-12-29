shader_type spatial;
// Coluna de luz ou de fogo: tubo aberto que some para cima e treme na borda.
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
uniform vec4 cor : source_color = vec4(1.0);
uniform float t = 0.0;
uniform float chama = 0.0;       // 0 luz lisa, 1 línguas de fogo
void vertex() { VERTEX.xz *= 1.0 + chama * 0.25 * UV.y; }
void fragment() {
	float alto = 1.0 - UV.y;       // 0 no chão, 1 no topo
	float lingua = 0.5 + 0.5 * sin(UV.x * 44.0 + sin(alto * 9.0 - t * 16.0) * 1.7);
	float topo = mix(1.0, 0.45 + 0.55 * lingua, chama);
	float v = (1.0 - smoothstep(0.0, topo, alto)) * mix(0.75, 0.55 + 0.45 * lingua, max(chama, 0.35));
	float frente = abs(dot(normalize(NORMAL), VIEW));   // some na borda do tubo: sem quina reta
	ALBEDO = cor.rgb * v * frente * frente * 0.75 * (1.0 - t) * (1.0 - t);
}
