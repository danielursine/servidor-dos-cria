// Luz da gravura: duas faixas e hachura fina só na penumbra. Usada por todos os materiais.
void light() {
	float l = clamp(dot(NORMAL, LIGHT), 0.0, 1.0) * ATTENUATION;
	float faixa = 0.55 * smoothstep(0.04, 0.10, l) + 0.45 * smoothstep(0.42, 0.52, l);
	// Hachura diagonal na penumbra, em pixels de tela.
	float h = sin((FRAGCOORD.x + FRAGCOORD.y) * 0.75) * 0.5 + 0.5;
	float penumbra = 1.0 - smoothstep(0.30, 0.55, l);
	faixa *= 1.0 - 0.10 * penumbra * step(0.55, h);
	DIFFUSE_LIGHT += faixa * LIGHT_COLOR / PI;
}
