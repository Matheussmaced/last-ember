class_name UnitData
extends Resource

@export var id := ""
@export var display_name := ""
@export_multiline var description := ""
@export var hp := 50.0
@export var speed := 2.4
@export var damage := 4.0
@export var attack_range := 0.8
@export var attack_interval := 1.0
@export var damage_type := "physical"
@export var projectile := ""
@export var splash := 0.0
@export var armor := 0.0
## Cura por segundo em aliados próximos.
@export var heal := 0.0
@export var cost: Dictionary = {}
@export var train_time := 12.0
@export var required_level := 1
@export var civilian := false
@export var order := 0
