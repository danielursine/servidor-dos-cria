shader_type canvas_item;
// Todas as argolas do alvo num quadrado só. Antes cada argola criava e apagava malha no vídeo a cada quadro.
uniform float lado = 400.0;
uniform int quantos = 0;
uniform vec4 aros[10];                    // raio, meia largura, 1 = disco cheio
uniform vec4 cores[10];

void fragment() {
	vec2 p = (UV - 0.5) * lado;
	float d = length(p);
	vec4 c = vec4(0.0);
	for (int i = 0; i < quantos; i++) {
		float fora = aros[i].z > 0.5 ? d - aros[i].x : abs(d - aros[i].x) - aros[i].y;
		float a = cores[i].a * clamp(0.5 - fora, 0.0, 1.0);
		float t = a + c.a * (1.0 - a);
		c = vec4(t > 0.001 ? (cores[i].rgb * a + c.rgb * c.a * (1.0 - a)) / t : vec3(0.0), t);
	}
	COLOR = c;
}
