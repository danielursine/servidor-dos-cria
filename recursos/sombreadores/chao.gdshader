shader_type spatial;
// Chão do bioma numa chamada só. O mapa (512x512, feito por Chao) diz onde fica cada coisa:
//   r = estrada (0,5 na borda, 1 a 1,5 m para dentro)   g = terra gasta pelo povo
//   b = líquido (0,5 na margem)                         a = sombra de contato
// Detalhe pequeno que se repete, manchas grandes de ruído por cima: nenhuma textura gigante.
render_mode specular_disabled, diffuse_lambert;

#include "res://recursos/sombreadores/comum.gdshaderinc"
#include "res://recursos/sombreadores/chao_cor.gdshaderinc"
#include "res://recursos/sombreadores/mercurio.gdshaderinc"

uniform sampler2D base : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D variacao : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D estrada : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2DArray relevo : filter_linear_mipmap, repeat_enable;
uniform vec3 media_base : source_color = vec3(0.38, 0.72, 0.2);
uniform vec3 media_estrada : source_color = vec3(0.66, 0.46, 0.27);
uniform vec3 terra : source_color = vec3(0.60, 0.42, 0.25);   // para onde a estrada puxa
uniform bool prata = false;      // Mercúrio: laje, rachadura, poeira de ouro e líquido
varying vec3 mundo;
varying vec3 normal_m;

void vertex() {
	mundo = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	normal_m = NORMAL;
	longe = -(MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).z;
}

