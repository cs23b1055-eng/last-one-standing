extends RefCounted

# Builds fully detailed stylized contestants and the giant robotic doll from
# optimized primitive meshes, shared procedural textures and custom spatial
# shaders. Existing node names (HeadPivot, ArmPivot_*, LegPivot_*, Accent,
# AnimationPlayer) are preserved so controllers and animations stay compatible.

const TextureFactory = preload("res://scripts/texture_factory.gd")
const CHARACTER_SHADER := "res://shaders/stylized_character.gdshader"
const DOLL_SHADER := "res://shaders/doll_porcelain.gdshader"

static var material_cache: Dictionary = {}

static func populate_model(parent: Node3D, body_color: Color, accent_color: Color, is_doll: bool = false) -> Node3D:
	var model := parent.get_node_or_null("Model") as Node3D
	if model == null:
		model = Node3D.new()
		model.name = "Model"
		parent.add_child(model)
		model.owner = parent.owner
	if model.get_child_count() == 0:
		if not is_doll and ResourceLoader.exists("res://assets/models/contestant.glb"):
			var ok := _populate_from_glb(model, "res://assets/models/contestant.glb", body_color, accent_color)
			if not ok:
				_populate(model, body_color, accent_color, is_doll)
		else:
			_populate(model, body_color, accent_color, is_doll)
	return model

static func _populate_from_glb(model: Node3D, path: String, body_color: Color, accent_color: Color) -> bool:
	var packed := load(path) as PackedScene
	if packed == null:
		return false
	var inst := packed.instantiate()
	if inst == null:
		return false
	inst.name = "ImportedModel"
	model.add_child(inst)
	# scale/rotate to fit our game (Godot demo character faces -Z in its own space; adjust)
	inst.scale = Vector3.ONE * 1.0
	# find AnimationPlayer
	var anim: AnimationPlayer = inst.find_child("AnimationPlayer", true, false)
	if anim:
		var wrapper := AnimationPlayer.new()
		wrapper.name = "AnimationPlayer"
		# copy animations and alias common names
		var lib := AnimationLibrary.new()
		for aname in anim.get_animation_list():
			var a := anim.get_animation(aname)
			if a:
				lib.add_animation(aname, a.duplicate(true))
				var lower := String(aname).to_lower()
				if lower.find("idle") != -1 and not lib.has_animation("idle"):
					lib.add_animation("idle", a.duplicate(true))
				if (lower.find("run") != -1 or lower.find("walk") != -1) and not lib.has_animation("run"):
					lib.add_animation("run", a.duplicate(true))
				if lower.find("jump") != -1 and not lib.has_animation("eliminated"):
					lib.add_animation("eliminated", a.duplicate(true))
		# ensure required names exist
		if not lib.has_animation("idle") and lib.get_animation_list().size() > 0:
			var first = anim.get_animation(anim.get_animation_list()[0])
			if first: lib.add_animation("idle", first.duplicate(true))
		if not lib.has_animation("run"):
			if lib.has_animation("idle"):
				lib.add_animation("run", lib.get_animation("idle").duplicate(true))
		if not lib.has_animation("eliminated"):
			if lib.has_animation("idle"):
				lib.add_animation("eliminated", lib.get_animation("idle").duplicate(true))
		wrapper.add_animation_library("", lib)
		model.add_child(wrapper)
		wrapper.play("idle")
	# tint meshes lightly
	for node in inst.find_children("*", "MeshInstance3D", true, false):
		var mi := node as MeshInstance3D
		if mi.get_surface_override_material_count() == 0:
			var mat := StandardMaterial3D.new()
			mat.albedo_color = body_color
			mi.material_override = mat
	return true

static func build_character(body_color: Color, accent_color: Color, is_doll: bool = false) -> Node3D:
	var model := Node3D.new()
	model.name = "Model"
	_populate(model, body_color, accent_color, is_doll)
	return model

