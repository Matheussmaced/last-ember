// Corpo articulado sobre um único desenho: pernas que alternam, tronco que inclina, cabeça que acompanha o olhar.
// Tudo anda em pixels inteiros. Também troca a cor de roupa (R), cabelo (G) e pele (B) pela máscara.
shader_type canvas_item;
uniform sampler2D mask : filter_nearest;
uniform vec4 cloth : source_color = vec4(1.0);
uniform vec4 hair : source_color = vec4(1.0);
uniform vec4 skin : source_color = vec4(1.0);
uniform float hair_mid = 0.5;
uniform float cloth_on = 0.0;
uniform float hair_on = 0.0;
uniform float skin_on = 0.0;
uniform vec2 cell = vec2(60.0, 48.0);
uniform float column = 0.0;
uniform vec4 rig = vec4(30.0, 22.0, 37.0, 46.0); // centro x, pescoço, quadril, pé
uniform float robe = 0.0;
uniform float phase = 0.0;
uniform float gait = 0.0;   // 0 parado, 1 andando
uniform float stride = 3.0;
uniform float lean = 0.0;   // pixels no topo da cabeça
uniform float bob = 0.0;
uniform float crouch = 0.0;
uniform vec2 look = vec2(0.0);
uniform float cape = 0.0; // roupa abaixo do quadril acompanha o tronco, não as pernas
uniform float travel = 1.0; // abertura do passo; negativo = desenho espelhado
uniform vec3 arm = vec3(999.0, 0.0, 0.0); // braço estendido: x mínimo, y mínimo, y máximo
uniform vec2 pivot = vec2(0.0);
uniform float swing = 0.0;
uniform float seat = 0.0; // montado: nada abaixo desta linha do desenho
varying vec4 tint;
vec3 paint(vec3 src, vec3 to, float mid) {
	float l = max(src.r, max(src.g, src.b)) / mid;
	return clamp(to * l + max(0.0, l - 1.25) * 0.35, 0.0, 1.0);
}
bool inside(vec2 p) { return p.x >= 0.0 && p.y >= 0.0 && p.x < cell.x && p.y < cell.y; }
vec4 dye(vec4 c, vec4 m) {
	if (m.r > 0.5) c.rgb = mix(c.rgb, paint(c.rgb, cloth.rgb, 0.72), cloth_on);
	if (m.g > 0.5) c.rgb = mix(c.rgb, paint(c.rgb, hair.rgb, hair_mid), hair_on);
	if (m.b > 0.5) c.rgb = mix(c.rgb, paint(c.rgb, skin.rgb, 0.95), skin_on);
	return c;
}
void vertex() { tint = COLOR; }
void fragment() {
	vec2 size = 1.0 / TEXTURE_PIXEL_SIZE;
	vec2 p = floor(UV * size) - vec2(column * cell.x, 0.0);
	float neck = rig.y; float hip = rig.z; float foot = rig.w;
	float down = floor(crouch + 0.5) - floor(bob + 0.5);
	// tronco e cabeça
	vec4 c = vec4(0.0);
	vec2 from = vec2(0.0); // ponto do desenho usado neste pixel
	float shade = 1.0;
	float sy = p.y - down;
	if (sy <= foot && (sy <= hip || (cape > 0.5 && seat < 0.5))) {
		float sx = p.x - floor(lean * max(0.0, hip - sy) / max(1.0, hip) * 1.25 + 0.5);
		if (sy > hip) sx -= floor(sin(phase * 2.0) * gait * (sy - hip) / max(1.0, foot - hip) + 0.5);
		if (sy < neck) { sx -= floor(look.x + 0.5); sy = min(sy - floor(look.y + 0.5), neck + 1.0); }
		from = vec2(sx, sy);
		if (inside(from)) c = textureLod(TEXTURE, (from + vec2(column * cell.x, 0.0) + 0.5) / size, 0.0);
		if (from.x >= arm.x && from.y >= arm.y && from.y <= arm.z) c = vec4(0.0);
		if (sy > hip && !(cape > 0.5 && textureLod(mask, (from + vec2(column * cell.x, 0.0) + 0.5) / size, 0.0).r >= 0.5)) c = vec4(0.0);
	}
	// braço com a ferramenta, girando no ombro
	if (arm.x < 900.0) {
		vec2 b = vec2(p.x - floor(lean * max(0.0, hip - pivot.y) / max(1.0, hip) * 1.25 + 0.5), p.y - down) - pivot;
		float co = cos(swing); float si = sin(swing);
		vec2 q = floor(vec2(co * b.x + si * b.y, -si * b.x + co * b.y) + pivot + 0.5);
		if (q.x >= arm.x && q.y >= arm.y && q.y <= arm.z && inside(q)) {
			vec4 h = textureLod(TEXTURE, (q + vec2(column * cell.x, 0.0) + 0.5) / size, 0.0);
			if (h.a > 0.5) { c = h; from = q; }
		}
	}
	// pernas: as do próprio desenho, cada uma inclinada no passo e encurtada ao subir (o joelho dobra),
	// sem trocar cor nem contorno da arte
	if (c.a < 0.5) {
		float top = hip - 2.0;
		float len = max(3.0, foot - top);
		for (int k = 0; k < 2; k++) {
			float side = k == 0 ? 1.0 : -1.0;
			float a = phase + (k == 0 ? 0.0 : PI);
			float up = max(0.0, sin(a)) * gait;
			float lift = floor(up * 1.6 + 0.5);
			float reach = -cos(a) * min(stride * 0.45, 1.6) * gait * travel;
			float knee = 0.0;
			// nenhuma perna se afasta do meio do corpo: elas cruzam, sem abrir fresta entre si
			reach = side > 0.0 ? min(reach, 0.0) : max(reach, 0.0);
			if (robe > 0.5) { lift = 0.0; reach = sin(phase) * gait; knee = 0.0; }
			if (seat > 1.5) { lift = 3.0; reach = side * 2.5; knee = side * 1.0; }
			else if (seat > 0.5) { if (k == 1) continue; lift = 4.0; reach = 3.0; knee = 1.5; }
			// agachado: o quadril desce e os pés ficam no chão, um pouco à frente
			float squat = min(max(0.0, down), len * 0.55);
			reach += squat * 0.5 * (travel < 0.0 ? -1.0 : 1.0);
			// a perna inteira se desloca como um bloco: nenhuma linha some nem se parte
			vec2 low = vec2(p.x - floor(reach + knee + 0.5), p.y + lift);
			vec2 high = low;
			float kneey = top;
			bool got = false;
			for (int seg = 0; seg < 2; seg++) {
				vec2 s = seg == 0 ? low : high;
				if (seg == 1 || s.y < top) continue;
				if (!inside(s) || s.y > foot) continue;
				if (robe < 0.5 && (s.x - rig.x) * side < (k == 0 ? -0.5 : 0.0)) continue;
				if (s.x >= arm.x && s.y >= arm.y && s.y <= arm.z) continue;
				if (cape > 0.5 && textureLod(mask, (s + vec2(column * cell.x, 0.0) + 0.5) / size, 0.0).r > 0.5) continue;
				vec4 l = textureLod(TEXTURE, (s + vec2(column * cell.x, 0.0) + 0.5) / size, 0.0);
				if (l.a > 0.5) {
					c = l;
					from = s;
					if (k == 1 && robe < 0.5) shade = 1.0 - 0.16 * max(gait, seat > 0.5 ? 1.0 : 0.0);
					got = true;
					break;
				}
			}
			if (got) break;
		}
	}
	if (c.a > 0.0) c = dye(c, textureLod(mask, (from + vec2(column * cell.x, 0.0) + 0.5) / size, 0.0));
	c.rgb *= shade;
	COLOR = c * tint;
}
