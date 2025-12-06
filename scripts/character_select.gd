extends Control

@onready var button_cholita = $GridContainer/TextureButton
@onready var button_minero = $GridContainer/TextureButton2
@onready var button_policia = $GridContainer/TextureButton3
@onready var button_tio = $GridContainer/TextureButton4
@onready var label_description = $LabelDescription
@onready var confirm_button = $ConfirmButton

var selected_character: String = ""

var character_descriptions = {
	"cholita": "La valiente luchadora del altiplano, rápida y ágil.",
	"minero": "Fuerte y resistente, con golpes pesados.",
	"policia": "Preciso y disciplinado, experto en control.",
	"tio": "Poder oscuro de las minas, fuerte pero impredecible."
}

# ⭐ MAPEO DE BOTONES A NOMBRES
var character_buttons = {}

# ⭐ AUDIO PLAYER
var music_player: AudioStreamPlayer


func _ready():
	print("🎮 Pantalla de selección de personaje lista.")
	print("🔓 Personajes desbloqueados:", GM.unlocked_characters)
	
	label_description.text = "Selecciona un personaje..."
	
	# ----------------------------------------------
	# 🎵 AUDIO DE FONDO EN LOOP
	# ----------------------------------------------
	music_player = AudioStreamPlayer.new()
	add_child(music_player)

	var audio = load("res://audio/sound/fondo.mp3")
	music_player.stream = audio
	music_player.volume_db = -15
	music_player.play()

	# Cuando termine → vuelve a empezar
	music_player.finished.connect(func(): music_player.play())
	# ----------------------------------------------

	# ⭐ CREAR MAPEO DE BOTONES
	character_buttons = {
		"cholita": button_cholita,
		"policia": button_policia,
		"minero": button_minero,
		"tio": button_tio
	}
	
	# ⭐ CONFIGURAR CADA BOTÓN SEGÚN DESBLOQUEO
	setup_character_button("cholita", button_cholita)
	setup_character_button("minero", button_minero)
	setup_character_button("policia", button_policia)
	setup_character_button("tio", button_tio)
	
	confirm_button.pressed.connect(_on_confirm_pressed)


# ⭐ CONFIGURAR BOTÓN SEGÚN SI ESTÁ DESBLOQUEADO
func setup_character_button(char_name: String, button: TextureButton):
	var is_unlocked = GM.is_unlocked(char_name)
	
	if is_unlocked:
		button.disabled = false
		button.modulate = Color(0.6, 0.6, 0.6, 1)
		button.pressed.connect(func(): select_character(char_name))
		print("✅ %s desbloqueado" % char_name.capitalize())
	else:
		button.disabled = true
		button.modulate = Color(0.2, 0.2, 0.2, 0.5)
		add_lock_icon(button)
		print("🔒 %s bloqueado" % char_name.capitalize())


# ⭐ AGREGAR ÍCONO DE CANDADO VISUAL (Opcional)
func add_lock_icon(button: TextureButton):
	if button.has_node("LockIcon"):
		return
	
	var lock = Label.new()
	lock.name = "LockIcon"
	lock.text = "🔒"
	lock.add_theme_font_size_override("font_size", 48)
	lock.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lock.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	lock.anchor_left = 0.0
	lock.anchor_top = 0.0
	lock.anchor_right = 1.0
	lock.anchor_bottom = 1.0
	lock.mouse_filter = Control.MOUSE_FILTER_IGNORE
	button.add_child(lock)


# ⭐ SELECCIONAR PERSONAJE
func select_character(name: String):
	if not GM.is_unlocked(name):
		label_description.text = "🔒 Este personaje aún no está desbloqueado."
		return
	
	selected_character = name
	label_description.text = character_descriptions.get(name, "Personaje desconocido")
	print("✅ Personaje seleccionado:", name)
	
	_reset_buttons()
	
	if character_buttons.has(name):
		character_buttons[name].modulate = Color(1, 1, 1, 1)


# ⭐ RESETEAR APARIENCIA DE BOTONES
func _reset_buttons():
	for char_name in character_buttons.keys():
		var button = character_buttons[char_name]
		if GM.is_unlocked(char_name):
			button.modulate = Color(0.6, 0.6, 0.6, 1)


# ⭐ CONFIRMAR SELECCIÓN
func _on_confirm_pressed():
	if selected_character == "":
		label_description.text = "⚠️ Selecciona un personaje antes de continuar."
		return
	
	if not GM.is_unlocked(selected_character):
		label_description.text = "🔒 Este personaje no está disponible."
		return
	
	var data_path = "res://data/%s_data.tres" % selected_character
	if not ResourceLoader.exists(data_path):
		label_description.text = "⚠️ No se encontró: " + data_path
		return
	
	GM.selected_character = load(data_path)

	get_tree().change_scene_to_file("res://scenes/transitions/level_intro.tscn")
