extends Node2D

const TOTAL := 20

var player: Node2D
var npcs: Array = []
var all_chars: Array = []
var finish_y := 140.0
var start_y := 980.0
var left_x := 260.0
var right_x := 1020.0
var arena_top := 100.0
var arena_bottom := 1080.0

var phase_manager
var hud := {}
var cam: Camera2D
var world := Node2D.new()
var fx := Node2D.new()
var overlay: ColorRect
var message_label: Label
var subtitle_label: Label
var shake_time := 0.0
var shake_strength := 0.0
var round_banner_time := 0.0
var started := false
var start_panel = null

func _ready() -> void:
	randomize()
	GameManager.reset()
	GameManager.match_seed = randi() if GameManager.match_seed == 0 else GameManager.match_seed
	GameManager.ensure_seed()
	add_child(world)
	add_child(fx)
	_build_world()
	_spawn()
	_build_ui()
	_setup_phase()
	_start()

func _build_world() -> void:
	var bg := ColorRect.new()
	bg.color = Color(0.08, 0.10, 0.13, 1.0)
	bg.position = Vector2(-500, -500)
	bg.size = Vector2(2600, 2200)
	world.add_child(bg)

	# outer ground
	var ground := ColorRect.new()
	ground.color = Color(0.18, 0.22, 0.18)
	ground.position = Vector2(120, 40)
	ground.size = Vector2(1040, 1120)
	world.add_child(ground)

	# arena track
	var track := ColorRect.new()
	track.color = Color(0.46, 0.37, 0.28)
	track.position = Vector2(left_x, arena_top)
	track.size = Vector2(right_x-left_x, arena_bottom-arena_top)
	world.add_child(track)

	# lane stripes
	for i in range(1, 6):
		var x = left_x + i * ((right_x-left_x)/6.0)
		var line := ColorRect.new()
		line.color = Color(0.92, 0.86, 0.72, 0.18)
		line.position = Vector2(x, arena_top)
		line.size = Vector2(3, arena_bottom-arena_top)
		world.add_child(line)

	# danger side borders
	for x in [left_x-8, right_x]:
		var b := ColorRect.new()
		b.color = Color(0.18,0.14,0.12)
		b.position = Vector2(x, arena_top)
		b.size = Vector2(8, arena_bottom-arena_top)
		world.add_child(b)

	# start zone
	var start_zone := ColorRect.new()
	start_zone.color = Color(0.2, 0.55, 0.25, 0.18)
	start_zone.position = Vector2(left_x, start_y-30)
	start_zone.size = Vector2(right_x-left_x, 120)
	world.add_child(start_zone)

	# start line
	_add_hline(start_y, Color(0.95,0.95,0.95), "START")

	# finish checker
	for row in range(2):
		for i in range(24):
			var c := ColorRect.new()
			var w = (right_x-left_x)/24.0
			c.size = Vector2(w, 12)
			c.position = Vector2(left_x + i*w, finish_y + row*12)
			c.color = Color(0.95,0.95,0.95) if (i+row)%2==0 else Color(0.1,0.1,0.1)
			world.add_child(c)
	var fl := Label.new()
	fl.text = "FINISH"
	fl.position = Vector2(left_x + 10, finish_y - 34)
	fl.add_theme_font_size_override("font_size", 28)
	fl.modulate = Color(1,0.9,0.4)
	world.add_child(fl)

	# distance markers
	for m in range(1, 6):
		var y = lerp(start_y, finish_y, m/6.0)
		var l := ColorRect.new()
		l.color = Color(1,1,1,0.08)
		l.position = Vector2(left_x, y)
		l.size = Vector2(right_x-left_x, 2)
		world.add_child(l)

	# doll area
	var platform := ColorRect.new()
	platform.color = Color(0.25,0.18,0.2)
	platform.position = Vector2((left_x+right_x)/2 - 90, 20)
	platform.size = Vector2(180, 90)
	world.add_child(platform)
	var doll := Node2D.new()
	doll.name = "Doll"
	doll.position = Vector2((left_x+right_x)/2, 70)
	world.add_child(doll)
	_make_doll(doll)
	set_meta("doll", doll)

	cam = Camera2D.new()
	cam.position = Vector2(640, 560)
	cam.zoom = Vector2(0.95, 0.95)
	add_child(cam)