# Applies per-contestant identity variation to a built model.
# opts keys: body_color, accent_color, skin_color, hair_color, hair_style,
# height_scale, shoulder_scale, head_scale, contestant_number, nickname
static func customize(model: Node3D, opts: Dictionary) -> void:
	if model == null:
		return
	var is_doll: bool = bool(opts.get("is_doll", false))
	var body_color: Color = opts.get("body_color", Color(0.14, 0.56, 0.31))
	var accent_color: Color = opts.get("accent_color", Color(0.9, 0.8, 0.25))
	var skin_color: Color = opts.get("skin_color", Color(0.92, 0.72, 0.56))
	var hair_color: Color = opts.get("hair_color", Color(0.16, 0.11, 0.09))
	var hair_style: int = int(opts.get("hair_style", 0))
	var height_scale: float = float(opts.get("height_scale", 1.0))
	var shoulder_scale: float = float(opts.get("shoulder_scale", 1.0))
	var head_scale: float = float(opts.get("head_scale", 1.0))
	var number: int = int(opts.get("contestant_number", 1))

	var cloth := _cloth_mat(body_color, is_doll)
	var accent := _cloth_mat(accent_color, is_doll)
	var skin := _skin_mat(skin_color, is_doll)
	var hair := _hair_mat(hair_color, is_doll)

	# Overall stature
	model.scale = Vector3(shoulder_scale, height_scale, shoulder_scale)

	# Recolor named meshes by role
	for node in model.find_children("*", "MeshInstance3D", true, false):
		var mi := node as MeshInstance3D
		if mi.name.begins_with("Hair"):
			mi.material_override = hair
		elif mi.name.begins_with("Skin") or mi.name.begins_with("Head") or mi.name.begins_with("Ear") or mi.name.begins_with("Hand") or mi.name.begins_with("Neck"):
			mi.material_override = skin
		elif mi.name.begins_with("Accent") or mi.name.begins_with("Trim") or mi.name.begins_with("Collar") or mi.name.begins_with("Bow"):
			mi.material_override = accent
		elif mi.name.begins_with("Suit") or mi.name.begins_with("Arm_") or mi.name.begins_with("Leg_") or mi.name.begins_with("Torso") or mi.name.begins_with("Skirt"):
			mi.material_override = cloth

	# Head scale variation
	var hp := model.get_node_or_null("HeadPivot") as Node3D
	if hp and not is_doll:
		var head_mesh := hp.get_node_or_null("Head")
		if head_mesh is MeshInstance3D:
			(head_mesh as MeshInstance3D).scale = Vector3.ONE * head_scale
		var hair_root := hp.get_node_or_null("HairRoot")
		if hair_root:
			hair_root.scale = Vector3.ONE * head_scale

	# Rebuild hair variant
	var hair_root_node := model.get_node_or_null("HeadPivot/HairRoot") as Node3D
	if hair_root_node and not is_doll:
		for child in hair_root_node.get_children():
			child.queue_free()
		_build_hair(hair_root_node, hair_style, hair, accent)

	# Unique contestant number on chest and back
	var badge_front := model.get_node_or_null("NumberFront") as MeshInstance3D
	if badge_front:
		badge_front.material_override = _number_mat(number)
	var badge_back := model.get_node_or_null("NumberBack") as MeshInstance3D
	if badge_back:
		badge_back.material_override = _number_mat(number)

static func set_doll_alert(model: Node3D, alert: float) -> void:
	if model == null:
		return
	for node in model.find_children("*", "MeshInstance3D", true, false):
		var mi := node as MeshInstance3D
		var mat := mi.get_active_material(0)
		if mat is ShaderMaterial and mi.name.begins_with("DollEyeGlow"):
			(mat as ShaderMaterial).set_shader_parameter("emission_boost", 0.3 + alert * 1.6)
		elif mat is ShaderMaterial and (mi.name.begins_with("Skin_Head") or mi.name.begins_with("Skirt")):
			(mat as ShaderMaterial).set_shader_parameter("glow", alert * 0.16)

# --- Shared material factories ---

static func _shader_mat(path: String) -> ShaderMaterial:
	var sh: Shader = load(path)
	var mat := ShaderMaterial.new()
	mat.shader = sh
	return mat

static func _cloth_mat(color: Color, is_doll: bool = false) -> ShaderMaterial:
	var key := "cloth_%s_%s" % [color.to_html(), str(is_doll)]
	if material_cache.has(key):
		return material_cache[key]
	var mat := _shader_mat(CHARACTER_SHADER)
	mat.set_shader_parameter("tint", color)
	mat.set_shader_parameter("detail_tex", TextureFactory.get_texture("cloth"))
	mat.set_shader_parameter("detail_amount", 0.34)
	mat.set_shader_parameter("rim_strength", 0.22 if not is_doll else 0.35)
	mat.set_shader_parameter("rim_color", Color(0.5, 0.95, 0.65) if not is_doll else Color(1.0, 0.35, 0.25))
	mat.set_shader_parameter("sheen", 0.42)
	mat.set_shader_parameter("roughness_base", 0.74)
	mat.set_shader_parameter("uv_scale", 3.0)
	material_cache[key] = mat
	return mat

static func _skin_mat(color: Color, is_doll: bool = false) -> ShaderMaterial:
	var key := "skin_%s_%s" % [color.to_html(), str(is_doll)]
	if material_cache.has(key):
		return material_cache[key]
	var mat := _shader_mat(DOLL_SHADER if is_doll else CHARACTER_SHADER)
	mat.set_shader_parameter("tint", color)
	mat.set_shader_parameter("detail_tex", TextureFactory.get_texture("porcelain" if is_doll else "skin"))
	mat.set_shader_parameter("detail_amount", 0.2 if is_doll else 0.14)
	mat.set_shader_parameter("rim_strength", 0.28 if is_doll else 0.16)
	mat.set_shader_parameter("rim_color", Color(1.0, 0.35, 0.28) if is_doll else Color(0.85, 0.95, 1.0))
	mat.set_shader_parameter("roughness_base", 0.3 if is_doll else 0.62)
	mat.set_shader_parameter("metallic_base", 0.08 if is_doll else 0.01)
	mat.set_shader_parameter("sheen", 0.1)
	mat.set_shader_parameter("uv_scale", 2.0)
	material_cache[key] = mat
	return mat

static func _hair_mat(color: Color, is_doll: bool = false) -> ShaderMaterial:
	var key := "hair_%s_%s" % [color.to_html(), str(is_doll)]
	if material_cache.has(key):
		return material_cache[key]
	var mat := _shader_mat(CHARACTER_SHADER)
	mat.set_shader_parameter("tint", color)
	mat.set_shader_parameter("detail_tex", TextureFactory.get_texture("hair"))
	mat.set_shader_parameter("detail_amount", 0.38)
	mat.set_shader_parameter("rim_strength", 0.3 if is_doll else 0.18)
	mat.set_shader_parameter("sheen", 0.65)
	mat.set_shader_parameter("roughness_base", 0.46)
	mat.set_shader_parameter("uv_scale", 2.5)
	material_cache[key] = mat
	return mat

