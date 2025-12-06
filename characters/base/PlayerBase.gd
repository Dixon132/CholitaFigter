extends CharacterBody2D
class_name PlayerBase

@export var character_data: Resource
@export var is_player: bool = true
@export var ia_aggressiveness: float = 0.02

@onready var anim: AnimatedSprite2D = $AnimatedSprite2D
@onready var hitbox: Area2D = $HitBox
@onready var hurtbox: Area2D = $HurtBox

var hitbox_debug: Polygon2D
var hurtbox_debug: Polygon2D

signal health_updated(current_health: int, max_health: int)
signal hit_landed(target: Node, damage: int, position: Vector2)

# -----------------------------------------------------------
# ------------------ VARIABLES GENERALES --------------------
# -----------------------------------------------------------
var health: int = 100
var max_health: int = 100
var speed: float = 300.0
var jump_force: float = 500.0
var attack_punch_damage: int = 10
var attack_kick_damage: int = 15
var push_force: float = 600.0
var defense_mode: bool = false
var attacking: bool = false
var can_deal_damage: bool = false
var current_attack_type: String = ""
var already_hit_targets: Array = []
var voice_type: String = "female"
var target: Node = null
var is_being_pushed: bool = false
var push_timer: float = 0.0
var is_hurt: bool = false
var is_dead: bool = false

# -----------------------------------------------------------
# ------------------ INICIALIZACIÓN --------------------------
# -----------------------------------------------------------
func _ready():
	print("🎮 [", name, "] Inicializando...")

	if character_data:
		apply_character_data(character_data)
	else:
		print("⚠️ Sin character_data asignado en:", name)

	health = max_health
	print("💚 [", name, "] Salud inicial:", health, "/", max_health)

	setup_debug_visuals()

	if hitbox:
		hitbox.monitoring = false
		hitbox.monitorable = false
		
		if not hitbox.area_entered.is_connected(_on_HitBox_area_entered):
			hitbox.area_entered.connect(_on_HitBox_area_entered)
		
		if hitbox.has_node("CollisionShape2D"):
			var shape = hitbox.get_node("CollisionShape2D")
			if shape.shape is RectangleShape2D:
				print("🔴 [", name, "] HitBox configurado - Tamaño:", shape.shape.size)
	else:
		push_error("❌ [", name, "] NO TIENE HITBOX!")

	if hurtbox:
		hurtbox.monitoring = false
		hurtbox.monitorable = true
		
		if hurtbox.has_node("CollisionShape2D"):
			var shape = hurtbox.get_node("CollisionShape2D")
			if shape.shape is RectangleShape2D:
				print("🟢 [", name, "] HurtBox configurado - Tamaño:", shape.shape.size)
	else:
		push_error("❌ [", name, "] NO TIENE HURTBOX!")

	call_deferred("emit_health_update")
	
	if anim:
		if anim.animation_finished.is_connected(_on_animation_finished):
			anim.animation_finished.disconnect(_on_animation_finished)
		anim.animation_finished.connect(_on_animation_finished)
		print("✅ [", name, "] Señal animation_finished conectada")

# -----------------------------------------------------------
# ------------------ RESET COMPLETO (para rounds) ------------
# -----------------------------------------------------------
func reset_for_new_round():
	"""Llamado por RoundManager al iniciar nuevo round"""
	is_dead = false
	is_hurt = false
	attacking = false
	is_being_pushed = false
	defense_mode = false
	velocity = Vector2.ZERO
	already_hit_targets.clear()
	
	# Resetear hitbox
	if hitbox:
		hitbox.monitoring = false
		hitbox.monitorable = false
		update_hitbox_visual(false)
	
	# Volver a idle
	safe_play("idle")
	
	print("🔄 [", name, "] Reseteado para nuevo round")

