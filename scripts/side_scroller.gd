extends Node3D
## Side-scrolling vertical slice. Kept on a redesign branch so the current arena remains recoverable.

const GRAVITY := 25.0
const RUN_SPEED := 6.2
const JUMP_SPEED := 10.5
const LANE_Z := 0.0

var player: CharacterBody3D
var enemy: CharacterBody3D
var player_hp := 100.0
var enemy_hp := 100.0
var attack_lock := 0.0
var attack_step := 0
var attack_chain_timer := 0.0
var dodge_timer := 0.0
var enemy_attack_timer := 0.0
var enemy_stun := 0.0
var game_over := false
var hp_player_fill: ColorRect
var hp_enemy_fill: ColorRect
var status_label: Label
var touch_left := false
var touch_right := false
var touch_jump := false
var touch_attack := false
var touch_dodge := false
var player_visual: Node3D
var enemy_visual: Node3D
var player_parts: Dictionary = {}
var enemy_parts: Dictionary = {}
var camera_rig: Node3D
var arena_width := 17.0

func _ready() -> void:
	_build_stage()
	_build_fighter(true)
	_build_fighter(false)
	_build_hud()
	_update_health_bars()

func _physics_process(delta: float) -> void:
	if game_over:
		return
	attack_lock = maxf(0.0, attack_lock - delta)
	attack_chain_timer = maxf(0.0, attack_chain_timer - delta)
	dodge_timer = maxf(0.0, dodge_timer - delta)
	enemy_stun = maxf(0.0, enemy_stun - delta)
	_update_player(delta)
	_update_enemy(delta)
	_animate_character(player, player_visual, player_parts, delta, true)
	_animate_character(enemy, enemy_visual, enemy_parts, delta, false)
	_update_camera(delta)
	if player_hp <= 0.0:
		_finish_round("DEFEATED  •  TAP RESTART")
	elif enemy_hp <= 0.0:
		_finish_round("VICTORY  •  TAP RESTART")

func _build_stage() -> void:
	var world := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("#111a2d")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("#8ca5d2")
	env.ambient_light_energy = 0.8
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	world.environment = env
	add_child(world)
	var key := DirectionalLight3D.new()
	key.rotation_degrees = Vector3(-22, -18, 0)
	key.light_energy = 1.25
	key.shadow_enabled = true
	add_child(key)

	# Layered dusk skyline: foreground silhouettes and distant towers create parallax depth.
	_add_box(self, Vector3(0, 4.0, -9.0), Vector3(32, 12, 0.25), Color("#1a2943"), false)
	_add_disc(Vector3(7.0, 8.1, -8.4), 1.05, Color("#e8a86d"))
	for i in range(18):
		var x := -15.0 + float(i) * 1.8
		var h := 2.2 + float((i * 7) % 5) * 0.62
		_add_box(self, Vector3(x, h * 0.5, -7.0), Vector3(1.25, h, 0.35), Color("#243653"), false)
		for w in range(2):
			_add_box(self, Vector3(x - 0.28 + float(w) * 0.55, 0.8 + h * 0.35, -6.78), Vector3(0.12, 0.18, 0.04), Color("#e5a56c"), false)
	for i in range(11):
		var x := -14.0 + float(i) * 2.8
		var h := 3.0 + float((i * 3) % 4) * 0.8
		_add_box(self, Vector3(x, h * 0.5, -4.8), Vector3(1.9, h, 0.35), Color("#17243a"), false)

	# Broad combat platform with bevel-like side trim and a lit rear edge.
	_add_box(self, Vector3(0, -0.38, 0), Vector3(22, 0.72, 5.0), Color("#27364f"), true)
	var floor_body := StaticBody3D.new()
	floor_body.position = Vector3(0, -0.38, 0)
	var floor_collision := CollisionShape3D.new()
	var floor_shape := BoxShape3D.new()
	floor_shape.size = Vector3(22, 0.72, 5.0)
	floor_collision.shape = floor_shape
	floor_body.add_child(floor_collision)
	add_child(floor_body)
	_add_box(self, Vector3(0, -0.02, -2.46), Vector3(22, 0.13, 0.14), Color("#e39a67"), false)
	_add_box(self, Vector3(0, -0.77, 0), Vector3(22, 0.18, 5.1), Color("#111b2d"), false)
	for x in [-9.5, -6.0, -2.5, 2.5, 6.0, 9.5]:
		_add_box(self, Vector3(x, 0.015, -2.1), Vector3(0.055, 0.025, 0.18), Color("#63d6dc"), false)

	var cam := Camera3D.new()
	cam.name = "SideCamera"
	cam.position = Vector3(0, 4.4, 17.5)
	cam.look_at(Vector3(0, 2.2, 0), Vector3.UP)
	cam.fov = 43.0
	cam.current = true
	add_child(cam)
	camera_rig = cam

