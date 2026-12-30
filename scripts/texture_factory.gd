extends RefCounted

# Generates small shared procedural textures at runtime (no external image assets).
# Everything is cached in static dictionaries so 20 contestants share one texture per kind.

static var cache: Dictionary = {}

static func get_texture(kind: String) -> ImageTexture:
	if cache.has(kind):
		return cache[kind]
	var img: Image
	match kind:
		"cloth":
			img = _make_cloth(128)
		"skin":
			img = _make_skin(64)
		"porcelain":
			img = _make_porcelain(128)
		"ground":
			img = _make_ground(256)
		"metal":
			img = _make_metal(64)
		"hair":
			img = _make_hair(64)
		"checker":
			img = _make_checker(128)
		_:
			img = _make_cloth(64)
	var tex := ImageTexture.create_from_image(img)
	cache[kind] = tex
	return tex

static func get_number_texture(number: int) -> ImageTexture:
	var key := "number_%d" % number
	if cache.has(key):
		return cache[key]
	var img := Image.create(64, 64, false, Image.FORMAT_RGBA8)
	img.fill(Color(0.07, 0.14, 0.1, 1.0))
	# border stitching
	for x in 64:
		for y in 64:
			if x < 3 or x > 60 or y < 3 or y > 60:
				img.set_pixel(x, y, Color(0.75, 0.82, 0.55, 1.0))
	var txt := str(number)
	var scale := 4 if txt.length() <= 1 else 3
	var glyph_w := 3 * scale
	var total_w := txt.length() * (glyph_w + scale) - scale
	var start_x := (64 - total_w) / 2
	var start_y := (64 - 5 * scale) / 2
	for ci in txt.length():
		_draw_digit(img, int(txt[ci]), start_x + ci * (glyph_w + scale), start_y, scale)
	var tex := ImageTexture.create_from_image(img)
	cache[key] = tex
	return tex

static func _draw_digit(img: Image, d: int, ox: int, oy: int, s: int) -> void:
	const GLYPHS := {
		0: ["111", "101", "101", "101", "111"],
		1: ["010", "110", "010", "010", "111"],
		2: ["111", "001", "111", "100", "111"],
		3: ["111", "001", "111", "001", "111"],
		4: ["101", "101", "111", "001", "001"],
		5: ["111", "100", "111", "001", "111"],
		6: ["111", "100", "111", "101", "111"],
		7: ["111", "001", "010", "010", "010"],
		8: ["111", "101", "111", "101", "111"],
		9: ["111", "101", "111", "001", "111"],
	}
	var glyph: Array = GLYPHS.get(d, GLYPHS[0])
	for row in 5:
		for col in 3:
			if glyph[row][col] == "1":
				for py in s:
					for px in s:
						var x := ox + col * s + px
						var y := oy + row * s + py
						if x >= 0 and x < 64 and y >= 0 and y < 64:
							img.set_pixel(x, y, Color(0.96, 0.95, 0.78, 1.0))

static func _make_cloth(size: int) -> Image:
	var img := Image.create(size, size, false, Image.FORMAT_RGBA8)
	var rng := RandomNumberGenerator.new()
	rng.seed = 2211
	for y in size:
		for x in size:
			var weave := 0.94 + 0.06 * sin(float(x + y) * 1.57) * sin(float(x - y) * 1.57)
			var fiber := rng.randf_range(-0.05, 0.05)
			var fold := 0.04 * sin(float(x) * 0.16 + sin(float(y) * 0.07))
			var v := clampf(weave + fiber + fold, 0.65, 1.12)
			img.set_pixel(x, y, Color(v, v, v, 1.0))
	return img

static func _make_skin(size: int) -> Image:
	var img := Image.create(size, size, false, Image.FORMAT_RGBA8)
	var rng := RandomNumberGenerator.new()
	rng.seed = 3312
	for y in size:
		for x in size:
			var v := clampf(0.97 + rng.randf_range(-0.035, 0.03) + 0.02 * sin(float(x) * 0.3) * sin(float(y) * 0.27), 0.85, 1.05)
			img.set_pixel(x, y, Color(v, v * 0.99, v * 0.98, 1.0))
	return img

static func _make_porcelain(size: int) -> Image:
	var img := Image.create(size, size, false, Image.FORMAT_RGBA8)
	var rng := RandomNumberGenerator.new()
	rng.seed = 4413
	for y in size:
		for x in size:
			var v := clampf(0.98 + rng.randf_range(-0.018, 0.018), 0.9, 1.02)
			# faint hairline cracks for eerie doll finish
			var crack: float = absf(sin(float(x) * 0.09 + sin(float(y) * 0.07) * 2.0))
			if crack < 0.035 and rng.randf() < 0.15:
				v *= 0.84
			img.set_pixel(x, y, Color(v, v * 0.995, v * 0.99, 1.0))
	return img

static func _make_ground(size: int) -> Image:
	var img := Image.create(size, size, false, Image.FORMAT_RGBA8)
	var rng := RandomNumberGenerator.new()
	rng.seed = 5514
	for y in size:
		for x in size:
			var n := 0.5 + 0.5 * sin(float(x) * 0.11) * sin(float(y) * 0.13)
			var fine := rng.randf_range(-0.09, 0.09)
			var dirt := clampf(0.62 + n * 0.26 + fine, 0.35, 1.0)
			img.set_pixel(x, y, Color(dirt, dirt * 0.97, dirt * 0.9, 1.0))
	return img

static func _make_metal(size: int) -> Image:
	var img := Image.create(size, size, false, Image.FORMAT_RGBA8)
	var rng := RandomNumberGenerator.new()
	rng.seed = 6615
	for y in size:
		for x in size:
			var streak := 0.93 + 0.06 * sin(float(y) * 0.5) + rng.randf_range(-0.03, 0.03)
			var v := clampf(streak, 0.7, 1.05)
			img.set_pixel(x, y, Color(v, v, v, 1.0))
	return img

static func _make_hair(size: int) -> Image:
	var img := Image.create(size, size, false, Image.FORMAT_RGBA8)
	var rng := RandomNumberGenerator.new()
	rng.seed = 7716
	for y in size:
		for x in size:
			var strand := 0.9 + 0.12 * sin(float(x) * 0.7 + sin(float(y) * 0.08) * 2.0)
			var v := clampf(strand + rng.randf_range(-0.04, 0.04), 0.65, 1.1)
			img.set_pixel(x, y, Color(v, v, v, 1.0))
	return img

static func _make_checker(size: int) -> Image:
	var img := Image.create(size, size, false, Image.FORMAT_RGBA8)
	var rng := RandomNumberGenerator.new()
	rng.seed = 8817
	var cell := size / 4
	for y in size:
		for x in size:
			var white := (((x / cell) + (y / cell)) % 2) == 0
			var wear := rng.randf_range(-0.06, 0.04)
			var base := clampf((0.92 if white else 0.14) + wear, 0.05, 1.0)
			img.set_pixel(x, y, Color(base, base, base * 0.96, 1.0))
	return img
