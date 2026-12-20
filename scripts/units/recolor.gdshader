// Versão simples para retratos e cartões: só troca a cor de roupa (R), cabelo (G) e pele (B).
shader_type canvas_item;
uniform sampler2D mask : filter_nearest;
uniform vec4 cloth : source_color = vec4(1.0);
uniform vec4 hair : source_color = vec4(1.0);
uniform vec4 skin : source_color = vec4(1.0);
uniform float hair_mid = 0.5;
uniform float cloth_on = 0.0;
uniform float hair_on = 0.0;
uniform float skin_on = 0.0;
varying vec4 tint;
vec3 paint(vec3 src, vec3 to, float mid) {
	float l = max(src.r, max(src.g, src.b)) / mid;
	return clamp(to * l + max(0.0, l - 1.25) * 0.35, 0.0, 1.0);
}
void vertex() { tint = COLOR; }
void fragment() {
	vec4 c = texture(TEXTURE, UV);
	vec4 m = texture(mask, UV);
	if (m.r > 0.5) c.rgb = mix(c.rgb, paint(c.rgb, cloth.rgb, 0.72), cloth_on);
	if (m.g > 0.5) c.rgb = mix(c.rgb, paint(c.rgb, hair.rgb, hair_mid), hair_on);
	if (m.b > 0.5) c.rgb = mix(c.rgb, paint(c.rgb, skin.rgb, 0.95), skin_on);
	COLOR = c * tint;
}
