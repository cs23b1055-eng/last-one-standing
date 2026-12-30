extends CharacterBody3D

const CharacterBuilder = preload("res://scripts/character_builder.gd")

@export var move_speed: float = 4.8
@export var sprint_speed: float = 7.2
@export var acceleration: float = 18.0
@export var friction: float = 14.0

var contestant_name: String = "You"
var is_player: bool = true
var is_eliminated: bool = false
var is_finished: bool = false
var is_active: bool = true
var has_crossed_finish: bool = false

# input
var input_dir: Vector2 = Vector2.ZERO
var wants_sprint: bool = false
var wants_block: bool = false
var dodge_requested: bool = false
var facing_yaw: float = 0.0

# combat
var health: float = 100.0
var stamina: float = 100.0
var stamina_regen_delay: float = 0.0
var attack_state: String = "none" # none, windup, active, recovery
var attack_type: String = "light"
var attack_timer: float = 0.0
var attack_hit_done: bool = false
var pending_hit_targets: Array = []
var current_attack_damage: float = 10.0
var stagger_timer: float = 0.0
var dodge_timer: float = 0.0
var iframe_timer: float = 0.0
var block_started_before_red: bool = false
var last_red_was_active: bool = false
var last_move_amount: float = 0.0
var last_action_was_attack: bool = false
var elimination_reason: String = ""

# movement tracking
var last_position: Vector3 = Vector3.ZERO
var movement_delta: float = 0.0
var step_timer: float = 0.0

@onready var model: Node3D = $Model
@onready var anim_player: AnimationPlayer = $Model/AnimationPlayer

func _enter_tree() -> void:
	CharacterBuilder.populate_model(self, Color(0.15, 0.75, 0.35), Color(0.95, 0.85, 0.2), false)
	var marker := get_node_or_null("PlayerMarker") as MeshInstance3D
	if marker and marker.mesh == null:
		var mm := PrismMesh.new()
		mm.size = Vector3(0.5, 0.2, 0.5)
		marker.mesh = mm
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color(1.0, 0.95, 0.2)
		mat.emission_enabled = true
		mat.emission = Color(1.0, 0.9, 0.2)
		mat.emission_energy_multiplier = 0.8
		marker.material_override = mat

func _ready() -> void:
	add_to_group("contestants")
	add_to_group("player")
	last_position = global_position

func is_alive() -> bool:
	return not is_eliminated

func get_health() -> float:
	return health

func get_stamina() -> float:
	return stamina

func set_active(active: bool) -> void:
	is_active = active
	if not active:
		velocity = Vector3.ZERO

func set_input_dir(dir: Vector2) -> void:
	input_dir = dir.limit_length(1.0)

func set_input(dir: Vector2, sprinting: bool, blocking: bool, dodging: bool, yaw: float) -> void:
	input_dir = dir.limit_length(1.0)
	wants_sprint = sprinting
	wants_block = blocking
	facing_yaw = yaw
	if dodging:
		dodge_requested = true

func try_attack(heavy: bool) -> void:
	if is_eliminated or not is_active: return
	if attack_state != "none": return
	if stagger_timer > 0.0 or dodge_timer > 0.0: return
	var cost := 30.0 if heavy else 12.0
	if stamina < cost: return
	attack_type = "heavy" if heavy else "light"
	current_attack_damage = 25.0 if heavy else 10.0
	stamina = maxf(0.0, stamina - cost)
	stamina_regen_delay = 0.7
	attack_state = "windup"
	attack_timer = 0.45 if heavy else 0.18
	attack_hit_done = false
	last_action_was_attack = true
	AudioManager.play_sfx("count_tick", 0.2)

func _start_dodge() -> void:
	if is_eliminated or dodge_timer > 0.0 or stagger_timer > 0.0: return
	if stamina < 25.0: return
	stamina = maxf(0.0, stamina - 25.0)
	stamina_regen_delay = 0.7
	dodge_timer = 0.35
	iframe_timer = 0.28
	AudioManager.play_sfx("step", 0.35)

func is_attacking() -> bool:
	return attack_state != "none"

func is_blocking() -> bool:
	# blocking allowed only if started before red
	return wants_block and attack_state == "none" and dodge_timer <= 0.0 and stagger_timer <= 0.0 and is_active and not is_eliminated

func is_dodging() -> bool:
	return dodge_timer > 0.0

func is_moving() -> bool:
	return Vector2(velocity.x, velocity.z).length() > 0.15 or movement_delta > 0.01

func is_violating_red_light() -> bool:
	if is_eliminated or not is_active:
		return false
	# blocking is allowed only if started before red
	if is_blocking():
		return not block_started_before_red
	# any movement or attack is violation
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
			# heavy breaks guard
			stagger_timer = 0.35
			health -= reduced
			AudioManager.play_sfx("eliminated", 0.5)
		else:
			AudioManager.play_sfx("step", 0.2)
		if stamina < 0: stamina = 0
	else:
		health -= damage
		stagger_timer = 0.35
		AudioManager.play_sfx("eliminated", 0.35)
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