func _add_hline(y:float, color:Color, text:String) -> void:
	var l := ColorRect.new()
	l.color = color
	l.position = Vector2(left_x, y)
	l.size = Vector2(right_x-left_x, 5)
	world.add_child(l)
	var lab := Label.new()
	lab.text = text
	lab.position = Vector2(left_x + 10, y + 6)
	lab.modulate = color
	world.add_child(lab)

func _make_doll(doll:Node2D) -> void:
	# body
	var dress := Polygon2D.new()
	dress.color = Color(0.72, 0.45, 0.18)
	dress.polygon = PackedVector2Array([Vector2(-28,60), Vector2(28,60), Vector2(16,10), Vector2(-16,10)])
	doll.add_child(dress)
	var torso := ColorRect.new()
	torso.color = Color(0.35, 0.2, 0.45)
	torso.position = Vector2(-14,-5)
	torso.size = Vector2(28,28)
	doll.add_child(torso)
	var head := Polygon2D.new()
	head.color = Color(0.93, 0.84, 0.76)
	var pts = PackedVector2Array()
	for i in range(16):
		var a = TAU * i / 16.0
		pts.append(Vector2(cos(a)*18, sin(a)*18 - 20))
	head.polygon = pts
	doll.add_child(head)
	var hair := Polygon2D.new()
	hair.color = Color(0.15,0.1,0.1)
	hair.polygon = PackedVector2Array([Vector2(-20,-30), Vector2(20,-30), Vector2(22,-12), Vector2(-22,-12)])
	doll.add_child(hair)
	# eyes (front/back by color change)
	var eye1 := ColorRect.new(); eye1.name="EyeL"; eye1.color=Color(0.1,0.1,0.1); eye1.size=Vector2(4,4); eye1.position=Vector2(-8,-24); doll.add_child(eye1)
	var eye2 := ColorRect.new(); eye2.name="EyeR"; eye2.color=Color(0.1,0.1,0.1); eye2.size=Vector2(4,4); eye2.position=Vector2(4,-24); doll.add_child(eye2)
	var visor := ColorRect.new(); visor.name="Visor"; visor.color=Color(0.8,0.1,0.1,0.0); visor.size=Vector2(50,8); visor.position=Vector2(-25,-28); doll.add_child(visor)
	var state := Label.new(); state.name="DollState"; state.text="GREEN"; state.position=Vector2(-28,64); state.modulate=Color(0.5,1,0.5); doll.add_child(state)

func _spawn() -> void:
	all_chars.clear(); npcs.clear()
	player = _make_char("YOU", true, "Player")
	player.position = Vector2((left_x+right_x)/2, start_y - 30)
	world.add_child(player)
	all_chars.append(player)
	var names = ["Jax","Mira","Cole","Rhea","Dax","Lena","Troy","Sable","Vik","Nova","Bran","Zara","Kade","Nyx","Rook","Ivy","Finn","Echo","Slate"]
	var personalities = ["Aggressive","Cautious","Opportunist","Defender","Strategist","Bully"]
	var rng = RandomNumberGenerator.new()
	rng.seed = GameManager.match_seed
	for i in range(19):
		var npc = _make_char(names[i], false, personalities[i % personalities.size()])
		var col = i % 5
		var row = i / 5
		npc.position = Vector2(left_x + 90 + col*((right_x-left_x-180)/4.0) + rng.randf_range(-8,8), start_y + 40 + row*34)
		npc.set_meta("tint", _personality_color(personalities[i % personalities.size()]))
		_apply_tint(npc)
		world.add_child(npc)
		npcs.append(npc)
		all_chars.append(npc)
	GameManager.total_contestants = 20
	GameManager.alive_contestants = 20

