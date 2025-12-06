extends Control

@onready var title_label: Label = $VBoxContainer/TitleLabel
@onready var enemy_name_label: Label = $VBoxContainer/EnemyNameLabel

@onready var start_button: Button = $VBoxContainer/StartButton

func _ready():
	var current_level = GM.current_level if GM else 1
	var level_data = load_level_data(current_level)

	var hero_name = "Desconocido"
	if GM and GM.selected_character and GM.selected_character.name:
		hero_name = GM.selected_character.name

	title_label.text = "NIVEL %d" % current_level
	enemy_name_label.text = "%s VS %s" % [hero_name, level_data.get("enemy_name", "???")]

func load_level_data(level: int) -> Dictionary:
	var path = "res://data/levels.json"
	if not FileAccess.file_exists(path):
		return {}
	
	var file = FileAccess.open(path, FileAccess.READ)
	var text = file.get_as_text()
	file.close()
	
	var json_result = JSON.parse_string(text)
	if typeof(json_result) == TYPE_DICTIONARY:
		return json_result.get(str(level), {})
	return {}



func _on_start_button_pressed() -> void:
	print("⚔️ Iniciando pelea del nivel", GM.current_level)
	get_tree().change_scene_to_file("res://scenes/fight_scene.tscn")
