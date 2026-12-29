shader_type spatial;
// Rastro da arma. UV.x = idade (0 agora, 1 sumindo), UV.y = 0 no meio da lâmina, 1 na pontinha.
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
uniform vec4 cor : source_color = vec4(0.81, 0.89, 1.0, 1.0);
uniform vec4 cor2 : source_color = vec4(0.55, 0.70, 1.0, 1.0);
uniform float forte = 0.0;
void fragment() {
	float v = clamp(UV.y, 0.0, 1.0);
	float some = 1.0 - clamp(UV.x, 0.0, 1.0);
	// Fio de luz colado na ponta, que afina com a idade; atrás dele, o vento da passada.
	float fino = mix(0.10, 0.17, forte) * some + 0.015;
	float luz = smoothstep(1.0 - fino * 2.2, 1.0 - fino, v) * (1.0 - smoothstep(0.985, 1.0, v) * 0.5);
	float vento = smoothstep(0.0, 1.0, v) * v * (0.75 + 0.25 * sin(v * 34.0));
	float a = luz * (0.35 + 0.65 * some) + vento * mix(0.34, 0.50, forte) * some;
	ALBEDO = mix(mix(cor2.rgb, cor.rgb, some), vec3(1.0), luz * some * some * 0.60);
	ALPHA = clamp(a * some * smoothstep(0.0, 0.10, some), 0.0, 1.0);
}