func _personality_color(p:String) -> Color:
	match p:
		"Aggressive": return Color(0.9,0.35,0.25)
		"Cautious": return Color(0.3,0.65,0.9)
		"Opportunist": return Color(0.95,0.75,0.25)
		"Defender": return Color(0.55,0.45,0.85)
		"Strategist": return Color(0.35,0.85,0.75)
		"Bully": return Color(0.85,0.25,0.55)
	return Color(0.8,0.4,0.3)

func _make_char(cname:String, is_player:bool, personality:String) -> Node2D:
	var n := Node2D.new()
	n.name = "C_" + cname
	n.set_meta("cname", cname)
	n.set_meta("is_player", is_player)
	n.set_meta("personality", personality)
	n.set_meta("alive", true)
	n.set_meta("crossed", false)
	n.set_meta("hp", 100.0)
	n.set_meta("stamina", 100.0)
	n.set_meta("vel", Vector2.ZERO)
	n.set_meta("attack_cd", 0.0)
	n.set_meta("stun", 0.0)
	n.set_meta("moved", 0.0)
	n.set_meta("block", false)
	n.set_meta("blocking_before_red", false)
	n.set_meta("bob", randf()*TAU)
	n.set_meta("tint", Color(0.25, 0.85, 0.4) if is_player else Color(0.85,0.4,0.3))

	var shadow := Polygon2D.new()
	shadow.color = Color(0,0,0,0.25)
	shadow.polygon = PackedVector2Array([Vector2(-12,10),Vector2(12,10),Vector2(10,16),Vector2(-10,16)])
	n.add_child(shadow)

	var body := Polygon2D.new()
	body.name = "Body"
	body.color = Color(0.25,0.85,0.4) if is_player else Color(0.85,0.4,0.3)
	body.polygon = PackedVector2Array([Vector2(-10,8),Vector2(10,8),Vector2(8,-8),Vector2(-8,-8)])
	n.add_child(body)

	var head := Polygon2D.new()
	head.name = "Head"
	head.color = Color(0.95, 0.84, 0.72)
	var pts := PackedVector2Array()
	for i in range(12):
		var a = TAU*i/12.0
		pts.append(Vector2(cos(a)*8, sin(a)*8 - 16))
	head.polygon = pts
	n.add_child(head)

	var dirn := Polygon2D.new()
	dirn.name = "Dir"
	dirn.color = Color(1,1,1,0.7)
	dirn.polygon = PackedVector2Array([Vector2(0,-28), Vector2(-4,-22), Vector2(4,-22)])
	n.add_child(dirn)

	var lbl := Label.new()
	lbl.name = "Name"
	lbl.text = cname
	lbl.position = Vector2(-18,-46)
	lbl.scale = Vector2(0.65,0.65)
	n.add_child(lbl)

	var hpbg := ColorRect.new(); hpbg.name="HPBG"; hpbg.color=Color(0,0,0,0.5); hpbg.size=Vector2(26,4); hpbg.position=Vector2(-13,-34); n.add_child(hpbg)
	var hpfg := ColorRect.new(); hpfg.name="HPFG"; hpfg.color=Color(0.3,1,0.4); hpfg.size=Vector2(26,4); hpfg.position=Vector2(-13,-34); n.add_child(hpfg)
	return n

func _apply_tint(n:Node2D) -> void:
	var body = n.get_node_or_null("Body")
	if body is Polygon2D:
		body.color = n.get_meta("tint")