# -----------------------------------------------------------
# ------------------ DEBUG VISUAL ----------------------------
# -----------------------------------------------------------
func setup_debug_visuals():
	if hitbox and hitbox.has_node("CollisionShape2D"):
		var shape = hitbox.get_node("CollisionShape2D")
		
		if shape.shape is RectangleShape2D:
			hitbox_debug = Polygon2D.new()
			hitbox_debug.color = Color(0, 0, 0, 0)
			
			var size = shape.shape.size
			var half_w = size.x / 2
			var half_h = size.y / 2
			
			hitbox_debug.polygon = PackedVector2Array([
				Vector2(-half_w, -half_h),
				Vector2(half_w, -half_h),
				Vector2(half_w, half_h),
				Vector2(-half_w, half_h)
			])
			
			hitbox_debug.position = shape.position
			hitbox_debug.visible = false
			hitbox.add_child(hitbox_debug)
	
	if hurtbox and hurtbox.has_node("CollisionShape2D"):
		var shape = hurtbox.get_node("CollisionShape2D")
		
		if shape.shape is RectangleShape2D:
			hurtbox_debug = Polygon2D.new()
			hurtbox_debug.color = Color(0, 0, 0, 0)
			
			var size = shape.shape.size
			var half_w = size.x / 2
			var half_h = size.y / 2
			
			hurtbox_debug.polygon = PackedVector2Array([
				Vector2(-half_w, -half_h),
				Vector2(half_w, -half_h),
				Vector2(half_w, half_h),
				Vector2(-half_w, half_h)
			])
			
			hurtbox_debug.position = shape.position
			hurtbox_debug.visible = true
			hurtbox.add_child(hurtbox_debug)

func update_hitbox_visual(active: bool):
	if hitbox_debug:
		hitbox_debug.visible = active
		hitbox_debug.color = Color(0, 0, 0, 0) if active else Color(0, 0, 0, 0)

func update_hurtbox_visual(defending: bool):
	if hurtbox_debug:
		hurtbox_debug.color = Color(0, 0, 0, 0) if defending else Color(0, 0, 0, 0)

func update_hitbox_direction():
	if not hitbox:
		return
	
	if anim and anim.flip_h:
		hitbox.scale.x = -1
	else:
		hitbox.scale.x = 1

# -----------------------------------------------------------
# ------------------ CARGA DE DATOS --------------------------
# -----------------------------------------------------------
func apply_character_data(data):
	if not data:
		push_warning("⚠️ character_data vacío.")
		return

	max_health = data.max_health if "max_health" in data else 100
	speed = data.speed if "speed" in data else 300.0
	health = data.max_health 
	jump_force = data.jump_force if "jump_force" in data else 500.0
	attack_punch_damage = data.attack_punch_damage if "attack_punch_damage" in data else 10
	attack_kick_damage = data.attack_kick_damage if "attack_kick_damage" in data else 15
	push_force = data.push_force if "push_force" in data else 600.0
	voice_type = data.voice_type if "voice_type" in data else "female"
	
	print("📊 [", name, "] Datos cargados - HP:", max_health, "Punch:", attack_punch_damage, "Kick:", attack_kick_damage)
	
	if "sprite_folder" in data and data.sprite_folder:
		load_character_sprites(data.sprite_folder)
	
	if "scale" in data:
		scale = Vector2(data.scale, data.scale)

	if AM:
		AM.set_voice_type(voice_type)

# -----------------------------------------------------------
# ------------------ CARGA DE SPRITES ------------------------
# -----------------------------------------------------------
func load_character_sprites(folder: String):
	var sprite_frames := SpriteFrames.new()
	
	var animations_config = {
		"idle": {"loop": true, "fps": 6},
		"step": {"loop": true, "fps": 8},
		"punch": {"loop": false, "fps": 10},
		"kick": {"loop": false, "fps": 10},
		"defend": {"loop": true, "fps": 4},
		"hurt": {"loop": false, "fps": 8},
		"die": {"loop": false, "fps": 6},
		"jump": {"loop": false, "fps": 8}
	}

	for anim_name in animations_config.keys():
		var path = folder + anim_name + ".png"

		if not ResourceLoader.exists(path):
			print("⚠️ Falta sprite:", path)
			continue

		var tex: Texture2D = load(path)
		var tex_size = tex.get_size()

		var frame_w = 160
		var frame_h = 128
		var frame_count = int(tex_size.x / frame_w)

		print("🎞️ [", name, "] Cargando:", anim_name, "| Frames:", frame_count, "| Loop:", animations_config[anim_name]["loop"])

		sprite_frames.add_animation(anim_name)
		sprite_frames.set_animation_loop(anim_name, animations_config[anim_name]["loop"])
		sprite_frames.set_animation_speed(anim_name, animations_config[anim_name]["fps"])

		for i in range(frame_count):
			var region = Rect2(i * frame_w, 0, frame_w, frame_h)
			var frame_tex = ImageTexture.create_from_image(
				tex.get_image().get_region(region)
			)
			sprite_frames.add_frame(anim_name, frame_tex)

	anim.sprite_frames = sprite_frames
	print("✅ [", name, "] Todas las animaciones cargadas desde:", folder)

