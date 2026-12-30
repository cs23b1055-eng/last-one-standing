extends Node3D

const CharacterBuilder = preload("res://scripts/character_builder.gd")
const TextureFactory = preload("res://scripts/texture_factory.gd")

signal turn_complete(is_looking: bool)

@export var look_away_rotation_y: float = PI # facing the tree (away from players)
@export var look_at_rotation_y: float = 0.0  # facing players (model forward is +Z)

var is_looking_at_players: bool = false
var is_turning: bool = false
var alert_level: float = 0.0

@onready var head_pivot: Node3D = $Model/HeadPivot
@onready var body: Node3D = $Model
@onready var anim_player: AnimationPlayer = $Model/AnimationPlayer
@onready var beacons: Array[MeshInstance3D] = []

var base_head_rotation: Vector3 = Vector3.ZERO
var scan_time: float = 0.0

func _enter_tree() -> void:
	CharacterBuilder.populate_model(self, Color(0.86, 0.5, 0.14), Color(0.85, 0.18, 0.18), true)
	var platform := get_node_or_null("Platform") as MeshInstance3D
	if platform and platform.material_override == null:
		var pmat := StandardMaterial3D.new()
		pmat.albedo_color = Color(0.22, 0.2, 0.26)
		pmat.roughness = 0.62
		pmat.metallic = 0.25
		platform.material_override = pmat
	# Emissive platform ring
	var ring := MeshInstance3D.new()
	ring.name = "PlatformRing"
	var rm := TorusMesh.new()
	rm.inner_radius = 1.72
	rm.outer_radius = 1.92
	ring.mesh = rm
	var glow := ShaderMaterial.new()
	glow.shader = load("res://shaders/glow_trim.gdshader")
	glow.set_shader_parameter("glow_color", Color(0.35, 1.0, 0.45))
	glow.set_shader_parameter("intensity", 0.8)
	glow.set_shader_parameter("pulse_speed", 2.2)
	glow.set_shader_parameter("pulse_amount", 0.15)
	ring.material_override = glow
	ring.position = Vector3(0, 0.6, 0)
	platform.add_child(ring)
	beacons.append(ring)

	# Large gnarled tree behind the doll (iconic landmark)
	var tree := get_node_or_null("Tree")
	if tree and tree.get_child_count() == 0:
		_build_tree(tree)

func _build_tree(tree: Node3D) -> void:
	var bark := StandardMaterial3D.new()
	bark.albedo_color = Color(0.24, 0.16, 0.12)
	bark.roughness = 0.95
	bark.albedo_texture = TextureFactory.get_texture("ground")
	var trunk := MeshInstance3D.new()
	var tm := CylinderMesh.new()
	tm.top_radius = 0.55
	tm.bottom_radius = 1.05
	tm.height = 7.5
	trunk.mesh = tm
	trunk.material_override = bark
	trunk.position = Vector3(0, 3.7, 0)
	tree.add_child(trunk)

	for i in range(4):
		var branch := MeshInstance3D.new()
		var bm := CylinderMesh.new()
		bm.top_radius = 0.16
		bm.bottom_radius = 0.35
		bm.height = 3.6
		branch.mesh = bm
		branch.material_override = bark
		var a := float(i) * TAU / 4.0 + 0.4
		branch.position = Vector3(cos(a) * 1.1, 5.2 + (i % 2) * 0.8, sin(a) * 1.1)
		branch.rotation = Vector3(sin(a) * 0.65, 0, -cos(a) * 0.65)
		tree.add_child(branch)

	var leaf_colors := [Color(0.09, 0.26, 0.14), Color(0.12, 0.34, 0.16), Color(0.16, 0.4, 0.18)]
	for i in range(7):
		var leaves := MeshInstance3D.new()
		var lm := SphereMesh.new()
		lm.radius = 2.2 - float(i % 3) * 0.35
		lm.height = 2.8 - float(i % 3) * 0.35
		leaves.mesh = lm
		var mat := StandardMaterial3D.new()
		mat.albedo_color = leaf_colors[i % 3]
		mat.roughness = 0.94
		leaves.material_override = mat
		var a := float(i) * TAU / 7.0
		leaves.position = Vector3(cos(a) * 1.9, 7.0 + (i % 3) * 0.75, sin(a) * 1.9)
		leaves.scale = Vector3(1.15, 0.8, 1.15)
		tree.add_child(leaves)

	# Red warning beacons in the branches
	for side in [-1, 1]:
		var beacon := MeshInstance3D.new()
		var bm := SphereMesh.new()
		bm.radius = 0.22
		bm.height = 0.4
		beacon.mesh = bm
		var bmat := ShaderMaterial.new()
		bmat.shader = load("res://shaders/glow_trim.gdshader")
		bmat.set_shader_parameter("glow_color", Color(1.0, 0.15, 0.12))
		bmat.set_shader_parameter("intensity", 0.25)
		bmat.set_shader_parameter("pulse_speed", 5.0)
		bmat.set_shader_parameter("pulse_amount", 0.5)
		beacon.material_override = bmat
		beacon.position = Vector3(side * 2.4, 5.6, 1.4)
		tree.add_child(beacon)
		beacons.append(beacon)

