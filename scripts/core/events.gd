## Barramento de sinais: sistemas publicam, a interface e outros sistemas escutam.
extends Node

signal message(text: String)
signal stock_changed
signal gear_changed
signal upgraded(building: Building, changes: PackedStringArray)
signal inventory_changed
signal stats_changed
signal talents_changed
signal buildings_changed
signal population_changed
signal selection_changed
signal night_started(wave: int)
signal night_ended(report: Dictionary)
signal demo_finished ## a demo acabou: a noite seguinte não começa
signal elite_killed(at: Vector2) ## elite "Marcado pela Brasa" caiu (loot extra)
signal enemy_killed(data: EnemyData, at: Vector2, raider: bool)
signal building_destroyed(building: Building)
signal level_up(level: int)

## Avanço em pedidos dos moradores (pescar, conversar, construir...).
signal progress(kind: String, amount: int)
