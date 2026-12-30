extends CharacterBody3D

const CharacterBuilder = preload("res://scripts/character_builder.gd")

@export var move_speed: float = 4.6
@export var acceleration: float = 14.0
@export var friction: float = 14.0

var contestant_name: String = "NPC"
var contestant_id: String = "npc"
var personality_name: String = "Opportunist"
var is_eliminated: bool = false
var is_finished: bool = false
var is_active: bool = true
var has_crossed_finish: bool = false

# stats
var health: float = 100.0
var stamina: float = 100.0
var stamina_regen_delay: float = 0.0

# movement
var velocity_target: Vector3 = Vector3.ZERO
var last_position: Vector3 = Vector3.ZERO
var movement_delta: float = 0.0
var step_timer: float = 0.0

# combat
var attack_state: String = "none" # none, windup, active, recovery
var attack_type: String = "light"
var attack_timer: float = 0.0
var attack_hit_done: bool = false
var pending_hit_targets: Array = []
var current_attack_damage: float = 10.0
var stagger_timer: float = 0.0
var dodge_timer: float = 0.0
var iframe_timer: float = 0.0
var block_active: bool = false
var block_started_before_red: bool = false
var last_red_was_active: bool = false

# ai
var rng := RandomNumberGenerator.new()
var target: Node3D = null
var target_eval_timer: float = 0.0
var decision_timer: float = 0.0
var attack_cooldown: float = 0.0
var red_reaction_delay: float = 0.0
var red_reaction_done: bool = false
var decided_stop_early: bool = false
var stop_early_margin: float = 0.6
var personality: Dictionary = {}
var mistake_rate: float = 0.06
var reaction_delay_base: float = 0.25
var aggression: float = 0.5
var block_dodge_skill: float = 0.4
var coordination: float = 0.5

@onready var model: Node3D = $Model
@onready var anim_player: AnimationPlayer = $Model/AnimationPlayer

func _enter_tree() -> void:
	CharacterBuilder.populate_model(self, Color(0.2, 0.55, 0.2), Color(0.15, 0.35, 0.15), false)

func _ready() -> void:
	add_to_group("contestants")
	add_to_group("npcs")
	rng.randomize()
	_apply_personality()
	last_position = global_position
	# randomize look a bit
	move_speed = personality.get("speed", 4.6) + rng.randf_range(-0.2, 0.2)

func _apply_personality() -> void:
	personality = {
		"Aggressive": {"speed":5.2,"reaction":0.32,"mistake":0.10,"aggression":0.85,"caution":0.2,"block":0.25,"dodge":0.2},
		"Cautious": {"speed":4.1,"reaction":0.18,"mistake":0.04,"aggression":0.25,"caution":0.9,"block":0.55,"dodge":0.35},
		"Opportunist": {"speed":4.8,"reaction":0.24,"mistake":0.07,"aggression":0.55,"caution":0.45,"block":0.35,"dodge":0.4},
		"Defender": {"speed":4.3,"reaction":0.22,"mistake":0.05,"aggression":0.35,"caution":0.7,"block":0.7,"dodge":0.3},
		"Strategist": {"speed":4.6,"reaction":0.16,"mistake":0.03,"aggression":0.5,"caution":0.6,"block":0.5,"dodge":0.45},
		"Bully": {"speed":5.0,"reaction":0.30,"mistake":0.09,"aggression":0.9,"caution":0.15,"block":0.2,"dodge":0.15},
	}.get(personality_name, {"speed":4.6,"reaction":0.25,"mistake":0.06,"aggression":0.5,"caution":0.5,"block":0.35,"dodge":0.3})
	var diff_react = GameManager.get_difficulty_value("reaction_delay", 0.28)
	var diff_aggr = GameManager.get_difficulty_value("aggression", 0.7)
	var diff_block = GameManager.get_difficulty_value("block_dodge_skill", 0.65)
	var diff_coord = GameManager.get_difficulty_value("coordination", 0.7)
	var diff_mistake = GameManager.get_difficulty_value("mistake_rate", 0.06)
	# blend personality with difficulty (difficulty scales behavior, not hidden stats)
	reaction_delay_base = lerpf(float(personality["reaction"]), diff_react, 0.5)
	mistake_rate = clampf(float(personality["mistake"]) * (diff_mistake / 0.06), 0.01, 0.4)
	aggression = clampf(lerpf(float(personality["aggression"]), diff_aggr, 0.4), 0.05, 1.0)
	block_dodge_skill = clampf(lerpf(float(personality["block"]), diff_block, 0.5), 0.05, 1.0)
	coordination = clampf(diff_coord, 0.05, 1.0)
	stop_early_margin = rng.randf_range(0.2, 1.2) + (1.0 - aggression) * 0.6
	move_speed = float(personality["speed"])