# -----------------------------------------------------------
# ------------------ LOOP PRINCIPAL --------------------------
# -----------------------------------------------------------
func _physics_process(delta):
	if not is_on_floor():
		velocity.y += 1200 * delta
	
	if is_being_pushed:
		push_timer -= delta
		if push_timer <= 0 or is_on_floor():
			velocity.x = lerp(velocity.x, 0.0, 0.5)
			if abs(velocity.x) < 50:
				is_being_pushed = false
				velocity.x = 0
	else:
		if is_on_floor() and not attacking and not is_hurt and not is_dead:
			velocity.x = lerp(velocity.x, 0.0, 0.3)

	if not is_dead:
		if is_player:
			handle_player_input()
		else:
			handle_ai(delta)

	move_and_slide()
	update_hitbox_direction()

# -----------------------------------------------------------
# ------------------ CONTROL DEL JUGADOR ---------------------
# -----------------------------------------------------------
func handle_player_input():
	if is_being_pushed or attacking or is_hurt:
		return

	var dir = Input.get_axis("ui_left", "ui_right")
	velocity.x = dir * speed

	if is_on_floor():
		if dir != 0 and not defense_mode:
			anim.flip_h = dir < 0
			safe_play("step")
			if AM:
				AM.play("step")
		elif not defense_mode:
			safe_play("idle")

	if Input.is_action_just_pressed("ui_up") and is_on_floor():
		velocity.y = -jump_force
		safe_play("jump")
		if AM:
			AM.play("jump")

	if Input.is_action_just_pressed("attack_punch") and not attacking:
		attack("punch")
	elif Input.is_action_just_pressed("attack_kick") and not attacking:
		attack("kick")

	if Input.is_action_pressed("defend"):
		if not defense_mode:
			defense_mode = true
			update_hurtbox_visual(true)
			safe_play("defend")
		velocity.x = 0
	else:
		if defense_mode:
			defense_mode = false
			update_hurtbox_visual(false)
			if is_on_floor():
				safe_play("idle")

# -----------------------------------------------------------
# ------------------ IA SIMPLE -------------------------------
# -----------------------------------------------------------
func handle_ai(delta):
	if not target or not is_instance_valid(target):
		safe_play("idle")
		return

	if is_being_pushed or is_hurt:
		return

	var distance = target.global_position.x - global_position.x
	var abs_dist = abs(distance)

	if distance < 0:
		anim.flip_h = true
	else:
		anim.flip_h = false

	if abs_dist > 120:
		if not attacking:
			velocity.x = sign(distance) * speed * 0.5
			if is_on_floor():
				safe_play("step")
	else:
		velocity.x = 0
		if not attacking:
			if randi() % 100 < (ia_aggressiveness * 100):
				attack("punch")
			elif randi() % 100 < (ia_aggressiveness * 50):
				attack("kick")
			else:
				safe_play("idle")

# -----------------------------------------------------------
# ------------------ ATAQUES --------------------------------
# -----------------------------------------------------------
func attack(type: String):
	if attacking or is_hurt or is_dead:
		return

	attacking = true
	current_attack_type = type
	already_hit_targets.clear()
	
	velocity.x = 0
	safe_play(type)
	
	if AM:
		AM.play(type)

	await get_tree().create_timer(0.15).timeout
	
	if hitbox and is_instance_valid(self) and not is_dead:
		hitbox.monitoring = true
		hitbox.monitorable = true
		can_deal_damage = true
		update_hitbox_visual(true)
		print("🔴 [", name, "] HitBox ACTIVADO -", type)

