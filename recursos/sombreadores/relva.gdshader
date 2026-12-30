shader_type spatial;
// Grama, flor, pedrinha e folha caída. Uma grade fixa anda com a câmera e cada pé se planta
// sozinho lendo altura e mapa do chão: o campo é infinito e custa uma chamada de desenho.
// COLOR.rgb = cor (r = altura na folha de grama), COLOR.a = espécie da peça.
render_mode specular_disabled, diffuse_lambert, cull_disabled, shadows_disabled;

#include "res://recursos/sombreadores/comum.gdshaderinc"
#include "res://recursos/sombreadores/chao_cor.gdshaderinc"

uniform sampler2D alturas : filter_nearest, repeat_disable;
uniform float cel = 72.0;
uniform vec2 centro;             // meio da grade no mundo
uniform float lado = 24.0;       // tamanho da grade em metros
uniform vec4 piso = vec4(0.0);     // casa que cresceu depois do mapa pintado
uniform bool grama = true;
uniform bool prata = false;
uniform float densidade = 1.0;
uniform float porte = 1.0;
uniform vec3 petala_a : source_color = vec3(0.98, 0.96, 0.90);
uniform vec3 petala_b : source_color = vec3(0.98, 0.80, 0.20);
uniform vec3 folha : source_color = vec3(0.70, 0.42, 0.14);
uniform vec3 pedra : source_color = vec3(0.62, 0.58, 0.52);
varying vec3 cor;

float sorte(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }

// Mesma triangulação do terreno.
float altura(vec2 p) {
	float passo = tamanho / cel;
	vec2 u = clamp((p + tamanho * 0.5) / passo, vec2(0.0), vec2(cel - 0.001));
	ivec2 i = ivec2(u);
	vec2 f = u - vec2(i);
	float a = texelFetch(alturas, i, 0).r;
	float c = texelFetch(alturas, i + ivec2(1, 1), 0).r;
	if (f.x >= f.y) {
		float b = texelFetch(alturas, i + ivec2(1, 0), 0).r;
		return a + (b - a) * f.x + (c - b) * f.y;
	}
	float d = texelFetch(alturas, i + ivec2(0, 1), 0).r;
	return a + (d - a) * f.y + (c - d) * f.x;
}

void vertex() {
	vec2 q = MODEL_MATRIX[3].xz;
	vec2 volta = floor((centro - q) / lado + 0.5);
	vec2 p = q + volta * lado;
	float s1 = sorte(q + volta * 7.13); float s2 = sorte(q.yx + volta * 3.71); float s3 = sorte(q * 1.7 + volta);
	vec4 m = textureLod(mapa, p / tamanho + 0.5, 0.0);
	float mancha = textureLod(ruido, p / 13.0 + 0.2, 0.0).g;
	float fora = max(abs(p.x - centro.x), abs(p.y - centro.y)) / (lado * 0.5);
	float some = (1.0 - smoothstep(0.72, 1.0, fora));
	float livre = (1.0 - smoothstep(0.30, 0.42, m.r)) * (1.0 - smoothstep(0.20, 0.30, m.b)) * (1.0 - smoothstep(0.70, 0.86, m.a));
	livre *= max(step(piso.z, abs(p.x - piso.x)), step(piso.w, abs(p.y - piso.y)));
	float nua = terra_nua(p, m);
	float tam = 0.0;
	float peso = 0.0;
	if (grama) {
		float d = (prata ? smoothstep(0.52, 0.80, mancha) * 0.8 : 0.35 + mancha * 0.9) * (1.0 - smoothstep(0.30, 0.62, m.g));
		tam = step(s1, d * densidade) * (0.55 + 0.75 * mancha + 0.3 * s2) * livre;
		// Na terra nua não nasce; em volta dela a relva fica alta e falha.
		tam *= 1.0 - (prata ? 0.9 : 1.0) * smoothstep(0.35, 0.62, nua);
		tam *= 1.0 + 0.55 * smoothstep(0.04, 0.30, nua);
		// Em volta de parede e pedra ninguém pisa: cresce mais alto.
		tam *= 1.0 + 0.5 * smoothstep(0.12, 0.45, m.a);
		peso = COLOR.r * COLOR.r * 0.22;
		vec3 t = matiz(tinta_do_chao(p, m.a * (prata ? 0.35 : 0.8)));
		if (prata) t = mix(t, vec3(0.88, 0.52, 0.14), 0.75);
		cor = t * mix(0.62, 1.42, COLOR.r) * (0.9 + 0.2 * s3);
	} else {
		// 0,2 flor  0,5 folha caída  0,8 pedrinha
		float jardim = (1.0 - smoothstep(0.4, 0.7, nua)) * smoothstep(0.60, 0.74, textureLod(ruido, p / 17.0 + 0.6, 0.0).g);
		if (prata) jardim = max(jardim * 0.5, smoothstep(0.10, 0.35, m.a) * 0.8);
		float quer = s1 < jardim * 0.85 ? 0.2 : (s1 < 0.62 ? 0.8 : 0.5);
		if (quer < 0.3) tam = livre * (1.0 - smoothstep(0.3, 0.55, m.g)) * (0.8 + 0.5 * s2);
		else if (quer > 0.7) tam = step(s2, 0.30 + m.g * 0.5 + smoothstep(0.25, 0.5, m.r) * 0.6) * (1.0 - smoothstep(0.15, 0.30, m.b)) * (0.5 + 1.1 * s3 * s3) * (1.0 - smoothstep(0.62, 0.8, m.r)) * (1.0 - smoothstep(0.8, 0.95, m.a));
		else tam = step(s2, 0.18 + 1.4 * m.a) * (1.0 - smoothstep(0.2, 0.30, m.b)) * (1.0 - smoothstep(0.7, 0.9, m.a)) * 0.9;
		tam *= max(step(piso.z, abs(p.x - piso.x)), step(piso.w, abs(p.y - piso.y)));
		tam *= step(abs(COLOR.a - quer), 0.1) * step(s3, densidade + 0.35);
		bool miolo = COLOR.g > 0.9;
		vec3 pet = s3 < 0.5 ? petala_a : petala_b;
		cor = quer < 0.3 ? (COLOR.r < 0.1 ? funda * 1.3 : (miolo ? vec3(0.95, 0.62, 0.10) : pet)) : (quer > 0.7 ? pedra * COLOR.r * (1.1 + 0.5 * s2) : folha * (0.7 + 0.6 * s2));
		peso = quer < 0.3 ? VERTEX.y * 0.35 : 0.0;
	}
	tam *= some * porte;
	float g = s2 * TAU;
	vec3 v = VERTEX * tam;
	v.xz = mat2(vec2(cos(g), sin(g)), vec2(-sin(g), cos(g))) * v.xz;
	vec3 w = vec3(p.x + (s3 - 0.5) * 0.3, 0.0, p.y + (s1 - 0.5) * 0.3);
	w.y = altura(w.xz);
	v += w;
	v += rajada(v, peso * tam);
	if (tam < 0.08) v = vec3(p.x, -500.0, p.y);
	VERTEX = (inverse(MODEL_MATRIX) * vec4(v, 1.0)).xyz;
	NORMAL = vec3(0.0, 1.0, 0.0);
	longe = distance(CAMERA_POSITION_WORLD, v);
	cor *= 1.0 - 0.45 * m.a;
}

void fragment() {
	ALBEDO = cor;
	NORMAL = normalize((VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz);
	ROUGHNESS = 1.0;
	EMISSION = cor * luz_do_ceu(vec3(0.0, 1.0, 0.0));
}

#include "res://recursos/sombreadores/luz.gdshaderinc"
