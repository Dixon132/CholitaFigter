extends Node2D

@onready var background: Sprite2D = $Background
@onready var hero: Node = $Hero
@onready var enemy: Node = $Enemy
@onready var dialogue_box: Label = $DialogueBox
@onready var hero_health_bar: TextureProgressBar = get_node_or_null("UI/HeroHealth")
@onready var enemy_health_bar: TextureProgressBar = get_node_or_null("UI/EnemyHealth")

# ⭐ NUEVOS NODOS PARA EFECTOS
@onready var camera: CombatCamera = get_node_or_null("Camera2D")
@onready var hit_effects: HitEffects = get_node_or_null("HitEffects")
@onready var round_manager: RoundManager = get_node_or_null("RoundManager")
var music_player: AudioStreamPlayer
var levels = {}
var battle_finished: bool = false

func _ready():
	print("🎮 FightScene inicializada con EFECTOS PRO")
	# ----------------------------------------------
	# 🎵 AUDIO DE FONDO EN LOOP
	# ----------------------------------------------
	music_player = AudioStreamPlayer.new()
	add_child(music_player)

	var audio = load("res://audio/sound/pelea.wav")
	music_player.stream = audio
	music_player.volume_db = -20
	music_player.play()

	# Cuando termine → vuelve a empezar
	music_player.finished.connect(func(): music_player.play())
	# ----------------------------------------------
	# Debug: verificar que las barras existen
	print("🔍 Hero Health Bar existe:", hero_health_bar != null)
	print("🔍 Enemy Health Bar existe:", enemy_health_bar != null)
	print("🔍 Camera existe:", camera != null)
	print("🔍 HitEffects existe:", hit_effects != null)
	print("🔍 RoundManager existe:", round_manager != null)
	
	# Si no existen, buscar en toda la escena
	if not hero_health_bar:
		print("🔍 Buscando HeroHealth en toda la escena...")
		hero_health_bar = find_child("HeroHealth", true, false) as TextureProgressBar
		print("🔍 Encontrado HeroHealth:", hero_health_bar != null)
	
	if not enemy_health_bar:
		print("🔍 Buscando EnemyHealth en toda la escena...")
		enemy_health_bar = find_child("EnemyHealth", true, false) as TextureProgressBar
		print("🔍 Encontrado EnemyHealth:", enemy_health_bar != null)
	
	load_levels_data()
	
	var current_level = 1
	if GM and GM.current_level > 0:
		current_level = GM.current_level
	
	setup_level(current_level)

# ------------------ CARGAR DATOS DEL NIVEL ------------------
func load_levels_data():
	var path = "res://data/levels.json"
	if not FileAccess.file_exists(path):
		push_warning("⚠️ No se encontró levels.json")
		return
	
	var file = FileAccess.open(path, FileAccess.READ)
	var text = file.get_as_text()
	file.close()
	
	var json_result = JSON.parse_string(text)
	if typeof(json_result) == TYPE_DICTIONARY:
		levels = json_result
		print("✅ Niveles cargados:", levels.size())
	else:
		push_warning("⚠️ Error al leer levels.json")

# ------------------ CONFIGURAR NIVEL ------------------
func setup_level(level: int):
	if not levels.has(str(level)):
		push_warning("⚠️ Nivel no encontrado: " + str(level))
		return
	
	var data = levels[str(level)]
	print("⚙️ Cargando nivel:", level)
	
	# Fondo
	if data.has("background") and ResourceLoader.exists(data["background"]):
		background.texture = load(data["background"])
	
	# HERO
	if hero and hero.has_method("apply_character_data"):
		if GM and GM.selected_character:
			hero.apply_character_data(GM.selected_character)
		else:
			push_warning("⚠️ GM.selected_character está vacío")
		
		await get_tree().process_frame
		
		print("🔍 Hero health después de ready:", hero.health, "/", hero.max_health)
		hero.health_updated.connect(_on_hero_health_changed)
		
		# ⭐ CONECTAR SEÑAL DE GOLPE (si existe)
		if hero.has_signal("hit_landed"):
			hero.hit_landed.connect(_on_hero_hit_landed)
			print("✅✅✅✅✅✅✅ Señal hit_landed conectada para Hero")
		
		update_health_bar(hero_health_bar, hero.health, hero.max_health)
		print("🦸 Héroe configurado correctamente.")
	else:
		push_warning("⚠️ Hero no tiene PlayerBase.gd")
	
	# ENEMY
	if enemy and enemy.has_method("apply_character_data"):
		var enemy_data = load(data["enemy_data"])
		enemy.apply_character_data(enemy_data)
		enemy.target = hero
		
		if GM:
			GM.defeated_enemy_data = data["enemy_data"]
		
		await get_tree().process_frame
		
		print("🔍 Enemy health después de ready:", enemy.health, "/", enemy.max_health)
		enemy.health_updated.connect(_on_enemy_health_changed)
		
		# ⭐ CONECTAR SEÑAL DE GOLPE (si existe)
		if enemy.has_signal("hit_landed"):
			enemy.hit_landed.connect(_on_enemy_hit_landed)
			print("✅✅✅✅ Señal hit_landed conectada para Enemy")
		
		update_health_bar(enemy_health_bar, enemy.health, enemy.max_health)
		print("👾 Enemigo configurado correctamente.")
	else:
		push_warning("⚠️ Enemy no tiene PlayerBase.gd")
	
	# ⭐ CONFIGURAR ROUND MANAGER (si existe)
	if round_manager and hero and enemy:
		round_manager.setup(hero, enemy)
		# Desconectar las señales de muerte originales
		if hero.tree_exited.is_connected(_on_hero_died):
			hero.tree_exited.disconnect(_on_hero_died)
		if enemy.tree_exited.is_connected(_on_enemy_died):
			enemy.tree_exited.disconnect(_on_enemy_died)
		print("✅ RoundManager configurado - Sistema de rounds activo")
	else:
		# Si no hay RoundManager, usar el sistema viejo
		hero.tree_exited.connect(_on_hero_died)
		enemy.tree_exited.connect(_on_enemy_died)
		print("⚠️ RoundManager no encontrado - Usando sistema simple")
	
	if data.has("dialogues"):
		start_dialogue(data["dialogues"])

