shader_type spatial;
// Textura pintada + luz de gravura antiga.
// COLOR.a diz a camada da textura (255 = sem textura, só a cor do vértice);
// com textura, COLOR.rgb vira tinta: 0.5 deixa a pintura como está.
// Camada 200 = brasa: a cor acende sozinha (fendas do martelo, gema da adaga).
render_mode specular_disabled, diffuse_lambert;

uniform vec4 tom : source_color = vec4(1.0);
uniform float brilho = 0.0;
uniform vec3 cor_brilho : source_color = vec3(1.0, 0.6, 0.2);
uniform float vento = 0.0;
uniform float lampejo = 0.0;
uniform float aceso = 0.0;      // gente e objetos na mão: quanto ainda se lê à noite
uniform sampler2DArray camadas_pintadas : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2DArray relevo_camadas : filter_linear_mipmap, repeat_enable;
varying flat float camada;

#include "res://recursos/sombreadores/comum.gdshaderinc"

void vertex() {
	camada = floor(COLOR.a * 255.0 + 0.5);
	vec3 m = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	longe = -(MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).z;
	if (vento > 0.0) VERTEX += inverse(mat3(MODEL_MATRIX)) * rajada(m, vento * max(VERTEX.y, 0.0));
}

void fragment() {
	vec3 t = texture(camadas_pintadas, vec3(UV, min(camada, 30.0)), g_miudo).rgb;
	vec3 c = COLOR.rgb * tom.rgb * mix(vec3(1.0), t * 2.0, step(camada, 99.0));
	float com = step(camada, 99.0);
	vec3 n = NORMAL;
	float rug = mix(1.0, 0.92, com);
	vec3 brilha = vec3(0.0);
	if (com > 0.5 && g_relevo > 0.0) {
		vec3 r = texture(relevo_camadas, vec3(UV, camada), g_miudo).rgb;
		rug = r.b;
		// A malha não traz tangente: a direção do U e do V sai da própria tela.
		vec3 dx = dFdx(VERTEX); vec3 dy = dFdy(VERTEX);
		vec2 ux = dFdx(UV); vec2 uy = dFdy(UV);
		vec3 px = cross(dy, n); vec3 py = cross(n, dx);
		vec3 tg = px * ux.x + py * uy.x; vec3 bt = px * ux.y + py * uy.y;
		float tam = max(dot(tg, tg), dot(bt, bt));
		if (tam > 1e-18) n = normalize(n + (tg * (r.r - 0.5) + bt * (r.g - 0.5)) * inversesqrt(tam) * 1.9 * (1.0 - smoothstep(9.0, 26.0, longe)));
	}
	vec3 nm = (INV_VIEW_MATRIX * vec4(n, 0.0)).xyz;
	c = matiz(c);
	if (rug < 0.55 && com > 0.5) {
		// Metal: um pouco do céu na superfície, tingido pela própria cor.
		vec3 d = (INV_VIEW_MATRIX * vec4(reflect(-VIEW, n), 0.0)).xyz;
		vec3 e = espelho(d);
		brilha = c * mix(vec3(lum(e)), e, 0.15) * (1.0 - smoothstep(0.25, 0.55, rug)) * 0.55 * (0.12 + 0.88 * g_dia);
	}
	NORMAL = n;
	ALBEDO = mix(c, vec3(1.0), lampejo);
	ROUGHNESS = rug;
	EMISSION = cor_brilho * brilho + c * lampejo + brilha + ALBEDO * luz_do_ceu(nm) + luar(ALBEDO, n, VIEW, (VIEW_MATRIX * vec4(g_sol_dir, 0.0)).xyz, aceso);
	if (camada > 199.5 && camada < 200.5) { EMISSION = COLOR.rgb; ALBEDO = vec3(0.0); }
}

#include "res://recursos/sombreadores/luz.gdshaderinc"
