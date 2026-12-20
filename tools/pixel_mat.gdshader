shader_type spatial;
render_mode specular_disabled, cull_back;
uniform vec4 col : source_color = vec4(1.0);
uniform vec4 col2 : source_color = vec4(0.0, 0.0, 0.0, 1.0);
uniform int pat = 0;
uniform float seed = 0.0;
varying vec3 wp;
varying vec3 wn;

float h2(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7)) + seed) * 43758.5453); }
float pn(vec2 p, float per) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	float a = h2(mod(i, per)); float b = h2(mod(i + vec2(1, 0), per));
	float c = h2(mod(i + vec2(0, 1), per)); float d = h2(mod(i + vec2(1, 1), per));
	return mix(mix(a, b, f.x), mix(c, d, f.x), f.y);
}
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; wn = normalize(mat3(MODEL_MATRIX) * NORMAL); }
void fragment() {
	vec3 n = abs(wn);
	vec2 uv = n.y > 0.75 ? wp.xz : (n.x > n.z ? wp.zy : wp.xy);
	vec3 c = col.rgb;
	if (pat == 1) { // pedra em fiadas
		float row = floor(uv.y / 0.19); float off = mod(row, 2.0) * 0.16 + h2(vec2(row, 3.0)) * 0.1;
		float cx = floor((uv.x + off) / 0.34);
		vec2 f = vec2(fract((uv.x + off) / 0.34) * 0.34, fract(uv.y / 0.19) * 0.19);
		c *= 0.82 + 0.36 * h2(vec2(cx, row));
		if (f.x < 0.034 || f.y < 0.034) c = col2.rgb;
		else if (f.y > 0.15) c *= 1.18;
	} else if (pat == 2) { // telhas
		float sl = wp.y / 0.2; float row = floor(sl);
		float u = (n.x > n.z ? wp.z : wp.x) + mod(row, 2.0) * 0.11; float k = floor(u / 0.22);
		vec2 f = vec2(fract(u / 0.22), fract(sl));
		c *= 0.84 + 0.34 * h2(vec2(k, row));
		if (f.y < 0.2) c = mix(c, col2.rgb, 0.75);
		else if (f.x < 0.15) c = mix(c, col2.rgb, 0.45);
		else if (f.y > 0.75) c *= 1.15;
	} else if (pat == 3) { // tábuas verticais
		float k = floor(uv.x / 0.15); c *= 0.8 + 0.38 * h2(vec2(k, 1.0));
		if (fract(uv.x / 0.15) < 0.2) c = mix(c, col2.rgb, 0.8);
		c *= 0.94 + 0.12 * h2(vec2(k, floor(uv.y / 0.1)));
	} else if (pat == 4) { // reboco
		c *= 0.93 + 0.14 * h2(floor(uv / 0.07)); if (uv.y < 0.16) c *= 0.86;
	} else if (pat == 5) { // folhagem
		float v = h2(floor(uv / 0.06)); float w = pn(uv * 5.0, 999.0);
		c *= 0.72 + 0.4 * w + 0.22 * step(0.72, v) - 0.16 * step(v, 0.2);
	} else if (pat == 6) { // palha
		float k = h2(vec2(floor((n.x > n.z ? wp.z : wp.x) / 0.05), floor(wp.y / 0.16)));
		c *= 0.76 + 0.4 * k; if (fract(wp.y / 0.32) < 0.14) c *= 0.75;
	} else if (pat == 7) { // rocha facetada
		float w = pn(uv * 4.0, 999.0); c *= 0.86 + 0.3 * w; if (h2(floor(uv / 0.05)) > 0.88) c *= 1.14;
	} else if (pat == 8) { // toras horizontais
		float row = floor(uv.y / 0.17); c *= 0.84 + 0.26 * h2(vec2(row, 2.0)) ; float f = fract(uv.y / 0.17);
		if (f < 0.24) c = mix(c, col2.rgb, 0.8); else if (f > 0.7) c *= 1.18;
	} else if (pat == 9) { // barranco (periódico por célula)
		float w = pn(uv * vec2(6.0, 5.0), 6.0); float s = step(0.5, fract(uv.y * 2.4 + w * 0.7));
		c = mix(c, col2.rgb, s * 0.55); c *= 0.82 + 0.36 * pn(uv * vec2(10.0, 8.0) + 7.0, 10.0);
	} else if (pat == 10) { // topo de terreno (periódico)
		c *= 0.88 + 0.24 * pn(wp.xz * 8.0, 8.0); float v = h2(mod(floor(wp.xz * 20.0), 20.0)); if (v > 0.9) c *= 1.2; if (v < 0.08) c *= 0.82;
	}
	ALBEDO = c;
}
void light() {
	float d = clamp(dot(NORMAL, LIGHT), 0.0, 1.0) * ATTENUATION;
	d = floor(d * 7.0 + 0.5) / 7.0;
	DIFFUSE_LIGHT += d * LIGHT_COLOR;
}
