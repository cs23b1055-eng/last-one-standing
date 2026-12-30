extends Node3D

const CharacterBuilder = preload("res://scripts/character_builder.gd")

@onready var camera: Camera3D = $Camera3D
@onready var narrator_label: RichTextLabel = %NarratorLabel
@onready var skip_button: Button = %SkipButton
@onready var start_button: Button = %StartButton
@onready var title_label: Label = %TitleLabel
@onready var overlay: ColorRect = %OverlayFade

var lines: Array[String] = [
	"Welcome, contestants.",
	"You are entering the final survival challenge.",
	"When the doll counts, you may run.",
	"But when she turns around... you MUST freeze.",
	"Every ten seconds, your fate will be decided.",
	"Move when you shouldn't, and you're eliminated.",
	"Reach the finish line. Survive the others.",
	"Only ONE contestant can win.",
	"Let the game begin."
]

var current_line: int = 0
var char_index: int = 0
var typing: bool = false
var line_timer: float = 0.0
var char_timer: float = 0.0
var finished: bool = false
var intro_time: float = 0.0
var contestants: Array[Node3D] = []

func _ready() -> void:
	_build_scene()
	AudioManager.play_music("tense")
	AudioManager.start_ambience(true)
	AudioManager.set_crowd_level(0.25)
	skip_button.pressed.connect(_on_skip)
	start_button.pressed.connect(_on_start)
	start_button.visible = false
	title_label.modulate.a = 0.0
	overlay.modulate.a = 1.0
	narrator_label.text = ""
	var tw := create_tween()
	tw.tween_property(overlay, "modulate:a", 0.0, 1.0)
	tw.tween_interval(0.4)
	tw.tween_callback(func(): _start_typing())
	_animate_camera()
	_animate_contestants()
	var tw2 := create_tween()
	tw2.tween_interval(0.6)
	tw2.tween_property(title_label, "modulate:a", 1.0, 1.2)

func _build_scene() -> void:
	# Ground
	var ground := MeshInstance3D.new()
	var gm := BoxMesh.new()
	gm.size = Vector3(34, 1, 80)
	ground.mesh = gm
	var gmat := StandardMaterial3D.new()
	gmat.albedo_color = Color(0.2, 0.32, 0.18)
	gmat.roughness = 0.95
	ground.material_override = gmat
	ground.position = Vector3(0, -0.5, -16)
	add_child(ground)

	# Track
	var track := MeshInstance3D.new()
	var tm := BoxMesh.new()
	tm.size = Vector3(18, 0.05, 70)
	track.mesh = tm
	var tmat := StandardMaterial3D.new()
	tmat.albedo_color = Color(0.45, 0.33, 0.24)
	tmat.roughness = 0.9
	track.material_override = tmat
	track.position = Vector3(0, 0.01, -16)
	add_child(track)

	# Side fences + trees
	for side in [-1, 1]:
		var fence := MeshInstance3D.new()
		var fm := BoxMesh.new()
		fm.size = Vector3(0.3, 2.0, 74)
		fence.mesh = fm
		var fmat := StandardMaterial3D.new()
		fmat.albedo_color = Color(0.3, 0.25, 0.2)
		fence.material_override = fmat
		fence.position = Vector3(side * 9.5, 1.0, -16)
		add_child(fence)
		for z in [-2, -14, -26, -38, -50]:
			_make_tree(Vector3(side * 12.5, 0, z), z * 0.1)

	# Giant doll facing away toward tree
	var doll: Node3D = load("res://scenes/doll.tscn").instantiate()
	doll.position = Vector3(0, 0, -24)
	add_child(doll)
	# dramatic red spotlight on doll
	var spot := OmniLight3D.new()
	spot.position = Vector3(0, 7, -20)
	spot.light_color = Color(1.0, 0.3, 0.2)
	spot.light_energy = 2.5
	spot.omni_range = 22.0
	add_child(spot)

	# Contestants entering (4 rows x 5)
	for row in range(4):
		for col in range(5):
			var c := Node3D.new()
			var model := CharacterBuilder.build_character(Color(0.16, 0.68, 0.34), Color(0.3, 0.8, 0.4), false)
			model.name = "Model"
			c.add_child(model)
			c.position = Vector3((col - 2) * 2.1, 0, 4.0 + row * 2.0 + 14.0)
			add_child(c)
			contestants.append(c)

