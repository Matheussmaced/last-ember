// Terreno inteiro em um único quadro: bordas orgânicas entre biomas, margens de rio e água animada.
shader_type canvas_item;
uniform sampler2D map_tex : filter_nearest, repeat_disable;
uniform sampler2D atlas : filter_nearest, repeat_disable;
uniform float kinds = 11.0;
uniform float map_size = 256.0;
uniform vec2 origin = vec2(0.0); // usado só no fundo do menu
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
void vertex() { wpos = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy - origin; }
void fragment() {
	vec2 p = floor(wpos);
	float k = kind_at(p);
	vec2 uv = p;
	if (k == 8.0 || k == 9.0) uv = grid(p) * vec2(34.0, 34.0);
	if (k == 3.0) uv = p + vec2(floor(TIME * 3.0), floor(sin(TIME * 0.8 + p.y * 0.08) * 2.0));
	uv = mod(floor(uv), 128.0);
	vec3 c = texture(atlas, (uv + 0.5 + vec2(k * 128.0, 0.0)) / vec2(kinds * 128.0, 128.0)).rgb;
	float big = vn(p / 90.0) * 0.6 + vn(p / 34.0) * 0.4;
	c *= 0.9 + 0.2 * floor(big * 6.0) / 6.0;
	if (k == 3.0) {
		float up = kind_at(p - vec2(0.0, 9.0));
		float up2 = kind_at(p - vec2(0.0, 13.0));
		if (up != 3.0 && up != 9.0) { // barranco
			float s = vn(p * vec2(0.35, 0.8));
			c = mix(vec3(0.45, 0.31, 0.2), vec3(0.3, 0.2, 0.15), step(0.5, s));
			if (up == 7.0) c = mix(vec3(0.6, 0.65, 0.75), vec3(0.45, 0.5, 0.62), step(0.5, s));
			if (up == 2.0 || up == 10.0) c = mix(vec3(0.42, 0.39, 0.37), vec3(0.3, 0.28, 0.28), step(0.5, s));
		} else if (up2 != 3.0 && up2 != 9.0) c = mix(c, vec3(0.72, 0.88, 0.98), 0.55 + 0.2 * sin(TIME * 2.0 + p.x * 0.2));
		else {
			// longe da margem a água fica mais funda; riscos de luz correm pela superfície
			bool deep = kind_at(p + vec2(0.0, 24.0)) == 3.0 && kind_at(p - vec2(0.0, 28.0)) == 3.0 && kind_at(p + vec2(34.0, 0.0)) == 3.0 && kind_at(p - vec2(34.0, 0.0)) == 3.0;
			if (deep) c *= vec3(0.8, 0.86, 0.92);
			float u = vn(vec2(p.x / 15.0 - TIME * 0.5, p.y / 5.0)) * 3.0 + vn(p / 40.0) * 2.0;
			if (fract(u - TIME * 0.22) < 0.045) c = mix(c, vec3(0.82, 0.94, 1.0), 0.5);
			if (kind_at(p + vec2(0.0, 3.0)) != 3.0) c *= 0.8;
		}
	} else {
		// cinzas: os veios de lava respiram devagar, cada trecho no seu tempo
		if (k == 10.0 && c.r > 0.55 && c.g < 0.8 && c.b < 0.32) c *= 0.82 + 0.26 * (0.5 + 0.5 * sin(TIME * 1.6 + vn(p / 26.0) * 9.0));
		float dn = kind_at(p + vec2(0.0, 2.0));
		if (dn == 3.0) c *= 1.18;
		else if (dn != k && (k == 4.0 || dn == 4.0 || k == 8.0 || dn == 8.0)) c *= 0.8;
	}
	COLOR = vec4(c, 1.0);
}