func is_alive() -> bool:
	return not is_eliminated

func get_health() -> float:
	return health
func get_stamina() -> float:
	return stamina

func mark_crossed_finish() -> void:
	has_crossed_finish = true

func reset_for_round() -> void:
	has_crossed_finish = false
	velocity = Vector3.ZERO
	movement_delta = 0.0
	last_position = global_position
	attack_state = "none"
	attack_timer = 0.0
	pending_hit_targets.clear()
	target = null
	decided_stop_early = false
	block_active = false

func is_attacking() -> bool:
	return attack_state != "none"
func is_blocking() -> bool:
	return block_active and attack_state == "none" and dodge_timer <= 0.0 and stagger_timer <= 0.0 and not is_eliminated
func is_moving() -> bool:
	return Vector2(velocity.x, velocity.z).length() > 0.15 or movement_delta > 0.01

func is_violating_red_light() -> bool:
	if is_eliminated or not is_active:
		return false
	if is_blocking():
		return not block_started_before_red
	if attack_state != "none":
		return true
	if movement_delta > 0.02:
		return true
	if Vector2(velocity.x, velocity.z).length() > 0.2:
		return true
	return false

func get_red_light_reason() -> String:
	if attack_state != "none":
		return "Attacked during RED LIGHT."
	return "Moved during RED LIGHT."

func consume_hit_targets() -> Array:
	var out := pending_hit_targets.duplicate()
	pending_hit_targets.clear()
	return out

func get_current_attack_damage() -> float:
	return current_attack_damage

func receive_hit(damage: float, attacker: Node) -> bool:
	if is_eliminated: return false
	if iframe_timer > 0.0: return false
	var blocked := is_blocking() and _is_facing_attacker(attacker)
	if blocked:
		var reduced: float = damage * 0.25
		stamina -= 18.0
		if stamina <= 20.0 and damage >= 20.0:
			stagger_timer = 0.35
			health -= reduced
		AudioManager.play_sfx("step", 0.15)
		if stamina < 0: stamina = 0
	else:
		health -= damage
		stagger_timer = 0.35
		AudioManager.play_sfx("eliminated", 0.25)
	stamina_regen_delay = 0.8
	if health <= 0.0:
		health = 0.0
		eliminate("Knocked out in combat.")
		return blocked
	return blocked

func _is_facing_attacker(attacker: Node) -> bool:
	if attacker == null or not (attacker is Node3D): return false
	var to_attacker: Vector3 = ((attacker as Node3D).global_position - global_position)
	to_attacker.y = 0
	if to_attacker.length() < 0.001: return true
	to_attacker = to_attacker.normalized()
	var facing := -model.global_transform.basis.z
	facing.y = 0
	if facing.length() < 0.001: return false
	facing = facing.normalized()
	return facing.dot(to_attacker) > 0.3

func eliminate(reason: String = "Eliminated") -> void:
	if is_eliminated or is_finished:
		return
	is_eliminated = true
	velocity = Vector3.ZERO
	GameManager.register_elimination(false, reason)
	GameManager.emit_signal("contestant_eliminated", contestant_id, contestant_name, false, reason)
	var tw := create_tween()
	tw.tween_property(model, "rotation:x", -1.2, 0.25)
	tw.parallel().tween_property(model, "position:y", 0.15, 0.25)
	_set_tint(Color(0.5, 0.2, 0.2, 1.0))

func _set_tint(color: Color) -> void:
	for node in model.find_children("*", "MeshInstance3D", true, false):
		var mi := node as MeshInstance3D
		if mi and mi.mesh:
			var mat := mi.get_active_material(0)
			if mat is StandardMaterial3D:
				var m := mat.duplicate()
				m.albedo_color = color
				mi.set_surface_override_material(0, m)