static func _number_mat(number: int) -> StandardMaterial3D:
	var key := "num_%d" % number
	if material_cache.has(key):
		return material_cache[key]
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = TextureFactory.get_number_texture(number)
	mat.roughness = 0.72
	mat.emission_enabled = true
	mat.emission = Color(0.35, 0.55, 0.35)
	mat.emission_energy_multiplier = 0.18
	material_cache[key] = mat
	return mat

static func _simple_mat(color: Color, rough: float = 0.55, metallic: float = 0.0, emission: float = 0.0) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = rough
	mat.metallic = metallic
	if emission > 0.0:
		mat.emission_enabled = true
		mat.emission = color
		mat.emission_energy_multiplier = emission
	return mat

static func _add_mesh(parent: Node3D, name: String, mesh: Mesh, mat: Material, pos: Vector3, rot: Vector3 = Vector3.ZERO, scale_vec: Vector3 = Vector3.ONE) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = name
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = pos
	if rot != Vector3.ZERO:
		mi.rotation = rot
	if scale_vec != Vector3.ONE:
		mi.scale = scale_vec
	parent.add_child(mi)
	return mi

# --- Model construction ---

static func _populate(model: Node3D, body_color: Color, accent_color: Color, is_doll: bool) -> void:
	var s := 2.4 if is_doll else 1.0
	var cloth := _cloth_mat(body_color, is_doll)
	var accent := _cloth_mat(accent_color, is_doll)
	var skin := _skin_mat(Color(0.96, 0.86, 0.82) if is_doll else Color(0.92, 0.72, 0.56), is_doll)
	var hair := _hair_mat(Color(0.38, 0.18, 0.12) if is_doll else Color(0.18, 0.12, 0.09), is_doll)
	var dark := _cloth_mat(Color(0.11, 0.12, 0.15), is_doll)
	var white := _simple_mat(Color(0.95, 0.95, 0.94), 0.35)
	var sole := _simple_mat(Color(0.08, 0.08, 0.1), 0.85)
	var eye_iris := _simple_mat(Color(0.72, 0.1, 0.1) if is_doll else Color(0.18, 0.22, 0.28), 0.22, 0.05, 0.4 if is_doll else 0.0)
	var pupil := _simple_mat(Color(0.05, 0.03, 0.04), 0.15)
	var lip := _simple_mat(Color(0.72, 0.22, 0.25) if is_doll else Color(0.68, 0.42, 0.38), 0.45)
	var metal := _simple_mat(Color(0.72, 0.68, 0.62), 0.28, 0.72)

	# --- Body / pelvis ---
	var pelvis := CapsuleMesh.new()
	pelvis.radius = 0.20 * s
	pelvis.height = 0.28 * s
	_add_mesh(model, "Suit_Pelvis", pelvis, dark, Vector3(0, 0.86 * s, 0), Vector3(0, 0, 0), Vector3(1.05, 1.0, 0.85))

	var belt := TorusMesh.new()
	belt.inner_radius = 0.17 * s
	belt.outer_radius = 0.215 * s
	_add_mesh(model, "Trim_Belt", belt, accent, Vector3(0, 0.95 * s, 0), Vector3.ZERO, Vector3(1.05, 0.85, 1.0))

	var torso := CapsuleMesh.new()
	torso.radius = 0.21 * s
	torso.height = 0.56 * s
	_add_mesh(model, "Suit_Torso", torso, cloth, Vector3(0, 1.20 * s, 0), Vector3.ZERO, Vector3(1.12, 1.0, 0.82))

	# Chest panel / zipper / seams
	var chest := BoxMesh.new()
	chest.size = Vector3(0.32 * s, 0.34 * s, 0.035 * s)
	_add_mesh(model, "Suit_ChestPanel", chest, cloth, Vector3(0, 1.25 * s, 0.18 * s))
	var zipper := BoxMesh.new()
	zipper.size = Vector3(0.018 * s, 0.46 * s, 0.018 * s)
	_add_mesh(model, "Trim_Zipper", zipper, metal, Vector3(0, 1.22 * s, 0.20 * s))
	for side in [-1, 1]:
		var stripe := BoxMesh.new()
		stripe.size = Vector3(0.03 * s, 0.48 * s, 0.02 * s)
		_add_mesh(model, "Trim_ChestStripe_%d" % side, stripe, accent, Vector3(side * 0.13 * s, 1.22 * s, 0.185 * s))

	var collar := TorusMesh.new()
	collar.inner_radius = 0.095 * s
	collar.outer_radius = 0.155 * s
	_add_mesh(model, "Collar", collar, accent, Vector3(0, 1.46 * s, 0), Vector3.ZERO, Vector3(1.1, 1.0, 0.9))

	# Number badges (front + back)
	var badge_mesh := QuadMesh.new()
	badge_mesh.size = Vector2(0.18 * s, 0.18 * s)
	_add_mesh(model, "NumberFront", badge_mesh, _number_mat(1), Vector3(0, 1.25 * s, 0.205 * s))
	_add_mesh(model, "NumberBack", badge_mesh, _number_mat(1), Vector3(0, 1.25 * s, -0.185 * s), Vector3(0, PI, 0))

	# Accent plate (compatibility node used by NPC tinting)
	var acc := BoxMesh.new()
	acc.size = Vector3(0.16 * s, 0.09 * s, 0.025 * s)
	_add_mesh(model, "Accent", acc, accent, Vector3(0, 1.06 * s, 0.19 * s))

	# --- Neck & head pivot ---
	var neck := CylinderMesh.new()
	neck.top_radius = 0.062 * s
	neck.bottom_radius = 0.072 * s
	neck.height = 0.12 * s
	_add_mesh(model, "Skin_Neck", neck, skin, Vector3(0, 1.49 * s, 0))

	var head_pivot := Node3D.new()
	head_pivot.name = "HeadPivot"
	head_pivot.position = Vector3(0, 1.54 * s, 0)
	model.add_child(head_pivot)

	var head := SphereMesh.new()
	head.radius = 0.175 * s
	head.height = 0.38 * s
	if is_doll:
		head.radius = 0.205 * s
		head.height = 0.44 * s
	_add_mesh(head_pivot, "Skin_Head", head, skin, Vector3(0, 0.19 * s, 0), Vector3.ZERO, Vector3(0.95, 1.0, 0.92))

	# Ears
	for side in [-1, 1]:
		var ear := SphereMesh.new()
		ear.radius = 0.038 * s
		ear.height = 0.07 * s
		_add_mesh(head_pivot, "Skin_Ear_%d" % side, ear, skin, Vector3(side * 0.17 * s, 0.18 * s, -0.005 * s), Vector3.ZERO, Vector3(0.6, 1.0, 0.8))

	# Face: eyes, brows, nose, mouth, cheeks
	var eye_w := SphereMesh.new()
	eye_w.radius = 0.039 * s
	eye_w.height = 0.07 * s
	var iris := SphereMesh.new()
	iris.radius = 0.023 * s
	iris.height = 0.04 * s
	var pupil_m := SphereMesh.new()
	pupil_m.radius = 0.011 * s
	pupil_m.height = 0.02 * s
	var brow := BoxMesh.new()
	brow.size = Vector3(0.055 * s, 0.013 * s, 0.015 * s)
	var eye_y := 0.215 * s
	var eye_z := 0.148 * s
	var eye_x := 0.068 * s
	if is_doll:
		eye_y = 0.245 * s
		eye_z = 0.175 * s
		eye_x = 0.08 * s
	for side in [-1, 1]:
		_add_mesh(head_pivot, "EyeWhite_%d" % side, eye_w, white, Vector3(side * eye_x, eye_y, eye_z), Vector3.ZERO, Vector3(1.0, 0.85, 0.55))
		_add_mesh(head_pivot, "EyeIris_%d" % side, iris, eye_iris, Vector3(side * eye_x, eye_y, eye_z + 0.022 * s), Vector3.ZERO, Vector3(1.0, 1.0, 0.5))
		_add_mesh(head_pivot, "Pupil_%d" % side, pupil_m, pupil, Vector3(side * eye_x, eye_y, eye_z + 0.034 * s), Vector3.ZERO, Vector3(1.0, 1.0, 0.5))
		if is_doll:
			var glow_m := SphereMesh.new()
			glow_m.radius = 0.028 * s
			glow_m.height = 0.045 * s
			var glow_mat := _shader_mat(CHARACTER_SHADER)
			glow_mat.set_shader_parameter("tint", Color(1.0, 0.1, 0.08))
			glow_mat.set_shader_parameter("emission_color", Color(1.0, 0.08, 0.06))
			glow_mat.set_shader_parameter("emission_boost", 0.35)
			glow_mat.set_shader_parameter("rim_strength", 0.0)
			_add_mesh(head_pivot, "DollEyeGlow_%d" % side, glow_m, glow_mat, Vector3(side * eye_x, eye_y, eye_z + 0.026 * s), Vector3.ZERO, Vector3(1.0, 1.0, 0.5))
		_add_mesh(head_pivot, "Brow_%d" % side, brow, hair, Vector3(side * eye_x, eye_y + 0.055 * s, eye_z + 0.018 * s), Vector3(0, 0, side * -0.12))

	var nose := SphereMesh.new()
	nose.radius = 0.024 * s
	nose.height = 0.055 * s
	_add_mesh(head_pivot, "Skin_Nose", nose, skin, Vector3(0, 0.16 * s, 0.166 * s if not is_doll else 0.192 * s), Vector3.ZERO, Vector3(0.75, 1.0, 0.85))

	var mouth := BoxMesh.new()
	mouth.size = Vector3(0.075 * s, 0.014 * s, 0.012 * s)
	_add_mesh(head_pivot, "Mouth", mouth, lip, Vector3(0, 0.095 * s, 0.158 * s if not is_doll else 0.183 * s))

	if is_doll:
		# Rosy porcelain cheeks
		for side in [-1, 1]:
			var blush := SphereMesh.new()
			blush.radius = 0.032 * s
			blush.height = 0.02 * s
			var blush_mat := _simple_mat(Color(0.92, 0.45, 0.45), 0.6, 0.0, 0.05)
			_add_mesh(head_pivot, "Cheek_%d" % side, blush, blush_mat, Vector3(side * 0.115 * s, 0.17 * s, 0.155 * s), Vector3.ZERO, Vector3(1.0, 0.7, 0.25))

	# Hair root
	var hair_root := Node3D.new()
	hair_root.name = "HairRoot"
	head_pivot.add_child(hair_root)
	if is_doll:
		_build_doll_hair(hair_root, hair, accent)
	else:
		_build_hair(hair_root, 0, hair, accent)

	# --- Doll dress ---
	if is_doll:
		var skirt := CylinderMesh.new()
		skirt.top_radius = 0.24 * s
		skirt.bottom_radius = 0.58 * s
		skirt.height = 0.72 * s
		_add_mesh(model, "Skirt", skirt, _cloth_mat(Color(0.82, 0.48, 0.12), true), Vector3(0, 0.47 * s, 0))
		var hem := TorusMesh.new()
		hem.inner_radius = 0.53 * s
		hem.outer_radius = 0.59 * s
		_add_mesh(model, "Trim_Hem", hem, accent, Vector3(0, 0.12 * s, 0))
		var apron := BoxMesh.new()
		apron.size = Vector3(0.36 * s, 0.55 * s, 0.05 * s)
		_add_mesh(model, "Skirt_Apron", apron, _cloth_mat(Color(0.93, 0.89, 0.82), true), Vector3(0, 0.52 * s, 0.34 * s), Vector3(0.12, 0, 0))
		var bow := SphereMesh.new()
		bow.radius = 0.1 * s
		bow.height = 0.08 * s
		_add_mesh(model, "Bow", bow, accent, Vector3(0, 1.05 * s, 0.21 * s), Vector3.ZERO, Vector3(1.6, 0.8, 0.6))
		# Mechanical shoulder joints
		for side in [-1, 1]:
			var joint := TorusMesh.new()
			joint.inner_radius = 0.07 * s
			joint.outer_radius = 0.095 * s
			_add_mesh(model, "Metal_Joint_%d" % side, joint, metal, Vector3(side * 0.33 * s, 1.35 * s, 0), Vector3(0, PI * 0.5, 0))

	# --- Arms with elbow pivots ---
	for side in [-1, 1]:
		var tag := "L" if side < 0 else "R"
		var arm_pivot := Node3D.new()
		arm_pivot.name = "ArmPivot_%s" % tag
		arm_pivot.position = Vector3(side * 0.29 * s, 1.38 * s, 0)
		model.add_child(arm_pivot)

		var shoulder := SphereMesh.new()
		shoulder.radius = 0.085 * s
		shoulder.height = 0.14 * s
		_add_mesh(arm_pivot, "Suit_Shoulder_%s" % tag, shoulder, cloth, Vector3(0, 0, 0))

		var upper := CapsuleMesh.new()
		upper.radius = 0.066 * s
		upper.height = 0.28 * s
		_add_mesh(arm_pivot, "Arm_%s" % tag, upper, cloth, Vector3(0, -0.16 * s, 0))

		var sleeve_stripe := BoxMesh.new()
		sleeve_stripe.size = Vector3(0.018 * s, 0.26 * s, 0.04 * s)
		_add_mesh(arm_pivot, "Trim_Sleeve_%s" % tag, sleeve_stripe, accent, Vector3(side * 0.068 * s, -0.16 * s, 0))

		var forearm_pivot := Node3D.new()
		forearm_pivot.name = "ForearmPivot_%s" % tag
		forearm_pivot.position = Vector3(0, -0.31 * s, 0)
		arm_pivot.add_child(forearm_pivot)

		var fore := CapsuleMesh.new()
		fore.radius = 0.055 * s
		fore.height = 0.26 * s
		_add_mesh(forearm_pivot, "Suit_Forearm_%s" % tag, fore, cloth, Vector3(0, -0.13 * s, 0))

		var cuff := TorusMesh.new()
		cuff.inner_radius = 0.045 * s
		cuff.outer_radius = 0.062 * s
		_add_mesh(forearm_pivot, "Trim_Cuff_%s" % tag, cuff, accent, Vector3(0, -0.25 * s, 0))

		var hand := SphereMesh.new()
		hand.radius = 0.062 * s
		hand.height = 0.11 * s
		_add_mesh(forearm_pivot, "Skin_Hand_%s" % tag, hand, skin, Vector3(0, -0.31 * s, 0.01 * s), Vector3.ZERO, Vector3(0.85, 1.0, 0.75))

	# --- Legs with knee pivots ---
	for side in [-1, 1]:
		var tag := "L" if side < 0 else "R"
		var leg_pivot := Node3D.new()
		leg_pivot.name = "LegPivot_%s" % tag
		leg_pivot.position = Vector3(side * 0.115 * s, 0.82 * s, 0)
		model.add_child(leg_pivot)

		var thigh := CapsuleMesh.new()
		thigh.radius = 0.085 * s
		thigh.height = 0.38 * s
		_add_mesh(leg_pivot, "Leg_%s" % tag, thigh, cloth, Vector3(0, -0.20 * s, 0))

		var leg_stripe := BoxMesh.new()
		leg_stripe.size = Vector3(0.02 * s, 0.36 * s, 0.045 * s)
		_add_mesh(leg_pivot, "Trim_LegStripe_%s" % tag, leg_stripe, accent, Vector3(side * 0.088 * s, -0.20 * s, 0))

		var knee_pivot := Node3D.new()
		knee_pivot.name = "KneePivot_%s" % tag
		knee_pivot.position = Vector3(0, -0.39 * s, 0)
		leg_pivot.add_child(knee_pivot)

		var shin := CapsuleMesh.new()
		shin.radius = 0.072 * s
		shin.height = 0.34 * s
		_add_mesh(knee_pivot, "Suit_Shin_%s" % tag, shin, cloth, Vector3(0, -0.17 * s, 0))

		var shoe := BoxMesh.new()
		shoe.size = Vector3(0.15 * s, 0.11 * s, 0.27 * s)
		_add_mesh(knee_pivot, "Shoe_%s" % tag, shoe, dark if not is_doll else _cloth_mat(Color(0.16, 0.12, 0.14), true), Vector3(0, -0.38 * s, 0.05 * s), Vector3.ZERO, Vector3(1.0, 1.0, 1.0))
		var shoe_sole := BoxMesh.new()
		shoe_sole.size = Vector3(0.158 * s, 0.03 * s, 0.28 * s)
		_add_mesh(knee_pivot, "ShoeSole_%s" % tag, shoe_sole, sole, Vector3(0, -0.435 * s, 0.05 * s))
		if is_doll:
			var buckle := BoxMesh.new()
			buckle.size = Vector3(0.05 * s, 0.035 * s, 0.02 * s)
			_add_mesh(knee_pivot, "ShoeBuckle_%s" % tag, buckle, metal, Vector3(0, -0.36 * s, 0.18 * s))

	var anim := AnimationPlayer.new()
	anim.name = "AnimationPlayer"
	model.add_child(anim)
	_add_animations(anim, s, is_doll)

