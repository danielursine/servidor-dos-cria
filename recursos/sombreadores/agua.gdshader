shader_type spatial;
// Lâmina da água funda. COLOR.r = fundura / 4 m. Rasa deixa ver o leito; funda fica verde-azul escura.
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never;
#include "res://recursos/sombreadores/comum.gdshaderinc"
uniform sampler2D ruido : filter_linear_mipmap, repeat_enable;
varying vec3 p;
varying float prof;
void vertex() {
	p = VERTEX; prof = COLOR.r;
	VERTEX.y += (sin(TIME * 1.1 + p.x * 0.55) + sin(TIME * 0.83 + p.z * 0.71)) * 0.022;
	longe = -(MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).z;
}
void fragment() {
	vec4 a = texture(ruido, p.xz * 0.055 + vec2(TIME * 0.010, -TIME * 0.007));
	vec4 b = texture(ruido, p.xz * 0.13 - vec2(TIME * 0.013, TIME * 0.009));
	float perto = 1.0 - smoothstep(14.0, 60.0, longe);
	vec3 n = normalize(vec3((a.g + b.r - 1.0) * 0.42 * (0.35 + 0.65 * perto), 1.0, (a.r + b.g - 1.0) * 0.42 * (0.35 + 0.65 * perto)));
	vec3 olhar = normalize((INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz);
	float dia = mix(0.34, 1.0, g_dia);
	if (olhar.y > 0.0) {
		vec3 r = reflect(-olhar, n); r.y = abs(r.y);
		float raso = 1.0 - clamp(olhar.y, 0.0, 1.0);
		float fres = 0.06 + 0.40 * raso * raso * raso;
		vec3 corpo = mix(vec3(0.13, 0.36, 0.34), vec3(0.02, 0.115, 0.17), smoothstep(0.05, 0.75, prof)) * dia;
		vec3 c = mix(corpo, espelho(r) * vec3(0.62, 0.88, 0.98), fres);
		// Risco claro de luz, pintado: poucas manchas alongadas, sem chuvisco.
		c += vec3(0.50, 0.74, 0.72) * smoothstep(0.585, 0.64, texture(ruido, vec2(p.x * 0.21, p.z * 0.47) + a.rg * 0.35 + TIME * 0.012).g) * 0.13 * perto * dia;
		float beira = 1.0 - smoothstep(0.0, 0.055 + 0.03 * sin(TIME * 0.9 + p.x * 0.6 + p.z * 0.4), prof + (b.r - 0.5) * 0.05);
		c = mix(c, vec3(0.80, 0.90, 0.87) * dia, beira * 0.62);
		ALBEDO = c;
		ALPHA = clamp(mix(0.42, 0.90, smoothstep(0.03, 0.50, prof)) + fres * 0.4 + beira * 0.2, 0.0, 0.96) * smoothstep(0.0, 0.012, prof);
	} else {
		// De baixo: o céu claro furado pela onda, escurecendo para longe.
		float claro = smoothstep(0.35, 1.0, -olhar.y) * (0.75 + 0.5 * (a.g + b.r - 0.9));
		ALBEDO = mix(vec3(0.03, 0.20, 0.25), vec3(0.55, 0.85, 0.85), clamp(claro, 0.0, 1.0)) * dia;
		ALPHA = 0.90;
	}
}
