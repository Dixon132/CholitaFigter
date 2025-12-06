extends Control

@onready var result_label: Label = $VBoxContainer/ResultLabel
@onready var message_label: Label = $VBoxContainer/MessageLabel
@onready var retry_button: Button = $VBoxContainer/RetryButton
@onready var next_button: Button = $VBoxContainer/NextButton
@onready var menu_button: Button = $VBoxContainer/MenuButton

var victory: bool = false
const MAX_LEVELS: int = 3  # ⚠️ Define cuántos niveles tienes

func _ready():
	print("🎬 Entrando a LevelEnd...")
	
	# Leer resultado de batalla
	victory = GM.last_battle_won
	print("🏁 Victoria:", victory, "| Nivel:", GM.current_level)
	
	if victory:
		show_victory()
	else:
		show_defeat()
	
	# Conectar botones
	retry_button.pressed.connect(_on_retry_pressed)
	next_button.pressed.connect(_on_next_pressed)
	menu_button.pressed.connect(_on_menu_pressed)

func show_victory():
	print("🎉 VICTORIA")
	result_label.text = "🎉 ¡VICTORIA!"
	result_label.modulate = Color.GREEN
	message_label.text = "¡Has derrotado a tu oponente!"
	
	# Desbloquear enemigo
	unlock_defeated_enemy()
	
	# Avanzar nivel
	GM.current_level += 1
	GM.save_progress()
	
	# ⚠️ Verificar si hay más niveles
	if GM.current_level <= MAX_LEVELS:
		next_button.visible = true
		next_button.text = "Siguiente Nivel →"
		print("➡️ Siguiente nivel disponible:", GM.current_level)
	else:
		next_button.visible = false
		message_label.text += "\n\n🏆 ¡Has completado todos los niveles!"

func show_defeat():
	print("💀 DERROTA")
	result_label.text = "💀 DERROTA"
	result_label.modulate = Color.RED
	message_label.text = "Has sido derrotado. ¡Inténtalo de nuevo!"
	next_button.visible = false

func unlock_defeated_enemy():
	if GM.defeated_enemy_data != "":
		var character_name = GM.defeated_enemy_data
		if not GM.is_unlocked(character_name):
			GM.unlock_character(character_name)
			message_label.text += "\n\n🎉 ¡%s desbloqueado!" % character_name.capitalize()

func _on_retry_pressed():
	print("🔁 Reintentando...")
	GM.current_level -= 1  # ⚠️ Volver al nivel anterior
	get_tree().change_scene_to_file("res://scenes/fight_scene.tscn")

func _on_next_pressed():
	print("➡️ Siguiente nivel")
	get_tree().change_scene_to_file("res://scenes/character_select.tscn")

func _on_menu_pressed():
	print("🏠 Menú principal")
	get_tree().change_scene_to_file("res://scenes/main_menu.tscn")