func _build_fighter(is_player: bool) -> void:
	var body := CharacterBody3D.new()
	body.name = "Vanguard" if is_player else "Raider"
	body.position = Vector3(-3.3 if is_player else 3.3, 0.1, LANE_Z)
	body.floor_snap_length = 0.25
	add_child(body)
	var capsule := CollisionShape3D.new()
	var shape := CapsuleShape3D.new()
	shape.radius = 0.42
	shape.height = 2.0
	capsule.shape = shape
	capsule.position.y = 1.0
	body.add_child(capsule)
	var parts := _make_warrior(is_player)
	body.add_child(parts.root)
	if is_player:
		player = body
		player_visual = parts.root
		player_parts = parts
	else:
		enemy = body
		enemy_visual = parts.root
		enemy_parts = parts
		enemy_visual.rotation.y = PI

func _make_warrior(hero: bool) -> Dictionary:
	var root := Node3D.new()
	root.name = "AnimatedRig"
	var armor := Color("#d8e1ed") if hero else Color("#c45b4b")
	var dark := Color("#172337") if hero else Color("#241b2a")
	var accent := Color("#37d5d0") if hero else Color("#ffad65")
	var metal := _mat(armor, 0.34, true)
	var shadow := _mat(dark, 0.52, false)
	var glow := _mat(accent, 0.25, true)
	var skin := _mat(Color("#b8876a") if hero else Color("#8d6659"), 0.7, false)
	var torso := Node3D.new()
	torso.name = "TorsoPivot"
	torso.position.y = 1.28
	root.add_child(torso)
	_add_capsule(torso, Vector3(0, 0.0, 0), 0.38, 0.62, shadow)
	_add_box(torso, Vector3(0, 0.02, 0.0), Vector3(0.7, 0.55, 0.32), metal, true)
	_add_box(torso, Vector3(0, 0.08, 0.19), Vector3(0.28, 0.32, 0.035), glow, false)
	_add_box(torso, Vector3(0, -0.34, 0), Vector3(0.68, 0.14, 0.34), shadow, true)
	# Shoulder plates and forearm guards create a strong readable silhouette.
	for side in [-1.0, 1.0]:
		_add_sphere(torso, Vector3(side * 0.48, 0.22, 0), 0.22, metal)
		_add_box(torso, Vector3(side * 0.5, -0.06, 0.02), Vector3(0.2, 0.38, 0.25), shadow, true)
	var head_pivot := Node3D.new()
	head_pivot.position = Vector3(0, 0.56, 0)
	torso.add_child(head_pivot)
	_add_sphere(head_pivot, Vector3(0, 0.05, 0), 0.26, skin)
	_add_box(head_pivot, Vector3(0, 0.2, 0.015), Vector3(0.56, 0.2, 0.4), shadow, true)
	_add_box(head_pivot, Vector3(0.02, 0.02, 0.235), Vector3(0.42, 0.11, 0.055), glow, false)
	_add_box(head_pivot, Vector3(-0.2, 0.34, 0), Vector3(0.1, 0.3, 0.12), accent, true)
	_add_box(head_pivot, Vector3(0.2, 0.34, 0), Vector3(0.1, 0.3, 0.12), accent, true)

	var arm_l := _make_limb(root, Vector3(-0.48, 1.42, 0), shadow, metal, 0.68)
	var arm_r := _make_limb(root, Vector3(0.48, 1.42, 0), shadow, metal, 0.68)
	var leg_l := _make_limb(root, Vector3(-0.2, 0.78, 0), shadow, metal, 0.78)
	var leg_r := _make_limb(root, Vector3(0.2, 0.78, 0), shadow, metal, 0.78)
	# Short split tabard and rear cloth strip.
	_add_box(root, Vector3(-0.16, 0.85, -0.22), Vector3(0.24, 0.56, 0.08), glow, true)
	_add_box(root, Vector3(0.16, 0.85, -0.22), Vector3(0.24, 0.56, 0.08), shadow, true)
	_add_box(root, Vector3(-0.18, 1.1, -0.36), Vector3(0.18, 0.72, 0.06), accent.darkened(0.2), true)
	var sword := Node3D.new()
	sword.name = "WeaponPivot"
	sword.position = Vector3(0.58, 1.22, 0)
	root.add_child(sword)
	_add_box(sword, Vector3(0.0, 0.48, 0), Vector3(0.12, 0.88, 0.07), metal, true)
	_add_box(sword, Vector3(0.0, 0.08, 0), Vector3(0.35, 0.1, 0.12), glow, false)
	_add_box(sword, Vector3(0.0, -0.12, 0), Vector3(0.11, 0.25, 0.1), shadow, true)
	return {"root": root, "torso": torso, "arm_l": arm_l, "arm_r": arm_r, "leg_l": leg_l, "leg_r": leg_r, "weapon": sword}