static func _build_hair(root: Node3D, style: int, hair: Material, accent: Material) -> void:
	var cap := SphereMesh.new()
	cap.radius = 0.19
	cap.height = 0.24
	_add_mesh(root, "Hair_Cap", cap, hair, Vector3(0, 0.27, -0.015), Vector3.ZERO, Vector3(1.0, 0.85, 1.0))
	match style:
		0: # short cropped + front fringe
			var fringe := BoxMesh.new()
			fringe.size = Vector3(0.24, 0.06, 0.07)
			_add_mesh(root, "Hair_Fringe", fringe, hair, Vector3(0, 0.32, 0.145), Vector3(0.2, 0, 0))
		1: # bob
			for side in [-1, 1]:
				var side_lock := CapsuleMesh.new()
				side_lock.radius = 0.06
				side_lock.height = 0.24
				_add_mesh(root, "Hair_Bob_%d" % side, side_lock, hair, Vector3(side * 0.165, 0.14, -0.01))
			var back := SphereMesh.new()
			back.radius = 0.17
			back.height = 0.26
			_add_mesh(root, "Hair_BobBack", back, hair, Vector3(0, 0.15, -0.07), Vector3.ZERO, Vector3(1.05, 1.0, 0.75))
		2: # ponytail + headband
			var band := TorusMesh.new()
			band.inner_radius = 0.16
			band.outer_radius = 0.19
			_add_mesh(root, "Hair_Headband", band, accent, Vector3(0, 0.29, 0), Vector3(0.1, 0, 0))
			var tail := CapsuleMesh.new()
			tail.radius = 0.07
			tail.height = 0.30
			_add_mesh(root, "Hair_Ponytail", tail, hair, Vector3(0, 0.08, -0.22), Vector3(-0.35, 0, 0))
		3: # spiky
			for i in range(5):
				var spike := CylinderMesh.new()
				spike.top_radius = 0.0
				spike.bottom_radius = 0.055
				spike.height = 0.14
				var a := float(i - 2) * 0.34
				_add_mesh(root, "Hair_Spike_%d" % i, spike, hair, Vector3(sin(a) * 0.13, 0.36 + 0.02 * (i % 2), cos(a) * 0.11), Vector3(-0.25 * cos(a), 0, a))
		4: # bun + side locks
			var bun := SphereMesh.new()
			bun.radius = 0.085
			bun.height = 0.14
			_add_mesh(root, "Hair_Bun", bun, hair, Vector3(0, 0.41, -0.08))
			var band := TorusMesh.new()
			band.inner_radius = 0.07
			band.outer_radius = 0.095
			_add_mesh(root, "Hair_BunBand", band, accent, Vector3(0, 0.37, -0.08))

