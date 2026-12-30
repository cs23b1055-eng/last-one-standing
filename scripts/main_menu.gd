extends Control

@onready var start_button: Button = %StartButton
@onready var how_button: Button = %HowButton
@onready var settings_button: Button = %SettingsButton
@onready var credits_button: Button = %CreditsButton
@onready var quit_panel: Panel = %InfoPanel
@onready var info_title: Label = %InfoTitle
@onready var info_body: RichTextLabel = %InfoBody
@onready var close_info_button: Button = %CloseInfoButton
@onready var music_slider: HSlider = %MusicSlider
@onready var sfx_slider: HSlider = %SFXSlider
@onready var settings_panel: Panel = %SettingsPanel
@onready var close_settings_button: Button = %CloseSettingsButton

var difficulty_label: Label
var seed_label: Label
var _rebind_buttons: Dictionary = {}
var _rebind_action: String = ""
var _rebind_button: Button = null

func _ready() -> void:
	AudioManager.play_music("menu")
	AudioManager.start_ambience(true)
	AudioManager.set_crowd_level(0.0)
	start_button.pressed.connect(_on_start)
	how_button.pressed.connect(_on_how)
	settings_button.pressed.connect(_on_settings)
	credits_button.pressed.connect(_on_credits)
	close_info_button.pressed.connect(func(): quit_panel.visible = false; AudioManager.play_sfx("button"))
	close_settings_button.pressed.connect(func(): settings_panel.visible = false; AudioManager.play_sfx("button"))
	music_slider.value = GameManager.music_volume * 100.0
	sfx_slider.value = GameManager.sfx_volume * 100.0
	music_slider.value_changed.connect(_on_music_changed)
	sfx_slider.value_changed.connect(_on_sfx_changed)
	quit_panel.visible = false
	settings_panel.visible = false
	_build_extra_settings()

func _build_extra_settings() -> void:
	# Add difficulty + seed controls into settings panel if available
	var vbox := settings_panel.find_child("VBox", true, false)
	if vbox == null:
		# try to find any VBoxContainer
		for c in settings_panel.find_children("*", "VBoxContainer", true, false):
			vbox = c
			break
	if vbox == null:
		return
	var sep := HSeparator.new()
	vbox.add_child(sep)
	var diff_title := Label.new()
	diff_title.text = "Difficulty"
	vbox.add_child(diff_title)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	vbox.add_child(row)
	for dname in ["Easy", "Nightmare", "No Mercy"]:
		var b := Button.new()
		b.text = dname
		b.custom_minimum_size = Vector2(120, 40)
		b.pressed.connect(func(): _set_difficulty(dname))
		row.add_child(b)
	difficulty_label = Label.new()
	difficulty_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vbox.add_child(difficulty_label)
	var row2 := HBoxContainer.new()
	row2.alignment = BoxContainer.ALIGNMENT_CENTER
	vbox.add_child(row2)
	var seed_btn := Button.new()
	seed_btn.text = "New Seed"
	seed_btn.custom_minimum_size = Vector2(120, 40)
	seed_btn.pressed.connect(_new_seed)
	row2.add_child(seed_btn)
	seed_label = Label.new()
	seed_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vbox.add_child(seed_label)
	# Key rebinding (basic)
	var bind_title := Label.new()
	bind_title.text = "Key Rebinding (click then press key/button)"
	vbox.add_child(bind_title)
	var bind_grid := GridContainer.new()
	bind_grid.columns = 2
	vbox.add_child(bind_grid)
	for action in ["move_forward","move_back","move_left","move_right","sprint","attack","block","dodge","pause"]:
		var lbl := Label.new()
		lbl.text = action
		bind_grid.add_child(lbl)
		var b := Button.new()
		b.text = _action_label(action)
		b.custom_minimum_size = Vector2(180, 34)
		b.pressed.connect(func(): _start_rebind(action, b))
		bind_grid.add_child(b)
		_rebind_buttons[action] = b
	_refresh_settings_labels()

func _set_difficulty(dname: String) -> void:
	GameManager.set_difficulty(dname)
	AudioManager.play_sfx("button")
	_refresh_settings_labels()

