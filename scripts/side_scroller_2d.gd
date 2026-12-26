extends Node2D
## True 2D side-scrolling combat foundation. No 3D nodes or meshes.
## Artwork is drawn as layered vector shapes for this playable foundation;
## replaceable sprite atlases will be used for the final character art.

const FLOOR_Y := 590.0
const WORLD_MIN := 70.0
const WORLD_MAX := 1210.0
const RUN_SPEED := 430.0
const JUMP_VELOCITY := -760.0
const GRAVITY := 1900.0

var player_x := 330.0
var enemy_x := 930.0
var player_y := FLOOR_Y
var enemy_y := FLOOR_Y
var player_vy := 0.0
var player_hp := 100.0
var enemy_hp := 100.0
var facing := 1.0
var enemy_facing := -1.0
var attack_cooldown := 0.0
var combo_window := 0.0
var combo_step := 0
var dodge_time := 0.0
var enemy_attack_time := 1.0
var enemy_stun := 0.0
var hit_flash := 0.0
var elapsed := 0.0
var game_finished := false
var result_text := ""
var held_left := false
var held_right := false
var held_attack := false
var held_jump := false
var held_dodge := false
var attack_anim := 0.0
var enemy_attack_anim := 0.0
var ui_layer: CanvasLayer
var player_sprite: AnimatedSprite2D

func _ready() -> void:
	_setup_player_sprite()
	_build_mobile_controls()
	queue_redraw()

func _process(delta: float) -> void:
	elapsed += delta
	if game_finished:
		queue_redraw()
		return
	attack_cooldown = maxf(0.0, attack_cooldown - delta)
	combo_window = maxf(0.0, combo_window - delta)
	dodge_time = maxf(0.0, dodge_time - delta)
	enemy_stun = maxf(0.0, enemy_stun - delta)
	hit_flash = maxf(0.0, hit_flash - delta)
	attack_anim = maxf(0.0, attack_anim - delta)
	enemy_attack_anim = maxf(0.0, enemy_attack_anim - delta)

	var axis := Input.get_axis("move_left", "move_right")
	if held_left: axis = -1.0
	if held_right: axis = 1.0
	if held_left and held_right: axis = 0.0
	if axis != 0.0:
		facing = signf(axis)
	if dodge_time > 0.0:
		player_x += facing * 920.0 * delta
	else:
		player_x += axis * RUN_SPEED * delta

	if (Input.is_action_just_pressed("jump") or held_jump) and is_on_floor_2d():
		player_vy = JUMP_VELOCITY
	held_jump = false
	if Input.is_action_just_pressed("dash") or held_dodge:
		dodge_time = 0.20
		held_dodge = false
	if Input.is_action_just_pressed("attack") or held_attack:
		if attack_cooldown <= 0.0:
			_player_attack()
		held_attack = false

	player_vy += GRAVITY * delta
	player_y += player_vy * delta
	if player_y > FLOOR_Y:
		player_y = FLOOR_Y
		player_vy = 0.0
	player_x = clampf(player_x, WORLD_MIN, WORLD_MAX)

	if enemy_stun <= 0.0:
		var distance := player_x - enemy_x
		enemy_facing = signf(distance) if absf(distance) > 1.0 else enemy_facing
		if absf(distance) > 104.0:
			enemy_x += signf(distance) * 145.0 * delta
		else:
			enemy_attack_time -= delta
			if enemy_attack_time <= 0.0:
				enemy_attack_time = 1.55
				enemy_attack_anim = 0.34
				if dodge_time <= 0.0 and absf(distance) < 120.0:
					player_hp = maxf(0.0, player_hp - 8.0)
					hit_flash = 0.16
	if player_hp <= 0.0:
		_finish("DEFEATED")
	elif enemy_hp <= 0.0:
		_finish("VICTORY")
	_update_player_sprite()
	queue_redraw()

func is_on_floor_2d() -> bool:
	return player_y >= FLOOR_Y - 0.5

