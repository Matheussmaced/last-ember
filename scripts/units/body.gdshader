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
uniform float legs_on = 0.0; // pernas com joelho desenhadas aqui, nas cores do desenho
uniform vec4 pants : source_color = vec4(0.3, 0.25, 0.3, 1.0);
uniform vec4 boots : source_color = vec4(0.25, 0.16, 0.12, 1.0);
uniform float thick = 1.5;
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
float segment(vec2 p, vec2 a, vec2 b) {
	vec2 ab = b - a;
	return length(p - a - ab * clamp(dot(p - a, ab) / max(0.01, dot(ab, ab)), 0.0, 1.0));
}
// uma perna: coxa, canela e bota, com contorno
vec4 limb(vec2 p, vec2 h, vec2 k, vec2 f, float toe) {
	float thigh = segment(p, h, k);
	float shin = segment(p, k, f);
	float shoe = segment(p, f, f + vec2(toe, 0.0));
	if (shoe <= thick || (shin <= thick && p.y > mix(k.y, f.y, 0.45))) return vec4(boots.rgb * (p.y < f.y ? 1.15 : 0.85), 1.0);
	if (min(thigh, shin) <= thick) return vec4(pants.rgb * (p.x < h.x - 0.5 ? 0.82 : 1.0), 1.0);
	if (min(min(thigh, shin), shoe) <= thick + 1.0 && p.y > h.y) return vec4(0.11, 0.08, 0.13, 1.0);
	return vec4(0.0);
}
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
	if (sy <= foot && (sy <= hip || ((cape > 0.5 || legs_on > 0.5) && seat < 0.5))) {
		float sx = p.x - floor(lean * max(0.0, hip - sy) / max(1.0, hip) * 1.25 + 0.5);
		if (sy > hip) sx -= floor(sin(phase * 2.0) * gait * (sy - hip) / max(1.0, foot - hip) + 0.5);
		if (sy < neck) { sx -= floor(look.x + 0.5); sy = min(sy - floor(look.y + 0.5), neck + 1.0); }
		from = vec2(sx, sy);
		if (inside(from)) c = textureLod(TEXTURE, (from + vec2(column * cell.x, 0.0) + 0.5) / size, 0.0);
		if (from.x >= arm.x && from.y >= arm.y && from.y <= arm.z) c = vec4(0.0);
		if (sy > hip) {
			// abaixo do quadril ficam a capa e o que a mão segura (escudo, lâmina); as pernas são desenhadas à parte
			float off = abs(from.x - rig.x);
			bool held = legs_on > 0.5 && ((off > 6.0 && sy <= hip + 5.0) || (off > 9.5 && sy < foot - 2.0));
			bool cloak = cape > 0.5 && textureLod(mask, (from + vec2(column * cell.x, 0.0) + 0.5) / size, 0.0).r >= 0.5;
			if (!(held || cloak)) c = vec4(0.0);
		}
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
	// pernas (atrás do tronco): cada pé anda inteiro, sem esticar nem recortar o desenho
	bool drawn = false;
	if (c.a < 0.5 && legs_on > 0.5) {
		float top = hip - 1.0 + down;
		vec2 q = p + 0.5;
		for (int k = 0; k < 2; k++) {
			float side = k == 0 ? 1.0 : -1.0;
			vec2 h = vec2(rig.x + side * 2.2, top);
			vec2 kn; vec2 f;
			if (seat > 1.5) { // montado, de frente ou de costas: uma perna de cada lado
				h = vec2(rig.x + side * 3.0, top);
				kn = h + vec2(side * 4.0, 2.5);
				f = kn + vec2(0.0, 5.0);
			} else if (seat > 0.5) { // de lado: a perna de fora dobrada sobre o cavalo
				if (k == 1) continue;
				h = vec2(rig.x, top);
				kn = h + vec2(5.0, 2.5);
				f = kn + vec2(-1.5, 5.5);
			} else {
				float a = phase + (k == 0 ? 0.0 : PI);
				float up = max(0.0, sin(a)) * gait;
				f = vec2(h.x - cos(a) * 4.0 * gait * travel, foot - 0.5 - floor(up * 3.0 + 0.5));
				float bend = up * 1.8 * (travel < 0.0 ? -1.0 : 1.0) + min(crouch, 7.0) * 0.55;
				if (crouch > 4.0) f.x += 3.0;
				kn = (h + f) * 0.5 + vec2(bend, 0.0);
			}
			vec4 l = limb(q, h, kn, f, travel < 0.0 ? -1.5 : 1.5);
			if (l.a > 0.5) {
				c = l;
				if (k == 1) c.rgb *= 0.78;
				drawn = true;
				if (l.r > 0.12) break;
			}
		}
	}
	if (c.a < 0.5) {
		for (int k = 0; k < 2 && seat < 0.5 && legs_on < 0.5; k++) {
			float side = k == 0 ? 1.0 : -1.0;
			float a = phase + (k == 0 ? 0.0 : PI);
			float lift = floor(max(0.0, sin(a)) * 2.0 * gait + 0.5);
			float dx = floor(-cos(a) * stride * 0.5 * gait * travel + 0.5);
			if (robe > 0.5) { lift = 0.0; dx = floor(sin(phase) * gait + 0.5); }
			vec2 s = vec2(p.x - dx, p.y + lift);
			if (s.y <= hip - 3.0 || !inside(s)) continue;
			if (robe < 0.5 && (s.x - rig.x) * side < (k == 0 ? -0.5 : 0.0)) continue;
			if (s.x >= arm.x && s.y >= arm.y && s.y <= arm.z) continue;
			vec4 l = textureLod(TEXTURE, (s + vec2(column * cell.x, 0.0) + 0.5) / size, 0.0);
			if (cape > 0.5 && textureLod(mask, (s + vec2(column * cell.x, 0.0) + 0.5) / size, 0.0).r > 0.5) continue;
			if (l.a > 0.5) {
				c = l;
				from = s;
				if (k == 1 && robe < 0.5) shade = 1.0 - 0.18 * gait;
				break;
			}
		}
	}
	if (c.a > 0.0 && !drawn) c = dye(c, textureLod(mask, (from + vec2(column * cell.x, 0.0) + 0.5) / size, 0.0));
	c.rgb *= shade;
	COLOR = c * tint;
}