func _build_ui() -> void:
	var canvas := CanvasLayer.new()
	canvas.name = "UI"
	add_child(canvas)

	overlay = ColorRect.new()
	overlay.color = Color(0.8,0.1,0.1,0.0)
	overlay.size = Vector2(1280,720)
	overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	canvas.add_child(overlay)

	var top := PanelContainer.new()
	top.position = Vector2(390, 10)
	top.size = Vector2(500, 130)
	canvas.add_child(top)
	var vb := VBoxContainer.new()
	top.add_child(vb)

	var phase = Label.new(); phase.name="Phase"; phase.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER; phase.add_theme_font_size_override("font_size", 28); phase.text="GREEN LIGHT"; vb.add_child(phase)
	var cd = Label.new(); cd.name="Countdown"; cd.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER; cd.add_theme_font_size_override("font_size", 56); cd.text="10"; vb.add_child(cd)
	var status = Label.new(); status.name="Status"; status.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER; status.text="Round 1 | Cycle 1/6"; vb.add_child(status)
	hud["phase"]=phase; hud["cd"]=cd; hud["status"]=status

	var left := PanelContainer.new()
	left.position = Vector2(16, 520)
	left.size = Vector2(260, 150)
	canvas.add_child(left)
	var lv := VBoxContainer.new(); left.add_child(lv)
	var hp = Label.new(); hp.text="HP: 100"; lv.add_child(hp)
	var st = Label.new(); st.text="Stamina: 100"; lv.add_child(st)
	var al = Label.new(); al.text="Alive: 20/20"; lv.add_child(al)
	var pr = Label.new(); pr.text="Progress: 0%"; lv.add_child(pr)
	var sd = Label.new(); sd.text="Seed: %d" % GameManager.match_seed; lv.add_child(sd)
	hud["hp"]=hp; hud["st"]=st; hud["alive"]=al; hud["pr"]=pr

	var hint := PanelContainer.new()
	hint.position = Vector2(16, 676)
	hint.size = Vector2(560, 34)
	canvas.add_child(hint)
	var hl := Label.new(); hl.text="WASD move  |  Shift sprint  |  Space attack  |  E block  |  Freeze on RED"; hint.add_child(hl)

	var over = PanelContainer.new(); over.name="Over"; over.position=Vector2(390,230); over.size=Vector2(500,240); over.visible=false; canvas.add_child(over)
	var ovb = VBoxContainer.new(); over.add_child(ovb)
	var ot = Label.new(); ot.name="Title"; ot.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER; ot.add_theme_font_size_override("font_size", 38); ot.text="ELIMINATED"; ovb.add_child(ot)
	var orr = Label.new(); orr.name="Reason"; orr.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER; orr.autowrap_mode=TextServer.AUTOWRAP_WORD; orr.text=""; ovb.add_child(orr)
	var stats = Label.new(); stats.name="Stats"; stats.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER; stats.text=""; ovb.add_child(stats)
	var row := HBoxContainer.new(); row.alignment = BoxContainer.ALIGNMENT_CENTER; ovb.add_child(row)
	var ob = Button.new(); ob.text="Retry"; ob.custom_minimum_size=Vector2(140,44); ob.pressed.connect(func(): get_tree().paused=false; get_tree().reload_current_scene()); row.add_child(ob)
	var om = Button.new(); om.text="Menu (3D)"; om.custom_minimum_size=Vector2(140,44); om.pressed.connect(func():
		get_tree().paused=false
		ProjectSettings.set_setting("application/run/main_scene", "res://scenes/main_menu.tscn")
		get_tree().change_scene_to_file("res://scenes/main_menu.tscn")
	); row.add_child(om)
	hud["over"]=over; hud["reason"]=orr; hud["title"]=ot; hud["stats"]=stats

func _setup_phase() -> void:
	phase_manager = Node.new()
	phase_manager.set_script(load("res://scripts/phase_manager.gd"))
	add_child(phase_manager)
	phase_manager.green_light_started.connect(_on_green)
	phase_manager.red_light_started.connect(_on_red)
	phase_manager.countdown_tick.connect(_on_tick)
	phase_manager.countdown_warning.connect(_on_warn)
	phase_manager.round_cycles_completed.connect(_on_round_end)

func _start() -> void:
	# show start overlay
	started = false
	_show_start_screen()

