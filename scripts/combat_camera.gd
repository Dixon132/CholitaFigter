extends Camera2D
class_name CombatCamera

# -----------------------------------------------------------
# ------------------ VARIABLES DE SHAKE ----------------------
# -----------------------------------------------------------
var shake_strength: float = 0.0
var shake_decay: float = 5.0  # Qué tan rápido se detiene el shake

# -----------------------------------------------------------
# ------------------ VARIABLES DE ZOOM ----------------------
# -----------------------------------------------------------
var default_zoom: Vector2 = Vector2(0.3, 0.3)
var target_zoom: Vector2 = Vector2(1.0, 1.0)
var zoom_speed: float = 5.0

# -----------------------------------------------------------
# ------------------ VARIABLES DE SLOW MOTION ----------------
# -----------------------------------------------------------
var original_time_scale: float = 1.0

# -----------------------------------------------------------
# ------------------ INICIALIZACIÓN --------------------------
# -----------------------------------------------------------
func _ready():
	print("🎥 CombatCamera inicializada")
	default_zoom = zoom
	target_zoom = zoom

func _process(delta):
	# ⭐ APLICAR SHAKE
	if shake_strength > 0:
		shake_strength = lerpf(shake_strength, 0, shake_decay * delta)
		
		# Offset random para el shake
		offset = Vector2(
			randf_range(-shake_strength, shake_strength),
			randf_range(-shake_strength, shake_strength)
		)
	else:
		offset = Vector2.ZERO
	
	# ⭐ SUAVIZAR ZOOM
	zoom = zoom.lerp(target_zoom, zoom_speed * delta)

# -----------------------------------------------------------
# ------------------ SCREEN SHAKE ----------------------------
# -----------------------------------------------------------
func shake(strength: float = 5.0):
	shake_strength = strength
	print("📳 Screen shake -", strength)

# -----------------------------------------------------------
# ------------------ ZOOM DRAMÁTICO --------------------------
# -----------------------------------------------------------
func zoom_in(amount: float = 0.3, duration: float = 0.2):
	target_zoom = default_zoom * amount
	print("🔍 Zoom in -", amount)
	
	# Volver al zoom normal después de la duración
	await get_tree().create_timer(duration).timeout
	zoom_out()

func zoom_out():
	target_zoom = default_zoom
	print("🔍 Zoom out")

# -----------------------------------------------------------
# ------------------ SLOW MOTION -----------------------------
# -----------------------------------------------------------
func slow_motion(time_scale: float = 0.3, duration: float = 0.15):
	print("⏱️ Slow motion -", time_scale, "por", duration, "segundos")
	Engine.time_scale = time_scale
	
	await get_tree().create_timer(duration * time_scale).timeout
	Engine.time_scale = 1.0
	print("⏱️ Tiempo normal restaurado")

# -----------------------------------------------------------
# ------------------ EFECTO COMBO COMPLETO -------------------
# -----------------------------------------------------------
func hit_impact(strength: float = 1.0):
	"""Efecto combinado: shake + zoom + slow motion"""
	
	# Intensidad según fuerza
	var shake_amount = 15.0 * strength
	var zoom_amount = 1.2 + (0.2 * strength)  # 1.2x a 1.4x
	var slow_amount = 0.4 - (0.1 * strength)   # Más lento si es más fuerte
	
	shake(shake_amount)
	zoom_in(zoom_amount, 0.2)
	slow_motion(slow_amount, 0.12)
	
	print("💥 HIT IMPACT - Fuerza:", strength)

# -----------------------------------------------------------
# ------------------ RESET COMPLETO --------------------------
# -----------------------------------------------------------
func reset_effects():
	shake_strength = 0
	offset = Vector2.ZERO
	target_zoom = default_zoom
	zoom = default_zoom
	Engine.time_scale = 1.0
	print("🔄 Efectos de cámara reseteados")
