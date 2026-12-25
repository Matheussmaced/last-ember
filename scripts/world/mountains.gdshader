// Montanhas: cada célula de penhasco é um retalho de malha com o relevo de um campo de altura
// contínuo (B-spline sobre as células), detalhe de rocha procedural e luz em faixas com pontilhado.
// Os retalhos vizinhos usam a mesma função, então o maciço fica uma superfície só, sem degraus.
shader_type canvas_item;

uniform sampler2D cells : filter_nearest, repeat_disable; // R: altura base (px), G: bioma (0 grama, 1 neve, 2 areia, 3 rocha)
uniform float map_size = 256.0;
uniform vec2 focus = vec2(-99999.0); // herói: a montanha na frente dele fica vazada
uniform vec3 bio_ramp[30]; // biomas novos (Biomes.INFO.ramp): bioma 5 em diante, 5 tons cada

varying vec2 g;       // posição na grade
varying float hgt;    // altura (px)
varying vec3 nrm;     // normal (x, y da grade, z para cima)
varying vec2 wpos;    // pixel do mundo já elevado
varying flat float kind; // sem interpolar: entre biomas vizinhos (ex.: neve 1 e cânion 10) não surgem tipos do meio
varying float steep;
varying float oy;     // y da célula (para saber se está na frente do herói)

float hash(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }
float vn(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}
vec2 to_grid(vec2 p) { return vec2(p.x / 24.0 + p.y / 12.0, p.y / 12.0 - p.x / 24.0) * 0.5; }

vec4 cell(ivec2 c) {
	if (c.x < 0 || c.y < 0 || c.x >= int(map_size) || c.y >= int(map_size)) return vec4(-30.0, 0.0, 0.0, 0.0);
	return texelFetch(cells, c, 0);
}
float bs(float t, int k) { // pesos da B-spline cúbica uniforme
	if (k == 0) return (1.0 - t) * (1.0 - t) * (1.0 - t) / 6.0;
	if (k == 1) return (3.0 * t * t * t - 6.0 * t * t + 4.0) / 6.0;
	if (k == 2) return (-3.0 * t * t * t + 3.0 * t * t + 3.0 * t + 1.0) / 6.0;
	return t * t * t / 6.0;
}
float base_h(vec2 q) {
	vec2 t = q - 0.5;
	vec2 i0 = floor(t);
	vec2 f = t - i0;
	float s = 0.0;
	for (int y = 0; y < 4; y++)
		for (int x = 0; x < 4; x++)
			s += cell(ivec2(i0) + ivec2(x - 1, y - 1)).r * bs(f.x, x) * bs(f.y, y);
	return s;
}
// distância (em células) até o chão andável mais próximo; vai a zero na borda do maciço
float edge_d(vec2 q) {
	ivec2 c = ivec2(floor(q));
	float d = 1.0;
	for (int y = -1; y <= 1; y++)
		for (int x = -1; x <= 1; x++) {
			ivec2 n = c + ivec2(x, y);
			if (cell(n).r < 0.0) {
				vec2 lo = vec2(n);
				vec2 e = max(max(lo - q, q - (lo + 1.0)), 0.0);
				d = min(d, length(e));
			}
		}
	return d;
}
float relief(vec2 q) {
	float b = base_h(q);
	vec2 wq = vec2(vn(q * 1.3 + 5.0) + vn(q * 3.1) * 0.5, vn(q * 1.3 + 17.0) + vn(q * 3.1 + 9.0) * 0.5) - 0.75;
	float m = smoothstep(0.0, 0.95, edge_d(q + wq * 0.85)) * smoothstep(0.0, 0.22, edge_d(q));
	// cristas: ruído com dobras dá rocha quebrada; mais forte no alto
	float r1 = 1.0 - abs(vn(q * 1.7) * 2.0 - 1.0);
	float r2 = vn(q * 4.3 + 7.0);
	float up = clamp(b / 60.0, 0.0, 1.0);
	float h = b * (0.78 + 0.42 * r1) + (r2 - 0.5) * 10.0 * up;
	// pé do morro irregular: corta uma faixa variável perto da borda
	return h * m - 6.0 - 13.0 * vn(q * 1.6 + 3.0);
}

