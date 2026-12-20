// Névoa clara sobre o que ainda não foi explorado (sem preto).
shader_type canvas_item;
render_mode unshaded;
uniform sampler2D fog_tex : filter_linear, repeat_disable;
uniform float map_size = 256.0;
uniform vec3 tint = vec3(0.80, 0.88, 0.92);
varying vec2 wpos;
float h(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }
float vn(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h(i), h(i + vec2(1, 0)), f.x), mix(h(i + vec2(0, 1)), h(i + vec2(1, 1)), f.x), f.y);
}
void vertex() { wpos = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy; }
void fragment() {
	vec2 p = floor(wpos / 2.0) * 2.0;
	vec2 g = vec2(p.x / 24.0 + p.y / 12.0, p.y / 12.0 - p.x / 24.0) * 0.5;
	vec2 drift = vec2(TIME * 4.0, TIME * 1.5);
	float n = vn((p + drift) / 60.0) * 0.6 + vn((p + drift * 1.7) / 24.0) * 0.4;
	float seen = texture(fog_tex, g / map_size).r;
	float a = smoothstep(0.15, 0.85, 1.0 - seen + (n - 0.5) * 0.45);
	a = floor(a * 6.0 + 0.5) / 6.0;
	COLOR = vec4(tint * (0.9 + 0.12 * floor(n * 5.0) / 5.0), a * 0.93);
}