func _show_start_screen() -> void:
	var canvas = get_node_or_null("UI")
	if canvas == null: return
	start_panel = PanelContainer.new()
	start_panel.name = "StartPanel"
	start_panel.position = Vector2(290, 160)
	start_panel.size = Vector2(700, 360)
	canvas.add_child(start_panel)
	var vb = VBoxContainer.new()
	start_panel.add_child(vb)
	var t = Label.new(); t.text = "LAST ONE STANDING"; t.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER; t.add_theme_font_size_override("font_size", 44); vb.add_child(t)
	var s = Label.new(); s.text = "2D Survival - Red Light, Green Light"; s.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER; s.add_theme_font_size_override("font_size", 20); vb.add_child(s)
	var rules = Label.new(); rules.text = "\nGREEN LIGHT (10s): Run to the finish and fight.\nRED LIGHT (3-5s): FREEZE. No move, no attack.\n6 cycles per round. If you don't cross finish, you're out.\nLast one standing wins.\n"; rules.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER; vb.add_child(rules)
	var c = Label.new(); c.text = "Controls: WASD move | Shift sprint | Space attack | E block"; c.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER; vb.add_child(c)
	var b = Label.new(); b.text = "\nPress ENTER to START"; b.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER; b.add_theme_font_size_override("font_size", 28); vb.add_child(b)

func _begin_match() -> void:
	if started: return
	started = true
	if start_panel: start_panel.queue_free()
	GameManager.start_game()
	phase_manager.start_match()
	AudioManager.play_music("game")
	AudioManager.start_ambience(false)

func _on_green(_d):
	hud["phase"].text="GREEN LIGHT"
	hud["phase"].modulate=Color(0.4,1,0.4)
	overlay.color = Color(0.1,0.8,0.2,0.06)
	_set_doll_state(false)
	AudioManager.play_sfx("go")
func _on_red(_d):
	hud["phase"].text="RED LIGHT"
	hud["phase"].modulate=Color(1,0.4,0.4)
	overlay.color = Color(0.9,0.1,0.1,0.12)
	_set_doll_state(true)
	AudioManager.play_sfx("alarm")
	for c in all_chars:
		if _alive(c):
			c.set_meta("blocking_before_red", c.get_meta("block") == true)

func _set_doll_state(red:bool) -> void:
	var doll = get_meta("doll")
	if doll == null: return
	var visor = doll.find_child("Visor", true, false)
	if visor is ColorRect:
		visor.color = Color(1,0.1,0.1,0.9) if red else Color(0.8,0.1,0.1,0.0)
	var st = doll.find_child("DollState", true, false)
	if st is Label:
		st.text = "RED" if red else "GREEN"
		st.modulate = Color(1,0.4,0.4) if red else Color(0.5,1,0.5)
	doll.scale = Vector2(1.15,1.15) if red else Vector2(1.0,1.0)

func _on_tick(sec):
	hud["cd"].text=str(sec)
	if sec <= 3:
		hud["cd"].modulate = Color(1,0.5,0.4)
		shake_time = 0.08
		shake_strength = 2.0
	else:
		hud["cd"].modulate = Color(1,1,1)
func _on_warn(_sec):
	AudioManager.play_sfx("count_tick")

func _alive(c) -> bool:
	return c != null and is_instance_valid(c) and c.get_meta("alive") == true

func _process(delta: float) -> void:
	if not started:
		if Input.is_key_pressed(KEY_ENTER):
			_begin_match()
		_update_camera(delta)
		return
	if not GameManager.game_running:
		_update_camera(delta)
		return
	_update_hud()
	_player_input(delta)
	_npc_ai(delta)
	_move_chars(delta)
	_check_red(delta)
	_check_finish()
	_check_end()
	_update_camera(delta)
	_update_bob(delta)

func _update_camera(delta: float) -> void:
	if player and is_instance_valid(player):
		var target = Vector2(640, clamp(player.position.y - 80, 360, 760))
		cam.position = cam.position.lerp(target, 0.08)
	if shake_time > 0:
		shake_time -= delta
		cam.offset = Vector2(randf_range(-shake_strength,shake_strength), randf_range(-shake_strength,shake_strength))
	else:
		cam.offset = Vector2.ZERO

