// Terreno inteiro em um único quadro: bordas orgânicas entre biomas, margens de rio e água animada.
shader_type canvas_item;
uniform sampler2D map_tex : filter_nearest, repeat_disable;
uniform sampler2D atlas : filter_nearest, repeat_disable;
uniform float kinds = 11.0;
uniform float map_size = 256.0;
uniform vec2 origin = vec2(0.0); // usado só no fundo do menu
// biomas novos (Biomes): tipos 11+ vêm de um atlas próprio; bio_tex = bioma da região em cada célula
uniform sampler2D atlas2 : filter_nearest, repeat_disable;
uniform float kinds2 = 6.0;
uniform sampler2D bio_tex : filter_nearest, repeat_disable;
uniform vec3 water_tint[6];
varying vec2 wpos;

float h(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }
float vn(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h(i), h(i + vec2(1, 0)), f.x), mix(h(i + vec2(0, 1)), h(i + vec2(1, 1)), f.x), f.y);
}
vec2 grid(vec2 p) { return vec2(p.x / 24.0 + p.y / 12.0, p.y / 12.0 - p.x / 24.0) * 0.5; }
float kind_at(vec2 p) {
	vec2 q = floor(p / 2.0);
	vec2 off = vec2(vn(q * 0.16), vn(q * 0.16 + 40.0)) - 0.5;
	off = off * 1.25 + (vec2(h(q), h(q + 9.0)) - 0.5) * 0.12;
	vec2 g = grid(p) + off * 0.85;
	return floor(texture(map_tex, (floor(g) + 0.5) / map_size).r * 255.0 + 0.5);
}
// sem o desvio orgânico: basta para medir a distância até a margem (anéis de profundidade da água)
float kind_fast(vec2 p) { return floor(texture(map_tex, (floor(grid(p)) + 0.5) / map_size).r * 255.0 + 0.5); }
bool is_water(float x) { return x == 3.0 || x == 9.0; }
// chão macio (vegetação/neve) que avança em pontilhado sobre o chão duro vizinho
bool is_cover(float x) { return x == 0.0 || x == 1.0 || x == 5.0 || x == 7.0 || (x >= 11.0 && x <= 15.0); }

uniform vec3 light_tint = vec3(1.0); // cor atual do CanvasModulate: o que brilha (lava, reflexo) divide por ela
uniform float night = 0.0;           // 0 dia, 1 noite fechada

const float BAYER4[16] = float[16](0.0, 8.0, 2.0, 10.0, 12.0, 4.0, 14.0, 6.0, 3.0, 11.0, 1.0, 9.0, 15.0, 7.0, 13.0, 5.0);
float bayer(vec2 p) { ivec2 i = ivec2(mod(p, 4.0)); return BAYER4[i.y * 4 + i.x] / 16.0; }

