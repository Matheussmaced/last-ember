class_name ItemData
extends Resource

@export var id := ""
@export var display_name := ""
@export_multiline var description := ""
@export var max_stack := 50
@export var rarity := "comum"
## "resource" é depositado no estoque da vila; "consumable" pode ser usado.
@export var kind := "resource"
@export var recipe: Dictionary = {}
