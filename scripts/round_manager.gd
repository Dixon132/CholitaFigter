extends Node
class_name RoundManager

signal round_started(round_number: int)
signal round_ended(winner: String)
signal match_ended(final_winner: String)

var current_round: int = 1
var max_rounds: int = 3
var rounds_to_win: int = 2

var hero_rounds_won: int = 0
var enemy_rounds_won: int = 0

var hero: PlayerBase
var enemy: PlayerBase

var hero_start_pos: Vector2
var enemy_start_pos: Vector2

@onready var round_label: Label = get_node_or_null("../UI/RoundLabel")
@onready var fight_label: Label = get_node_or_null("../UI/FightLabel")
@onready var hero_wins_label: Label = get_node_or_null("../UI/HeroWins")
@onready var enemy_wins_label: Label = get_node_or_null("../UI/EnemyWins")

var round_active: bool = false
var processing_round_end: bool = false

func _ready():
	print("🏆 RoundManager inicializado")

func setup(hero_node: PlayerBase, enemy_node: PlayerBase):
	hero = hero_node
	enemy = enemy_node
	
	hero_start_pos = hero.global_position
	enemy_start_pos = enemy.global_position
	
	print("✅ RoundManager configurado")
	print("   Hero:", hero.name, "| Enemy:", enemy.name)
	print("   Posiciones - Hero:", hero_start_pos, "| Enemy:", enemy_start_pos)
	
	await get_tree().create_timer(1.0).timeout
	start_round()

func _process(_delta):
	if not round_active or processing_round_end:
		return
	
	if hero and is_instance_valid(hero) and hero.health <= 0 and not hero.is_dead:
		return
	
	if enemy and is_instance_valid(enemy) and enemy.health <= 0 and not enemy.is_dead:
		return
	
	# ⭐ DETECTAR MUERTE cuando is_dead = true
	if hero and is_instance_valid(hero) and hero.is_dead:
		print("💀 Hero está muerto - Fin de round")
		call_deferred("end_round", "enemy")
	elif enemy and is_instance_valid(enemy) and enemy.is_dead:
		print("💀 Enemy está muerto - Fin de round")
		call_deferred("end_round", "hero")

func start_round():
	round_active = true
	processing_round_end = false
	
	print("🔔 ========== ROUND", current_round, "START! ==========")
	
	restore_fighters()
	update_round_ui()
	show_round_announcement()
	
	round_started.emit(current_round)

func restore_fighters():
	if not hero or not is_instance_valid(hero):
		print("❌ Hero no válido")
		return
	
	# ⭐ RESETEAR COMPLETAMENTE
	hero.health = hero.max_health
	hero.global_position = hero_start_pos
	hero.reset_for_new_round()  # ⭐ Nueva función
	hero.emit_health_update()
	print("🦸 Hero restaurado - HP:", hero.health)
	
	if not enemy or not is_instance_valid(enemy):
		print("❌ Enemy no válido")
		return
	
	# ⭐ RESETEAR COMPLETAMENTE
	enemy.health = enemy.max_health
	enemy.global_position = enemy_start_pos
	enemy.reset_for_new_round()  # ⭐ Nueva función
	enemy.emit_health_update()
	print("👾 Enemy restaurado - HP:", enemy.health)

func show_round_announcement():
	if round_label:
		round_label.text = "ROUND %d" % current_round
		round_label.visible = true
		round_label.modulate = Color.YELLOW
		round_label.scale = Vector2(2, 2)
		
		var tween = create_tween()
		tween.tween_property(round_label, "scale", Vector2(1, 1), 0.3)
		
		await get_tree().create_timer(1.5).timeout
		
		if fight_label:
			fight_label.text = "FIGHT!"
			fight_label.visible = true
			fight_label.modulate = Color.RED
			fight_label.scale = Vector2(3, 3)
			
			var tween2 = create_tween()
			tween2.tween_property(fight_label, "scale", Vector2(1.5, 1.5), 0.2)
			
			await get_tree().create_timer(1.0).timeout
			fight_label.visible = false
		
		round_label.visible = false
	else:
		await get_tree().create_timer(2.0).timeout

func end_round(winner: String):
	if not round_active or processing_round_end:
		return
	
	round_active = false
	processing_round_end = true
	
	print("🏁 ========== ROUND", current_round, "TERMINADO ==========")
	print("   Ganador:", winner.to_upper())
	
	if winner == "hero":
		hero_rounds_won += 1
		print("   🦸 Hero wins:", hero_rounds_won, "/", rounds_to_win)
	elif winner == "enemy":
		enemy_rounds_won += 1
		print("   👾 Enemy wins:", enemy_rounds_won, "/", rounds_to_win)
	
	update_round_ui()
	round_ended.emit(winner)
	
	if hero_rounds_won >= rounds_to_win:
		print("🏆 HERO GANÓ EL MATCH!")
		await get_tree().create_timer(1.5).timeout
		end_match("hero")
	elif enemy_rounds_won >= rounds_to_win:
		print("💀 ENEMY GANÓ EL MATCH!")
		await get_tree().create_timer(1.5).timeout
		end_match("enemy")
	else:
		current_round += 1
		print("➡️ Preparando Round", current_round)
		await get_tree().create_timer(2.0).timeout
		start_round()

func end_match(winner: String):
	print("🏆 ========== MATCH TERMINADO ==========")
	print("   Ganador final:", winner.to_upper())
	print("   Score - Hero:", hero_rounds_won, "| Enemy:", enemy_rounds_won)
	
	if fight_label:
		if winner == "hero":
			fight_label.text = "YOU WIN!"
			fight_label.modulate = Color.GOLD
		else:
			fight_label.text = "YOU LOSE!"
			fight_label.modulate = Color.DARK_RED
		
		fight_label.visible = true
		fight_label.scale = Vector2(2, 2)
	
	match_ended.emit(winner)
	
	if GM:
		var enemy_name = ""
		if GM.defeated_enemy_data != "":
			enemy_name = GM.defeated_enemy_data.get_file().get_basename()
			enemy_name = enemy_name.replace("_data", "")
		
		GM.set_battle_result(winner == "hero", enemy_name)
		print("📝 Resultado guardado en GM - Victoria:", winner == "hero")
	
	await get_tree().create_timer(3.0).timeout
	
	if get_tree():
		print("🎬 Cambiando a LevelEnd...")
		get_tree().change_scene_to_file("res://scenes/transitions/level_end.tscn")

func update_round_ui():
	if round_label:
		round_label.text = "Round %d" % current_round
	
	if hero_wins_label:
		hero_wins_label.text = "Hero: %d" % hero_rounds_won
	
	if enemy_wins_label:
		enemy_wins_label.text = "Enemy: %d" % enemy_rounds_won
	
	print("📊 UI actualizada - Round:", current_round, "| Hero:", hero_rounds_won, "| Enemy:", enemy_rounds_won)