func _make_limb(parent: Node3D, at: Vector3, dark: Material, plate: Material, length: float) -> Node3D:
	var pivot := Node3D.new()
	pivot.position = at
	parent.add_child(pivot)
	_add_capsule(pivot, Vector3(0, -length * 0.42, 0), 0.115, length * 0.82, dark)
	_add_box(pivot, Vector3(0, -length * 0.25, 0.12), Vector3(0.22, 0.22, 0.12), plate, true)
	return pivot

func _update_player(delta: float) -> void:
	var axis := Input.get_axis("move_left", "move_right")
	if touch_left: axis = -1.0
	if touch_right: axis = 1.0
	if touch_left and touch_right: axis = 0.0
	if dodge_timer > 0.0:
		player.velocity.x = (1.0 if player_visual.rotation.y == 0.0 else -1.0) * 12.0
	else:
		player.velocity.x = axis * RUN_SPEED
	player.velocity.z = 0.0
	if (Input.is_action_just_pressed("jump") or touch_jump) and player.is_on_floor():
		player.velocity.y = JUMP_SPEED
		touch_jump = false
	if Input.is_action_just_pressed("dash") or touch_dodge:
		dodge_timer = 0.22
		touch_dodge = false
	if axis != 0.0:
		player_visual.rotation.y = 0.0 if axis > 0.0 else PI
	if (Input.is_action_just_pressed("attack") or touch_attack) and attack_lock <= 0.0:
		_player_attack()
		touch_attack = false
	player.velocity.y -= GRAVITY * delta
	player.move_and_slide()
	player.global_position.x = clampf(player.global_position.x, -arena_width * 0.5, arena_width * 0.5)
	player.global_position.z = LANE_Z

func _player_attack() -> void:
	if not is_instance_valid(enemy) or enemy_hp <= 0.0:
		return
	attack_step = (attack_step % 3) + 1 if attack_chain_timer > 0.0 else 1
	attack_chain_timer = 0.72
	attack_lock = 0.28
	var facing := 1.0 if player_visual.rotation.y == 0.0 else -1.0
	var dx := enemy.global_position.x - player.global_position.x
	if absf(dx) <= 2.25 and signf(dx) == facing:
		var damage := 13.0 + float(attack_step) * 3.0
		enemy_hp = maxf(0.0, enemy_hp - damage)
		enemy_stun = 0.24
		enemy.velocity.x = facing * (3.2 + float(attack_step))
		enemy.velocity.y = 2.2 if attack_step == 3 else 0.8
		_spawn_hit_spark(enemy.global_position + Vector3(0, 1.2, 0))
		status_label.text = ["", "QUICK SLASH", "CROSS CUT", "HEAVY FINISH"][attack_step]
	_update_health_bars()

