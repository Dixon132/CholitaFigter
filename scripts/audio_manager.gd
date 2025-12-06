extends Node
class_name AudioManager

var voice_type: String = "female" # puede ser "female" o "male"

@onready var players := {
	"step": AudioStreamPlayer.new(),
	"punch": AudioStreamPlayer.new(),
	"kick": AudioStreamPlayer.new(),
	"defend": AudioStreamPlayer.new(),
	"hurt": AudioStreamPlayer.new(),
	"die": AudioStreamPlayer.new(),
	"jump": AudioStreamPlayer.new(),
	"land": AudioStreamPlayer.new()
}

func _ready():
	for p in players.values():
		p.bus = "Master"
		p.volume_db = -20
		add_child(p)
	print("🔊 AudioManager cargado correctamente con voz:", voice_type)

# -----------------------------------------------------------
# Cambiar tipo de voz según personaje
# -----------------------------------------------------------
func set_voice_type(type: String):
	if type != "female" and type != "male":
		push_warning("⚠️ Tipo de voz no reconocido: " + str(type))
		return
	voice_type = type
	print("🎙️ Voz configurada como:", voice_type)

# -----------------------------------------------------------
# Reproducir sonidos (todos desde su carpeta de género)
# -----------------------------------------------------------
func play(sound_name: String):
	if not players.has(sound_name):
		push_warning("⚠️ Sonido no reconocido: " + sound_name)
		return

	var folder = "res://audio/" + voice_type + "/"
	var path = folder + sound_name + ".wav"

	if not ResourceLoader.exists(path):
		push_warning("⚠️ Archivo no encontrado: " + path)
		return

	var sfx = load(path)
	var player = players[sound_name]
	player.stop()
	player.stream = sfx
	player.play()

	print("▶️ Reproduciendo:", path)