static func _build_doll_hair(root: Node3D, hair: Material, accent: Material) -> void:
	var s := 2.4
	var cap := SphereMesh.new()
	cap.radius = 0.215 * s
	cap.height = 0.28 * s
	_add_mesh(root, "Hair_Cap", cap, hair, Vector3(0, 0.29 * s, -0.015 * s), Vector3.ZERO, Vector3(1.02, 0.9, 1.0))
	var fringe := BoxMesh.new()
	fringe.size = Vector3(0.3 * s, 0.08 * s, 0.08 * s)
	_add_mesh(root, "Hair_Fringe", fringe, hair, Vector3(0, 0.37 * s, 0.17 * s), Vector3(0.2, 0, 0))
	for side in [-1, 1]:
		var braid := CapsuleMesh.new()
		braid.radius = 0.075 * s
		braid.height = 0.48 * s
		_add_mesh(root, "Hair_Braid_%d" % side, braid, hair, Vector3(side * 0.22 * s, 0.02 * s, -0.04 * s), Vector3(0, 0, side * 0.12))
		var ribbon := TorusMesh.new()
		ribbon.inner_radius = 0.05 * s
		ribbon.outer_radius = 0.08 * s
		_add_mesh(root, "Hair_Ribbon_%d" % side, ribbon, accent, Vector3(side * 0.2 * s, 0.24 * s, -0.02 * s))
		var bow := SphereMesh.new()
		bow.radius = 0.055 * s
		bow.height = 0.04 * s
		_add_mesh(root, "Hair_Bow_%d" % side, bow, accent, Vector3(side * 0.22 * s, 0.03 * s, -0.04 * s), Vector3.ZERO, Vector3(1.5, 0.8, 0.7))

