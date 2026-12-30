extends SceneTree

var checks: Array[String] = []
var errors: Array[String] = []

func check(cond: bool, label: String) -> void:
	if cond:
		checks.append(label)
		print("PASS: " + label)
	else:
		errors.append(label)
		print("FAIL: " + label)

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var CB = preload("res://scripts/character_builder.gd")
	var root_model := CB.build_character(Color(0.15, 0.6, 0.3), Color(0.9, 0.8, 0.2), false)
	check(root_model.get_node_or_null("HeadPivot") != null, "HeadPivot exists")
	check(root_model.get_node_or_null("ArmPivot_L/ForearmPivot_L") != null, "Forearm pivot exists")
	check(root_model.get_node_or_null("LegPivot_R/KneePivot_R") != null, "Knee pivot exists")
	check(root_model.get_node_or_null("NumberFront") != null, "Number badge exists")
	check(root_model.get_node_or_null("Skin_Head/EyeIris_0") == null, "Face geometry uses named eyes")
	var anim := root_model.get_node_or_null("AnimationPlayer") as AnimationPlayer
	check(anim != null, "AnimationPlayer exists")
	for name in ["idle", "run", "walk", "stop", "nervous", "attack", "guard", "dodge", "stagger", "eliminated", "victory"]:
		check(anim != null and anim.has_animation(name), "Animation '%s' exists" % name)
	var mats := 0
	for n in root_model.find_children("*", "MeshInstance3D", true, false):
		if (n as MeshInstance3D).material_override is ShaderMaterial:
			mats += 1
	check(mats >= 10, "Custom shader materials applied (%d meshes)" % mats)
	CB.customize(root_model, {
		"body_color": Color(0.2, 0.5, 0.8), "skin_color": Color(0.7, 0.5, 0.35),
		"hair_style": 3, "height_scale": 1.05, "contestant_number": 17
	})
	check(root_model.get_node_or_null("HeadPivot/HairRoot/Hair_Spike_0") != null, "Hairstyle variant applied")
	check(root_model.get_node_or_null("NumberFront").material_override is StandardMaterial3D, "Unique number material applied")

	var doll := CB.build_character(Color(0.86, 0.5, 0.14), Color(0.85, 0.18, 0.18), true)
	check(doll.get_node_or_null("Skirt") != null, "Doll dress built")
	check(doll.get_node_or_null("HeadPivot/DollEyeGlow_1") != null, "Doll emissive eyes built")
	check(doll.get_node_or_null("HeadPivot/HairRoot/Hair_Braid_-1") != null, "Doll braids built")
	CB.set_doll_alert(doll, 1.0)
	var eye_mat := doll.get_node_or_null("HeadPivot/DollEyeGlow_1").material_override as ShaderMaterial
	check(eye_mat.get_shader_parameter("emission_boost") > 1.0, "Doll eye alert glow responds")

	# Verify animation tracks target valid nodes
	for a_name in ["idle", "run", "walk", "attack", "victory"]:
		var a := anim.get_animation(a_name)
		var ok := true
		for i in a.get_track_count():
			var p := String(a.track_get_path(i))
			var parts := p.split(":")
			var node_path := parts[0]
			var node := root_model.get_node_or_null(NodePath(node_path))
			if node == null:
				ok = false
				print("  MISSING TRACK TARGET: ", a_name, " -> ", p)
		check(ok, "Animation '%s' tracks resolve to real nodes" % a_name)

	print("\n=== SUMMARY: %d passed, %d failed ===" % [checks.size(), errors.size()])
	for e in errors:
		print("FAIL: " + e)
	quit(errors.size() > 0)
