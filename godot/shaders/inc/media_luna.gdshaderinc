// media luna del área (22 nov): arco con centro en el punto penal (6.5 m de la línea de gol), radio 5 m,
// solo la parte que sale del área grande (borde a 9.1 m de la línea de gol). Mismo grosor que las líneas (0.25 m).
float media_luna(vec2 p) {
	float m = 0.0;
	for (int i = 0; i < 2; i++) {
		float e = i == 0 ? -1.0 : 1.0;
		vec2 c = vec2(e * (32.0 - 6.5), 0.0);
		float d = abs(length(p - c) - 5.0);
		float fuera = e < 0.0 ? step(-32.0 + 9.1 + 0.12, p.x) : step(p.x, 32.0 - 9.1 - 0.12);
		m = max(m, (1.0 - smoothstep(0.1, 0.16, d)) * fuera);
	}
	return m;
}
