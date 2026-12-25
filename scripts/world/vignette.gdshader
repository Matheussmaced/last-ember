// Acabamento da tela: vinheta suave nos cantos (mais forte à noite) e um véu de névoa clara
// que sobe no alto da tela de dia, dando sensação de distância. Fica acima do mundo e abaixo da interface.
shader_type canvas_item;
render_mode unshaded;
uniform vec4 view_rect = vec4(0.0, 0.0, 1280.0, 720.0); // posição e tamanho da vista no mundo
uniform float strength = 0.25;  // escurecimento máximo nos cantos
uniform vec3 haze = vec3(0.85, 0.9, 0.95);
uniform float haze_amount = 0.0; // névoa de distância no topo (0 = nenhuma)
varying vec2 wpos;
void vertex() { wpos = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy; }
void fragment() {
	vec2 uv = (wpos - view_rect.xy) / view_rect.zw;
	vec2 d = (uv - 0.5) * vec2(1.0, 0.82);
	float v = smoothstep(0.32, 0.78, length(d));
	float top = (1.0 - smoothstep(0.0, 0.3, uv.y)) * haze_amount;
	vec3 col = mix(vec3(0.02, 0.02, 0.06), haze, top / max(top + v * strength, 0.001));
	COLOR = vec4(col, clamp(v * strength + top, 0.0, 0.6));
}