func _player_attack() -> void:
	combo_step = (combo_step % 3) + 1 if combo_window > 0.0 else 1
	combo_window = 0.78
	attack_cooldown = 0.31
	attack_anim = 0.30
	if is_instance_valid(player_sprite):
		player_sprite.play("attack")
	var distance := enemy_x - player_x
	if signf(distance) == facing and absf(distance) < 190.0 and absf(player_y - enemy_y) < 115.0:
		var damage := 12.0 + float(combo_step) * 3.0
		enemy_hp = maxf(0.0, enemy_hp - damage)
		enemy_x = clampf(enemy_x + facing * 36.0, WORLD_MIN, WORLD_MAX)
		enemy_stun = 0.28
		hit_flash = 0.12

func _finish(message: String) -> void:
	game_finished = true
	result_text = message
	var restart := Button.new()
	restart.text = "FIGHT AGAIN"
	restart.custom_minimum_size = Vector2(230, 64)
	restart.position = Vector2(525, 390)
	restart.add_theme_font_size_override("font_size", 25)
	restart.pressed.connect(_restart)
	ui_layer.add_child(restart)

func _restart() -> void:
	player_x = 330.0
	enemy_x = 930.0
	player_y = FLOOR_Y
	enemy_y = FLOOR_Y
	player_vy = 0.0
	player_hp = 100.0
	enemy_hp = 100.0
	game_finished = false
	result_text = ""
	combo_step = 0
	if is_instance_valid(ui_layer):
		for child in ui_layer.get_children():
			if child is Button and child.text == "FIGHT AGAIN":
				child.queue_free()
	queue_redraw()

func _setup_player_sprite() -> void:
	var frames := SpriteFrames.new()
	var definitions := {
		"idle": {"fps": 6.0, "loop": true, "prefix": "idle"},
		"run": {"fps": 12.0, "loop": true, "prefix": "run"},
		"jump": {"fps": 10.0, "loop": false, "prefix": "jump"},
		"attack": {"fps": 14.0, "loop": false, "prefix": "attack"}
	}
	for animation_name in definitions.keys():
		var definition: Dictionary = definitions[animation_name]
		frames.add_animation(animation_name)
		frames.set_animation_speed(animation_name, float(definition["fps"]))
		frames.set_animation_loop(animation_name, bool(definition["loop"]))
		for frame_index in range(1, 7):
			var frame_path := "res://assets/shadow_knight/%s_%02d.png" % [definition["prefix"], frame_index]
			var texture := load(frame_path) as Texture2D
			if texture == null:
				push_error("Missing Shadow Knight animation frame: " + frame_path)
				return
			frames.add_frame(animation_name, texture)
	player_sprite = AnimatedSprite2D.new()
	player_sprite.name = "ShadowKnightAnimatedSprite"
	player_sprite.sprite_frames = frames
	player_sprite.position = Vector2(0, -118)
	player_sprite.scale = Vector2(0.92, 0.92)
	player_sprite.z_index = 5
	add_child(player_sprite)
	player_sprite.play("idle")

func _update_player_sprite() -> void:
	if not is_instance_valid(player_sprite):
		return
	player_sprite.position = Vector2(player_x, player_y - 118)
	player_sprite.flip_h = facing < 0.0
	if player_sprite.animation == "attack" and player_sprite.is_playing():
		return
	if player_sprite.animation == "jump" and player_sprite.is_playing():
		return
	if player_y < FLOOR_Y - 2.0:
		if player_sprite.animation != "jump":
			player_sprite.play("jump")
		elif not player_sprite.is_playing():
			player_sprite.frame = player_sprite.sprite_frames.get_frame_count("jump") - 1
		return
	var moving := absf(Input.get_axis("move_left", "move_right")) > 0.1 or held_left or held_right
	var desired := "run" if moving else "idle"
	if player_sprite.animation != desired:
		player_sprite.play(desired)