func _physics_process(delta: float) -> void:
	if not is_active:
		return
	if dodge_timer > 0.0: dodge_timer -= delta
	if iframe_timer > 0.0: iframe_timer -= delta
	if stagger_timer > 0.0: stagger_timer -= delta
	if attack_cooldown > 0.0: attack_cooldown -= delta
	if decision_timer > 0.0: decision_timer -= delta
	if target_eval_timer > 0.0: target_eval_timer -= delta
	if stamina_regen_delay > 0.0:
		stamina_regen_delay -= delta
	else:
		stamina = minf(100.0, stamina + 20.0 * delta)

	var red_active := GameManager.is_red()
	if red_active and not last_red_was_active:
		# new red light: decide reaction
		red_reaction_delay = _compute_red_reaction_delay()
		red_reaction_done = false
		block_started_before_red = is_blocking()
		# some personalities will make mistakes
	if not red_active:
		block_started_before_red = false
		red_reaction_done = false
		decided_stop_early = false
	last_red_was_active = red_active

	if is_eliminated or is_finished:
		_apply_stop(delta)
		_update_anim(delta)
		_track_movement()
		return

	var move_vec := Vector3.ZERO
	var wants_block := false
	var wants_attack := false
	var wants_heavy := false

	if GameManager.is_green():
		# green light behavior
		var time_left := GameManager.phase_timer
		# decide stop early?
		if not decided_stop_early and time_left < stop_early_margin and rng.randf() < (0.2 + (1.0 - aggression) * 0.5):
			decided_stop_early = true
		if decided_stop_early:
			move_vec = Vector3.ZERO
		else:
			# movement: go toward finish line, but also engage in combat
			_pick_target_if_needed()
			move_vec = _decide_green_move(time_left)
			# combat decisions
			if target != null and is_instance_valid(target) and target.has_method("is_alive") and target.is_alive():
				var dist := global_position.distance_to(target.global_position)
				if dist < 2.2 and attack_cooldown <= 0.0 and attack_state == "none" and stagger_timer <= 0.0:
					# limit attackers on player
					if target.is_in_group("player"):
						if _count_npcs_attacking_player() >= 2 and rng.randf() < 0.7:
							wants_attack = false
						else:
							wants_attack = rng.randf() < aggression
					else:
						wants_attack = rng.randf() < (aggression * 0.7)
					if wants_attack:
						wants_heavy = rng.randf() < (aggression * 0.35)
				# defend
				if dist < 2.5 and rng.randf() < block_dodge_skill * 0.08:
					wants_block = true
	elif GameManager.is_red():
		# red light: must stop; but reaction delay / mistakes may happen
		red_reaction_delay -= delta
		if red_reaction_delay > 0.0 and not red_reaction_done:
			# still moving due to reaction delay (may cause violation)
			move_vec = _decide_green_move(0.0) * 0.6
			if rng.randf() < mistake_rate * 0.02:
				wants_attack = true # mistake
		else:
			red_reaction_done = true
			move_vec = Vector3.ZERO
			wants_block = false
			wants_attack = false
			# occasional panic mistake: small movement
			if rng.randf() < mistake_rate * 0.01:
				move_vec = Vector3(rng.randf_range(-0.2,0.2), 0, rng.randf_range(-0.1,0.1))

	# apply dodge occasionally
	if dodge_timer <= 0.0 and stagger_timer <= 0.0 and target != null and is_instance_valid(target):
		var dist_t := global_position.distance_to(target.global_position)
		if dist_t < 2.0 and rng.randf() < block_dodge_skill * 0.01 and stamina >= 25.0 and GameManager.is_green():
			dodge_timer = 0.35
			iframe_timer = 0.28
			stamina -= 25.0
			stamina_regen_delay = 0.7

	# execute attack
	if wants_attack and attack_state == "none" and stamina >= (30.0 if wants_heavy else 12.0) and stagger_timer <= 0.0 and dodge_timer <= 0.0:
		_start_attack(wants_heavy)

	block_active = wants_block and not is_attacking() and dodge_timer <= 0.0 and stagger_timer <= 0.0

	# move
	var speed := move_speed
	if block_active:
		speed *= 0.35
	if attack_state == "windup" or attack_state == "active":
		speed *= 0.2
	if attack_state == "recovery":
		speed *= 0.4
	if dodge_timer > 0.0:
		speed = 8.5
	if stagger_timer > 0.0:
		speed = 0.0
	if move_vec.length() > 0.05 and stagger_timer <= 0.0:
		move_vec = move_vec.normalized()
		velocity.x = move_toward(velocity.x, move_vec.x * speed, acceleration * delta)
		velocity.z = move_toward(velocity.z, move_vec.z * speed, acceleration * delta)
		var target_angle := atan2(move_vec.x, move_vec.z)
		model.rotation.y = lerp_angle(model.rotation.y, target_angle, 8.0 * delta)
		step_timer -= delta
		if step_timer <= 0.0:
			AudioManager.play_sfx("step", 0.08)
			step_timer = 0.38
	else:
		velocity.x = move_toward(velocity.x, 0.0, friction * delta)
		velocity.z = move_toward(velocity.z, 0.0, friction * delta)

	if not is_on_floor():
		velocity.y -= 18.0 * delta
	else:
		velocity.y = 0.0

	move_and_slide()
	global_position.x = clampf(global_position.x, -8.5, 8.5)
	global_position.z = clampf(global_position.z, GameManager.finish_z - 1.0, GameManager.start_z + 2.0)

	_update_attack(delta)
	_update_anim(delta)
	_track_movement()
	_check_finish()

