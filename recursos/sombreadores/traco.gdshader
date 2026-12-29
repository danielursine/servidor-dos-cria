shader_type spatial;
// Contorno dourado da mira: malha já engordada, vista pelo avesso.
render_mode unshaded, cull_front, shadows_disabled, fog_disabled;
uniform vec4 cor : source_color = vec4(1.0, 0.82, 0.34, 1.0);
void fragment() { ALBEDO = cor.rgb * (0.90 + 0.10 * sin(TIME * 4.0)); }