# -----------------------------------------------------------
# ------------------ CALLBACK DE ANIMACIÓN -------------------
# -----------------------------------------------------------
func _on_animation_finished():
	var current_anim = anim.animation
	print("🎬 [", name, "] Animación terminada:", current_anim)
	
	match current_anim:
		"punch", "kick":
			if hitbox:
				hitbox.monitoring = false
				hitbox.monitorable = false
				can_deal_damage = false
				update_hitbox_visual(false)
			
			attacking = false
			current_attack_type = ""
			
			if is_on_floor() and not is_dead:
				safe_play("idle")
			
			print("✅ [", name, "] Ataque terminado")
		
		"hurt":
			is_hurt = false
			
			if is_on_floor() and not is_dead:
				safe_play("idle")
			
			print("✅ [", name, "] Hurt terminado")
		
		"jump":
			if is_on_floor() and not is_dead:
				safe_play("idle")
		
		"die":
			print("💀 [", name, "] Animación de muerte completada")
			# NO hacer nada más, RoundManager maneja el resto

# -----------------------------------------------------------
# ------------------ DAÑO Y DEFENSA --------------------------
# -----------------------------------------------------------
func take_damage(dmg: int, push: Vector2):
	if is_dead:
		return
	
	var original_dmg = dmg
	var original_push = push
	
	if defense_mode:
		dmg = int(dmg * 0.2)
		push *= 0.1
		print("🛡️ [", name, "] DEFENSA | Daño:", original_dmg, "→", dmg)
		if AM:
			AM.play("defend")
	else:
		if AM:
			AM.play("hurt")

	health -= dmg
	health = max(0, health)
	
	print("💥 [", name, "] -", dmg, "daño | HP:", health, "/", max_health)
	
	emit_health_update()
	
	is_being_pushed = true
	push_timer = 0.2
	velocity.x = push.x
	velocity.y = push.y
	
	if attacking:
		attacking = false
		if hitbox:
			hitbox.monitoring = false
			hitbox.monitorable = false
			update_hitbox_visual(false)
		can_deal_damage = false
	
	if not defense_mode and health > 0:
		is_hurt = true
		safe_play("hurt")

	if health <= 0:
		die()

func emit_health_update():
	health_updated.emit(health, max_health)

# -----------------------------------------------------------
# ------------------ MUERTE ---------------------------------
# -----------------------------------------------------------
func die():
	if is_dead:
		return
	
	is_dead = true
	attacking = false
	is_being_pushed = false
	is_hurt = false
	velocity = Vector2.ZERO
	
	safe_play("die")
	if AM:
		AM.play("die")
	
	print("💀 [", name, "] Murió - HP: 0")

# -----------------------------------------------------------
# ------------------ GOLPES / COLISION -----------------------
# -----------------------------------------------------------
func _on_HitBox_area_entered(area: Area2D):
	if area.name != "HurtBox":
		return
	
	var enemy = area.get_parent() as PlayerBase
	
	if not enemy or enemy == self or enemy in already_hit_targets or not can_deal_damage:
		return
	
	var dmg = attack_punch_damage if current_attack_type == "punch" else attack_kick_damage
	var push_direction = 1 if not anim.flip_h else -1
	var push = Vector2(push_force * push_direction, -150)
	
	print("👊 [", name, "] → [", enemy.name, "] | Daño:", dmg)
	
	enemy.take_damage(dmg, push)
	already_hit_targets.append(enemy)
	
	hit_landed.emit(enemy, dmg, enemy.global_position)

func safe_play(anim_name: String):
	if anim and anim.sprite_frames and anim.sprite_frames.has_animation(anim_name):
		if anim.animation != anim_name:
			anim.play(anim_name)
	else:
		print("⚠️ [", name, "] Animación no encontrada:", anim_name)