void vertex() {
	vec2 w0 = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
	g = to_grid(w0);
	float e = 0.06;
	float h0 = relief(g);
	float hx = relief(g + vec2(e, 0.0));
	float hy = relief(g + vec2(0.0, e));
	hgt = h0;
	// fio solto: onde dois maciços quase se tocam sobra uma tira de relevo baixíssimo, que virava uma
	// linha escura fina no ar. Se o chão some dos dois lados (em qualquer eixo), a tira é descartada.
	if (h0 > 0.0 && h0 < 9.0) {
		float s = 0.3;
		bool thin = (relief(g + vec2(s, 0.0)) <= 0.0 && relief(g - vec2(s, 0.0)) <= 0.0)
			|| (relief(g + vec2(0.0, s)) <= 0.0 && relief(g - vec2(0.0, s)) <= 0.0)
			|| (relief(g + vec2(s, s) * 0.7) <= 0.0 && relief(g - vec2(s, s) * 0.7) <= 0.0)
			|| (relief(g + vec2(s, -s) * 0.7) <= 0.0 && relief(g - vec2(s, -s) * 0.7) <= 0.0);
		if (thin) { hgt = -1.0; h0 = 0.0; }
	}
	// uma célula da grade equivale a ~30 px de chão
	nrm = normalize(vec3(-(hx - h0) / (e * 30.0), -(hy - h0) / (e * 30.0), 1.0));
	steep = 1.0 - nrm.z;
	kind = cell(ivec2(floor(g))).g;
	oy = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).y;
	VERTEX.y -= max(h0, 0.0);
	wpos = w0 - vec2(0.0, max(h0, 0.0));
}

const float BAYER[16] = float[16](0.0, 8.0, 2.0, 10.0, 12.0, 4.0, 14.0, 6.0, 3.0, 11.0, 1.0, 9.0, 15.0, 7.0, 13.0, 5.0);

vec3 ramp(int m, int i) {
	// 0 rocha cinza, 1 terra/rocha marrom, 2 grama, 3 neve, 4 rocha fria, 5 arenito, 6 basalto
	if (m >= 10) return bio_ramp[(m - 10) * 5 + i];
	if (m == 0) { vec3 p[5] = vec3[5](vec3(0.19, 0.17, 0.19), vec3(0.30, 0.28, 0.29), vec3(0.43, 0.41, 0.39), vec3(0.56, 0.54, 0.51), vec3(0.69, 0.67, 0.62)); return p[i]; }
	if (m == 1) { vec3 p[5] = vec3[5](vec3(0.22, 0.15, 0.11), vec3(0.33, 0.23, 0.16), vec3(0.45, 0.32, 0.20), vec3(0.56, 0.41, 0.25), vec3(0.66, 0.51, 0.32)); return p[i]; }
	if (m == 2) { vec3 p[5] = vec3[5](vec3(0.15, 0.25, 0.12), vec3(0.22, 0.35, 0.15), vec3(0.30, 0.46, 0.18), vec3(0.40, 0.57, 0.22), vec3(0.52, 0.67, 0.29)); return p[i]; }
	if (m == 3) { vec3 p[5] = vec3[5](vec3(0.50, 0.56, 0.68), vec3(0.65, 0.71, 0.81), vec3(0.79, 0.84, 0.90), vec3(0.89, 0.92, 0.96), vec3(0.97, 0.98, 1.0)); return p[i]; }
	if (m == 4) { vec3 p[5] = vec3[5](vec3(0.20, 0.22, 0.30), vec3(0.30, 0.33, 0.42), vec3(0.42, 0.45, 0.55), vec3(0.54, 0.58, 0.67), vec3(0.66, 0.70, 0.78)); return p[i]; }
	if (m == 6) { vec3 p[5] = vec3[5](vec3(0.12, 0.10, 0.11), vec3(0.20, 0.17, 0.18), vec3(0.29, 0.25, 0.25), vec3(0.38, 0.33, 0.32), vec3(0.48, 0.42, 0.39)); return p[i]; }
	vec3 p[5] = vec3[5](vec3(0.38, 0.23, 0.14), vec3(0.52, 0.33, 0.20), vec3(0.68, 0.46, 0.27), vec3(0.76, 0.58, 0.36), vec3(0.85, 0.72, 0.49)); return p[i];
}

