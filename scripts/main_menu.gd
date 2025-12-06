extends Node2D

@onready var play_button = $VBoxContainer/Button
@onready var exit_button = $VBoxContainer/Button2
@onready var reset_button = $VBoxContainer/Button3

var music_player: AudioStreamPlayer

func _ready():
	play_button.pressed.connect(_on_play_pressed)
	exit_button.pressed.connect(_on_exit_pressed)

	# --- 🎵 AUDIO DE FONDO EN LOOP ---
	music_player = AudioStreamPlayer.new()
	add_child(music_player)

	var audio = load("res://audio/sound/fondo.mp3")
	music_player.stream = audio

	music_player.bus = "Music"        # Opcional, por si usas buses
	music_player.autoplay = false
	music_player.volume_db = -15      # Suena suave bonito
	music_player.play()

	# Loop infinito
	music_player.stream_paused = false
	music_player.finished.connect(_on_music_finished)

func _on_music_finished():
	music_player.play()  # 🔄 Vuelve a empezar cuando termine


func _on_play_pressed():
	print("🎮 Iniciando selección de personaje...")
	get_tree().change_scene_to_file("res://scenes/character_select.tscn")

func _on_exit_pressed():
	get_tree().quit()

func _on_button_3_pressed() -> void:
	GM.reset_progress()