func _ready() -> void:
	is_looking_at_players = false
	if head_pivot:
		head_pivot.rotation.y = look_away_rotation_y
		base_head_rotation = head_pivot.rotation
	if anim_player and anim_player.has_animation("idle"):
		anim_player.play("idle")
	set_alert(0.0)

func set_alert(alert: float, final_five: bool = false) -> void:
	alert_level = clampf(alert, 0.0, 1.0)
	CharacterBuilder.set_doll_alert(body, alert_level)
	for b in beacons:
		if is_instance_valid(b) and b.material_override is ShaderMaterial:
			var m := b.material_override as ShaderMaterial
			if b.name == "PlatformRing":
				m.set_shader_parameter("glow_color", Color(1.0, 0.16, 0.12) if alert_level > 0.5 else Color(0.35, 1.0, 0.45))
				m.set_shader_parameter("intensity", 1.3 + alert_level * 1.2)
				m.set_shader_parameter("pulse_speed", 6.0 if final_five else 3.0)
			else:
				m.set_shader_parameter("intensity", 0.25 + alert_level * (2.0 if final_five else 1.3))

func face_away(immediate: bool = false) -> void:
	is_looking_at_players = false
	_turn_to(look_away_rotation_y, immediate)

func face_players(immediate: bool = false) -> void:
	is_looking_at_players = true
	_turn_to(look_at_rotation_y, immediate)

func _turn_to(target_y: float, immediate: bool) -> void:
	if head_pivot == null:
		return
	is_turning = true
	var tw := create_tween()
	tw.set_ease(Tween.EASE_IN_OUT)
	tw.set_trans(Tween.TRANS_CUBIC)
	var duration := 0.05 if immediate else 0.3
	if not immediate:
		AudioManager.play_sfx("servo", 0.8)
	if not immediate and target_y == look_at_rotation_y:
		# Fast snap with slight mechanical overshoot, synchronized with red-light grace
		duration = 0.26
		tw.tween_property(head_pivot, "rotation:y", target_y + 0.12, duration * 0.65)
		tw.tween_property(head_pivot, "rotation:y", target_y, duration * 0.35)
	else:
		tw.tween_property(head_pivot, "rotation:y", target_y, duration)
	# Subtle torso follow-through: body turns slightly, never breaking the head pivot logic
	var body_target := 0.14 if target_y == look_at_rotation_y else -0.05
	tw.parallel().tween_property(body, "rotation:y", body_target, duration + 0.12)
	tw.finished.connect(func():
		is_turning = false
		emit_signal("turn_complete", is_looking_at_players)
	)

func _process(delta: float) -> void:
	if head_pivot == null or is_turning:
		return
	if anim_player and anim_player.current_animation == "scan":
		return
	scan_time += delta
	if is_looking_at_players:
		# Slow scanning tilt: eyes sweep across contestants
		head_pivot.rotation.z = sin(scan_time * 1.7) * 0.055
		head_pivot.rotation.x = 0.06 + sin(scan_time * 1.1) * 0.025
	else:
		head_pivot.rotation.z = lerp(head_pivot.rotation.z, 0.0, clampf(delta * 5.0, 0.0, 1.0))
		head_pivot.rotation.x = lerp(head_pivot.rotation.x, 0.0, clampf(delta * 5.0, 0.0, 1.0))

func play_count_pose() -> void:
	if anim_player and anim_player.has_animation("count"):
		anim_player.play("count")

func play_scan_pose() -> void:
	if anim_player and anim_player.has_animation("scan"):
		anim_player.play("scan")

func play_idle_pose() -> void:
	if anim_player and anim_player.has_animation("idle"):
		anim_player.play("idle")

func get_is_looking_at_players() -> bool:
	return is_looking_at_players