void fragment() {
	if (hgt <= 0.0) discard;
	vec2 px = floor(wpos);
	if (oy > focus.y + 16.0 && length((wpos - focus) * vec2(1.0, 0.8)) < 28.0 && mod(px.x + px.y, 2.0) < 1.0) discard;
	vec3 n = normalize(nrm);
	vec3 L = normalize(vec3(-0.55, 0.3, 0.78));
	float lit = dot(n, L) * 0.5 + 0.5;
	// textura de rocha: placas e rachaduras no pixel do mundo
	float plate = vn(px * vec2(0.22, 0.4) + floor(hgt / 7.0) * 3.1);
	float crack = vn(px * vec2(0.5, 0.9));
	float grain = hash(px);
	int k = int(kind + 0.5);
	int m = 0;
	float tex = (plate - 0.5) * 0.4;
	float snow_n = vn(px * 0.12 + 11.0);
	if (k == 1) { // neve: rocha fria com neve onde assenta
		m = 4;
		if ((n.z > 0.80 - snow_n * 0.25 && hgt > 8.0) || hgt > 62.0 + snow_n * 18.0) m = 3;
	} else if (k == 0) { // grama: encosta verde onde é suave, terra e rocha onde é íngreme
		m = 1;
		if (n.z > 0.6 - snow_n * 0.2 && hgt < 78.0 + snow_n * 20.0) m = 2;
		if (hgt > 88.0 + snow_n * 14.0 && n.z > 0.7) m = 0;
	} else if (k == 2) { // areia: arenito em camadas
		m = 5;
		float band = fract((hgt + vn(px * 0.08) * 4.0) / 9.0);
		tex += band < 0.18 ? -0.28 : 0.0;
	} else if (k == 4) { // cinzas: basalto escuro com veios de brasa
		m = 6;
	} else if (k >= 5) { // biomas novos: rampa própria; tundra com neve no alto, cânion em estratos
		m = 5 + k;
		if (k == 9 && ((n.z > 0.80 - snow_n * 0.25 && hgt > 8.0) || hgt > 62.0 + snow_n * 18.0)) m = 3;
		if (k == 10) tex += fract((hgt + vn(px * 0.08) * 4.0) / 9.0) < 0.18 ? -0.28 : 0.0;
	} else { // rocha: picos altos com neve fina
		m = 0;
		if (hgt > 92.0 + snow_n * 16.0 && n.z > 0.62) m = 3;
	}
	// ravinas verticais nas faces íngremes
	float gully = vn(px * vec2(0.16, 0.03) + vec2(0.0, floor(px.x / 9.0)));
	if (m != 3 && m != 2) tex += (gully - 0.5) * 1.1 * smoothstep(0.25, 0.7, 1.0 - n.z);
	if (m == 3) tex *= 0.3;
	if (m == 2) tex = (grain - 0.5) * 0.25;
	float shade = lit * 4.4 + tex - 0.45;
	if (crack < 0.16 && m != 3 && m != 2) shade -= 1.3;
	// sombra de contato no pé e oclusão nas dobras baixas
	if (hgt < 3.0) shade = 0.0;
	else if (hgt < 9.0) shade -= 0.7;
	int ix = int(mod(px.x, 4.0));
	int iy = int(mod(px.y, 4.0));
	float d = (BAYER[iy * 4 + ix] / 16.0 - 0.5) * 0.7;
	int lvl = int(clamp(floor(shade + d * 0.9 + 0.5), 0.0, 4.0));
	vec3 col = ramp(m, lvl);
	// tufos e flores nas encostas verdes
	if (m == 2) {
		float t = hash(floor(px / vec2(2.0, 1.0)) + 31.0);
		if (t > 0.985) col = vec3(0.86, 0.80, 0.42);
		else if (t > 0.97) col = ramp(2, max(lvl - 1, 0));
	}
	// veios de brasa que pulsam devagar no basalto
	if (m == 6) {
		float vein = vn(px * vec2(0.09, 0.2) + 40.0);
		float pulse = 0.65 + 0.35 * sin(TIME * 1.3 + vn(px * 0.05) * 6.0);
		if (abs(vein - 0.5) < 0.014 && vn(px * 0.03 + 3.0) > 0.45 && hgt > 10.0) col = mix(vec3(0.95, 0.42, 0.12), vec3(1.0, 0.75, 0.3), step(0.85, pulse)) * pulse + col * (1.0 - pulse) * 0.3;
	}
	COLOR = vec4(col, 1.0);
}