// Quebra de repetição: o chão é cortado em retalhos irregulares (~84x60 px) e cada retalho lê a
// textura com outro deslocamento; na costura os pixels se alternam em pontilhado, sem borrão.
vec2 patch_uv(vec2 p) {
	vec2 w = vec2(vn(p / 37.0), vn(p / 37.0 + 19.0)) * 46.0;
	vec2 cc = floor((p + w + (bayer(p) - 0.5) * 14.0) / vec2(84.0, 60.0));
	return p + floor(vec2(h(cc), h(cc + 7.3)) * 128.0);
}
vec3 atlas_px(float k, vec2 uv) {
	uv = mod(floor(uv), 128.0);
	if (k >= kinds) return texture(atlas2, (uv + 0.5 + vec2((k - kinds) * 128.0, 0.0)) / vec2(kinds2 * 128.0, 128.0)).rgb;
	return texture(atlas, (uv + 0.5 + vec2(k * 128.0, 0.0)) / vec2(kinds * 128.0, 128.0)).rgb;
}
// Cor de um tipo de chão com variação de tom em manchas grandes (seco/úmido, sombra fria na neve...)
// e detalhes miúdos de cada bioma. Tudo em degraus com pontilhado para manter o pixel art.
vec3 ground_px(float k, vec2 p) {
	vec2 uv = (k == 8.0 || k == 9.0) ? grid(p) * vec2(34.0, 34.0) : patch_uv(p);
	vec3 c = atlas_px(k, uv);
	float m1 = vn(p / 110.0) * 0.65 + vn(p / 41.0) * 0.35;
	float lv = clamp(floor(m1 * 5.0 + bayer(p) * 0.9 - 0.45) / 4.0, 0.0, 1.0);
	if (k == 0.0 || k == 1.0) {
		c *= mix(vec3(0.88, 0.98, 0.9), vec3(1.09, 1.05, 0.8), lv);
		// trevos escuros e pontinhos de flor nos trechos úmidos
		float f = h(floor(p / vec2(2.0, 1.0)) + 3.0);
		if (lv < 0.3 && f > 0.993) c = vec3(0.93, 0.9, 0.62);
		else if (vn(p / 7.0 + 11.0) > 0.8) c *= vec3(0.86, 0.93, 0.84);
	} else if (k == 6.0) {
		c *= mix(vec3(0.95, 0.92, 0.9), vec3(1.05, 1.03, 0.97), lv);
		// ondulações de duna (diagonais, entortadas pelo vento) só em alguns campos
		float r = fract((p.x * 0.5 + p.y + vn(p / 23.0) * 18.0) / 7.0);
		if (vn(p / 70.0 + 4.0) > 0.48) c *= r < 0.15 ? 0.92 : (r < 0.27 ? 1.05 : 1.0);
	} else if (k == 7.0) {
		c *= mix(vec3(0.86, 0.91, 1.04), vec3(1.03, 1.03, 1.0), lv);
		if (h(p + floor(TIME * 1.5) * 1.7) > 0.9975) c = vec3(1.0); // cristais que piscam
	} else if (k == 2.0) {
		c *= mix(vec3(0.9, 0.91, 0.96), vec3(1.06, 1.02, 0.94), lv);
		float l = vn(p / 9.0 + 3.0);
		if (l > 0.8) c = mix(c, vec3(0.55, 0.6, 0.36), 0.35); // líquen
		else if (l < 0.12) c *= 0.86;
	} else if (k == 5.0) {
		c *= mix(vec3(0.88, 0.95, 0.86), vec3(1.04, 1.02, 0.88), lv);
		// poças de água parada (só visual) com borda de lama e reflexo do céu
		float pud = vn(p / vec2(30.0, 20.0) + 5.0) * 0.75 + vn(p / 6.0) * 0.25;
		if (pud > 0.74) {
			c = mix(vec3(0.17, 0.27, 0.25), vec3(0.24, 0.36, 0.34), step(0.5, vn(vec2(p.x / 6.0 + TIME * 0.4, p.y / 2.0))));
			vec2 q = p - vec2(0.0, 2.0);
			if (vn(q / vec2(30.0, 20.0) + 5.0) * 0.75 + vn(q / 6.0) * 0.25 <= 0.74) c = vec3(0.42, 0.55, 0.5);
			if (h(floor(p / vec2(2.0, 1.0)) + floor(TIME * 2.0)) > 0.996) c = mix(vec3(0.7, 0.8, 0.75), vec3(0.7, 0.8, 0.9) / max(light_tint, vec3(0.3)) * 0.6, night);
		} else if (pud > 0.7) c = mix(c, vec3(0.3, 0.27, 0.17), 0.6);
	} else if (k == 4.0) {
		c *= mix(vec3(0.94, 0.93, 0.95), vec3(1.05, 1.02, 0.96), lv);
		if (h(floor(p / 2.0) + 21.0) > 0.985) c *= 0.75; // pedrinhas
	} else if (k == 10.0) {
		c *= 0.94 + 0.12 * lv;
	} else c *= 0.94 + 0.12 * lv;
	return c;
}