func _apply_stop(delta: float) -> void:
	velocity.x = move_toward(velocity.x, 0.0, friction * delta)
	velocity.z = move_toward(velocity.z, 0.0, friction * delta)
	if not is_on_floor(): velocity.y -= 18.0 * delta
	else: velocity.y = 0.0
	move_and_slide()

func _decide_green_move(_time_left: float) -> Vector3:
	var dir := Vector3.ZERO
	# base goal: move toward finish line
	if not GameManager.showdown_active and not has_crossed_finish:
		dir.z = -1.0
		dir.x = rng.randf_range(-0.25, 0.25) * (1.0 - coordination * 0.5)
	# if has target nearby, bias toward them depending on personality
	if target != null and is_instance_valid(target) and target.has_method("is_alive") and target.is_alive():
		var to_t := target.global_position - global_position
		to_t.y = 0
		var dist := to_t.length()
		if GameManager.showdown_active:
			# in showdown, focus on fight
			if dist > 1.6:
				dir = to_t.normalized()
			else:
				# circle a bit
				dir = to_t.normalized() * 0.2 + Vector3(-to_t.z, 0, to_t.x).normalized() * 0.3
		else:
			# normal: sometimes engage if close or aggressive
			if dist < 3.0 and rng.randf() < aggression * 0.6:
				if dist > 1.5:
					dir = (dir * 0.4 + to_t.normalized() * 0.8).normalized()
				else:
					dir = (dir * 0.2 + to_t.normalized() * 0.3).normalized()
			elif dist < 1.8:
				# avoid overlap
				dir = (dir + (-to_t.normalized()) * 0.4).normalized()
	# avoid walls
	if global_position.x < -7.5: dir.x += 0.5
	if global_position.x > 7.5: dir.x -= 0.5
	return dir

func _pick_target_if_needed() -> void:
	if target_eval_timer > 0.0 and target != null and is_instance_valid(target) and target.has_method("is_alive") and target.is_alive():
		return
	target_eval_timer = rng.randf_range(0.8, 1.8)
	var best: Node3D = null
	var best_score := -99999.0
	var player_target_count := _count_npcs_attacking_player()
	for c in get_tree().get_nodes_in_group("contestants"):
		if c == self: continue
		if not c.has_method("is_alive") or not c.is_alive(): continue
		var dist := global_position.distance_to(c.global_position)
		var score := -dist * 0.2
		# prefer low health
		if c.has_method("get_health"):
			score += (100.0 - float(c.call("get_health"))) * 0.01
		# prefer player sometimes (but respect cap)
		if c.is_in_group("player"):
			if player_target_count >= 2 and coordination > 0.4:
				score -= 3.0
			if personality_name == "Bully":
				score += 2.0
			if personality_name == "Aggressive":
				score += 1.0
		else:
			# NPCs fight each other too
			score += 0.3
		# opportunist likes weak/close
		if personality_name == "Opportunist" and c.has_method("get_health") and float(c.call("get_health")) < 40:
			score += 2.5
		# cautious avoids strong clusters
		if personality_name == "Cautious" and dist < 2.0:
			score -= 1.0
		if GameManager.showdown_active:
			score = -dist
		if score > best_score:
			best_score = score
			best = c
	target = best