# ------------------ ACTUALIZAR BARRAS DE VIDA ------------------
func _on_hero_health_changed(current_health: int, max_health: int):
	print("💚 Hero health cambió:", current_health, "/", max_health)
	update_health_bar(hero_health_bar, current_health, max_health)

func _on_enemy_health_changed(current_health: int, max_health: int):
	print("❤️ Enemy health cambió:", current_health, "/", max_health)
	update_health_bar(enemy_health_bar, current_health, max_health)

func update_health_bar(bar, current: int, maximum: int):
	if bar:
		bar.max_value = maximum
		
		# ⭐ ANIMACIÓN SUAVE de la barra
		var tween = create_tween()
		tween.tween_property(bar, "value", float(current), 0.3).set_ease(Tween.EASE_OUT)
		
		bar.visible = true
		bar.modulate = Color(1, 1, 1, 1)
		
		var label = bar.get_node_or_null("Label")
		if label:
			label.text = "%d / %d" % [current, maximum]
		
		print("📊 Barra actualizada - Value:", current, "Max:", bar.max_value)
	else:
		print("⚠️ Barra es null")

# ------------------ EFECTOS DE GOLPE ------------------------
func _on_hero_hit_landed(enemy_node: Node, damage: int, hit_position: Vector2):
	print("💥💥💥💥💥💥💥💥 Hero golpeó! Daño:", damage, "Posición:", hit_position)
	
	# ⭐ EFECTO DE CÁMARA
	if camera:
		var strength = clamp(damage / 15.0, 0.5, 2.0)
		camera.hit_impact(strength)
		print("📳 Camera shake aplicado - Fuerza:", strength)
	else:
		print("⚠️ Camera no encontrada")
	
	# ⭐ EFECTOS VISUALES
	if hit_effects and enemy_node.anim:
		hit_effects.full_hit_effect(hit_position, damage, enemy_node.anim, false)
		print("✨ Efectos visuales aplicados en el enemigo")
	else:
		print("⚠️ HitEffects no encontrado o enemy sin anim")


func _on_enemy_hit_landed(hero_node: Node, damage: int, hit_position: Vector2):
	print("💥💥💥💥💥💥 Enemy golpeó! Daño:", damage, "Posición:", hit_position)
	
	# ⭐ EFECTO DE CÁMARA
	if camera:
		var strength = clamp(damage / 15.0, 0.5, 2.0)
		camera.hit_impact(strength)
		print("📳 Camera shake aplicado - Fuerza:", strength)
	else:
		print("⚠️ Camera no encontrada")
	
	# ⭐ EFECTOS VISUALES
	if hit_effects and hero_node.anim:
		hit_effects.full_hit_effect(hit_position, damage, hero_node.anim, false)
		print("✨ Efectos visuales aplicados en el héroe")
	else:
		print("⚠️ HitEffects no encontrado o hero sin anim")


# ------------------ DIÁLOGOS ------------------
func start_dialogue(dialogues: Array):
	if not dialogue_box:
		push_warning("⚠️ DialogueBox no existe en la escena.")
		return
	
	dialogue_box.visible = true
	for d in dialogues:
		for key in d.keys():
			dialogue_box.text = "%s: %s" % [key.capitalize(), d[key]]
			await get_tree().create_timer(2.0).timeout
	
	dialogue_box.visible = false

# ------------------ VICTORIA / DERROTA (Sistema Simple) ------------------
func _on_hero_died():
	if battle_finished:
		return
	battle_finished = true
	print("💀 Héroe murió - DERROTA")

	if GM:
		var enemy_name = ""
		if GM.defeated_enemy_data != "":
			enemy_name = GM.defeated_enemy_data.get_file().get_basename()
			enemy_name = enemy_name.replace("_data", "")
		
		GM.set_battle_result(false, enemy_name)
		print("🔍 GM.last_battle_won después de set:", GM.last_battle_won)

	call_deferred("_go_to_level_end")

func _on_enemy_died():
	if battle_finished:
		return
	battle_finished = true
	print("🏆 Enemigo murió - VICTORIA")

	if GM:
		var enemy_name = ""
		if GM.defeated_enemy_data != "":
			enemy_name = GM.defeated_enemy_data.get_file().get_basename()
			enemy_name = enemy_name.replace("_data", "")
		
		GM.set_battle_result(true, enemy_name)
		print("🔍 GM.last_battle_won después de set:", GM.last_battle_won)
		print("📝 Victoria registrada - Enemigo:", enemy_name)

	call_deferred("_go_to_level_end")

# ------------------ CAMBIO SEGURO DE ESCENA ------------------
func _go_to_level_end():
	var tree = get_tree()
	if not tree or not tree.root:
		push_warning("⚠️ No se pudo cambiar de escena: SceneTree no disponible.")
		return

	print("🔍 ANTES DE CAMBIAR ESCENA - GM.last_battle_won:", GM.last_battle_won if GM else "GM no encontrado")

	await tree.create_timer(1.0).timeout
	var next_scene_path = "res://scenes/transitions/level_end.tscn"

	if ResourceLoader.exists(next_scene_path):
		print("🎬 Cambiando a LevelEnd...")
		tree.change_scene_to_file(next_scene_path)
	else:
		push_warning("⚠️ Escena no encontrada: " + next_scene_path)