func _build_mobile_controls() -> void:
	ui_layer = CanvasLayer.new()
	add_child(ui_layer)
	_make_hold_button("◀", Vector2(34, 605), Vector2(82, 82), "left")
	_make_hold_button("▶", Vector2(126, 605), Vector2(82, 82), "right")
	_make_tap_button("JUMP", Vector2(944, 615), Vector2(92, 68), "jump")
	_make_tap_button("DODGE", Vector2(1042, 615), Vector2(92, 68), "dodge")
	_make_tap_button("ATTACK", Vector2(1140, 595), Vector2(112, 88), "attack")

func _make_hold_button(label: String, pos: Vector2, size: Vector2, action: String) -> void:
	var b := Button.new()
	b.text = label
	b.position = pos
	b.size = size
	b.add_theme_font_size_override("font_size", 28)
	b.modulate = Color(0.82, 0.94, 1.0, 0.88)
	ui_layer.add_child(b)
	b.button_down.connect(func():
		if action == "left": held_left = true
		else: held_right = true)
	b.button_up.connect(func():
		if action == "left": held_left = false
		else: held_right = false)

func _make_tap_button(label: String, pos: Vector2, size: Vector2, action: String) -> void:
	var b := Button.new()
	b.text = label
	b.position = pos
	b.size = size
	b.add_theme_font_size_override("font_size", 17 if action != "attack" else 20)
	b.modulate = Color(0.72, 0.94, 1.0, 0.9)
	ui_layer.add_child(b)
	b.pressed.connect(func():
		match action:
			"jump": held_jump = true
			"dodge": held_dodge = true
		if action == "jump":
			held_jump = true
		elif action == "dodge":
			held_dodge = true
		elif action == "attack":
			held_attack = true
	)

func _draw() -> void:
	var size := get_viewport_rect().size
	_draw_background(size)
	_draw_stage(size)
	_draw_health_bar(Vector2(64, 44), 470.0, player_hp, Color("#35d6c4"), "SHADOW KNIGHT")
	_draw_health_bar(Vector2(size.x - 534, 44), 470.0, enemy_hp, Color("#ff765f"), "RAIDER")
	draw_circle(Vector2(player_x, FLOOR_Y + 2), 39.0, Color(0.02, 0.04, 0.08, 0.40))
	_draw_fighter(Vector2(enemy_x, enemy_y), enemy_facing, false)
	if hit_flash > 0.0:
		var hx := (player_x + enemy_x) * 0.5
		draw_circle(Vector2(hx, FLOOR_Y - 98), 22.0 * hit_flash / 0.12, Color(1.0, 0.85, 0.48, 0.8))
	if game_finished:
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.015, 0.025, 0.05, 0.72))
		draw_string(ThemeDB.fallback_font, Vector2(size.x * 0.5 - 100, 330), result_text, HORIZONTAL_ALIGNMENT_CENTER, 200, 52, Color("#f5f7ff"))

func _draw_background(size: Vector2) -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color("#101a31"))
	draw_circle(Vector2(size.x * 0.78, 160), 68, Color("#e6a36f"))
	draw_circle(Vector2(size.x * 0.78, 160), 86, Color(0.9, 0.57, 0.38, 0.10))
	for i in range(17):
		var x := float(i) * 84.0 - 18.0
		var h := 150.0 + float((i * 37) % 150)
		draw_rect(Rect2(x, 430.0 - h, 68.0, h), Color("#1b2b49"))
		for row in range(3):
			for col in range(2):
				if (i + row + col) % 3 != 0:
					draw_rect(Rect2(x + 13 + col * 28, 300.0 - h * 0.42 + row * 27, 7, 11), Color(0.88, 0.61, 0.39, 0.48))
	for i in range(12):
		var x := float(i) * 120.0 - 30.0
		draw_rect(Rect2(x, 505.0, 76.0, 85.0), Color("#15233b"))