func _count_npcs_attacking_player() -> int:
	var n := 0
	for c in get_tree().get_nodes_in_group("npcs"):
		if c == self: continue
		if not c.has_method("is_alive") or not c.is_alive(): continue
		if c.get("target") != null and is_instance_valid(c.get("target")) and c.get("target").is_in_group("player"):
			var d = c.global_position.distance_to(c.get("target").global_position)
			if d < 3.0:
				n += 1
	return n

func _compute_red_reaction_delay() -> float:
	var d := reaction_delay_base + rng.randf_range(-0.05, 0.08)
	# personality mistakes
	if rng.randf() < mistake_rate:
		d += rng.randf_range(0.15, 0.6)
	if personality_name == "Aggressive" or personality_name == "Bully":
		if rng.randf() < 0.15:
			d += rng.randf_range(0.1, 0.35)
	if personality_name == "Strategist":
		d *= 0.7
	return maxf(0.02, d)

func _start_attack(heavy: bool) -> void:
	if attack_state != "none": return
	attack_type = "heavy" if heavy else "light"
	current_attack_damage = 25.0 if heavy else 10.0
	var cost := 30.0 if heavy else 12.0
	if stamina < cost: return
	stamina -= cost
	stamina_regen_delay = 0.7
	attack_state = "windup"
	attack_timer = 0.45 if heavy else 0.18
	attack_hit_done = false
	attack_cooldown = rng.randf_range(0.6, 1.4)

func _update_attack(delta: float) -> void:
	if attack_state == "none": return
	attack_timer -= delta
	if attack_state == "windup":
		if attack_timer <= 0.0:
			attack_state = "active"
			attack_timer = 0.14 if attack_type == "heavy" else 0.12
			attack_hit_done = false
	elif attack_state == "active":
		if not attack_hit_done:
			_perform_hit()
			attack_hit_done = true
		if attack_timer <= 0.0:
			attack_state = "recovery"
			attack_timer = 0.42 if attack_type == "heavy" else 0.28
	elif attack_state == "recovery":
		if attack_timer <= 0.0:
			attack_state = "none"

func _perform_hit() -> void:
	var range_m := 1.9 if attack_type == "heavy" else 1.6
	var facing := -model.global_transform.basis.z
	facing.y = 0
	if facing.length() < 0.001: return
	facing = facing.normalized()
	for c in get_tree().get_nodes_in_group("contestants"):
		if c == self: continue
		if not c.has_method("is_alive") or not c.is_alive(): continue
		var to: Vector3 = c.global_position - global_position
		to.y = 0
		var dist := to.length()
		if dist > range_m: continue
		var dirv := to.normalized()
		if facing.dot(dirv) < 0.35: continue
		pending_hit_targets.append(c)
	AudioManager.play_sfx("step_heavy", 0.18)

func _update_anim(_delta: float) -> void:
	if anim_player == null: return
	var horizontal_speed := Vector2(velocity.x, velocity.z).length()
	var anim := "idle"
	if is_eliminated:
		anim = "eliminated"
	elif horizontal_speed > 0.3:
		anim = "run"
	if anim_player.has_animation(anim) and anim_player.current_animation != anim:
		anim_player.play(anim)
	if anim == "run":
		anim_player.speed_scale = clampf(horizontal_speed / move_speed, 0.8, 1.6)
	else:
		anim_player.speed_scale = 1.0

func _track_movement() -> void:
	var horiz := Vector2(global_position.x - last_position.x, global_position.z - last_position.z).length()
	movement_delta = horiz
	last_position = global_position

func _check_finish() -> void:
	if is_finished or is_eliminated: return
	if GameManager.showdown_active: return
	if global_position.z <= GameManager.finish_z:
		mark_crossed_finish()
		# NPC safe for round, can keep moving/fighting a bit but marked safe
