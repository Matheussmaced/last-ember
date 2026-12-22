## Uma vila: centro, moradia, crescimento e campo de fluxo dos invasores.
class_name Village
extends RefCounted

var id := 0
var name := ""
var hall: Building
var capital := false
var growth := 0.0
var housing := 0
var barracks_level := 0
var flow := FlowField.new()
var flow_dirty := true
var flow_wait := 0.0
var decor: Array[Sprite2D] = []
var stage := 0
var decorated := 0
var mood := 50.0
var goodwill := 0.0 ## atenção recente do herói
var memory := 0.0 ## lembrança das últimas noites
var coins := 0.0
var decrees: Array[String] = [] ## decretos do prefeito em vigor
var speech_day := -1 ## último dia em que o prefeito discursou
var taxes := 0.0

func center() -> Vector2:
	return hall.center()

func standing() -> bool:
	return is_instance_valid(hall) and hall.progress >= 1.0 and not hall.ruined
