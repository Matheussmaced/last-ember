class_name Building
extends Node2D

var data: BuildingData
var cell := Vector2i.ZERO
var level := 1
var hp := 1.0
var progress := 1.0
var ruined := false
var cooldown := 0.0
var winding := false
var supplied := true
var village: Village
var queue: Array = []
var train_left := 0.0
var upgrade_left := 0.0 ## melhoria em andamento: segundos que faltam (0 = nenhuma)
var upgrade_total := 0.0
var sprite: Sprite2D
var lit: Sprite2D
var light: PointLight2D
var grid_pos: Vector2:
	get: return center()

func setup(d: BuildingData, c: Vector2i, lvl := 1, built := 1.0) -> void:
	data = d
	cell = c
	level = lvl
	progress = built
	position = Iso.to_screen(center())
	sprite = Sprite2D.new()
	add_child(sprite)
	lit = Sprite2D.new()
	lit.centered = false
	var m := CanvasItemMaterial.new()
	m.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	lit.material = m
	lit.visible = false
	add_child(lit)
	hp = max_hp() * maxf(0.1, progress)
	if not d.id in ["wall", "gate"]:
		light = PointLight2D.new()
		light.texture = Db.tex("light")
		light.color = Color(1.0, 0.74, 0.42) if d.id != "mage_tower" else Color(0.6, 0.7, 1.0)
		light.energy = 0.0
		light.enabled = false
		light.position = Vector2(0, -12)
		light.texture_scale = 1.2 + d.size * 0.5
		light.scale = Vector2(1.0, 0.62) # achatada como o chão isométrico
		add_child(light)
	refresh()

func center() -> Vector2:
	return Vector2(cell) + Vector2.ONE * (data.size / 2.0)

func cells() -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	for y in data.size:
		for x in data.size:
			out.append(cell + Vector2i(x, y))
	return out

func working() -> bool:
	return progress >= 1.0 and not ruined

func is_alive() -> bool:
	return not ruined

func distance_to(p: Vector2) -> float:
	var q := p.clamp(Vector2(cell), Vector2(cell) + Vector2.ONE * data.size)
	return p.distance_to(q)

func tier() -> int:
	return clampi((level - 1) / 3, 0, 2)

func max_hp() -> float:
	var mult := 1.0 + Game.stats.talents.total("building_hp")
	if data.id == "wall" or data.id == "gate":
		mult += Game.stats.talents.total("wall_hp")
	if village:
		mult += VillageLife.TOUGH[village.stage]
	if Versus.active and (data.id == "wall" or data.id == "gate"):
		mult *= 0.55 # 1v1: muro mais fraco
	return data.base_hp * (1.0 + 0.45 * (level - 1)) * mult

func sprite_id() -> String:
	if ruined:
		return "rubble_%d" % data.size
	if progress < 1.0:
		return "site_%d" % data.size
	if data.id == "house" and (cell.x * 7 + cell.y * 3) % 2 == 0:
		return "house_b_%d" % tier()
	if data.is_tower():
		# torres mudam de desenho a cada nível
		return "%s_lv%d" % [data.id, clampi(level, 1, 10)]
	return "%s_%d" % [data.id, tier()]

func refresh() -> void:
	var id := sprite_id()
	Db.dress(sprite, id)
	var glow: bool = Db.scenery[id].lit and working()
	lit.set_meta("has", glow)
	if glow:
		Db.dress_lit(lit, id)
	queue_redraw()

## 0 = dia, 1 = noite.
func set_glow(g: float) -> void:
	lit.visible = g > 0.05 and lit.get_meta("has", false)
	lit.modulate.a = g
	if light:
		light.enabled = g > 0.05 and working()
		# chama viva: cada construção tremula no seu ritmo
		var t := Time.get_ticks_msec() * 0.001 + cell.x * 1.7 + cell.y * 0.9
		light.energy = g * (0.62 + 0.05 * sin(t * 7.0) + 0.04 * sin(t * 12.3))

## Trabalho de construtor. Retorna true quando concluiu.
func build(amount: float) -> bool:
	if progress >= 1.0:
		return false
	var step := amount / data.build_time
	progress = minf(1.0, progress + step)
	hp = minf(max_hp(), hp + max_hp() * 0.9 * step)
	queue_redraw()
	if progress >= 1.0:
		hp = max_hp()
		refresh()
		return true
	return false

## Obra ainda não terminada não é alvo: os monstros desviam dela.
func is_site() -> bool:
	return progress < 1.0

func take_damage(amount: float) -> void:
	if ruined or is_site():
		return
	hp -= amount
	if Versus.active:
		Versus.damage_number(position + Vector2(0, sprite.offset.y * 0.5), amount, true)
	sprite.modulate = Color(1.5, 0.75, 0.75)
	if is_inside_tree():
		create_tween().tween_property(sprite, "modulate", Color.WHITE, 0.2)
	if hp <= 0.0:
		hp = 0.0
		ruined = true
		queue.clear()
		refresh()
		Events.building_destroyed.emit(self)
	queue_redraw()

func heal(amount: float) -> void:
	if not ruined and hp < max_hp():
		hp = minf(max_hp(), hp + amount)
		queue_redraw()

func restore() -> void:
	ruined = false
	progress = 1.0
	hp = max_hp()
	refresh()

func _draw() -> void:
	var n := float(data.size)
	if working():
		var o := Vector2(5, 4)
		draw_colored_polygon(PackedVector2Array([Vector2(-n * 24, 0) + o, Vector2(0, -n * 12) + o, Vector2(n * 24, 0) + o, Vector2(0, n * 12) + o]), Color(0.06, 0.05, 0.12, 0.28))
	if ruined:
		var icon := Db.tex("ui/i_repair")
		draw_texture(icon, (Vector2(0, -34) - icon.get_size() / 2.0).round())
	var w := 12.0 * n + 12.0
	var y := sprite.offset.y - 7.0
	if progress < 1.0 and not ruined:
		draw_rect(Rect2(-w / 2 - 1, y - 1, w + 2, 6), Color("1d1622"))
		draw_rect(Rect2(-w / 2, y, w * progress, 4), Color("f0b83a"))
	elif not ruined and hp < max_hp() - 0.5:
		draw_rect(Rect2(-w / 2 - 1, y - 1, w + 2, 6), Color("1d1622"))
		draw_rect(Rect2(-w / 2, y, w * clampf(hp / max_hp(), 0.0, 1.0), 4), Color("6ad84a"))

func to_dict() -> Dictionary:
	return {"id": data.id, "x": cell.x, "y": cell.y, "level": level, "hp": hp, "progress": progress, "ruined": ruined}