func _new_seed() -> void:
	randomize()
	GameManager.match_seed = randi()
	GameManager.rng.seed = GameManager.match_seed
	AudioManager.play_sfx("button")
	_refresh_settings_labels()

func _refresh_settings_labels() -> void:
	if difficulty_label:
		difficulty_label.text = "Selected: %s" % GameManager.difficulty_name
	if seed_label:
		seed_label.text = "Match seed: %d" % GameManager.match_seed

func _on_start() -> void:
	AudioManager.play_sfx("button")
	get_tree().change_scene_to_file("res://scenes/intro.tscn")

func _on_how() -> void:
	AudioManager.play_sfx("button")
	info_title.text = "HOW TO PLAY"
	info_body.text = """[b]THE RULES[/b]

• [color=#7CFF7C]GREEN LIGHT (10s)[/color]: move and fight freely.
• [color=#FF6B6B]RED LIGHT (3-5s)[/color]: FREEZE. No movement, no attacks.
• Blocking is allowed only if you started blocking before red light.
• A round lasts 6 light cycles. Anyone not across the finish line is eliminated when the round ends.
• Survivors restart the next round. Last contestant alive wins.
• Final 2 = showdown (no finish line, same light rules).

[b]CONTROLS[/b]
• WASD: Move   |   Mouse: Camera
• Shift: Sprint   |   Space: Dodge
• Left Click: Light attack (hold for Heavy)
• Right Click: Block   |   Esc: Pause

[b]TIP[/b]
Stop before red light. Time your attacks and watch stamina."""
	quit_panel.visible = true
	settings_panel.visible = false

func _on_settings() -> void:
	AudioManager.play_sfx("button")
	settings_panel.visible = !settings_panel.visible
	quit_panel.visible = false
	_refresh_settings_labels()

func _on_credits() -> void:
	AudioManager.play_sfx("button")
	info_title.text = "CREDITS"
	info_body.text = """[b]LAST ONE STANDING[/b]
A Slapjam #4 game

[b]Theme:[/b] 10 Seconds

[b]Made with:[/b]
• Godot 4 (Compatibility Renderer)
• GDScript
• Procedural/imported 3D models & audio

[b]AI Tools Used:[/b]
• OpenCode (AI coding agent)

Thanks for playing!"""
	quit_panel.visible = true
	settings_panel.visible = false

func _on_music_changed(v: float) -> void:
	GameManager.music_volume = v / 100.0
	AudioManager.update_music_volume()

func _on_sfx_changed(v: float) -> void:
	GameManager.sfx_volume = v / 100.0
	AudioManager.update_sfx_volume()
	AudioManager.play_sfx("button", 0.5)

func _action_label(action: String) -> String:
	var events := InputMap.action_get_events(action)
	if events.size() == 0:
		return "(none)"
	var e = events[0]
	if e is InputEventKey:
		return OS.get_keycode_string(e.physical_keycode if e.physical_keycode != 0 else e.keycode)
	if e is InputEventMouseButton:
		match e.button_index:
			MOUSE_BUTTON_LEFT: return "Mouse Left"
			MOUSE_BUTTON_RIGHT: return "Mouse Right"
			MOUSE_BUTTON_MIDDLE: return "Mouse Middle"
			_: return "Mouse %d" % e.button_index
	return e.as_text()

func _start_rebind(action: String, b: Button) -> void:
	_rebind_action = action
	_rebind_button = b
	b.text = "Press..."
	AudioManager.play_sfx("button")

func _unhandled_input(event: InputEvent) -> void:
	if _rebind_action == "":
		return
	var ok := false
	if event is InputEventKey and event.pressed and not event.echo:
		InputMap.action_erase_events(_rebind_action)
		InputMap.action_add_event(_rebind_action, event)
		ok = true
	elif event is InputEventMouseButton and event.pressed:
		InputMap.action_erase_events(_rebind_action)
		InputMap.action_add_event(_rebind_action, event)
		ok = true
	if ok:
		if _rebind_button:
			_rebind_button.text = _action_label(_rebind_action)
		_rebind_action = ""
		_rebind_button = null
		AudioManager.play_sfx("button")
		accept_event()