func _update_bob(delta: float) -> void:
	for c in all_chars:
		if not _alive(c): continue
		var bob = float(c.get_meta("bob")) + delta * (8.0 if (c.get_meta("vel") as Vector2).length() > 10 else 2.0)
		c.set_meta("bob", bob)
		var head = c.get_node_or_null("Head")
		if head is Polygon2D:
			head.position.y = sin(bob) * 1.5
		var dirn = c.get_node_or_null("Dir")
		var vel: Vector2 = c.get_meta("vel")
		if dirn is Polygon2D and vel.length() > 5:
			dirn.rotation = vel.angle() + PI/2

func _update_hud() -> void:
	hud["hp"].text = "HP: %d" % int(player.get_meta("hp"))
	hud["st"].text = "Stamina: %d" % int(player.get_meta("stamina"))
	var alive = 0
	for c in all_chars:
		if _alive(c): alive += 1
	GameManager.alive_contestants = alive
	hud["alive"].text = "Alive: %d/%d" % [alive, 20]
	var prog = clamp((start_y - player.position.y) / (start_y - finish_y), 0.0, 1.0) * 100.0
	GameManager.player_progress = prog/100.0
	hud["pr"].text = "Progress: %d%%" % int(prog)
	hud["status"].text = "Round %d | Cycle %d/6 | %s" % [GameManager.round_number, max(GameManager.cycle_in_round,1), "Green - GO!" if GameManager.is_green() else "Red - FREEZE!"]

func _player_input(delta: float) -> void:
	if not _alive(player): return
	var dir := Vector2.ZERO
	if Input.is_key_pressed(KEY_A) or Input.is_action_pressed("move_left"): dir.x -= 1
	if Input.is_key_pressed(KEY_D) or Input.is_action_pressed("move_right"): dir.x += 1
	if Input.is_key_pressed(KEY_W) or Input.is_action_pressed("move_forward"): dir.y -= 1
	if Input.is_key_pressed(KEY_S) or Input.is_action_pressed("move_back"): dir.y += 1
	if dir.length() > 1: dir = dir.normalized()
	var speed := 150.0
	var st = float(player.get_meta("stamina"))
	var sprint = (Input.is_key_pressed(KEY_SHIFT) or Input.is_action_pressed("sprint")) and st > 5 and dir.length() > 0
	if sprint:
		speed = 230.0
		st = max(0.0, st - 20.0*delta)
		player.set_meta("stamina", st)
	else:
		player.set_meta("stamina", min(100.0, st + 18.0*delta))
	player.set_meta("block", Input.is_key_pressed(KEY_E) or Input.is_action_pressed("block"))
	player.set_meta("vel", dir * speed)
	if Input.is_key_pressed(KEY_SPACE) or Input.is_action_just_pressed("attack"):
		_try_attack(player)

func _npc_ai(delta: float) -> void:
	for n in npcs:
		if not _alive(n): continue
		var vel := Vector2.ZERO
		var cd = max(0.0, float(n.get_meta("attack_cd")) - delta)
		n.set_meta("attack_cd", cd)
		var stun = max(0.0, float(n.get_meta("stun")) - delta)
		n.set_meta("stun", stun)
		if stun > 0:
			n.set_meta("vel", Vector2.ZERO); continue
		if GameManager.is_green():
			var pers = str(n.get_meta("personality"))
			var speed = 120.0
			if pers == "Aggressive" or pers == "Bully": speed = 145.0
			if pers == "Cautious": speed = 100.0
			if n.get_meta("crossed") != true and not GameManager.showdown_active:
				vel.y = -speed
				vel.x = sin(Time.get_ticks_msec()*0.001 + n.get_index()) * 20.0
			var target = _nearest_target(n)
			if target:
				var d = n.position.distance_to(target.position)
				if d < 140 or GameManager.showdown_active:
					vel = (target.position - n.position).normalized()*speed
				if d < 34 and cd <= 0:
					_try_attack(n)
			# avoid edges
			if n.position.x < left_x+30: vel.x += 40
			if n.position.x > right_x-30: vel.x -= 40
		else:
			# red: stop (mistakes possible)
			var pers = str(n.get_meta("personality"))
			var mistake = 0.015
			if pers == "Aggressive" or pers == "Bully": mistake = 0.05
			if pers == "Cautious" or pers == "Strategist": mistake = 0.008
			if randf() < mistake * delta * 60.0:
				vel.y = -25.0
		n.set_meta("vel", vel)

