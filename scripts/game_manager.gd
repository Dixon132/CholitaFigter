extends Node
class_name GameManager

# Variables de progreso
var current_level: int = 1
var selected_character: Resource
var unlocked_characters: Array = ["cholita", "policia"]

# ⚠️ IMPORTANTE: Variables que DEBEN actualizarse en fight_scene
var last_battle_won: bool = false
var defeated_enemy_data: String = ""

# Configuración de audio
var master_volume: float = 0.8
var music_volume: float = 0.7
var sfx_volume: float = 0.9

func _ready():
	print("🎮 GameManager iniciado")
	load_progress()

# 🎯 Registrar resultado de batalla (llamar desde fight_scene)
func set_battle_result(won: bool, enemy_name: String = ""):
	last_battle_won = won
	defeated_enemy_data = enemy_name
	print("📝 Resultado guardado - Victoria:", won, "Enemigo:", enemy_name)

func set_character(data: Resource):
	selected_character = data
	print("✅ Personaje seleccionado:", data.resource_path if data else "ninguno")

func unlock_character(character_name: String):
	if not character_name in unlocked_characters:
		unlocked_characters.append(character_name)
		save_progress()
		print("🎉 Personaje desbloqueado:", character_name)

func is_unlocked(character_name: String) -> bool:
	return character_name in unlocked_characters

func save_progress():
	var save_data = {
		"current_level": current_level,
		"unlocked_characters": unlocked_characters,
		"master_volume": master_volume,
		"music_volume": music_volume,
		"sfx_volume": sfx_volume
	}
	
	var file = FileAccess.open("user://save_game.dat", FileAccess.WRITE)
	if file:
		file.store_var(save_data)
		file.close()
		print("💾 Progreso guardado")

func load_progress():
	if not FileAccess.file_exists("user://save_game.dat"):
		print("ℹ️ No hay partida guardada")
		return
	
	var file = FileAccess.open("user://save_game.dat", FileAccess.READ)
	if file:
		var save_data = file.get_var()
		file.close()
		
		if save_data:
			current_level = save_data.get("current_level", 1)
			unlocked_characters = save_data.get("unlocked_characters", ["cholita"])
			master_volume = save_data.get("master_volume", 0.8)
			music_volume = save_data.get("music_volume", 0.7)
			sfx_volume = save_data.get("sfx_volume", 0.9)
			print("✅ Progreso cargado - Nivel:", current_level)

func reset_progress():
	current_level = 1
	unlocked_characters = ["cholita", "policia"]
	last_battle_won = false
	defeated_enemy_data = ""
	save_progress()
	print("🔄 Progreso reiniciado")