void vertex() { wpos = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy - origin; }
void fragment() {
	vec2 p = floor(wpos);
	float k = kind_at(p);
	vec3 c;
	if (k == 3.0) {
		vec2 uv = p + vec2(floor(TIME * 3.0), floor(sin(TIME * 0.8 + p.y * 0.08) * 2.0));
		c = atlas_px(3.0, uv + floor(vec2(h(floor(p / 160.0)), 0.0) * 128.0));
		float big = vn(p / 90.0) * 0.6 + vn(p / 34.0) * 0.4;
		c *= 0.93 + 0.14 * floor(big * 6.0) / 6.0;
	} else c = ground_px(k, p);
	if (k == 3.0) {
		float up = kind_at(p - vec2(0.0, 9.0));
		float up2 = kind_at(p - vec2(0.0, 13.0));
		if (up != 3.0 && up != 9.0) { // barranco
			float s = vn(p * vec2(0.35, 0.8));
			c = mix(vec3(0.45, 0.31, 0.2), vec3(0.3, 0.2, 0.15), step(0.5, s));
			if (up == 7.0) c = mix(vec3(0.6, 0.65, 0.75), vec3(0.45, 0.5, 0.62), step(0.5, s));
			if (up == 2.0 || up == 10.0) c = mix(vec3(0.42, 0.39, 0.37), vec3(0.3, 0.28, 0.28), step(0.5, s));
			if (up == 15.0) c = mix(vec3(0.6, 0.72, 0.85), vec3(0.42, 0.55, 0.7), step(0.5, s)); // tundra
			if (up == 16.0) c = mix(vec3(0.55, 0.27, 0.17), vec3(0.4, 0.19, 0.12), step(0.5, s)); // cânion
		} else if (up2 != 3.0 && up2 != 9.0) c = mix(c, vec3(0.72, 0.88, 0.98), 0.55 + 0.2 * sin(TIME * 2.0 + p.x * 0.2));
		else {
			// profundidade em anéis: rasa (verde-água) na margem, azul-escura longe dela
			bool near = !is_water(kind_at(p + vec2(0.0, 4.0))) || !is_water(kind_at(p + vec2(7.0, 0.0))) || !is_water(kind_at(p - vec2(7.0, 0.0)));
			float depth = 0.0;
			if (!near) {
				depth = 3.0;
				for (int i = 0; i < 8; i++) {
					vec2 d = vec2(cos(float(i) * 0.785), sin(float(i) * 0.785)) * vec2(2.0, 1.0);
					if (!is_water(kind_fast(p + d * 16.0))) depth = 1.0;
					else if (depth > 2.0 && !is_water(kind_fast(p + d * 34.0))) depth = 2.0;
				}
			}
			vec3 tone = depth < 0.5 ? vec3(1.08, 1.16, 1.06) : (depth < 1.5 ? vec3(1.0) : (depth < 2.5 ? vec3(0.86, 0.9, 0.96) : vec3(0.72, 0.8, 0.92)));
			c *= tone;
			// cor da água conforme o bioma da região (verde no brejo de cogumelos, clara na tundra...)
			float rb = floor(texture(bio_tex, (floor(grid(p)) + 0.5) / map_size).r * 255.0 + 0.5);
			if (rb >= 11.0 && rb <= 16.0) c *= water_tint[int(rb) - 11];
			// espuma que vai e volta na beira
			if (near) {
				float f = vn(vec2(p.x / 5.0 + TIME * 0.7, p.y / 3.0 - TIME * 0.3));
				bool edge = !is_water(kind_at(p + vec2(0.0, 2.0))) || !is_water(kind_at(p + vec2(4.0, 0.0))) || !is_water(kind_at(p - vec2(4.0, 0.0)));
				if (edge && sin(TIME * 2.2 + p.x * 0.13 + p.y * 0.21) > -0.4) c = vec3(0.86, 0.95, 0.98);
				else if (f > 0.58) c = mix(c, vec3(0.88, 0.96, 1.0), 0.7);
			}
			// riscos de luz correm pela superfície
			float u = vn(vec2(p.x / 15.0 - TIME * 0.5, p.y / 5.0)) * 3.0 + vn(p / 40.0) * 2.0;
			if (fract(u - TIME * 0.22) < 0.045) c = mix(c, vec3(0.82, 0.94, 1.0), 0.5 - 0.15 * night);
			// brilhos curtos (sol de dia, lua à noite: não escurecem com o resto)
			if (depth > 0.5 && h(floor(p / vec2(2.0, 1.0)) + floor(TIME * 3.0) * 3.1) > mix(0.995, 0.9988, night))
				c = mix(vec3(0.95, 1.0, 1.0), vec3(0.8, 0.88, 1.0) / max(light_tint, vec3(0.3)) * 0.75, night);
			if (!is_water(kind_at(p + vec2(0.0, 3.0)))) c *= 0.8;
		}
	} else {
		// cinzas: os veios de lava respiram devagar, cada trecho no seu tempo; à noite brilham por conta própria
		if (k == 10.0 && c.r > 0.5 && c.g < 0.8 && c.b < 0.32) {
			c *= 0.82 + 0.26 * (0.5 + 0.5 * sin(TIME * 1.6 + vn(p / 26.0) * 9.0));
			c = mix(c, c / max(light_tint, vec3(0.25)) * 0.9, night);
		}
		float dn = kind_at(p + vec2(0.0, 2.0));
		float ku = kind_at(p - vec2(0.0, 3.0));
		float kl = kind_at(p - vec2(5.0, 0.0));
		float kr = kind_at(p + vec2(5.0, 0.0));
		// transição: o vizinho entra em pontilhado irregular numa faixa de 3-5 px (nada de linha reta)
		float nk = -1.0;
		if (ku != k && !is_water(ku)) nk = ku;
		else if (kl != k && !is_water(kl)) nk = kl;
		else if (kr != k && !is_water(kr)) nk = kr;
		else if (dn != k && !is_water(dn)) nk = dn;
		if (nk >= 0.0 && k != 9.0 && nk != 9.0 && nk != 8.0) {
			float pr = is_cover(nk) && !is_cover(k) ? 0.5 : 0.3;
			if (h(floor(p / vec2(2.0, 1.0)) + 5.0) < pr) c = ground_px(nk, p);
		}
		// beira gasta: sombra da grama sobre a estrada logo abaixo dela, lábio claro da grama por cima
		if (is_cover(ku) && !is_cover(k) && k != 9.0) c *= 0.86;
		if (is_cover(k) && !is_cover(dn) && !is_water(dn) && dn != 9.0) c *= 1.08;
		// areia/chão molhado perto da água
		bool wet = is_water(kl) || is_water(kr) || is_water(ku) || is_water(dn);
		// grama na beira d'água vira uma prainha de areia em pontilhado antes da margem
		if (wet && (k == 0.0 || k == 1.0) && h(floor(p / vec2(2.0, 1.0)) + 13.0) < 0.6) c = ground_px(6.0, p);
		if (wet || is_water(kind_at(p + vec2(0.0, 6.0)))) c *= vec3(0.88, 0.87, 0.86);
		if (dn == 3.0) c *= 1.18;
		else if (dn != k && (k == 8.0 || dn == 8.0)) c *= 0.8;
	}
	COLOR = vec4(c, 1.0);
}