func _nearest_target(n) -> Node2D:
	var best = null
	var bestd = 99999.0
	var player_attackers = 0
	for c in all_chars:
		if c == n or not _alive(c): continue
		if c == player and c.position.distance_to(n.position) < 120:
			pass
	var pcount = 0
	for c in npcs:
		if c == n or not _alive(c): continue
		if _alive(player) and c.position.distance_to(player.position) < 120: pcount += 1
	for c in all_chars:
		if c == n or not _alive(c): continue
		var d = n.position.distance_to(c.position)
		var score = d
		if c == player:
			score *= 0.85
			if pcount >= 2: score *= 1.8
			if str(n.get_meta("personality")) == "Bully": score *= 0.7
		else:
			score *= 1.05
		if score < bestd:
			bestd = score; best = c
	return best

func _try_attack(attacker) -> void:
	if not _alive(attacker): return
	if float(attacker.get_meta("attack_cd")) > 0: return
	if GameManager.is_red():
		# attacking during red is violation
		_eliminate(attacker, "Attacked during RED LIGHT.")
		return
	attacker.set_meta("attack_cd", 0.65)
	AudioManager.play_sfx("step_heavy", 0.25)
	# lunge visual
	var body = attacker.get_node_or_null("Body")
	if body is Polygon2D:
		var tw = create_tween()
		tw.tween_property(body, "scale", Vector2(1.25,1.25), 0.05)
		tw.tween_property(body, "scale", Vector2(1.0,1.0), 0.1)
	for c in all_chars:
		if c == attacker or not _alive(c): continue
		if attacker.position.distance_to(c.position) < 38:
			var dmg = 16.0
			var blocking = c.get_meta("block") == true and GameManager.is_green()
			if blocking:
				dmg = 4.0
				c.set_meta("stamina", max(0.0, float(c.get_meta("stamina")) - 12.0))
			c.set_meta("hp", float(c.get_meta("hp")) - dmg)
			c.set_meta("stun", 0.18)
			_spawn_hit_fx(c.position)
			_update_hpbar(c)
			if float(c.get_meta("hp")) <= 0:
				_eliminate(c, "Knocked out in combat.")
			shake_time = 0.06; shake_strength = 2.5
			return

func _spawn_hit_fx(pos: Vector2) -> void:
	var p := Polygon2D.new()
	p.color = Color(1,0.8,0.3,0.9)
	p.polygon = PackedVector2Array([Vector2(-6,0),Vector2(0,-6),Vector2(6,0),Vector2(0,6)])
	p.position = pos
	fx.add_child(p)
	var tw = create_tween()
	tw.tween_property(p, "scale", Vector2(2.0,2.0), 0.15)
	tw.parallel().tween_property(p, "modulate:a", 0.0, 0.15)
	tw.tween_callback(p.queue_free)

func _update_hpbar(c: Node2D) -> void:
	var fg = c.get_node_or_null("HPFG")
	if fg is ColorRect:
		fg.size.x = clamp(float(c.get_meta("hp"))/100.0, 0.0, 1.0) * 26.0
		fg.color = Color(0.3,1,0.4) if float(c.get_meta("hp")) > 35 else Color(1,0.4,0.3)

func _move_chars(delta: float) -> void:
	for c in all_chars:
		if not _alive(c): continue
		var last = c.position
		var vel: Vector2 = c.get_meta("vel")
		c.position += vel * delta
		c.position.x = clamp(c.position.x, left_x+14, right_x-14)
		c.position.y = clamp(c.position.y, 90, start_y+90)
		c.set_meta("moved", c.position.distance_to(last))
		if c != player:
			c.set_meta("stamina", min(100.0, float(c.get_meta("stamina")) + 10.0*delta))