func _make_tree(pos: Vector3, seed: float) -> void:
	var trunk := MeshInstance3D.new()
	var tm := CylinderMesh.new()
	tm.top_radius = 0.25
	tm.bottom_radius = 0.35
	tm.height = 2.2
	trunk.mesh = tm
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.4, 0.25, 0.15)
	trunk.material_override = mat
	trunk.position = pos + Vector3(0, 1.1, 0)
	add_child(trunk)
	var leaves := MeshInstance3D.new()
	var lm := SphereMesh.new()
	lm.radius = 1.4
	lm.height = 1.9
	leaves.mesh = lm
	var lmat := StandardMaterial3D.new()
	lmat.albedo_color = Color(0.1 + abs(sin(seed)) * 0.08, 0.4, 0.14)
	leaves.material_override = lmat
	leaves.position = pos + Vector3(0, 2.9, 0)
	add_child(leaves)

func _animate_camera() -> void:
	camera.position = Vector3(-7, 4.0, 12)
	camera.look_at(Vector3(0, 1.5, 4), Vector3.UP)
	var tw := create_tween()
	tw.set_parallel(true)
	tw.tween_property(camera, "position:x", 5.0, 16.0).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tw.tween_property(camera, "position:y", 5.5, 16.0).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tw.tween_property(camera, "position:z", 0.0, 16.0).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)

func _animate_contestants() -> void:
	for i in contestants.size():
		var c := contestants[i]
		var target := Vector3((i % 5 - 2) * 2.0, 0, 2.0 + (i / 5) * 1.6)
		var tw := create_tween()
		tw.tween_interval(0.2 + (i % 5) * 0.12 + (i / 5) * 0.25)
		tw.tween_property(c, "position", target, 2.4).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
		var anim := c.get_node_or_null("Model/AnimationPlayer")
		if anim:
			tw.tween_callback(func(): anim.play("run"))
			tw.tween_interval(2.4)
			tw.tween_callback(func(): anim.play("idle"))

func _start_typing() -> void:
	current_line = 0
	char_index = 0
	typing = true
	narrator_label.text = ""
	line_timer = 0.0
	char_timer = 0.0

func _process(delta: float) -> void:
	intro_time += delta
	var look_target := Vector3(0, 2.8, lerpf(2.0, -20.0, clampf(intro_time / 14.0, 0.0, 1.0)))
	camera.look_at(look_target, Vector3.UP)

	if not typing or finished:
		return
	if current_line >= lines.size():
		_finish_intro()
		return
	char_timer -= delta
	var current_text := lines[current_line]
	if char_index < current_text.length():
		if char_timer <= 0.0:
			char_index += 1
			narrator_label.text = "[center]" + current_text.substr(0, char_index) + "[/center]"
			char_timer = 0.032
			AudioManager.play_sfx("type", 0.14 if char_index % 5 != 0 else 0.26)
	else:
		line_timer += delta
		if line_timer > 1.3:
			line_timer = 0.0
			char_index = 0
			current_line += 1
			if current_line >= lines.size():
				_finish_intro()
			else:
				narrator_label.text = ""

func _finish_intro() -> void:
	if finished:
		return
	finished = true
	typing = false
	narrator_label.text = "[center][b]ONLY ONE SURVIVES.[/b][/center]"
	start_button.visible = true
	start_button.modulate.a = 0.0
	var tw := create_tween()
	tw.tween_property(start_button, "modulate:a", 1.0, 0.5)

func _on_skip() -> void:
	AudioManager.play_sfx("button")
	_go_to_game()

func _on_start() -> void:
	AudioManager.play_sfx("button")
	_go_to_game()

func _go_to_game() -> void:
	if is_inside_tree():
		get_tree().change_scene_to_file("res://scenes/game.tscn")
