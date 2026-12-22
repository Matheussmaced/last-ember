## Classes do herói, aparência e habilidade ativa.
class_name HeroClass
extends RefCounted

const CLASSES := {
	"guerreiro": {"name": "Guerreiro", "hp": 1.3, "dmg": 1.0, "speed": 1.0, "range": 1.0, "projectile": "", "type": "physical", "splash": 0.0, "parts": ["cloth", "hair", "skin"],
		"cloth_name": "Capa", "skill": "Golpe Giratório", "skill_text": "Atinge todos ao redor com dano dobrado.", "cooldown": 8.0, "text": "Resistente, luta na linha de frente."},
	"guerreira": {"name": "Guerreira", "hp": 1.15, "dmg": 1.15, "speed": 1.05, "range": 1.0, "projectile": "", "type": "physical", "splash": 0.0, "parts": ["cloth", "hair", "skin"],
		"cloth_name": "Armadura", "skill": "Investida", "skill_text": "Avança até o inimigo próximo e atordoa a área.", "cooldown": 8.0, "text": "Ágil e agressiva, equilibra ataque e defesa."},
	"arqueiro": {"name": "Arqueiro", "hp": 0.85, "dmg": 0.95, "speed": 1.08, "range": 6.0, "projectile": "arrow", "type": "physical", "splash": 0.0, "parts": ["cloth", "skin"],
		"cloth_name": "Manto", "skill": "Chuva de Flechas", "skill_text": "Cobre de flechas a área do inimigo mais próximo.", "cooldown": 9.0, "text": "Ataca de longe, inclusive voadores."},
	"mago": {"name": "Mago", "hp": 0.75, "dmg": 1.15, "speed": 0.95, "range": 5.2, "projectile": "orb", "type": "magic", "splash": 0.9, "parts": ["cloth", "hair", "skin"],
		"cloth_name": "Túnica", "skill": "Nova Arcana", "skill_text": "Explosão de gelo que fere e retarda.", "cooldown": 10.0, "text": "Dano mágico em área; ignora armadura."},
	"sacerdote": {"name": "Sacerdote", "hp": 1.0, "dmg": 0.8, "speed": 1.0, "range": 4.5, "projectile": "holy", "type": "magic", "splash": 0.0, "parts": ["cloth", "skin"],
		"cloth_name": "Detalhes", "skill": "Bênção", "skill_text": "Cura unidades e construções ao redor.", "cooldown": 12.0, "text": "Sustenta tropas e moradores."},
	"assassino": {"name": "Assassino", "hp": 0.85, "dmg": 1.35, "speed": 1.2, "range": 1.0, "projectile": "", "type": "physical", "splash": 0.0, "parts": ["cloth", "skin"],
		"cloth_name": "Lenço", "skill": "Golpe Sombrio", "skill_text": "Surge junto ao alvo e causa dano quádruplo.", "cooldown": 7.0, "text": "Rápido e letal contra alvos únicos."},
}
const ORDER := ["guerreiro", "guerreira", "arqueiro", "mago", "sacerdote", "assassino"]
const CLOTH := ["original", "c83232", "d97a28", "d9b23a", "4f9a3a", "2f9a8c", "3a6fc8", "7a44b8", "c85a96", "e6e2d8", "3c3a46"]
const HAIR := ["original", "2a2028", "5c3420", "a8642e", "e0b04a", "c83a28", "e8e4dc", "4a78c0", "8a4ab0"]
const SKIN := ["original", "ffdcc0", "e8b48c", "c88a5c", "96603c", "6a4028"]

static func defaults() -> Dictionary:
	return {"class": "guerreiro", "name": "Aldren", "cloth": "original", "hair": "original", "skin": "original", "pants": "original", "visual": 0}

## Garante um dicionário de aparência válido (salvamentos antigos ou editados).
static func clean(d: Dictionary) -> Dictionary:
	var o := defaults()
	if CLASSES.has(d.get("class", "")): o["class"] = d["class"]
	var n := str(d.get("name", "")).strip_edges().left(14)
	if n != "": o["name"] = n
	for k in [["cloth", CLOTH], ["hair", HAIR], ["skin", SKIN], ["pants", CLOTH]]:
		if d.get(k[0], "") in k[1]: o[k[0]] = d[k[0]]
	var v = d.get("visual", 0)
	if (v is int or v is float) and int(v) >= 0 and int(v) < ExplorerArt.LOOKS.size():
		o["visual"] = int(v)
	return o

static func material(look: Dictionary, big := false, body := false) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://scripts/units/%s.gdshader" % ("body" if body else "recolor"))
	m.set_shader_parameter("mask", Db.tex("units/%s%s_mask" % [look["class"], "_big" if big else ""]))
	m.set_shader_parameter("hair_mid", {"guerreira": 0.85, "mago": 0.95}.get(look["class"], 0.5))
	for k in ["cloth", "hair", "skin"]:
		var on: bool = look[k] != "original"
		m.set_shader_parameter(k, Color(look[k]) if on else Color.WHITE)
		m.set_shader_parameter(k + "_on", 1.0 if on else 0.0)
	return m
