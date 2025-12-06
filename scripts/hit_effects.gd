extends Node2D
class_name HitEffects

# -----------------------------------------------------------
# ------------------ CREAR PARTÍCULAS DE IMPACTO -------------
# -----------------------------------------------------------
func create_hit_particles(position: Vector2, color: Color = Color.WHITE):
	var particles = CPUParticles2D.new()
	particles.position = position
	particles.emitting = true
	particles.one_shot = true
	particles.amount = 20
	particles.lifetime = 0.5
	particles.explosiveness = 1.0
	
	# Configuración visual
	particles.color = color
	particles.emission_shape = CPUParticles2D.EMISSION_SHAPE_SPHERE
	particles.emission_sphere_radius = 10.0
	particles.direction = Vector2(0, -1)
	particles.spread = 180.0
	particles.gravity = Vector2(0, 500)
	particles.initial_velocity_min = 100.0
	particles.initial_velocity_max = 300.0
	particles.scale_amount_min = 3.0
	particles.scale_amount_max = 8.0
	
	add_child(particles)
	
	# Auto-destruir después de la animación
	await get_tree().create_timer(particles.lifetime).timeout
	particles.queue_free()
	
	print("✨ Partículas creadas en:", position)

# -----------------------------------------------------------
# ------------------ FLASH DE DAÑO ---------------------------
# -----------------------------------------------------------
func create_damage_flash(sprite: AnimatedSprite2D, duration: float = 0.1):
	if not sprite:
		return
	
	var original_modulate = sprite.modulate
	
	# Flash blanco
	sprite.modulate = Color.WHITE
	
	await get_tree().create_timer(duration).timeout
	
	# Restaurar color original
	sprite.modulate = original_modulate
	
	print("⚡ Flash de daño")

# -----------------------------------------------------------
# ------------------ NÚMEROS DE DAÑO FLOTANTES ---------------
# -----------------------------------------------------------
func create_damage_number(position: Vector2, damage: int, critical: bool = false):
	var label = Label.new()
	label.text = str(damage)
	label.position = position
	label.z_index = 100
	
	# Estilo
	label.add_theme_font_size_override("font_size", 32 if not critical else 48)
	label.modulate = Color.RED if not critical else Color.ORANGE
	
	add_child(label)
	
	# Animación de float up y fade out
	var tween = create_tween()
	tween.set_parallel(true)
	tween.tween_property(label, "position:y", position.y - 80, 1.0)
	tween.tween_property(label, "modulate:a", 0.0, 1.0)
	
	await tween.finished
	label.queue_free()
	
	print("💢 Número de daño:", damage)

# -----------------------------------------------------------
# ------------------ ONDAS DE IMPACTO ------------------------
# -----------------------------------------------------------
func create_impact_wave(position: Vector2, color: Color = Color.WHITE):
	var wave = Node2D.new()
	wave.position = position
	
	# Crear círculo que expande
	var polygon = Polygon2D.new()
	polygon.color = color
	polygon.color.a = 0.5
	
	# Crear círculo
	var points = PackedVector2Array()
	var segments = 32
	var radius = 20.0
	
	for i in range(segments):
		var angle = (i * TAU) / segments
		points.append(Vector2(cos(angle), sin(angle)) * radius)
	
	polygon.polygon = points
	wave.add_child(polygon)
	add_child(wave)
	
	# Animar expansión y fade
	var tween = create_tween()
	tween.set_parallel(true)
	tween.tween_property(polygon, "scale", Vector2(3, 3), 0.3)
	tween.tween_property(polygon, "modulate:a", 0.0, 0.3)
	
	await tween.finished
	wave.queue_free()
	
	print("〰️ Onda de impacto")

# -----------------------------------------------------------
# ------------------ TRAILS DE MOVIMIENTO --------------------
# -----------------------------------------------------------
func create_motion_trail(sprite: AnimatedSprite2D, duration: float = 0.2):
	if not sprite:
		return
	
	# Crear copia fantasma del sprite
	var ghost = Sprite2D.new()
	ghost.texture = sprite.sprite_frames.get_frame_texture(sprite.animation, sprite.frame)
	ghost.global_position = sprite.global_position
	ghost.scale = sprite.scale
	ghost.flip_h = sprite.flip_h
	ghost.modulate = Color(1, 1, 1, 0.5)
	ghost.z_index = sprite.z_index - 1
	
	add_child(ghost)
	
	# Fade out
	var tween = create_tween()
	tween.tween_property(ghost, "modulate:a", 0.0, duration)
	
	await tween.finished
	ghost.queue_free()

# -----------------------------------------------------------
# ------------------ EFECTO COMPLETO DE GOLPE ----------------
# -----------------------------------------------------------
func full_hit_effect(hit_position: Vector2, damage: int, sprite: AnimatedSprite2D = null, critical: bool = false):
	"""Ejecuta TODOS los efectos visuales del golpe"""
	
	# Color según si es crítico
	var color = Color.YELLOW if not critical else Color.ORANGE_RED
	
	# Partículas
	create_hit_particles(hit_position, color)
	
	# Onda de impacto
	create_impact_wave(hit_position, color)
	
	# Número flotante
	create_damage_number(hit_position + Vector2(0, -50), damage, critical)
	
	# Flash en el sprite
	if sprite:
		create_damage_flash(sprite, 0.1)
	
	print("💥 EFECTO COMPLETO - Daño:", damage, "| Crítico:", critical)