func _physics_process(delta: float) -> void:
	if not is_active:
		return
	# timers
	if dodge_timer > 0.0:
		dodge_timer -= delta
	if iframe_timer > 0.0:
		iframe_timer -= delta
	if stagger_timer > 0.0:
		stagger_timer -= delta
	if stamina_regen_delay > 0.0:
		stamina_regen_delay -= delta
	else:
		if not wants_sprint and attack_state == "none" and not is_blocking():
			stamina = minf(100.0, stamina + 22.0 * delta)

	# track red-light block start
	var red_active := GameManager.is_red()
	if red_active and not last_red_was_active:
		block_started_before_red = is_blocking()
	if not red_active:
		block_started_before_red = false
	last_red_was_active = red_active

	# dodge trigger
	if dodge_requested:
		dodge_requested = false
		if not is_eliminated:
			_start_dodge()

	var can_control := not is_eliminated and not is_finished and stagger_timer <= 0.0
	var move_dir := Vector3.ZERO
	if can_control:
		# camera-relative movement
		var forward := Vector3(-sin(facing_yaw), 0, -cos(facing_yaw))
		var right := Vector3(cos(facing_yaw), 0, -sin(facing_yaw))
		move_dir = (forward * -input_dir.y + right * input_dir.x)
		if move_dir.length() > 1.0:
			move_dir = move_dir.normalized()
		# block slows movement
		var speed := move_speed
		if wants_sprint and stamina > 5.0 and move_dir.length() > 0.05 and attack_state == "none" and not is_blocking():
			speed = sprint_speed
			stamina = maxf(0.0, stamina - 14.0 * delta)
			stamina_regen_delay = 0.4
		elif is_blocking():
			speed = move_speed * 0.35
		if attack_state == "windup" or attack_state == "active":
			speed *= 0.25
		if attack_state == "recovery":
			speed *= 0.45
		if dodge_timer > 0.0:
			speed = 9.0
			if move_dir.length() < 0.05:
				move_dir = -model.global_transform.basis.z
				move_dir.y = 0
				move_dir = move_dir.normalized()
		if move_dir.length() > 0.05:
			move_dir = move_dir.normalized()
			velocity.x = move_toward(velocity.x, move_dir.x * speed, acceleration * delta)
			velocity.z = move_toward(velocity.z, move_dir.z * speed, acceleration * delta)
			var target_angle := atan2(move_dir.x, move_dir.z)
			model.rotation.y = lerp_angle(model.rotation.y, target_angle, 10.0 * delta)
			step_timer -= delta
			if step_timer <= 0.0:
				AudioManager.play_sfx("step", 0.22)
				step_timer = 0.34
		else:
			velocity.x = move_toward(velocity.x, 0.0, friction * delta)
			velocity.z = move_toward(velocity.z, 0.0, friction * delta)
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

func _update_attack(delta: float) -> void:
	if attack_state == "none":
		return
	attack_timer -= delta
	if attack_state == "windup":
		# pose hint
		model.scale = Vector3(1.0, 1.0, 1.0)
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
	# collect targets in front
	var range_m := 1.9 if attack_type == "heavy" else 1.6
	var facing := -model.global_transform.basis.z
	facing.y = 0
	facing = facing.normalized()
	for c in get_tree().get_nodes_in_group("contestants"):
		if c == self: continue
		if not c.has_method("is_alive") or not c.is_alive(): continue
		var to: Vector3 = c.global_position - global_position
		to.y = 0
		var dist := to.length()
		if dist > range_m: continue
		var dir := to.normalized()
		if facing.dot(dir) < 0.35: continue
		pending_hit_targets.append(c)
	AudioManager.play_sfx("step_heavy", 0.35)

func _update_anim(_delta: float) -> void:
	if anim_player == null:
		return
	var horizontal_speed := Vector2(velocity.x, velocity.z).length()
	var anim := "idle"
	if is_eliminated:
		anim = "eliminated"
	elif dodge_timer > 0.0:
		anim = "run"
	elif attack_state != "none":
		anim = "run" # fallback (no combat anims in procedural builder)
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
	var total := GameManager.start_z - GameManager.finish_z
	if total > 0.0:
		GameManager.player_progress = clampf((GameManager.start_z - global_position.z) / total, 0.0, 1.0)

func get_movement_delta() -> float:
	return movement_delta

func eliminate(reason: String = "Eliminated") -> void:
	if is_eliminated or is_finished:
		return
	is_eliminated = true
	velocity = Vector3.ZERO
	GameManager.register_elimination(true, reason)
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

func win_celebrate() -> void:
	is_finished = true
	velocity = Vector3.ZERO

func reset_for_round() -> void:
	has_crossed_finish = false
	velocity = Vector3.ZERO
	movement_delta = 0.0
	last_position = global_position
	attack_state = "none"
	attack_timer = 0.0
	pending_hit_targets.clear()

func mark_crossed_finish() -> void:
	has_crossed_finish = true

func _check_finish() -> void:
	if is_finished or is_eliminated:
		return
	if global_position.z <= GameManager.finish_z:
		mark_crossed_finish()
		is_finished = true
		GameManager.register_player_finish()
		win_celebrate()