func _draw_stage(size: Vector2) -> void:
	draw_rect(Rect2(0, FLOOR_Y, size.x, size.y - FLOOR_Y), Color("#18253a"))
	draw_rect(Rect2(0, FLOOR_Y, size.x, 5), Color("#e59a69"))
	draw_rect(Rect2(0, FLOOR_Y + 15, size.x, 3), Color("#304b68"))
	for i in range(18):
		var x := float(i) * 78.0
		draw_line(Vector2(x, FLOOR_Y + 26), Vector2(x + 30, FLOOR_Y + 26), Color("#31465e"), 2.0)
		draw_line(Vector2(x + 12, FLOOR_Y + 54), Vector2(x + 58, FLOOR_Y + 54), Color("#253951"), 2.0)

func _draw_health_bar(pos: Vector2, width: float, hp: float, tint: Color, caption: String) -> void:
	draw_string(ThemeDB.fallback_font, pos + Vector2(2, -9), caption, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color("#e8eef8"))
	draw_rect(Rect2(pos, Vector2(width, 22)), Color("#080f1d"))
	draw_rect(Rect2(pos + Vector2(3, 3), Vector2((width - 6) * hp / 100.0, 16)), tint)
	draw_rect(Rect2(pos, Vector2(width, 22)), Color(0.7, 0.82, 1.0, 0.4), false, 2.0)

