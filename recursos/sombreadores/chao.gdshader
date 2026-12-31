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
uniform float marmore = 0.0;     // Vênus: laje de mármore no caminho, sem marca de roda
uniform bool prata = false;      // Mercúrio: laje, rachadura, poeira de ouro e líquido
varying vec3 mundo;
varying vec3 normal_m;

void vertex() {
	mundo = VERTEX;      // na conta do próprio mundo, onde quer que ele esteja
	normal_m = NORMAL;
	longe = -(MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).z;
}

void fragment() {
	vec2 p = mundo.xz;
	vec2 dentro = step(abs(p), vec2(tamanho * 0.5 + 0.15));
	vec4 m = texture(mapa, clamp(p / tamanho + 0.5, 0.001, 0.999)) * dentro.x * dentro.y;      // fora do mapa não há nada pintado
	vec4 r1 = texture(ruido, p / 23.0);
	vec4 r2 = texture(ruido, p / 6.1 + 0.37);
	float perto = 1.0 - smoothstep(16.0, 50.0, longe);
	// Escala por material: pedra de caminho do tamanho de um pé e meio, chão com o risco da textura e não da lente.
	float me = prata ? 2.7 : (marmore > 0.5 ? 2.5 : 3.0);
	float mb = prata ? 3.6 : 4.2;
	vec3 tb = texture(base, p / mb, g_miudo).rgb;
	// Segunda leitura virada e maior, em manchas: quebra a repetição de longe.
	vec2 giro = vec2(p.x * 0.80 - p.y * 0.60, p.x * 0.60 + p.y * 0.80);
	tb = mix(tb, texture(base, giro / (mb * 2.3) + 0.31, g_miudo).rgb, smoothstep(0.42, 0.62, r1.b) * 0.75);
	// Ladeira: a pintura desce pelo lado, em vez de esticar de cima.
	vec3 nl = normalize(normal_m);
	float ladeira = 1.0 - smoothstep(0.78, 0.93, nl.y);
	if (ladeira > 0.01) tb = mix(tb, texture(base, (abs(nl.x) > abs(nl.z) ? mundo.zy : mundo.xy) / mb, g_miudo).rgb, ladeira);
	vec3 te = texture(estrada, p / me, g_miudo).rgb;
	float lb = lum(tb) / lum(media_base);
	float le = lum(te) / lum(media_estrada);
	vec3 rb = texture(relevo, vec3(p / mb, prata ? 2.0 : 0.0), g_miudo).rgb;
	vec3 re = texture(relevo, vec3(p / me, prata ? 4.0 : 1.0), g_miudo).rgb;

	// Base: a pintura dá o miúdo, a tinta de ruído dá a cor. De longe sobra só a mancha.
	vec3 tinta = tinta_do_chao(p, m.a * (prata ? 0.35 : 0.8));
	float miudo = mix(1.0, mix(0.55, 1.45, clamp(lb * 0.5, 0.0, 1.0)), 0.35 + 0.65 * perto);
	vec3 c = tinta * miudo;
	c = mix(c, tb / lum(media_base) * lum(tinta), 0.22 * perto);
	float rug = 0.95;
	vec3 rel = rb;

	float solta = (r2.g - 0.5);
	float nua = terra_nua(p, m);
	float espelha = 0.0;            // poça rasa de chuva: só brilho, não machuca
	float gasto = smoothstep(0.34, 0.66, m.g + solta * 0.55 + (lb - 1.0) * 0.16);
	float rua = smoothstep(0.40, 0.56, m.r + solta * 0.16 + (le - 1.0) * (prata ? 0.16 : 0.10));

	if (prata) {
		// Laje prateada à flor da terra.
		vec3 tv = texture(variacao, p / 3.4, g_miudo).rgb;
		float laje = smoothstep(0.62, 0.74, r1.g * 0.75 + r2.r * 0.35) * smoothstep(0.32, 0.48, lum(tv) - (tv.r - tv.b) * 0.35);
		c = mix(c, mix(vec3(lum(tv)), tv, 0.35) * 1.05, laje);
		rug = mix(rug, 0.55, laje);
		// Pedra vulcânica escura, com líquen roxo na beira.
		float basalto = smoothstep(0.35, 0.75, nua + solta * 0.5) * (1.0 - laje);
		c = mix(c, vec3(0.27, 0.15, 0.15) * (0.55 + 0.75 * lb), basalto * 0.72);
		c = mix(c, vec3(0.42, 0.24, 0.50) * (0.6 + 0.5 * lb), smoothstep(0.10, 0.32, nua) * (1.0 - smoothstep(0.35, 0.60, nua)) * smoothstep(0.50, 0.62, r2.r) * 0.75);
		rug = mix(rug, 0.62, basalto);
		// A rachadura já vem fina na pintura; aqui só uma sombra larga separa barro velho de barro novo.
		c *= 1.0 - 0.16 * smoothstep(0.50, 0.70, r1.r) * (1.0 - gasto);
		// Pó dourado encostado em parede, no pé da pedra e nas baixadas.
		float po = smoothstep(0.30, 0.75, m.a * 0.8 + r1.r * 0.45 + solta * 0.4) * (1.0 - smoothstep(0.6, 0.98, m.a));
		c = mix(c, vec3(0.80, 0.50, 0.17) * (0.8 + 0.2 * lb), po * 0.62);
		// Chão de feira: batido, claro, com marca de pé.
		c = mix(c, mix(tinta, vec3(0.66, 0.36, 0.20), 0.62) * mix(1.0, miudo, 0.5), gasto * 0.85);
		c *= 1.0 - 0.30 * texture(ruido, p / 5.2).a * smoothstep(0.3, 0.6, m.g) * perto;
	} else {
		vec3 solo = te;
		if (marmore > 0.5) { solo = terra * (0.62 + 0.42 * lb) * (0.85 + 0.3 * r2.b); le = lb; }
		vec3 batida = mix(terra, terra * vec3(1.22, 1.16, 1.02), smoothstep(0.35, 0.75, r1.g));
		batida = mix(batida * (0.55 + 0.45 * le), solo, 0.30 * perto);
		// Terra úmida que abre a relva: escura, com musgo na beira e poça onde afunda.
		float um = smoothstep(0.30, 0.70, nua * (1.0 - 0.42 * marmore) + solta * 0.55 * (1.0 - 0.5 * marmore) + (le - 1.0) * 0.12);
		vec3 lama = mix(terra * vec3(0.44, 0.40, 0.42), solo * vec3(0.52, 0.48, 0.50), 0.45) * (0.62 + 0.42 * le) * (1.0 + 0.75 * marmore);
		c = mix(c, vec3(0.20, 0.33, 0.20) * (0.55 + 0.55 * lb), smoothstep(0.06, 0.28, nua) * (1.0 - um) * 0.62);
		c = mix(c, lama, um * 0.95);
		rug = mix(rug, 0.50, um);
		rel = mix(rel, re, um);
		c = mix(c, batida * mix(0.92, 1.0, m.g), gasto * 0.92);
		rug = mix(rug, 0.95, gasto);
		rel = mix(rel, re, gasto);
		float cova = texture(ruido, p / 12.0 + 0.71).r;
		espelha = smoothstep(0.66, 0.71, cova + (le - 1.0) * -0.05) * smoothstep(0.55 + 0.25 * marmore, 0.85 + 0.25 * marmore, nua) * (1.0 - gasto) * (1.0 - smoothstep(0.35, 0.5, m.b));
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
	} else if (marmore > 0.5) {
		le = lum(te) / lum(media_estrada);
		e = te * (0.76 + 0.24 * r1.g);
		e = mix(e, tinta * 1.05, (1.0 - smoothstep(0.5, 0.80, m.r + solta * 0.35)) * 0.75 * (1.0 - smoothstep(0.75, 1.1, le)));
		rug = mix(rug, 0.55, rua);
	} else {
		e = mix(terra * (0.5 + 0.5 * le), te, 0.40) * (0.86 + 0.30 * r1.g);
		// Marca de roda dos dois lados do eixo, e o lombo claro no meio.
		float roda = (1.0 - smoothstep(0.02, 0.075, abs(m.r + solta * 0.05 - 0.76)));
		e *= 1.0 - 0.34 * roda * (0.6 + 0.4 * r2.r);
		e = mix(e, terra * 1.32, smoothstep(0.84, 0.96, m.r) * 0.28);
		// Água parada na marca da roda.
		espelha = max(espelha, roda * smoothstep(0.73, 0.78, texture(ruido, p / 9.0 + 0.27).r));
		e = mix(e, e * vec3(0.62, 0.58, 0.60), smoothstep(0.58, 0.76, texture(ruido, p / 9.0 + 0.27).r) * roda);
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
			vec3 merc = metal_vivo(p, olhar, nm) * mix(0.62, 1.0, smoothstep(0.52, 0.62, beira));
			brilha = mix(brilha, merc, liq);
			c *= 1.0 - liq;
			n = normalize(mix(n, vec3(0.0, 1.0, 0.0), liq));
		}
	}

	else {
		// Gaia: poça de água rasa, com beira encharcada e o céu tremendo em cima.
		if (espelha > 0.02) {
			vec3 olhar = normalize((INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz);
			vec3 nm = normalize(vec3((r2.r - 0.5) * 0.10 + 0.02 * sin(TIME * 1.3 + p.x * 3.0), 1.0, (r2.g - 0.5) * 0.10 + 0.02 * sin(TIME * 1.1 + p.y * 3.4)));
			vec3 dd = reflect(-olhar, nm); dd.y = abs(dd.y);
			float raso = 1.0 - clamp(olhar.y, 0.0, 1.0);
			espelha *= mix(0.30, 1.0, perto);      // de longe a poça é barro escuro, não papel branco
			brilha = espelho(dd) * espelha * (0.30 + 0.70 * raso * raso) * mix(1.6, 1.0, g_dia);
			c = mix(c, vec3(0.05, 0.06, 0.07), espelha * 0.85);
			n = normalize(mix(n, nm, espelha));
			rug = mix(rug, 0.25, espelha);
		}
		float beira = m.b + solta * 0.05;
		c = mix(c, c * vec3(0.50, 0.58, 0.42), smoothstep(0.16, 0.44, beira));
		rug = mix(rug, 0.45, smoothstep(0.25, 0.46, beira));
		float leito = 1.0 - smoothstep(-0.62, -0.30, mundo.y);      // debaixo da lâmina o chão é barro e areia, não poça
		if (leito > 0.0) {
			float dunas = 0.5 + 0.5 * sin(p.x * 1.9 + p.y * 1.1 + r2.r * 7.0);
			vec3 areia = mix(vec3(0.40, 0.36, 0.24), vec3(0.17, 0.24, 0.19), (1.0 - smoothstep(-3.6, -0.6, mundo.y))) * (0.72 + 0.35 * lb * r1.g + 0.12 * dunas);
			float raio = texture(ruido, p * 0.21 + vec2(TIME * 0.022, TIME * 0.017)).g + texture(ruido, p * 0.17 - vec2(TIME * 0.019, 0.0)).r;
			areia += vec3(0.09, 0.13, 0.10) * smoothstep(1.02, 1.34, raio) * g_dia * perto;
			c = mix(c, areia, leito); rug = mix(rug, 0.95, leito);
		}
		float liq = smoothstep(0.495, 0.530, beira) * (1.0 - leito);
		if (liq > 0.0) {
			vec3 nm;
			vec3 olhar = normalize((INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz);
			vec3 agua = mercurio(p, olhar, nm);
			float fundo = smoothstep(0.52, 0.80, beira);
			agua = mix(agua * vec3(0.52, 0.80, 0.74), vec3(0.05, 0.25, 0.29) * mix(0.48, 1.0, g_dia), 0.30 + 0.35 * fundo);
			agua += vec3(0.75, 0.90, 0.85) * (1.0 - smoothstep(0.530, 0.560, beira)) * 0.30 * (0.3 + 0.7 * g_dia);
			brilha = mix(brilha, agua, liq);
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