func _update_enemy(delta: float) -> void:
	if enemy_hp <= 0.0:
		enemy.velocity.x = move_toward(enemy.velocity.x, 0.0, 8.0 * delta)
		enemy.velocity.y -= GRAVITY * delta
		enemy.move_and_slide()
		return
	if enemy_stun > 0.0:
		enemy.velocity.x = move_toward(enemy.velocity.x, 0.0, 5.0 * delta)
	else:
		var dx := player.global_position.x - enemy.global_position.x
		var distance := absf(dx)
		enemy_visual.rotation.y = 0.0 if dx > 0.0 else PI
		if distance > 1.55:
			enemy.velocity.x = signf(dx) * 2.5
		else:
			enemy.velocity.x = move_toward(enemy.velocity.x, 0.0, 12.0 * delta)
			enemy_attack_timer -= delta
			if enemy_attack_timer <= 0.0:
				enemy_attack_timer = 1.25
				if dodge_timer <= 0.0:
					player_hp = maxf(0.0, player_hp - 8.0)
					player.velocity.x = -signf(dx) * 2.2
					_spawn_hit_spark(player.global_position + Vector3(0, 1.0, 0))
					_update_health_bars()
	enemy.velocity.z = 0.0
	enemy.velocity.y -= GRAVITY * delta
	enemy.move_and_slide()
	enemy.global_position.z = LANE_Z

func _animate_character(body: CharacterBody3D, rig: Node3D, parts: Dictionary, delta: float, hero: bool) -> void:
	if not is_instance_valid(body) or not is_instance_valid(rig):
		return
	var moving := absf(body.velocity.x) > 0.45 and body.is_on_floor()
	var t := Time.get_ticks_msec() * 0.001
	var stride := sin(t * 10.0) * 0.58 if moving else 0.0
	(parts.leg_l as Node3D).rotation.z = lerpf((parts.leg_l as Node3D).rotation.z, stride, delta * 12.0)
	(parts.leg_r as Node3D).rotation.z = lerpf((parts.leg_r as Node3D).rotation.z, -stride, delta * 12.0)
	(parts.arm_l as Node3D).rotation.z = lerpf((parts.arm_l as Node3D).rotation.z, -stride * 0.65, delta * 12.0)
	(parts.arm_r as Node3D).rotation.z = lerpf((parts.arm_r as Node3D).rotation.z, stride * 0.65, delta * 12.0)
	if body == player and attack_lock > 0.0:
		(parts.weapon as Node3D).rotation.z = lerpf((parts.weapon as Node3D).rotation.z, -1.5 if attack_step != 3 else -2.2, delta * 22.0)
	else:
		(parts.weapon as Node3D).rotation.z = lerpf((parts.weapon as Node3D).rotation.z, 0.0, delta * 10.0)
	(parts.torso as Node3D).rotation.z = lerpf((parts.torso as Node3D).rotation.z, -0.12 if moving else 0.0, delta * 8.0)
	if not body.is_on_floor():
		(parts.torso as Node3D).rotation.z = lerpf((parts.torso as Node3D).rotation.z, -0.2, delta * 8.0)

func _update_camera(delta: float) -> void:
	if is_instance_valid(camera_rig):
		var target := Vector3(clampf(player.global_position.x * 0.22, -1.6, 1.6), 4.4, 17.5)
		camera_rig.position = camera_rig.position.lerp(target, delta * 3.2)
		camera_rig.look_at(Vector3(clampf(player.global_position.x * 0.22, -1.6, 1.6), 2.2, 0), Vector3.UP)

func _build_hud() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	var root := Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layer.add_child(root)
	var top := HBoxContainer.new()
	top.position = Vector2(28, 22)
	top.size = Vector2(560, 68)
	top.add_theme_constant_override("separation", 18)
	root.add_child(top)
	var pbox := _health_panel("VANGUARD", Color("#36d7d0"))
	top.add_child(pbox)
	var ebox := _health_panel("RAIDER", Color("#f08a62"))
	top.add_child(ebox)
	hp_player_fill = pbox.get_node("Track/Fill") as ColorRect
	hp_enemy_fill = ebox.get_node("Track/Fill") as ColorRect
	status_label = Label.new()
	status_label.text = "THE LAST HARBOR  •  ROUND 01"
	status_label.position = Vector2(0, 28)
	status_label.size = Vector2(1280, 38)
	status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	status_label.add_theme_font_size_override("font_size", 21)
	status_label.add_theme_color_override("font_color", Color("#f0e7db"))
	root.add_child(status_label)
	var controls := HBoxContainer.new()
	controls.anchor_left = 0.5
	controls.anchor_top = 1.0
	controls.anchor_right = 0.5
	controls.anchor_bottom = 1.0
	controls.position = Vector2(-310, -104)
	controls.size = Vector2(620, 78)
	controls.add_theme_constant_override("separation", 12)
	root.add_child(controls)
	_add_touch_button(controls, "◀", "left")
	_add_touch_button(controls, "▶", "right")
	_add_touch_button(controls, "JUMP", "jump")
	_add_touch_button(controls, "DODGE", "dodge")
	_add_touch_button(controls, "ATTACK", "attack")
	var restart := Button.new()
	restart.text = "RESTART"
	restart.position = Vector2(1120, 22)
	restart.size = Vector2(130, 48)
	restart.pressed.connect(_restart_round)
	root.add_child(restart)

