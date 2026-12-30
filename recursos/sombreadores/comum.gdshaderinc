// O que o mundo inteiro divide: céu que ilumina, vento, cor do bioma e a luz de gravura.
// Quem inclui precisa preencher "longe" no vertex().
global uniform vec3 g_ceu_alto : source_color;
global uniform vec3 g_ceu_baixo : source_color;
global uniform vec3 g_luz_ceu : source_color;   // o que o céu soma nas faces viradas para cima
global uniform vec3 g_rebote : source_color;    // o que o chão devolve nas faces viradas para baixo
global uniform vec3 g_sol : source_color;
global uniform vec3 g_sol_dir;
global uniform float g_dia;
global uniform vec4 g_vento;                    // x, z = direção; z = força
global uniform vec4 g_matiz;                    // rgb = tinta do bioma, a = saturação
global uniform float g_relevo;                  // 0 desliga relevo e reflexo (qualidade leve)
global uniform float g_miudo;                   // quanto a pintura perde miúdo (textura leve)
global uniform float g_brilho;                  // força das auréolas, o "bloom" pintado
varying float longe;                            // metros até a câmera

// Nada aqui pode virar número inválido: na GPU do celular potência de zero, smoothstep com os limites
// trocados e divisão por quase zero pintam o objeto inteiro de preto. testes.gd confere.
float pot(float b, float e) { return pow(max(b, 0.0001), e); }

// Gente, relógio e peça na mão nunca somem no escuro: um luar fraco e um fio de luz no contorno.
vec3 luar(vec3 c, vec3 n, vec3 v, vec3 sol, float quanto) {      // sol: direção dele na câmera
	float beira = 1.0 - clamp(dot(n, v), 0.0, 1.0);
	// De dia o contorno pega a cor do sol quando ele está do outro lado: separa o corpo do fundo sem luz nova.
	float contra = clamp(0.35 - dot(v, sol), 0.0, 1.0);
	return ((c * vec3(0.34, 0.37, 0.50) + vec3(0.10, 0.13, 0.24) * beira * beira * beira) * (1.0 - g_dia) + (c * 0.6 + 0.16) * g_sol * beira * beira * beira * contra * 0.75 * g_dia) * quanto;
}

float lum(vec3 c) { return dot(c, vec3(0.35, 0.5, 0.15)); }

vec3 matiz(vec3 c) { return mix(vec3(lum(c)), c, g_matiz.a) * g_matiz.rgb; }

vec3 luz_do_ceu(vec3 n) { return mix(g_rebote, g_luz_ceu, n.y * 0.5 + 0.5); }

// O céu visto na direção d, sem textura: serve de espelho para metal e mercúrio.
vec3 espelho(vec3 d) {
	vec3 c = mix(g_ceu_baixo, g_ceu_alto, smoothstep(0.02, 0.75, d.y));
	c = mix(g_rebote * 2.2, c, smoothstep(-0.10, 0.05, d.y));
	return c + g_sol * g_dia * pot(clamp(dot(d, g_sol_dir), 0.0, 1.0), 48.0) * 1.4;
}

// Uma rajada só atravessa o mapa: grama, flor, pano e copa respondem à mesma onda.
vec3 rajada(vec3 m, float peso) {
	float f = dot(m.xz, g_vento.xy);
	float onda = sin(TIME * 1.7 - f * 0.30) * 0.6 + sin(TIME * 0.63 - f * 0.11 + m.x * 0.05) * 0.4;
	float treme = sin(TIME * 5.3 + m.x * 2.1 + m.z * 1.7) * 0.16;
	float k = (0.45 + onda * 0.55 + treme) * peso * g_vento.z;
	return vec3(g_vento.x * k, -abs(k) * 0.18, g_vento.y * k);
}