func _draw_fighter(origin: Vector2, direction: float, hero: bool) -> void:
	var running := absf(Input.get_axis("move_left", "move_right")) > 0.1 or held_left or held_right
	var phase := elapsed * (10.0 if running else 2.0)
	var bob := absf(sin(phase)) * (8.0 if running else 2.0)
	var xform := Transform2D(0.0, Vector2(origin.x, origin.y - bob))
	var armor := Color("#dbe5f2") if hero else Color("#b64f4a")
	var dark := Color("#17243a") if hero else Color("#251b2c")
	var accent := Color("#39d8d0") if hero else Color("#ffad67")
	var skin := Color("#b98568") if hero else Color("#956957")
	var attack := attack_anim > 0.0 if hero else enemy_attack_anim > 0.0
	var swing := (1.0 - attack_anim / 0.30) if hero and attack else ((1.0 - enemy_attack_anim / 0.34) if attack else 0.0)
	var crouch := dodge_time > 0.0 and hero
	var torso_y := -116.0 + (18.0 if crouch else 0.0)
	var leg_swing := sin(phase) * (20.0 if running else 3.0)
	# Rear cloth and armored legs.
	_draw_poly(xform, [Vector2(-23, -95), Vector2(-48, -44), Vector2(-13, -52), Vector2(5, -98)], dark)
	_draw_poly(xform, [Vector2(-17, -75), Vector2(-34, -10), Vector2(-8, -8), Vector2(0, -72)], armor.darkened(0.15))
	_draw_poly(xform, [Vector2(7, -75), Vector2(20, -12), Vector2(44, -8), Vector2(30, -81)], armor)
	_draw_poly(xform, [Vector2(-37 + leg_swing, -16), Vector2(-3 + leg_swing, -16), Vector2(0 + leg_swing, 0), Vector2(-42 + leg_swing, 0)], dark)
	_draw_poly(xform, [Vector2(18 - leg_swing, -16), Vector2(47 - leg_swing, -16), Vector2(56 - leg_swing, 0), Vector2(16 - leg_swing, 0)], dark)
	# Torso: tapered breastplate, raised collar, chest inlay and belt.
	_draw_poly(xform, [Vector2(-34, torso_y + 8), Vector2(-27, torso_y - 38), Vector2(0, torso_y - 51), Vector2(30, torso_y - 36), Vector2(35, torso_y + 8), Vector2(0, torso_y + 22)], dark)
	_draw_poly(xform, [Vector2(-29, torso_y + 4), Vector2(-23, torso_y - 33), Vector2(0, torso_y - 44), Vector2(25, torso_y - 31), Vector2(29, torso_y + 4), Vector2(0, torso_y + 15)], armor)
	_draw_poly(xform, [Vector2(-6, torso_y - 35), Vector2(0, torso_y - 43), Vector2(8, torso_y - 34), Vector2(5, torso_y - 1), Vector2(0, torso_y + 6), Vector2(-5, torso_y - 1)], accent)
	_draw_poly(xform, [Vector2(-33, torso_y + 5), Vector2(32, torso_y + 5), Vector2(27, torso_y + 16), Vector2(-27, torso_y + 16)], dark)
	# Shoulder armour and arms.
	_draw_poly(xform, [Vector2(-35, torso_y - 31), Vector2(-54, torso_y - 37), Vector2(-63, torso_y - 18), Vector2(-42, torso_y - 8)], armor)
	_draw_poly(xform, [Vector2(30, torso_y - 32), Vector2(51, torso_y - 36), Vector2(61, torso_y - 17), Vector2(39, torso_y - 8)], armor)
	var arm_end := Vector2(48, torso_y + 7)
	if attack:
		arm_end = Vector2(68.0 + 62.0 * swing, torso_y - 26.0 - 25.0 * sin(swing * PI))
	_draw_poly(xform, [Vector2(42, torso_y - 17), Vector2(arm_end.x - 9, arm_end.y - 8), Vector2(arm_end.x + 2, arm_end.y + 8), Vector2(35, torso_y + 1)], dark)
	_draw_poly(xform, [Vector2(arm_end.x - 9, arm_end.y - 8), Vector2(arm_end.x + 2, arm_end.y + 8), Vector2(arm_end.x + 11, arm_end.y + 1), Vector2(arm_end.x + 1, arm_end.y - 15)], armor)
	# Helmeted head with glowing visor and crest.
	_draw_poly(xform, [Vector2(-22, torso_y - 53), Vector2(-19, torso_y - 83), Vector2(-5, torso_y - 96), Vector2(18, torso_y - 88), Vector2(25, torso_y - 65), Vector2(13, torso_y - 49), Vector2(-10, torso_y - 47)], dark)
	_draw_poly(xform, [Vector2(-17, torso_y - 58), Vector2(-15, torso_y - 81), Vector2(-3, torso_y - 90), Vector2(15, torso_y - 84), Vector2(20, torso_y - 65), Vector2(10, torso_y - 54), Vector2(-8, torso_y - 52)], armor)
	_draw_poly(xform, [Vector2(-15, torso_y - 72), Vector2(17, torso_y - 73), Vector2(14, torso_y - 63), Vector2(-13, torso_y - 63)], accent)
	_draw_poly(xform, [Vector2(-8, torso_y - 89), Vector2(0, torso_y - 111), Vector2(10, torso_y - 90)], accent)
	# Blade with a bright edge; direction flips with facing.
	var blade_start := arm_end + Vector2(7, -2)
	var blade_tip := blade_start + Vector2(62.0 * direction, -88.0 if attack else -58.0)
	_draw_poly(xform, [blade_start, blade_start + Vector2(8, -2), blade_tip + Vector2(5, 0), blade_tip], Color("#e7f4ff"))
	_draw_poly(xform, [blade_start + Vector2(5, -4), blade_tip + Vector2(4, -1), blade_tip + Vector2(5, 0)], accent)
	_draw_line(xform, blade_start + Vector2(-12, 7), blade_start + Vector2(16, -4), accent, 5.0)
	# Ground shadow.
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	draw_circle(Vector2(origin.x, FLOOR_Y + 2), 38.0, Color(0.02, 0.04, 0.08, 0.38))

func _draw_poly(xform: Transform2D, points: Array, color: Color) -> void:
	var transformed := PackedVector2Array()
	for point in points:
		transformed.append(xform * point)
	draw_colored_polygon(transformed, color)

func _draw_line(xform: Transform2D, a: Vector2, b: Vector2, color: Color, width: float) -> void:
	draw_line(xform * a, xform * b, color, width, true)