func _health_panel(caption: String, color: Color) -> PanelContainer:
	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(250, 58)
	var style := StyleBoxFlat.new()
	style.bg_color = Color("#101b2c")
	style.border_color = color
	style.set_border_width_all(2)
	style.set_corner_radius_all(10)
	style.content_margin_left = 12
	style.content_margin_right = 12
	style.content_margin_top = 7
	style.content_margin_bottom = 7
	panel.add_theme_stylebox_override("panel", style)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 4)
	panel.add_child(col)
	var label := Label.new()
	label.text = caption
	label.add_theme_font_size_override("font_size", 13)
	col.add_child(label)
	var track := ColorRect.new()
	track.name = "Track"
	track.custom_minimum_size = Vector2(220, 12)
	track.color = Color("#26354b")
	col.add_child(track)
	var fill := ColorRect.new()
	fill.name = "Fill"
	fill.color = color
	fill.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	track.add_child(fill)
	return panel

func _add_touch_button(parent: HBoxContainer, caption: String, action: String) -> void:
	var b := Button.new()
	b.text = caption
	b.custom_minimum_size = Vector2(104, 64)
	b.add_theme_font_size_override("font_size", 17)
	parent.add_child(b)
	b.button_down.connect(func(): _set_touch(action, true))
	b.button_up.connect(func(): _set_touch(action, false))

func _set_touch(action: String, pressed: bool) -> void:
	match action:
		"left": touch_left = pressed
		"right": touch_right = pressed
		"jump": touch_jump = pressed
		"dodge": touch_dodge = pressed
		"attack": touch_attack = pressed

func _update_health_bars() -> void:
	if is_instance_valid(hp_player_fill):
		hp_player_fill.anchor_right = player_hp / 100.0
	if is_instance_valid(hp_enemy_fill):
		hp_enemy_fill.anchor_right = enemy_hp / 100.0

func _spawn_hit_spark(at: Vector3) -> void:
	var burst := Node3D.new()
	burst.position = at
	add_child(burst)
	for i in range(7):
		var shard := MeshInstance3D.new()
		var mesh := BoxMesh.new()
		mesh.size = Vector3(0.08, 0.34, 0.06)
		shard.mesh = mesh
		var material := _mat(Color("#ffd28a"), 0.3, true)
		shard.material_override = material
		shard.rotation.z = TAU * float(i) / 7.0
		burst.add_child(shard)
	var tween := create_tween()
	tween.tween_property(burst, "scale", Vector3(1.8, 1.8, 1.0), 0.16)
		tween.tween_callback(burst.queue_free)

func _finish_round(message: String) -> void:
	game_over = true
	status_label.text = message

func _restart_round() -> void:
	get_tree().reload_current_scene()

func _add_box(parent: Node3D, at: Vector3, size: Vector3, color: Color, bevel: bool) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = size
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = _mat(color, 0.72, false)
	node.position = at
	parent.add_child(node)
	return node

func _add_capsule(parent: Node3D, at: Vector3, radius: float, height: float, material: Material) -> MeshInstance3D:
	var mesh := CapsuleMesh.new()
	mesh.radius = radius
	mesh.height = height
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = material
	node.position = at
	parent.add_child(node)
	return node

func _add_sphere(parent: Node3D, at: Vector3, radius: float, material: Material) -> MeshInstance3D:
	var mesh := SphereMesh.new()
	mesh.radius = radius
	mesh.height = radius * 2.0
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = material
	node.position = at
	parent.add_child(node)
	return node

func _add_disc(at: Vector3, radius: float, color: Color) -> void:
	var mesh := SphereMesh.new()
	mesh.radius = radius
	mesh.height = radius * 2.0
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = _mat(color, 0.8, true)
	node.position = at
	add_child(node)

func _mat(color: Color, roughness: float, emissive: bool) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = roughness
	if emissive:
		m.emission_enabled = true
		m.emission = color
		m.emission_energy_multiplier = 0.35
	return m
