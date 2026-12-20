class_name TalentData
extends Resource

@export var id := ""
@export var display_name := ""
@export var branch := "Guerreiro"
@export var tier := 0
@export var max_rank := 3
@export var effect := ""
@export var value := 0.0
## Basta UM destes talentos (evita caminho único obrigatório). Vazio = raiz.
@export var requires: PackedStringArray = []
@export_multiline var description := ""
