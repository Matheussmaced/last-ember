class_name BuildingData
extends Resource

@export var id := ""
@export var display_name := ""
@export_multiline var description := ""
@export var category := "Vila"
@export var size := 2
@export var base_cost: Dictionary = {}
@export var base_hp := 200.0
@export var max_level := 10
## Limite por vila.
@export var max_count := 99
@export var required_hall := 1
@export var required_talent := ""
@export var order := 0
## Segundos de trabalho de um construtor.
@export var build_time := 15.0
@export_group("Torre")
@export var damage := 0.0
@export var attack_range := 0.0
@export var attack_interval := 1.0
@export var damage_type := "physical"
@export var splash := 0.0
@export var slow := 0.0
@export var projectile := "arrow"
@export var upkeep_food := 0
@export_group("Economia")
## Moradia: vagas no nível 1 e por nível.
@export var housing := 0
@export var housing_per_level := 0
## Máximo de moradores que a construção abriga, por mais que suba de nível.
@export var housing_cap := 99
## Recursos que os moradores podem entregar aqui.
@export var dropoff: PackedStringArray = []
## Bônus de coleta por nível para quem entrega aqui.
@export var gather_bonus := 0.0
## Vagas de trabalho (fazenda).
@export var workers := 0
## Tropas treinadas aqui.
@export var trains: PackedStringArray = []
@export var perks: Dictionary = {}

func is_tower() -> bool:
	return damage > 0.0