func _check_red(_delta: float) -> void:
	if not GameManager.is_red(): return
	if GameManager.phase_timer > (GameManager.red_duration - 0.35):
		return
	for c in all_chars:
		if not _alive(c): continue
		var moved = float(c.get_meta("moved"))
		var vel: Vector2 = c.get_meta("vel")
		if moved > 1.2 or vel.length() > 8.0:
			if c.get_meta("block") == true and c.get_meta("blocking_before_red") == true and moved <= 1.2:
				continue
			_eliminate(c, "Moved during RED LIGHT.")

func _check_finish() -> void:
	if GameManager.showdown_active: return
	for c in all_chars:
		if not _alive(c): continue
		if c.position.y <= finish_y + 18:
			c.set_meta("crossed", true)
			if c == player and not GameManager.player_finished:
				GameManager.register_player_finish()
				_show_end(true, "You crossed the finish line!")

func _eliminate(c, reason:String) -> void:
	if not _alive(c): return
	c.set_meta("alive", false)
	var body = c.get_node_or_null("Body")
	if body is Polygon2D:
		body.color = Color(0.35,0.2,0.2)
	c.rotation = PI/2
	var lbl = c.get_node_or_null("Name")
	if lbl is Label:
		lbl.text = str(c.get_meta("cname")) + " X"
	_spawn_hit_fx(c.position)
	if c == player:
		GameManager.register_elimination(true, reason)
		shake_time = 0.2; shake_strength = 6.0
		_show_end(false, reason)
	else:
		GameManager.register_elimination(false, reason)
		GameManager.emit_signal("contestant_eliminated", str(c.name), str(c.get_meta("cname")), false, reason)

func _on_round_end(_n) -> void:
	if GameManager.showdown_active or not GameManager.game_running: return
	for c in all_chars:
		if _alive(c) and c.get_meta("crossed") != true:
			_eliminate(c, "Did not cross finish line in time.")
	var idx = 0
	for c in all_chars:
		if _alive(c):
			c.set_meta("crossed", false)
			c.set_meta("vel", Vector2.ZERO)
			c.rotation = 0
			c.position = Vector2(left_x + 100 + (idx%5)*140, start_y - 20 + (idx/5)*34)
			idx += 1
	GameManager.cycle_in_round = 0
	shake_time = 0.15; shake_strength = 3.0

func _check_end() -> void:
	if not GameManager.game_running: return
	var alive_chars = []
	for c in all_chars:
		if _alive(c): alive_chars.append(c)
	if alive_chars.size() == 1 and alive_chars[0] == player:
		GameManager.register_player_finish()
		_show_end(true, "Last one standing!")
	elif alive_chars.size() == 2 and not GameManager.showdown_active:
		GameManager.start_showdown()
		hud["status"].text = "FINAL SHOWDOWN! No finish line."
		overlay.color = Color(0.4,0.0,0.2,0.12)
	if GameManager.showdown_active and not _alive(player):
		if not hud["over"].visible:
			_show_end(false, GameManager.elimination_reason if GameManager.elimination_reason != "" else "Eliminated in showdown.")

func _show_end(won:bool, reason:String) -> void:
	if hud["over"].visible: return
	hud["over"].visible = true
	hud["title"].text = "VICTORY!" if won else "ELIMINATED"
	hud["title"].modulate = Color(0.4,1,0.5) if won else Color(1,0.4,0.4)
	hud["reason"].text = reason
	hud["stats"].text = "Alive: %d/%d | Round: %d | Seed: %d | Difficulty: %s" % [GameManager.alive_contestants, GameManager.total_contestants, GameManager.round_number, GameManager.match_seed, GameManager.difficulty_name]
	if not won and GameManager.game_running:
		GameManager.end_game(false)
	elif won and GameManager.game_running:
		GameManager.end_game(true)
