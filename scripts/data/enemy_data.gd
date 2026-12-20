class_name EnemyData
extends Resource

@export var id := ""
@export var display_name := ""
@export var hp := 30.0
@export var speed := 1.2
@export var damage := 5.0
@export var attack_interval := 1.0
@export var attack_range := 0.7
## Vazio = corpo a corpo.
@export var projectile := ""
@export var damage_type := "physical"
@export var structure_multiplier := 1.0
@export var armor := 0.0
@export var magic_resist := 0.0
@export var flying := false
## "normal", "siege" (vai direto às construções) ou "hunter" (caça unidades).
@export var behavior := "normal"
@export var area_radius := 0.0
@export var aura := 0.0
## Ao morrer, divide-se neste número de cópias menores.
@export var splits := 0
@export var cost := 2
@export var min_wave := 1
@export var xp := 5
@export var gold := 1
@export var boss := false
## Alterna os quadros da folha ao andar (false = cada quadro é uma variação).
@export var cycles := false
