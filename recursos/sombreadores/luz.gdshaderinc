// Luz da gravura: duas faixas e hachura fina só na penumbra. Usada por todos os materiais.
// Precisa de comum.gdshaderinc antes.
// CLARO: quanto do sol o material aceita. Pele clara com o valor cheio passa do branco.
#ifndef CLARO
#define CLARO 1.0
#endif
void light() {
	float nl = clamp(dot(NORMAL, LIGHT), 0.0, 1.0);
	float liso = clamp(1.0 - ROUGHNESS, 0.0, 1.0);
	float bril = 0.0;
	if (liso > 0.01) bril = pot(clamp(dot(NORMAL, normalize(LIGHT + VIEW)), 0.0, 1.0), mix(90.0, 5.0, ROUGHNESS)) * liso * sqrt(liso) * 2.4;
	if (LIGHT_IS_DIRECTIONAL) {
		// Sombra nítida junto do personagem, que amacia com a distância.
		float k = smoothstep(5.0, 32.0, longe);
		float l = nl * smoothstep(mix(0.34, 0.0, k), mix(0.66, 1.0, k), ATTENUATION);
		float faixa = 0.55 * smoothstep(0.03, 0.12, l) + 0.45 * smoothstep(0.38, 0.54, l);
		// Hachura diagonal na penumbra, em pixels de tela.
		float h = sin((FRAGCOORD.x + FRAGCOORD.y) * 0.75) * 0.5 + 0.5;
		faixa *= 1.0 - 0.10 * (1.0 - smoothstep(0.30, 0.55, l)) * step(0.55, h);
		DIFFUSE_LIGHT += (faixa * CLARO + bril * l) * LIGHT_COLOR / PI;
	} else {
		// Lampião e brasa: poça de luz macia, que contorna um pouco o que ilumina.
		DIFFUSE_LIGHT += (nl * 0.75 + 0.25 + bril) * ATTENUATION * LIGHT_COLOR / PI;
	}
}