# --- Procedural skeletal-pivot animations ---

static func _add_animations(anim: AnimationPlayer, s: float, is_doll: bool) -> void:
	var lib := AnimationLibrary.new()

	# Idle breathing + subtle arm sway
	var idle := Animation.new()
	idle.length = 1.6
	idle.loop_mode = Animation.LOOP_LINEAR
	_add_track(idle, "ArmPivot_L:rotation:x", [0.0, 0.8, 1.6], [0.06, 0.14, 0.06])
	_add_track(idle, "ArmPivot_R:rotation:x", [0.0, 0.8, 1.6], [0.06, 0.14, 0.06])
	_add_track(idle, "ArmPivot_L/ForearmPivot_L:rotation:x", [0.0, 0.8, 1.6], [-0.18, -0.12, -0.18])
	_add_track(idle, "ForearmPivot_R:rotation:x", [0.0, 0.8, 1.6], [-0.18, -0.12, -0.18])
	_add_track(idle, "HeadPivot:position:y", [0.0, 0.8, 1.6], [1.54 * s, (1.54 + 0.014) * s, 1.54 * s])
	_add_track(idle, "Suit_Torso:scale:y", [0.0, 0.8, 1.6], [1.0, 1.015, 1.0])
	lib.add_animation("idle", idle)

	# Run: counter-swinging arms + bent knees + torso bob
	var run := Animation.new()
	run.length = 0.56
	run.loop_mode = Animation.LOOP_LINEAR
	var t4 := [0.0, 0.14, 0.28, 0.42, 0.56]
	_add_track(run, "ArmPivot_L:rotation:x", t4, [-0.85, 0.0, 0.85, 0.0, -0.85])
	_add_track(run, "ArmPivot_R:rotation:x", t4, [0.85, 0.0, -0.85, 0.0, 0.85])
	_add_track(run, "ArmPivot_L/ForearmPivot_L:rotation:x", t4, [-0.95, -0.9, -0.75, -0.9, -0.95])
	_add_track(run, "ForearmPivot_R:rotation:x", t4, [-0.75, -0.9, -0.95, -0.9, -0.75])
	_add_track(run, "LegPivot_L:rotation:x", t4, [0.75, 0.0, -0.75, 0.0, 0.75])
	_add_track(run, "LegPivot_R:rotation:x", t4, [-0.75, 0.0, 0.75, 0.0, -0.75])
	_add_track(run, "KneePivot_L:rotation:x", t4, [-0.2, -0.7, -0.15, -0.55, -0.2])
	_add_track(run, "KneePivot_R:rotation:x", t4, [-0.15, -0.55, -0.2, -0.7, -0.15])
	_add_track(run, "Suit_Torso:rotation:x", t4, [0.12, 0.06, 0.12, 0.06, 0.12])
	_add_track(run, "HeadPivot:position:y", t4, [1.54 * s, 1.565 * s, 1.54 * s, 1.565 * s, 1.54 * s])
	lib.add_animation("run", run)

	# Walk (slower, lower amplitude)
	var walk := Animation.new()
	walk.length = 0.8
	walk.loop_mode = Animation.LOOP_LINEAR
	var tw := [0.0, 0.2, 0.4, 0.6, 0.8]
	_add_track(walk, "ArmPivot_L:rotation:x", tw, [-0.45, 0.0, 0.45, 0.0, -0.45])
	_add_track(walk, "ArmPivot_R:rotation:x", tw, [0.45, 0.0, -0.45, 0.0, 0.45])
	_add_track(walk, "LegPivot_L:rotation:x", tw, [0.45, 0.0, -0.45, 0.0, 0.45])
	_add_track(walk, "LegPivot_R:rotation:x", tw, [-0.45, 0.0, 0.45, 0.0, -0.45])
	_add_track(walk, "KneePivot_L:rotation:x", tw, [-0.08, -0.35, -0.05, -0.3, -0.08])
	_add_track(walk, "KneePivot_R:rotation:x", tw, [-0.05, -0.3, -0.08, -0.35, -0.05])
	lib.add_animation("walk", walk)

	# Sudden stop / braking lean
	var stop := Animation.new()
	stop.length = 0.3
	stop.loop_mode = Animation.LOOP_NONE
	_add_track(stop, "Suit_Torso:rotation:x", [0.0, 0.12, 0.3], [0.1, -0.22, -0.05])
	_add_track(stop, "ArmPivot_L:rotation:x", [0.0, 0.12, 0.3], [-0.4, 0.55, 0.1])
	_add_track(stop, "ArmPivot_R:rotation:x", [0.0, 0.12, 0.3], [-0.4, 0.55, 0.1])
	lib.add_animation("stop", stop)

	# Nervous freeze:glancing around, shoulder tension
	var nervous := Animation.new()
	nervous.length = 1.8
	nervous.loop_mode = Animation.LOOP_LINEAR
	_add_track(nervous, "HeadPivot:rotation:z", [0.0, 0.45, 0.9, 1.35, 1.8], [0.0, 0.1, 0.0, -0.1, 0.0])
	_add_track(nervous, "ArmPivot_L:rotation:z", [0.0, 0.9, 1.8], [0.05, 0.12, 0.05])
	_add_track(nervous, "ArmPivot_R:rotation:z", [0.0, 0.9, 1.8], [-0.05, -0.12, -0.05])
	lib.add_animation("nervous", nervous)

	# Strike (combat attack)
	var attack := Animation.new()
	attack.length = 0.36
	attack.loop_mode = Animation.LOOP_NONE
	_add_track(attack, "ArmPivot_R:rotation:x", [0.0, 0.12, 0.22, 0.36], [0.2, -1.5, -1.25, 0.1])
	_add_track(attack, "ForearmPivot_R:rotation:x", [0.0, 0.12, 0.22, 0.36], [-0.4, -0.1, -0.05, -0.4])
	_add_track(attack, "Suit_Torso:rotation:y", [0.0, 0.12, 0.22, 0.36], [0.0, -0.28, 0.15, 0.0])
	_add_track(attack, "ArmPivot_L:rotation:x", [0.0, 0.12, 0.36], [0.1, 0.55, 0.1])
	lib.add_animation("attack", attack)

	# Guard (defensive stance)
	var guard := Animation.new()
	guard.length = 0.4
	guard.loop_mode = Animation.LOOP_NONE
	_add_track(guard, "ArmPivot_L:rotation:x", [0.0, 0.12, 0.4], [0.05, -1.05, -1.05])
	_add_track(guard, "ArmPivot_R:rotation:x", [0.0, 0.12, 0.4], [0.05, -1.05, -1.05])
	_add_track(guard, "ArmPivot_L/ForearmPivot_L:rotation:x", [0.0, 0.12, 0.4], [-0.2, -1.1, -1.1])
	_add_track(guard, "ForearmPivot_R:rotation:x", [0.0, 0.12, 0.4], [-0.2, -1.1, -1.1])
	_add_track(guard, "Suit_Torso:rotation:x", [0.0, 0.12, 0.4], [0.0, 0.12, 0.12])
	lib.add_animation("guard", guard)

	# Dodge sidestep lean
	var dodge := Animation.new()
	dodge.length = 0.28
	dodge.loop_mode = Animation.LOOP_NONE
	_add_track(dodge, "Suit_Torso:rotation:z", [0.0, 0.1, 0.28], [0.0, 0.3, 0.0])
	lib.add_animation("dodge", dodge)

	# Stagger when hit
	var stagger := Animation.new()
	stagger.length = 0.35
	stagger.loop_mode = Animation.LOOP_NONE
	_add_track(stagger, "Suit_Torso:rotation:x", [0.0, 0.12, 0.35], [0.0, -0.45, 0.0])
	_add_track(stagger, "HeadPivot:rotation:x", [0.0, 0.12, 0.35], [0.0, -0.35, 0.0])
	_add_track(stagger, "ArmPivot_L:rotation:x", [0.0, 0.12, 0.35], [0.0, -0.7, 0.1])
	_add_track(stagger, "ArmPivot_R:rotation:x", [0.0, 0.12, 0.35], [0.0, -0.7, 0.1])
	lib.add_animation("stagger", stagger)

	# Eliminated collapse
	var elim := Animation.new()
	elim.length = 0.55
	elim.loop_mode = Animation.LOOP_NONE
	_add_track(elim, "ArmPivot_L:rotation:x", [0.0, 0.55], [0.2, -1.4])
	_add_track(elim, "ArmPivot_R:rotation:x", [0.0, 0.55], [0.2, -1.4])
	_add_track(elim, "LegPivot_L:rotation:x", [0.0, 0.55], [0.0, 0.5])
	_add_track(elim, "LegPivot_R:rotation:x", [0.0, 0.55], [0.0, -0.3])
	lib.add_animation("eliminated", elim)

	# Victory celebration
	var victory := Animation.new()
	victory.length = 0.8
	victory.loop_mode = Animation.LOOP_LINEAR
	_add_track(victory, "ArmPivot_L:rotation:x", [0.0, 0.4, 0.8], [-2.4, -2.7, -2.4])
	_add_track(victory, "ArmPivot_R:rotation:x", [0.0, 0.4, 0.8], [-2.4, -2.7, -2.4])
	_add_track(victory, "HeadPivot:position:y", [0.0, 0.4, 0.8], [1.54 * s, 1.6 * s, 1.54 * s])
	lib.add_animation("victory", victory)

	# Doll counting (arm raise + head bob)
	var count := Animation.new()
	count.length = 1.0
	count.loop_mode = Animation.LOOP_LINEAR
	_add_track(count, "ArmPivot_R:rotation:x", [0.0, 0.4, 0.7, 1.0], [-0.3, -1.2, -0.9, -0.3])
	_add_track(count, "HeadPivot:position:y", [0.0, 0.5, 1.0], [1.54 * s, 1.56 * s, 1.54 * s])
	lib.add_animation("count", count)

	# Doll scanning the field
	var scan := Animation.new()
	scan.length = 2.4
	scan.loop_mode = Animation.LOOP_LINEAR
	_add_track(scan, "HeadPivot:rotation:z", [0.0, 0.6, 1.2, 1.8, 2.4], [0.0, 0.09, 0.0, -0.09, 0.0])
	_add_track(scan, "HeadPivot:rotation:x", [0.0, 0.6, 1.2, 1.8, 2.4], [0.0, 0.06, 0.0, 0.08, 0.0])
	_add_track(scan, "Suit_Torso:rotation:y", [0.0, 1.2, 2.4], [0.0, 0.05, 0.0])
	lib.add_animation("scan", scan)

	if is_doll:
		lib.get_animation("idle").length = 2.4
		lib.get_animation("idle").loop_mode = Animation.LOOP_LINEAR

	anim.add_animation_library("", lib)

static func _add_track(anim: Animation, prop: String, times: Array, values: Array) -> void:
	var track_idx := anim.add_track(Animation.TYPE_VALUE)
	anim.track_set_path(track_idx, NodePath(prop))
	anim.track_set_interpolation_type(track_idx, Animation.INTERPOLATION_CUBIC)
	for i in times.size():
		anim.track_insert_key(track_idx, times[i], values[i])