void fragment() {
	vec2 p = mundo.xz;
	vec4 m = texture(mapa, p / tamanho + 0.5);
	vec4 r1 = texture(ruido, p / 23.0);
	vec4 r2 = texture(ruido, p / 6.1 + 0.37);
	float perto = 1.0 - smoothstep(16.0, 50.0, longe);
	vec3 tb = texture(base, p / 5.0, g_miudo).rgb;
	vec3 te = texture(estrada, p / (prata ? 4.2 : 3.6), g_miudo).rgb;
	float lb = lum(tb) / lum(media_base);
	float le = lum(te) / lum(media_estrada);
	vec3 rb = texture(relevo, vec3(p / 5.0, prata ? 2.0 : 0.0), g_miudo).rgb;
	vec3 re = texture(relevo, vec3(p / (prata ? 4.2 : 3.6), prata ? 4.0 : 1.0), g_miudo).rgb;

	// Base: a pintura dá o miúdo, a tinta de ruído dá a cor. De longe sobra só a mancha.
	vec3 tinta = tinta_do_chao(p, m.a * (prata ? 0.35 : 0.8));
	float miudo = mix(1.0, mix(0.55, 1.45, clamp(lb * 0.5, 0.0, 1.0)), 0.35 + 0.65 * perto);
	vec3 c = tinta * miudo;
	c = mix(c, tb / lum(media_base) * lum(tinta), 0.22 * perto);
	float rug = 0.95;
	vec3 rel = rb;

	float solta = (r2.g - 0.5);
	float gasto = smoothstep(0.34, 0.66, m.g + solta * 0.55 + (lb - 1.0) * 0.16);
	float rua = smoothstep(0.40, 0.56, m.r + solta * 0.16 + (le - 1.0) * (prata ? 0.16 : 0.10));

	if (prata) {
		// Laje prateada à flor da terra.
		vec3 tv = texture(variacao, p / 5.6, g_miudo).rgb;
		float laje = smoothstep(0.62, 0.74, r1.g * 0.75 + r2.r * 0.35) * smoothstep(0.32, 0.48, lum(tv) - (tv.r - tv.b) * 0.35);
		c = mix(c, mix(vec3(lum(tv)), tv, 0.35) * 1.05, laje);
		rug = mix(rug, 0.55, laje);
		// Rachadura escura, que some onde o povo pisa.
		float rach = 1.0 - texture(ruido, p / 7.3 + r2.rg * 0.03).b;
		c *= 1.0 - 0.55 * smoothstep(0.55, 0.95, rach) * smoothstep(0.35, 0.6, r1.r) * (1.0 - gasto) * (0.4 + 0.6 * perto);
		// Pó dourado encostado em parede, no pé da pedra e nas baixadas.
		float po = smoothstep(0.30, 0.75, m.a * 0.8 + r1.r * 0.45 + solta * 0.4) * (1.0 - smoothstep(0.6, 0.98, m.a));
		c = mix(c, vec3(0.80, 0.50, 0.17) * (0.8 + 0.2 * lb), po * 0.62);
		// Chão de feira: batido, claro, com marca de pé.
		c = mix(c, mix(tinta, vec3(0.66, 0.36, 0.20), 0.62) * mix(1.0, miudo, 0.5), gasto * 0.85);
		c *= 1.0 - 0.30 * texture(ruido, p / 5.2).a * smoothstep(0.3, 0.6, m.g) * perto;
	} else {
		vec3 batida = mix(terra, terra * vec3(1.22, 1.16, 1.02), smoothstep(0.35, 0.75, r1.g));
		batida = mix(batida * (0.55 + 0.45 * le), te, 0.30 * perto);
		c = mix(c, batida * mix(0.92, 1.0, m.g), gasto * 0.92);
		rel = mix(rel, re, gasto);
	}

	// Estrada.
	vec3 e = te;
	if (prata) {
		float meio = smoothstep(0.72, 0.98, m.r + solta * 0.2);
		float junta = (1.0 - smoothstep(0.55, 0.80, le));
		e = mix(vec3(lum(te)), te, 0.35) * vec3(1.0, 1.01, 1.05) * (0.74 + 0.33 * r1.g);
		e = mix(e, vec3(0.67, 0.685, 0.705) * (0.72 + 0.32 * le), meio * 0.5);          // gasta no meio
		e = mix(e, vec3(0.14, 0.10, 0.11), junta * 0.75);
		float fio = junta * smoothstep(0.56, 0.68, r2.g) * perto;                       // mercúrio na fresta
		e = mix(e, vec3(lum(espelho(vec3(0.0, 0.5, 0.85)))) * vec3(0.92, 0.97, 1.05), fio * 0.75);
		e = mix(e, tinta * 1.1, (1.0 - smoothstep(0.5, 0.78, m.r + solta * 0.3)) * 0.5 * (1.0 - smoothstep(0.8, 1.15, le)));
		rug = mix(rug, mix(mix(0.62, 0.48, meio), 0.2, fio), rua);
	} else {
		e = mix(terra * (0.5 + 0.5 * le), te, 0.40) * (0.86 + 0.30 * r1.g);
		// Marca de roda dos dois lados do eixo, e o lombo claro no meio.
		float roda = (1.0 - smoothstep(0.02, 0.075, abs(m.r + solta * 0.05 - 0.76)));
		e *= 1.0 - 0.34 * roda * (0.6 + 0.4 * r2.r);
		e = mix(e, terra * 1.32, smoothstep(0.84, 0.96, m.r) * 0.28);
	}
	c = mix(c, e, rua);
	rel = mix(rel, re, rua);

	// Relevo: a inclinação vem no plano do chão, que é o próprio mundo.
	vec2 inc = (rel.rg - 0.5) * 2.0 * g_relevo * perto;
	vec3 n = normalize(normal_m + vec3(inc.x, 0.0, inc.y) * 0.9);
	vec3 brilha = vec3(0.0);

	if (prata) {
		float beira = m.b + solta * 0.05;
		// Terra encharcada e escura, depois um fio de brasa que pulsa: não pise.
		c = mix(c, c * vec3(0.42, 0.34, 0.38), smoothstep(0.22, 0.46, beira));
		rug = mix(rug, 0.4, smoothstep(0.25, 0.46, beira));
		float risca = smoothstep(0.455, 0.485, beira) * (1.0 - smoothstep(0.500, 0.525, beira));
		brilha = vec3(1.0, 0.32, 0.05) * risca * (0.55 + 0.35 * sin(TIME * 2.2 + r2.r * 9.0));
		float liq = smoothstep(0.505, 0.525, beira);
		if (liq > 0.0) {
			vec3 nm;
			vec3 olhar = normalize((INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz);
			vec3 merc = mercurio(p, olhar, nm) * mix(0.62, 1.0, smoothstep(0.52, 0.62, beira));
			brilha = mix(brilha, merc, liq);
			c *= 1.0 - liq;
			n = normalize(mix(n, vec3(0.0, 1.0, 0.0), liq));
		}
	}

	else {
		// Gaia: poça de água rasa, com beira encharcada e o céu tremendo em cima.
		float beira = m.b + solta * 0.05;
		c = mix(c, c * vec3(0.50, 0.58, 0.42), smoothstep(0.16, 0.44, beira));
		rug = mix(rug, 0.45, smoothstep(0.25, 0.46, beira));
		float liq = smoothstep(0.495, 0.530, beira);
		if (liq > 0.0) {
			vec3 nm;
			vec3 olhar = normalize((INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz);
			vec3 agua = mercurio(p, olhar, nm);
			float fundo = smoothstep(0.52, 0.80, beira);
			agua = mix(agua * vec3(0.52, 0.80, 0.74), vec3(0.05, 0.25, 0.29) * mix(0.30, 1.0, g_dia), 0.30 + 0.35 * fundo);
			agua += vec3(0.75, 0.90, 0.85) * (1.0 - smoothstep(0.530, 0.560, beira)) * 0.30 * (0.3 + 0.7 * g_dia);
			brilha = agua * liq;
			c *= 1.0 - liq;
			n = normalize(mix(n, vec3(0.0, 1.0, 0.0), liq));
		}
	}

	c = matiz(c);
	float ao = 1.0 - 0.62 * smoothstep(0.0, 1.0, m.a);
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
	ALBEDO = c * ao;
	ROUGHNESS = rug;
	EMISSION = brilha + ALBEDO * luz_do_ceu(n);
}

#include "res://recursos/sombreadores/luz.gdshaderinc"
