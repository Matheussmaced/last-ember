## Salvamento JSON versionado, com escrita atômica e cópia de segurança.
class_name SaveManager
extends RefCounted

const VERSION := 2
const SLOTS := 3
var slot := 1
var path := slot_path(1)

## O slot 1 é o arquivo de sempre (quem já jogava não perde nada); 2 e 3 são arquivos à parte.
static func slot_path(i: int) -> String:
	var base := "user://demo_save" if OS.has_feature("demo") else "user://save"
	return base + (".json" if i <= 1 else "_%d.json" % i)

func use(i: int) -> void:
	slot = clampi(i, 1, SLOTS)
	path = slot_path(slot)

## Lê só para mostrar no menu, sem trocar o slot em uso.
func peek(i: int) -> Dictionary:
	var p := slot_path(i)
	var d := _read_file(p)
	return d if not d.is_empty() else _read_file(p + ".bak")

func any_exists() -> bool:
	for i in range(1, SLOTS + 1):
		if FileAccess.file_exists(slot_path(i)) or FileAccess.file_exists(slot_path(i) + ".bak"):
			return true
	return false

func exists() -> bool:
	return FileAccess.file_exists(path) or FileAccess.file_exists(path + ".bak")

func write(data: Dictionary) -> bool:
	data["version"] = VERSION
	var tmp := path + ".tmp"
	var f := FileAccess.open(tmp, FileAccess.WRITE)
	if f == null:
		push_warning("Não foi possível salvar: %s" % error_string(FileAccess.get_open_error()))
		return false
	f.store_string(JSON.stringify(data))
	var ok := f.get_error() == OK
	f.close()
	if not ok:
		return false
	# Só copia para .bak um arquivo principal que ainda é válido.
	if not _read_file(path).is_empty():
		DirAccess.copy_absolute(path, path + ".bak")
	return DirAccess.rename_absolute(tmp, path) == OK

## Retorna {} se não houver salvamento utilizável.
func read() -> Dictionary:
	var data := _read_file(path)
	if data.is_empty():
		data = _read_file(path + ".bak")
	return _migrate(data)

func _read_file(p: String) -> Dictionary:
	if not FileAccess.file_exists(p):
		return {}
	var json := JSON.new()
	if json.parse(FileAccess.get_file_as_string(p)) != OK or not (json.data is Dictionary) or not json.data.has("version"):
		return {}
	return json.data

func _migrate(data: Dictionary) -> Dictionary:
	if data.is_empty():
		return data
	if int(data.version) > VERSION:
		push_warning("Salvamento de uma versão mais nova do jogo; não será carregado.")
		return {}
	if int(data.version) == 1:
		# O mapa 64x64 não existe mais: herói, talentos, estoque e mochila ficam; a vila recomeça.
		data.world = {}
		data.wave = 1
		data.day = 1
		data.version = 2
	return data

func erase() -> void:
	for suffix in ["", ".bak", ".tmp"]:
		if FileAccess.file_exists(path + suffix):
			DirAccess.remove_absolute(path + suffix)
