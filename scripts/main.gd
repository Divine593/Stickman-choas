extends Node3D

const FighterScript = preload("res://scripts/fighter.gd")
const EnemyScript = preload("res://scripts/enemy.gd")
const AllyScript = preload("res://scripts/ally.gd")
const AudioManagerScript = preload("res://scripts/audio_manager.gd")

var player: ChaosFighter
var enemies: Array[ChaosEnemy] = []
var allies: Array[Node3D] = []
var owned_allies: Array[int] = []
const ALLY_COSTS := [150, 220, 280, 320]
const MAX_ACTIVE_ALLIES := 4
var hud: CanvasLayer
var player_health_bar: ProgressBar
var enemy_health_bar: ProgressBar
var opposition_title: Label
var status_label: Label
var round_over := false
var round_started := false
var enemy_spawn_count := 3
var camera: Camera3D
var restart_button: Button
var score_label: Label
var wave_label: Label
var defeated_count := 0
var wave_number := 1
var total_score := 0
var total_coins := 0
var second_wind_tokens := 0
var coin_label: Label
var shop_coin_label: Label
var shop_message_label: Label
var shop_overlay: ColorRect
var shop_button: Button
var shop_open := false
var monetization_manager: Node
var last_round_won := false
var rounds_since_interstitial := 0
var last_interstitial_time_msec := 0
var interstitial_restart_pending := false
const INTERSTITIAL_ROUND_INTERVAL := 3
const INTERSTITIAL_MIN_INTERVAL_MSEC := 180000
const REWARDED_COIN_BONUS := 50
const REVIVE_TOKEN_COST := 100
const MAX_REVIVE_TOKENS := 3
const PROFILE_PATH := "user://stickman_chaos_profile.cfg"
var mobile_directions: Dictionary = {}
var pause_overlay: ColorRect
var settings_overlay: ColorRect
var music_volume := 0.65
var sfx_volume := 0.85
var settings_config := ConfigFile.new()
var pause_button: Button
var dodge_button: Button
var special_buttons: Array[Button] = []
var is_paused := false
var title_overlay: ColorRect
var fighter_choice_buttons: Array[Button] = []
var selected_fighter_style := 0
var total_enemy_max_health := 0.0
var upgrade_overlay: ColorRect
var upgrade_target_is_ally := false
var upgrade_ally_selection := 0
var upgrade_summary_label: Label
var upgrade_target_label: Label
var upgrade_detail_label: Label
var upgrade_buttons: Array[Button] = []
var fighter_upgrades: Dictionary = {}
var ally_upgrades: Dictionary = {}
const UPGRADE_KEYS := ["power", "vitality", "agility", "mastery"]
const UPGRADE_NAMES := ["COMBAT POWER", "VITALITY", "AGILITY", "SKILL MASTERY"]
const UPGRADE_MAX_LEVEL := 5
const UPGRADE_BASE_COST := 60
const FIGHTER_NAMES := ["VANGUARD", "STRIKER", "PHANTOM", "SENTINEL", "VOLT", "REAPER", "VELOCITY", "TITAN", "TEMPEST"]
const ALLY_NAMES := ["BLADE ALLY", "MEDIC ALLY", "GUARDIAN ALLY", "RANGER ALLY"]

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_load_profile()
	_load_settings()
	var audio_manager := AudioManagerScript.new()
	audio_manager.name = "AudioManager"
	add_child(audio_manager)
	_apply_audio_settings()
	_setup_monetization()
	_build_world()
	_build_hud()
	_build_title_screen()

func _process(_delta: float) -> void:
	if is_instance_valid(player) and is_instance_valid(camera):
		var target_position := player.global_position + Vector3(0.0, 10.5, 11.5)
		camera.global_position = camera.global_position.lerp(target_position, 0.08)
		camera.look_at(player.global_position + Vector3.UP * 0.7, Vector3.UP)

	if is_instance_valid(player):
		if is_instance_valid(dodge_button):
			dodge_button.text = "DODGE" if player.dash_cooldown <= 0.05 else "DODGE %.1f" % player.dash_cooldown
		for i in range(special_buttons.size()):
			var ability_button: Button = special_buttons[i]
			if is_instance_valid(ability_button):
				var cooldown: float = player.get_special_cooldown(i)
				ability_button.text = player.get_special_name(i) if cooldown <= 0.05 else "WAIT  %.1fs" % cooldown
				ability_button.disabled = cooldown > 0.05
	_prune_enemies()
	if round_started and not round_over and enemies.is_empty():
		_finish_round(true)

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel") and not round_over:
		_toggle_pause()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("restart") and round_over:
		_restart_round()


func _setup_monetization() -> void:
	var manager_script: Script = load("res://scripts/monetization_manager.gd")
	if manager_script == null:
		return
	monetization_manager = manager_script.new()
	monetization_manager.name = "MonetizationManager"
	monetization_manager.reward_earned.connect(_on_rewarded_coin_ad_earned)
	monetization_manager.ad_unavailable.connect(_on_rewarded_ad_unavailable)
	monetization_manager.interstitial_closed.connect(_on_interstitial_closed)
	monetization_manager.interstitial_unavailable.connect(_on_interstitial_unavailable)
	add_child(monetization_manager)

func _on_rewarded_coin_ad_earned() -> void:
	total_coins += REWARDED_COIN_BONUS
	_save_profile()
	_update_scoreboard()
	_update_shop_labels()
	if is_instance_valid(shop_message_label):
		shop_message_label.text = "+%d COINS • REWARD CLAIMED" % REWARDED_COIN_BONUS

func _on_rewarded_ad_unavailable() -> void:
	if is_instance_valid(shop_message_label):
		shop_message_label.text = "NO AD AVAILABLE • TRY AGAIN LATER"

func _on_interstitial_closed() -> void:
	if interstitial_restart_pending:
		interstitial_restart_pending = false
		_restart_round_now()

func _on_interstitial_unavailable() -> void:
	if interstitial_restart_pending:
		interstitial_restart_pending = false
		_restart_round_now()

func _build_world() -> void:
	var environment := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.035, 0.047, 0.075)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.42, 0.49, 0.64)
	env.ambient_light_energy = 0.7
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	environment.environment = env
	add_child(environment)

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-48.0, -32.0, 0.0)
	sun.light_energy = 1.25
	sun.shadow_enabled = true
	add_child(sun)

	_add_static_box(Vector3(0.0, -0.45, 0.0), Vector3(24.0, 0.8, 24.0), Color(0.10, 0.14, 0.20))
	_add_static_box(Vector3(0.0, 1.0, -12.0), Vector3(24.0, 2.0, 0.7), Color(0.12, 0.18, 0.25))
	_add_static_box(Vector3(0.0, 1.0, 12.0), Vector3(24.0, 2.0, 0.7), Color(0.12, 0.18, 0.25))
	_add_static_box(Vector3(-12.0, 1.0, 0.0), Vector3(0.7, 2.0, 24.0), Color(0.12, 0.18, 0.25))
	_add_static_box(Vector3(12.0, 1.0, 0.0), Vector3(0.7, 2.0, 24.0), Color(0.12, 0.18, 0.25))
	_build_arena_floor_details()

	for i in range(8):
		var angle := TAU * float(i) / 8.0
		var position := Vector3(cos(angle) * 8.2, 0.0, sin(angle) * 8.2)
		_add_decorative_pillar(position)

	var camera_node := Camera3D.new()
	camera_node.name = "ArenaCamera"
	camera_node.position = Vector3(0.0, 11.0, 12.0)
	camera_node.rotation_degrees = Vector3(-35.0, 0.0, 0.0)
	camera_node.current = true
	camera_node.fov = 58.0
	add_child(camera_node)
	camera = camera_node


func _build_arena_floor_details() -> void:
	_add_floor_ring(1.85, 1.96, Color(0.16, 0.82, 0.72), -0.038)
	_add_floor_ring(4.75, 4.84, Color(0.12, 0.34, 0.46), -0.038)
	_add_floor_ring(10.8, 10.9, Color(0.13, 0.28, 0.36), -0.038)

	for i in range(12):
		var angle := TAU * float(i) / 12.0
		var line := MeshInstance3D.new()
		var mesh := BoxMesh.new()
		mesh.size = Vector3(0.035, 0.018, 2.55)
		line.mesh = mesh
		line.position = Vector3(cos(angle) * 3.5, -0.038, sin(angle) * 3.5)
		line.rotation.y = -angle
		line.material_override = _material(Color(0.11, 0.2, 0.27), 0.85)
		add_child(line)

	for i in range(4):
		var angle := PI * 0.5 * float(i) + PI * 0.25
		var beacon := MeshInstance3D.new()
		var mesh := BoxMesh.new()
		mesh.size = Vector3(0.42, 0.12, 0.42)
		beacon.mesh = mesh
		beacon.position = Vector3(cos(angle) * 9.6, -0.035, sin(angle) * 9.6)
		beacon.material_override = _material(Color(0.92, 0.28, 0.17), 0.4, true)
		add_child(beacon)

func _add_floor_ring(inner_radius: float, outer_radius: float, color: Color, y: float) -> void:
	var ring := MeshInstance3D.new()
	var mesh := TorusMesh.new()
	mesh.inner_radius = inner_radius
	mesh.outer_radius = outer_radius
	mesh.rings = 64
	mesh.ring_segments = 8
	ring.mesh = mesh
	ring.position.y = y
	ring.material_override = _material(color, 0.55, true)
	add_child(ring)


func _add_static_box(at: Vector3, size: Vector3, color: Color) -> void:
	var body := StaticBody3D.new()
	body.position = at
	var collision := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	collision.shape = shape
	body.add_child(collision)
	var mesh := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = size
	mesh.mesh = box
	mesh.material_override = _material(color, 0.82)
	body.add_child(mesh)
	add_child(body)

func _add_decorative_pillar(at: Vector3) -> void:
	var pillar := MeshInstance3D.new()
	var mesh := CylinderMesh.new()
	mesh.top_radius = 0.24
	mesh.bottom_radius = 0.42
	mesh.height = 2.4
	pillar.mesh = mesh
	pillar.position = at + Vector3.UP * 1.2
	pillar.material_override = _material(Color(0.16, 0.25, 0.34), 0.65)
	add_child(pillar)

	var ring := MeshInstance3D.new()
	var ring_mesh := TorusMesh.new()
	ring_mesh.inner_radius = 0.34
	ring_mesh.outer_radius = 0.43
	ring.mesh = ring_mesh
	ring.position = at + Vector3.UP * 2.25
	ring.material_override = _material(Color(0.18, 0.88, 0.72), 0.4, true)
	add_child(ring)

func _material(color: Color, roughness := 0.7, emission := false) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = roughness
	if emission:
		material.emission_enabled = true
		material.emission = color
		material.emission_energy_multiplier = 0.35
	return material

func _spawn_player() -> void:
	player = FighterScript.new() as ChaosFighter
	player.name = "Player"
	player.add_to_group("player")
	player.fighter_style = selected_fighter_style
	_apply_fighter_upgrades(player, selected_fighter_style)
	player.process_mode = Node.PROCESS_MODE_PAUSABLE
	player.position = Vector3(0.0, 0.15, 2.5)
	add_child(player)
	player.health_changed.connect(_on_player_health_changed)
	player.defeated.connect(_on_player_defeated)

	var collision := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.36
	capsule.height = 1.9
	collision.shape = capsule
	player.add_child(collision)

func _spawn_enemy(index: int, boss: bool = false) -> void:
	var enemy := EnemyScript.new() as ChaosEnemy
	enemy.is_boss = boss
	enemy.name = "Boss_%02d" % wave_number if boss else "Enemy_%02d" % index
	enemy.process_mode = Node.PROCESS_MODE_PAUSABLE
	if not boss:
		enemy.enemy_type = _enemy_archetype_for_wave(index)
	var angle := TAU * float(index) / float(maxi(1, enemy_spawn_count)) + 0.4
	enemy.position = Vector3(cos(angle) * (7.0 if boss else 6.0), 0.15, sin(angle) * (7.0 if boss else 6.0))
	enemy.target = player
	if boss:
		enemy.max_health = 650.0 + float(wave_number / 5) * 90.0
		enemy.attack_damage = 18.0 + float(wave_number / 5) * 1.5
		enemy.move_speed = 2.9 + float(wave_number / 5) * 0.08
		enemy.attack_reach = 2.0
		var boss_names := ["IRON WARDEN", "VOLT TYRANT", "VOID REAPER", "FROST COLOSSUS", "ASHEN OVERLORD", "STORM EMPRESS"]
		enemy.boss_title = boss_names[(int(wave_number / 5) - 1) % boss_names.size()]
		if enemy.boss_title == "VOLT TYRANT" or enemy.boss_title == "STORM EMPRESS":
			enemy.attack_reach = 6.0
			enemy.attack_windup = 0.58
		elif enemy.boss_title == "VOID REAPER":
			enemy.attack_reach = 2.4
	add_child(enemy)
	var collision := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.62 if boss else 0.36
	capsule.height = 2.85 if boss else 1.9
	collision.shape = capsule
	enemy.add_child(collision)
	enemy.defeated.connect(_on_enemy_defeated.bind(boss))
	enemies.append(enemy)
	total_enemy_max_health += enemy.max_health

func _start_round() -> void:
	_clear_allies()
	_spawn_owned_allies()
	round_over = false
	round_started = true
	defeated_count = 0
	total_enemy_max_health = 0.0
	if player_health_bar:
		player_health_bar.value = 100.0
	if enemy_health_bar:
		enemy_health_bar.value = 100.0
	_update_scoreboard()
	var boss_wave := wave_number % 5 == 0
	if boss_wave:
		for i in range(enemy_spawn_count):
			_spawn_enemy(i, i == 0)
		opposition_title.text = "BOSS • " + _boss_title_for_wave(wave_number)
		_update_status("BOSS APPROACHING • SURVIVE THE SLAM")
	else:
		for i in range(enemy_spawn_count):
			_spawn_enemy(i)
		opposition_title.text = "OPPOSITION"
		_update_status("ELIMINATE ALL OPPONENTS")

func _prune_enemies() -> void:
	var alive: Array[ChaosEnemy] = []
	for enemy in enemies:
		if is_instance_valid(enemy) and enemy.health > 0.0:
			alive.append(enemy)
	enemies = alive
	if enemy_health_bar:
		var total := 0.0
		for enemy in enemies:
			total += enemy.health
		enemy_health_bar.value = total / maxf(1.0, total_enemy_max_health) * 100.0

func _build_hud() -> void:
	hud = CanvasLayer.new()
	hud.layer = 5
	hud.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(hud)

	var panel := PanelContainer.new()
	panel.position = Vector2(22, 18)
	panel.custom_minimum_size = Vector2(290, 94)
	panel.add_theme_stylebox_override("panel", _panel_style(Color(0.035, 0.055, 0.09, 0.88), Color(0.18, 0.88, 0.72, 0.65)))
	hud.add_child(panel)

	var stats := VBoxContainer.new()
	stats.add_theme_constant_override("separation", 7)
	panel.add_child(stats)

	var player_title := _label("FIGHTER", 13, Color(0.72, 0.82, 0.9))
	stats.add_child(player_title)
	player_health_bar = _make_bar(Color(0.18, 0.88, 0.72))
	stats.add_child(player_health_bar)
	opposition_title = _label("OPPOSITION", 12, Color(0.9, 0.66, 0.62))
	stats.add_child(opposition_title)
	enemy_health_bar = _make_bar(Color(0.95, 0.28, 0.22))
	stats.add_child(enemy_health_bar)
	player_health_bar.value = 100.0
	enemy_health_bar.value = 100.0

	var score_panel := PanelContainer.new()
	score_panel.anchor_left = 1.0
	score_panel.anchor_right = 1.0
	score_panel.offset_left = -224
	score_panel.offset_right = -22
	score_panel.offset_top = 18
	score_panel.offset_bottom = 94
	score_panel.add_theme_stylebox_override("panel", _panel_style(Color(0.035, 0.055, 0.09, 0.88), Color(0.95, 0.48, 0.22, 0.65)))
	hud.add_child(score_panel)
	var score_stack := VBoxContainer.new()
	score_stack.add_theme_constant_override("separation", 4)
	score_panel.add_child(score_stack)
	wave_label = _label("WAVE 01", 13, Color(1.0, 0.68, 0.35))
	score_stack.add_child(wave_label)
	score_label = _label("SCORE  000000", 17, Color(0.94, 0.97, 1.0))
	score_stack.add_child(score_label)
	coin_label = _label("COINS  %05d" % total_coins, 13, Color(0.72, 1.0, 0.72))
	score_stack.add_child(coin_label)

	status_label = _label("GET READY", 20, Color(0.94, 0.97, 1.0))
	status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	status_label.anchor_left = 0.25
	status_label.anchor_right = 0.75
	status_label.anchor_top = 0.04
	status_label.offset_bottom = 40
	hud.add_child(status_label)

	_build_touch_controls()
	_build_pause_overlay()
	_build_settings_overlay()
	_build_shop_overlay()
	_build_upgrade_overlay()

func _build_title_screen() -> void:
	title_overlay = ColorRect.new()
	title_overlay.name = "TitleScreen"
	title_overlay.color = Color(0.008, 0.015, 0.03, 0.9)
	title_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	title_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	hud.add_child(title_overlay)

	var panel := PanelContainer.new()
	panel.anchor_left = 0.5
	panel.anchor_right = 0.5
	panel.anchor_top = 0.5
	panel.anchor_bottom = 0.5
	panel.offset_left = -190
	panel.offset_right = 190
	panel.offset_top = -340
	panel.offset_bottom = 340
	panel.add_theme_stylebox_override("panel", _panel_style(Color(0.025, 0.045, 0.075, 0.99), Color(0.18, 0.88, 0.72, 0.95)))
	title_overlay.add_child(panel)

	var stack := VBoxContainer.new()
	stack.alignment = BoxContainer.ALIGNMENT_CENTER
	stack.add_theme_constant_override("separation", 10)
	panel.add_child(stack)

	var eyebrow := _label("KINETIC HARBOR INTERACTIVE", 11, Color(0.42, 0.72, 0.72))
	eyebrow.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	stack.add_child(eyebrow)
	var title := _label("STICKMAN\nCHAOS", 34, Color(0.95, 0.98, 1.0))
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	stack.add_child(title)
	var subtitle := _label("ENTER THE ARENA. OWN THE FIGHT.", 11, Color(0.95, 0.55, 0.3))
	subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	stack.add_child(subtitle)
	var choose := _label("CHOOSE YOUR FIGHTER", 13, Color(0.7, 0.82, 0.9))
	choose.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	stack.add_child(choose)

	fighter_choice_buttons.clear()
	var names := [
		"VANGUARD  •  SHOCKWAVE", "STRIKER  •  OVERDRIVE",
		"PHANTOM  •  PHASE STEP", "SENTINEL  •  BARRIER",
		"VOLT  •  CHAIN LIGHTNING", "REAPER  •  LIFE DRAIN",
		"VELOCITY  •  SPEED BURST", "TITAN  •  EARTHBREAKER",
		"TEMPEST  •  CYCLONE"
	]
	var colors := [
		Color(0.18, 0.88, 0.72), Color(1.0, 0.62, 0.2), Color(0.68, 0.42, 1.0),
		Color(0.25, 0.68, 1.0), Color(0.3, 0.78, 1.0), Color(0.95, 0.18, 0.35),
		Color(0.72, 1.0, 0.22), Color(0.95, 0.48, 0.22), Color(0.28, 0.72, 1.0)
	]
	for i in range(names.size()):
		var choice := _menu_button(names[i], colors[i])
		choice.custom_minimum_size = Vector2(250, 38)
		choice.add_theme_font_size_override("font_size", 13)
		choice.pressed.connect(func(): _select_fighter(i))
		fighter_choice_buttons.append(choice)
		stack.add_child(choice)
	var start := _menu_button("START FIGHT", Color(0.95, 0.35, 0.2))
	start.custom_minimum_size = Vector2(250, 58)
	start.pressed.connect(_begin_game)
	stack.add_child(start)
	_select_fighter(selected_fighter_style)
	var settings_button := _menu_button("⚙  SETTINGS", Color(0.35, 0.65, 0.82))
	settings_button.anchor_left = 1.0
	settings_button.anchor_right = 1.0
	settings_button.anchor_top = 1.0
	settings_button.anchor_bottom = 1.0
	settings_button.offset_left = -170
	settings_button.offset_right = -20
	settings_button.offset_top = -66
	settings_button.offset_bottom = -18
	settings_button.custom_minimum_size = Vector2(150, 48)
	settings_button.pressed.connect(_open_settings)
	title_overlay.add_child(settings_button)

func _select_fighter(style_index: int) -> void:
	selected_fighter_style = clampi(style_index, 0, 8)
	for i in range(fighter_choice_buttons.size()):
		var button := fighter_choice_buttons[i]
		var base_text: String = [
			"VANGUARD  •  SHOCKWAVE", "STRIKER  •  OVERDRIVE", "PHANTOM  •  PHASE STEP",
			"SENTINEL  •  BARRIER", "VOLT  •  CHAIN LIGHTNING", "REAPER  •  LIFE DRAIN",
			"VELOCITY  •  SPEED BURST", "TITAN  •  EARTHBREAKER", "TEMPEST  •  CYCLONE"
		][i]
		button.text = ("✓  " if i == selected_fighter_style else "     ") + base_text

func _begin_game() -> void:
	if is_instance_valid(title_overlay):
		title_overlay.queue_free()
		title_overlay = null
	_spawn_player()
	_start_round()

func _build_touch_controls() -> void:
	var left := _make_touch_button("◀", Vector2(28, -104), Vector2(72, 72), Vector2(0, 1))
	var right := _make_touch_button("▶", Vector2(188, -104), Vector2(72, 72), Vector2(0, 1))
	var up := _make_touch_button("▲", Vector2(108, -184), Vector2(72, 72), Vector2(0, 1))
	var down := _make_touch_button("▼", Vector2(108, -24), Vector2(72, 72), Vector2(0, 1))
	left.button_down.connect(func(): _set_mobile_direction("left", Vector2(-1, 0), true))
	left.button_up.connect(func(): _set_mobile_direction("left", Vector2(-1, 0), false))
	right.button_down.connect(func(): _set_mobile_direction("right", Vector2(1, 0), true))
	right.button_up.connect(func(): _set_mobile_direction("right", Vector2(1, 0), false))
	up.button_down.connect(func(): _set_mobile_direction("up", Vector2(0, -1), true))
	up.button_up.connect(func(): _set_mobile_direction("up", Vector2(0, -1), false))
	down.button_down.connect(func(): _set_mobile_direction("down", Vector2(0, 1), true))
	down.button_up.connect(func(): _set_mobile_direction("down", Vector2(0, 1), false))

	var jump := _make_touch_button("JUMP", Vector2(-182, -104), Vector2(104, 72), Vector2(1, 1))
	var attack := _make_touch_button("HIT", Vector2(-70, -104), Vector2(104, 72), Vector2(1, 1))
	dodge_button = _make_touch_button("DODGE", Vector2(-350, -104), Vector2(104, 62), Vector2(1, 1))
	dodge_button.add_theme_font_size_override("font_size", 14)
	special_buttons.clear()
	var special_names := ["SPECIAL I", "SPECIAL II", "ULTIMATE"]
	var special_colors := [Color(0.18, 0.88, 0.72), Color(0.35, 0.68, 1.0), Color(0.95, 0.42, 0.18)]
	for i in range(3):
		var ability_button := _make_touch_button(special_names[i], Vector2(-350 + i * 112, -24), Vector2(104, 62), Vector2(1, 1))
		ability_button.add_theme_font_size_override("font_size", 11)
		ability_button.add_theme_color_override("font_color", Color(0.96, 0.98, 1.0))
		ability_button.add_theme_stylebox_override("normal", _panel_style(Color(0.045, 0.075, 0.11), special_colors[i]))
		ability_button.add_theme_stylebox_override("disabled", _panel_style(Color(0.025, 0.035, 0.05), Color(0.28, 0.34, 0.4)))
		ability_button.pressed.connect(_request_special_slot.bind(i))
		special_buttons.append(ability_button)
	pause_button = _make_touch_button("Ⅱ", Vector2(-74, 112), Vector2(52, 48), Vector2(1, 0))
	pause_button.add_theme_font_size_override("font_size", 22)
	pause_button.pressed.connect(_toggle_pause)
	jump.button_down.connect(func(): player.request_jump())
	attack.button_down.connect(func(): player.request_attack())
	dodge_button.button_down.connect(func(): player.request_dash())


func _request_special_slot(slot: int) -> void:
	if is_instance_valid(player):
		player.request_special(slot)

func _build_shop_overlay() -> void:
	shop_button = _make_touch_button("SHOP", Vector2(-158, 112), Vector2(78, 48), Vector2(1, 0))
	shop_button.add_theme_font_size_override("font_size", 14)
	shop_button.pressed.connect(_open_shop)

	shop_overlay = ColorRect.new()
	shop_overlay.name = "ShopOverlay"
	shop_overlay.color = Color(0.008, 0.015, 0.03, 0.9)
	shop_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shop_overlay.visible = false
	shop_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	shop_overlay.process_mode = Node.PROCESS_MODE_ALWAYS
	hud.add_child(shop_overlay)

	var panel := PanelContainer.new()
	panel.anchor_left = 0.5
	panel.anchor_right = 0.5
	panel.anchor_top = 0.5
	panel.anchor_bottom = 0.5
	panel.offset_left = -175
	panel.offset_right = 175
	panel.offset_top = -330
	panel.offset_bottom = 330
	panel.add_theme_stylebox_override("panel", _panel_style(Color(0.025, 0.045, 0.075, 0.99), Color(0.95, 0.48, 0.22, 0.95)))
	shop_overlay.add_child(panel)

	var stack := VBoxContainer.new()
	stack.alignment = BoxContainer.ALIGNMENT_CENTER
	stack.add_theme_constant_override("separation", 8)
	panel.add_child(stack)
	var heading := _label("ARENA SUPPLY SHOP", 24, Color(0.96, 0.98, 1.0))
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	stack.add_child(heading)
	shop_coin_label = _label("YOUR COINS: %05d" % total_coins, 16, Color(0.72, 1.0, 0.72))
	shop_coin_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	stack.add_child(shop_coin_label)
	var item := _label("SECOND WIND TOKEN\nRevive once after defeat with 35 health\nMaximum owned: 3", 13, Color(0.78, 0.86, 0.94))
	item.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	stack.add_child(item)
	var buy := _menu_button("BUY TOKEN  •  100 COINS", Color(0.95, 0.48, 0.22))
	buy.pressed.connect(_buy_revive_token)
	stack.add_child(buy)
	var ally_heading := _label("RECRUIT ALLIES  •  FOLLOW & FIGHT", 14, Color(0.18, 0.88, 0.72))
	ally_heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	stack.add_child(ally_heading)
	var recruit_one := _menu_button("RECRUIT BLADE  •  150 COINS", Color(0.95, 0.48, 0.22))
	recruit_one.pressed.connect(_buy_ally.bind(0))
	stack.add_child(recruit_one)
	var recruit_two := _menu_button("RECRUIT MEDIC  •  220 COINS", Color(0.2, 0.68, 1.0))
	recruit_two.pressed.connect(_buy_ally.bind(1))
	stack.add_child(recruit_two)
	var recruit_three := _menu_button("RECRUIT GUARDIAN  •  280 COINS", Color(0.3, 0.82, 0.58))
	recruit_three.pressed.connect(_buy_ally.bind(2))
	stack.add_child(recruit_three)
	var recruit_four := _menu_button("RECRUIT RANGER  •  320 COINS", Color(0.72, 0.48, 1.0))
	recruit_four.pressed.connect(_buy_ally.bind(3))
	stack.add_child(recruit_four)
	var watch_ad := _menu_button("WATCH AD  •  +50 COINS", Color(0.2, 0.68, 1.0))
	watch_ad.pressed.connect(_watch_ad_for_coins)
	stack.add_child(watch_ad)
	var privacy := _menu_button("PRIVACY OPTIONS", Color(0.35, 0.55, 0.72))
	privacy.pressed.connect(_open_privacy_options)
	stack.add_child(privacy)
	shop_message_label = _label("TOKENS: %d  •  ALLIES: %d/4" % [second_wind_tokens, owned_allies.size()], 12, Color(0.72, 0.82, 0.9))
	shop_message_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	stack.add_child(shop_message_label)
	var upgrades := _menu_button("UPGRADE LAB  •  POWER UP", Color(0.72, 0.48, 1.0))
	upgrades.pressed.connect(_open_upgrade_lab)
	stack.add_child(upgrades)
	var close := _menu_button("CLOSE SHOP", Color(0.18, 0.88, 0.72))
	close.pressed.connect(_close_shop)
	stack.add_child(close)


func _build_upgrade_overlay() -> void:
	upgrade_overlay = ColorRect.new()
	upgrade_overlay.name = "UpgradeLab"
	upgrade_overlay.color = Color(0.004, 0.01, 0.025, 0.96)
	upgrade_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	upgrade_overlay.visible = false
	upgrade_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	upgrade_overlay.process_mode = Node.PROCESS_MODE_ALWAYS
	hud.add_child(upgrade_overlay)
	var panel := PanelContainer.new()
	panel.anchor_left = 0.5
	panel.anchor_right = 0.5
	panel.anchor_top = 0.5
	panel.anchor_bottom = 0.5
	panel.offset_left = -185
	panel.offset_right = 185
	panel.offset_top = -315
	panel.offset_bottom = 315
	panel.add_theme_stylebox_override("panel", _panel_style(Color(0.025, 0.045, 0.075, 0.99), Color(0.72, 0.48, 1.0, 0.95)))
	upgrade_overlay.add_child(panel)
	var stack := VBoxContainer.new()
	stack.alignment = BoxContainer.ALIGNMENT_CENTER
	stack.add_theme_constant_override("separation", 9)
	panel.add_child(stack)
	var heading := _label("UPGRADE LAB", 26, Color(0.96, 0.98, 1.0))
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	stack.add_child(heading)
	upgrade_summary_label = _label("", 13, Color(0.72, 1.0, 0.72))
	upgrade_summary_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	stack.add_child(upgrade_summary_label)
	var target_row := HBoxContainer.new()
	target_row.alignment = BoxContainer.ALIGNMENT_CENTER
	stack.add_child(target_row)
	var fighter_tab := _menu_button("FIGHTER", Color(0.18, 0.88, 0.72))
	fighter_tab.custom_minimum_size = Vector2(145, 42)
	fighter_tab.pressed.connect(func():
		upgrade_target_is_ally = false
		_refresh_upgrade_lab()
	)
	target_row.add_child(fighter_tab)
	var ally_tab := _menu_button("ALLY", Color(0.72, 0.48, 1.0))
	ally_tab.custom_minimum_size = Vector2(145, 42)
	ally_tab.pressed.connect(func():
		upgrade_target_is_ally = true
		_refresh_upgrade_lab()
	)
	target_row.add_child(ally_tab)
	var selection_row := HBoxContainer.new()
	selection_row.alignment = BoxContainer.ALIGNMENT_CENTER
	stack.add_child(selection_row)
	var previous := _menu_button("<", Color(0.35, 0.55, 0.72))
	previous.custom_minimum_size = Vector2(54, 42)
	previous.pressed.connect(_cycle_upgrade_ally.bind(-1))
	selection_row.add_child(previous)
	upgrade_target_label = _label("", 15, Color(0.95, 0.78, 0.42))
	upgrade_target_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	upgrade_target_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	selection_row.add_child(upgrade_target_label)
	var next := _menu_button(">", Color(0.35, 0.55, 0.72))
	next.custom_minimum_size = Vector2(54, 42)
	next.pressed.connect(_cycle_upgrade_ally.bind(1))
	selection_row.add_child(next)
	var description := _label("FIVE LEVELS EACH • PERMANENT UPGRADES", 11, Color(0.58, 0.72, 0.82))
	description.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	stack.add_child(description)
	upgrade_detail_label = _label("", 10, Color(0.72, 0.82, 0.9))
	upgrade_detail_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	upgrade_detail_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	stack.add_child(upgrade_detail_label)
	upgrade_buttons.clear()
	for i in range(4):
		var upgrade_button := _menu_button("", [Color(0.95, 0.48, 0.22), Color(0.2, 0.68, 1.0), Color(0.3, 0.82, 0.58), Color(0.72, 0.48, 1.0)][i])
		upgrade_button.custom_minimum_size = Vector2(290, 54)
		upgrade_button.add_theme_font_size_override("font_size", 13)
		upgrade_button.pressed.connect(_purchase_upgrade.bind(i))
		upgrade_buttons.append(upgrade_button)
		stack.add_child(upgrade_button)
	var note := _label("Earn coins in arena fights and boss battles.", 11, Color(0.62, 0.72, 0.82))
	note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	stack.add_child(note)
	var close := _menu_button("BACK", Color(0.18, 0.88, 0.72))
	close.pressed.connect(_close_upgrade_lab)
	stack.add_child(close)
	_refresh_upgrade_lab()


func _upgrade_total(bucket: Dictionary) -> int:
	var total := 0
	for stat in UPGRADE_KEYS:
		total += int(bucket.get(stat, 0))
	return clampi(total, 0, 20)

func _upgrade_bucket(is_ally: bool, identity: int) -> Dictionary:
	var source: Dictionary = ally_upgrades if is_ally else fighter_upgrades
	var bucket: Dictionary = source.get(str(identity), {})
	for stat in UPGRADE_KEYS:
		bucket[stat] = clampi(int(bucket.get(stat, 0)), 0, UPGRADE_MAX_LEVEL)
	return bucket

func _refresh_upgrade_lab() -> void:
	if not is_instance_valid(upgrade_overlay):
		return
	var identity := upgrade_ally_selection if upgrade_target_is_ally else selected_fighter_style
	var target_name: String = ALLY_NAMES[identity] if upgrade_target_is_ally else FIGHTER_NAMES[identity]
	upgrade_target_label.text = target_name
	upgrade_detail_label.text = "Power: +3 attack / +2.5 ally damage   •   Vitality: +12 / +14 HP\\nAgility: +0.35 / +0.25 speed   •   Mastery: +8% special damage / -6% skill cooldown"
	upgrade_summary_label.text = "COINS: %05d   •   %s" % [total_coins, "ALLY PROGRESSION" if upgrade_target_is_ally else "FIGHTER PROGRESSION"]
	var bucket := _upgrade_bucket(upgrade_target_is_ally, identity)
	for i in range(4):
		var level := int(bucket[UPGRADE_KEYS[i]])
		var cost := UPGRADE_BASE_COST + level * 55
		var suffix := "MAX LEVEL" if level >= UPGRADE_MAX_LEVEL else "NEXT: %d COINS" % cost
		upgrade_buttons[i].text = "%s   •   LV %d/%d\n%s" % [UPGRADE_NAMES[i], level, UPGRADE_MAX_LEVEL, suffix]
		upgrade_buttons[i].disabled = level >= UPGRADE_MAX_LEVEL or total_coins < cost

func _cycle_upgrade_ally(direction: int) -> void:
	if not upgrade_target_is_ally:
		return
	upgrade_ally_selection = posmod(upgrade_ally_selection + direction, ALLY_NAMES.size())
	_refresh_upgrade_lab()

func _purchase_upgrade(stat_index: int) -> void:
	if stat_index < 0 or stat_index >= UPGRADE_KEYS.size():
		return
	var identity := upgrade_ally_selection if upgrade_target_is_ally else selected_fighter_style
	var source: Dictionary = ally_upgrades if upgrade_target_is_ally else fighter_upgrades
	var key := str(identity)
	var bucket := _upgrade_bucket(upgrade_target_is_ally, identity)
	var stat: String = UPGRADE_KEYS[stat_index]
	var level := int(bucket[stat])
	if level >= UPGRADE_MAX_LEVEL:
		return
	var cost := UPGRADE_BASE_COST + level * 55
	if total_coins < cost:
		upgrade_summary_label.text = "NOT ENOUGH COINS • NEED %d" % cost
		return
	total_coins -= cost
	bucket[stat] = level + 1
	source[key] = bucket
	if upgrade_target_is_ally:
		ally_upgrades = source
		for active_ally in allies:
			if is_instance_valid(active_ally) and int(active_ally.get("ally_type")) == identity:
				_apply_ally_upgrades_live(active_ally, identity)
	else:
		fighter_upgrades = source
		if is_instance_valid(player) and selected_fighter_style == identity:
			_apply_fighter_upgrade_delta(player, stat)
	_save_profile()
	_update_scoreboard()
	_refresh_upgrade_lab()
	upgrade_summary_label.text = "%s UPGRADED • LEVEL %d" % [ALLY_NAMES[identity] if upgrade_target_is_ally else FIGHTER_NAMES[identity], level + 1]


func _apply_fighter_upgrade_delta(target: ChaosFighter, stat: String) -> void:
	match stat:
		"power":
			target.attack_damage += 3.0
		"vitality":
			target.max_health += 12.0
			target.health = minf(target.max_health, target.health + 12.0)
			target.health_changed.emit(target.health, target.max_health)
		"agility":
			target.upgrade_move_speed_bonus += 0.35
		"mastery":
			target.special_power_multiplier += 0.08
	var bucket := _upgrade_bucket(false, selected_fighter_style)
	target.set_upgrade_rank(_upgrade_total(bucket))

func _apply_ally_upgrades_live(target: Node3D, identity: int) -> void:
	var bucket := _upgrade_bucket(true, identity)
	var old_max := float(target.get("max_health"))
	target.set("upgrade_attack_bonus", float(bucket["power"]) * 2.5)
	target.set("upgrade_speed_bonus", float(bucket["agility"]) * 0.25)
	target.set("skill_cooldown_multiplier", 1.0 - float(bucket["mastery"]) * 0.06)
	target.call("set_upgrade_rank", _upgrade_total(bucket))
	var new_max: float = [100.0, 112.0, 190.0, 92.0][identity] + float(bucket["vitality"]) * 14.0
	target.set("max_health", new_max)
	target.set("health", minf(new_max, float(target.get("health")) + new_max - old_max))
	target.set("move_speed", [5.8, 5.0, 4.5, 5.5][identity] + float(bucket["agility"]) * 0.25)

func _open_upgrade_lab() -> void:
	if not is_instance_valid(upgrade_overlay):
		return
	upgrade_overlay.visible = true
	upgrade_overlay.move_to_front()
	_refresh_upgrade_lab()
	get_tree().paused = true

func _close_upgrade_lab() -> void:
	if is_instance_valid(upgrade_overlay):
		upgrade_overlay.visible = false
	if shop_open or is_paused:
		get_tree().paused = true
	else:
		get_tree().paused = false

func _apply_fighter_upgrades(target: ChaosFighter, identity: int) -> void:
	var bucket := _upgrade_bucket(false, identity)
	target.attack_damage += float(bucket["power"]) * 3.0
	target.max_health += float(bucket["vitality"]) * 12.0
	target.health = target.max_health
	target.upgrade_move_speed_bonus = float(bucket["agility"]) * 0.35
	target.special_power_multiplier = 1.0 + float(bucket["mastery"]) * 0.08
	target.set_upgrade_rank(_upgrade_total(bucket))

func _apply_ally_upgrades(target: Node3D, identity: int) -> void:
	var bucket := _upgrade_bucket(true, identity)
	target.set("upgrade_attack_bonus", float(bucket["power"]) * 2.5)
	target.set("upgrade_health_bonus", float(bucket["vitality"]) * 14.0)
	target.set("upgrade_speed_bonus", float(bucket["agility"]) * 0.25)
	target.set("skill_cooldown_multiplier", 1.0 - float(bucket["mastery"]) * 0.06)
	target.call("set_upgrade_rank", _upgrade_total(bucket))

func _open_shop() -> void:
	if not is_instance_valid(shop_overlay):
		return
	shop_open = true
	shop_overlay.visible = true
	shop_overlay.move_to_front()
	_update_shop_labels()
	get_tree().paused = true

func _close_shop() -> void:
	shop_open = false
	if is_instance_valid(shop_overlay):
		shop_overlay.visible = false
	if not is_paused:
		get_tree().paused = false



func _open_privacy_options() -> void:
	if not is_instance_valid(monetization_manager) or not monetization_manager.show_privacy_options():
		if is_instance_valid(shop_message_label):
			shop_message_label.text = "NO PRIVACY OPTIONS FORM REQUIRED"
		return
	if is_instance_valid(shop_message_label):
		shop_message_label.text = "OPENING PRIVACY OPTIONS..."

func _watch_ad_for_coins() -> void:
	if not is_instance_valid(monetization_manager) or not monetization_manager.has_method("show_rewarded"):
		if is_instance_valid(shop_message_label):
			shop_message_label.text = "REWARDED ADS REQUIRE ANDROID ONLINE BUILD"
		return
	if not monetization_manager.show_rewarded():
		if is_instance_valid(shop_message_label):
			shop_message_label.text = "AD NOT READY • CHECK CONNECTION"
		return
	if is_instance_valid(shop_message_label):
		shop_message_label.text = "LOADING REWARDED VIDEO..."

func _buy_ally(ally_type: int) -> void:
	if owned_allies.has(ally_type):
		shop_message_label.text = "ALLY ALREADY RECRUITED"
		return
	if owned_allies.size() >= MAX_ACTIVE_ALLIES:
		shop_message_label.text = "ALLY SQUAD FULL"
		return
	var cost: int = ALLY_COSTS[ally_type]
	if total_coins < cost:
		shop_message_label.text = "NOT ENOUGH COINS"
		return
	total_coins -= cost
	owned_allies.append(ally_type)
	_save_profile()
	_update_scoreboard()
	_update_shop_labels()
	if round_started and not round_over:
		_spawn_ally(ally_type)
	shop_message_label.text = "ALLY RECRUITED • JOINS THE FIGHT"

func _spawn_owned_allies() -> void:
	for ally_type in owned_allies:
		_spawn_ally(int(ally_type))

func _spawn_ally(ally_type: int) -> void:
	if not is_instance_valid(player) or allies.size() >= MAX_ACTIVE_ALLIES:
		return
	var ally: Node3D = AllyScript.new()
	ally.name = ["BladeAlly", "MedicAlly", "GuardianAlly", "RangerAlly"][ally_type]
	ally.set("ally_type", ally_type)
	ally.set("leader", player)
	_apply_ally_upgrades(ally, ally_type)
	ally.position = player.position + Vector3(-1.4 if allies.size() == 0 else 1.4, 0.15, 1.2)
	ally.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(ally)
	allies.append(ally)

func _clear_allies() -> void:
	for ally in allies:
		if is_instance_valid(ally):
			ally.queue_free()
	allies.clear()

func _buy_revive_token() -> void:
	if second_wind_tokens >= MAX_REVIVE_TOKENS:
		if is_instance_valid(shop_message_label):
			shop_message_label.text = "TOKEN LIMIT REACHED"
		return
	if total_coins < REVIVE_TOKEN_COST:
		if is_instance_valid(shop_message_label):
			shop_message_label.text = "NOT ENOUGH COINS"
		return
	total_coins -= REVIVE_TOKEN_COST
	second_wind_tokens += 1
	_save_profile()
	_update_scoreboard()
	_update_shop_labels()
	if is_instance_valid(shop_message_label):
		shop_message_label.text = "PURCHASED • OWNED: %d" % second_wind_tokens

func _update_shop_labels() -> void:
	if is_instance_valid(shop_coin_label):
		shop_coin_label.text = "YOUR COINS: %05d" % total_coins
	if is_instance_valid(shop_message_label):
		shop_message_label.text = "TOKENS: %d  •  ALLIES: %d/4" % [second_wind_tokens, owned_allies.size()]

func _build_pause_overlay() -> void:
	pause_overlay = ColorRect.new()
	pause_overlay.name = "PauseOverlay"
	pause_overlay.color = Color(0.008, 0.015, 0.03, 0.82)
	pause_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	pause_overlay.visible = false
	pause_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	hud.add_child(pause_overlay)

	var panel := PanelContainer.new()
	panel.anchor_left = 0.5
	panel.anchor_right = 0.5
	panel.anchor_top = 0.5
	panel.anchor_bottom = 0.5
	panel.offset_left = -170
	panel.offset_right = 170
	panel.offset_top = -150
	panel.offset_bottom = 150
	panel.add_theme_stylebox_override("panel", _panel_style(Color(0.035, 0.06, 0.1, 0.98), Color(0.18, 0.88, 0.72, 0.95)))
	pause_overlay.add_child(panel)

	var stack := VBoxContainer.new()
	stack.alignment = BoxContainer.ALIGNMENT_CENTER
	stack.add_theme_constant_override("separation", 14)
	panel.add_child(stack)

	var heading := _label("PAUSED", 28, Color(0.94, 0.98, 1.0))
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	stack.add_child(heading)
	var subtitle := _label("TAKE A BREATHER", 12, Color(0.55, 0.72, 0.78))
	subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	stack.add_child(subtitle)

	var resume := _menu_button("RESUME", Color(0.18, 0.88, 0.72))
	resume.pressed.connect(_toggle_pause)
	stack.add_child(resume)
	var settings := _menu_button("SETTINGS", Color(0.35, 0.65, 0.82))
	settings.pressed.connect(_open_settings)
	stack.add_child(settings)
	var restart := _menu_button("RESTART WAVE", Color(0.95, 0.48, 0.22))
	restart.pressed.connect(_restart_round)
	stack.add_child(restart)


func _build_settings_overlay() -> void:
	settings_overlay = ColorRect.new()
	settings_overlay.name = "SettingsOverlay"
	settings_overlay.color = Color(0.004, 0.01, 0.025, 0.94)
	settings_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	settings_overlay.visible = false
	settings_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	settings_overlay.process_mode = Node.PROCESS_MODE_ALWAYS
	hud.add_child(settings_overlay)
	var panel := PanelContainer.new()
	panel.anchor_left = 0.5
	panel.anchor_right = 0.5
	panel.anchor_top = 0.5
	panel.anchor_bottom = 0.5
	panel.offset_left = -190
	panel.offset_right = 190
	panel.offset_top = -235
	panel.offset_bottom = 235
	panel.add_theme_stylebox_override("panel", _panel_style(Color(0.025, 0.045, 0.075, 0.99), Color(0.18, 0.88, 0.72, 0.95)))
	settings_overlay.add_child(panel)
	var stack := VBoxContainer.new()
	stack.alignment = BoxContainer.ALIGNMENT_CENTER
	stack.add_theme_constant_override("separation", 14)
	panel.add_child(stack)
	var heading := _label("GAME SETTINGS", 27, Color(0.94, 0.98, 1.0))
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	stack.add_child(heading)
	var note := _label("AUDIO • GAMEPLAY", 12, Color(0.55, 0.78, 0.82))
	note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	stack.add_child(note)
	_add_volume_control(stack, "MUSIC VOLUME", music_volume, "music")
	_add_volume_control(stack, "SOUND EFFECTS", sfx_volume, "sfx")
	var reset := _menu_button("RESET AUDIO", Color(0.95, 0.48, 0.22))
	reset.pressed.connect(_reset_audio_settings)
	stack.add_child(reset)
	var close := _menu_button("SAVE & CLOSE", Color(0.18, 0.88, 0.72))
	close.pressed.connect(_close_settings)
	stack.add_child(close)

func _add_volume_control(parent: VBoxContainer, caption: String, initial: float, key: String) -> void:
	var label := _label("%s  •  %d%%" % [caption, int(initial * 100.0)], 14, Color(0.88, 0.93, 0.98))
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	parent.add_child(label)
	var slider := HSlider.new()
	slider.min_value = 0.0
	slider.max_value = 1.0
	slider.step = 0.05
	slider.value = initial
	slider.custom_minimum_size = Vector2(270, 30)
	slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	slider.value_changed.connect(func(value: float):
		label.text = "%s  •  %d%%" % [caption, int(value * 100.0)]
		_set_audio_setting(key, value)
	)
	parent.add_child(slider)

func _set_audio_setting(key: String, value: float) -> void:
	if key == "music":
		music_volume = value
	else:
		sfx_volume = value
	_apply_audio_settings()
	_save_settings()

func _apply_audio_settings() -> void:
	var manager := get_node_or_null("AudioManager")
	if manager:
		if manager.has_method("set_music_volume"):
			manager.set_music_volume(music_volume)
		if manager.has_method("set_sfx_volume"):
			manager.set_sfx_volume(sfx_volume)

func _load_settings() -> void:
	settings_config.load("user://stickman_chaos_settings.cfg")
	music_volume = clampf(float(settings_config.get_value("audio", "music", 0.65)), 0.0, 1.0)
	sfx_volume = clampf(float(settings_config.get_value("audio", "sfx", 0.85)), 0.0, 1.0)

func _save_settings() -> void:
	settings_config.set_value("audio", "music", music_volume)
	settings_config.set_value("audio", "sfx", sfx_volume)
	settings_config.save("user://stickman_chaos_settings.cfg")

func _reset_audio_settings() -> void:
	music_volume = 0.65
	sfx_volume = 0.85
	_apply_audio_settings()
	_save_settings()
	if is_instance_valid(settings_overlay):
		settings_overlay.queue_free()
		settings_overlay = null
		_build_settings_overlay()
	_open_settings()

func _open_settings() -> void:
	if not is_instance_valid(settings_overlay):
		return
	settings_overlay.visible = true
	settings_overlay.move_to_front()
	_apply_audio_settings()
	if not is_paused and not (is_instance_valid(title_overlay) and title_overlay.visible):
		get_tree().paused = true

func _close_settings() -> void:
	if is_instance_valid(settings_overlay):
		settings_overlay.visible = false
	if is_paused:
		get_tree().paused = true
	elif is_instance_valid(title_overlay) and title_overlay.visible:
		get_tree().paused = false
	else:
		get_tree().paused = false

func _menu_button(caption: String, accent: Color) -> Button:
	var button := Button.new()
	button.text = caption
	button.custom_minimum_size = Vector2(250, 48)
	button.add_theme_font_size_override("font_size", 16)
	button.add_theme_color_override("font_color", Color(0.96, 0.98, 1.0))
	button.add_theme_stylebox_override("normal", _panel_style(Color(0.07, 0.12, 0.18), accent))
	button.add_theme_stylebox_override("hover", _panel_style(Color(0.1, 0.2, 0.25), accent))
	button.add_theme_stylebox_override("pressed", _panel_style(Color(0.12, 0.28, 0.3), accent))
	return button

func _toggle_pause() -> void:
	if round_over or not is_instance_valid(pause_overlay):
		return
	is_paused = not is_paused
	get_tree().paused = is_paused
	pause_overlay.visible = is_paused
	if is_instance_valid(pause_button):
		pause_button.text = "▶" if is_paused else "Ⅱ"

func _set_mobile_direction(key: String, direction: Vector2, pressed: bool) -> void:
	if pressed:
		mobile_directions[key] = direction
	else:
		mobile_directions.erase(key)
	var combined := Vector2.ZERO
	for value in mobile_directions.values():
		combined += value
	if is_instance_valid(player):
		player.set_mobile_move(combined.limit_length())

func _make_touch_button(text_value: String, offset: Vector2, size: Vector2, anchor: Vector2) -> Button:
	var button := Button.new()
	button.text = text_value
	button.anchor_left = anchor.x
	button.anchor_right = anchor.x
	button.anchor_top = anchor.y
	button.anchor_bottom = anchor.y
	button.offset_left = offset.x
	button.offset_right = offset.x + size.x
	button.offset_top = offset.y
	button.offset_bottom = offset.y + size.y
	button.add_theme_font_size_override("font_size", 18)
	button.add_theme_color_override("font_color", Color(0.95, 0.98, 1.0))
	button.add_theme_stylebox_override("normal", _panel_style(Color(0.07, 0.12, 0.18, 0.86), Color(0.18, 0.88, 0.72, 0.8)))
	button.add_theme_stylebox_override("pressed", _panel_style(Color(0.12, 0.28, 0.3, 0.95), Color(0.35, 1.0, 0.82, 1.0)))
	hud.add_child(button)
	return button

func _make_bar(color: Color) -> ProgressBar:
	var bar := ProgressBar.new()
	bar.custom_minimum_size = Vector2(250, 12)
	bar.max_value = 100.0
	bar.show_percentage = false
	var fill := StyleBoxFlat.new()
	fill.bg_color = color
	fill.corner_radius_top_left = 6
	fill.corner_radius_top_right = 6
	fill.corner_radius_bottom_left = 6
	fill.corner_radius_bottom_right = 6
	bar.add_theme_stylebox_override("fill", fill)
	var background := StyleBoxFlat.new()
	background.bg_color = Color(0.11, 0.16, 0.22)
	background.corner_radius_top_left = 6
	background.corner_radius_top_right = 6
	background.corner_radius_bottom_left = 6
	background.corner_radius_bottom_right = 6
	bar.add_theme_stylebox_override("background", background)
	return bar

func _label(value: String, font_size: int, color: Color) -> Label:
	var label := Label.new()
	label.text = value
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	return label

func _panel_style(color: Color, border_color: Color) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = color
	style.border_color = border_color
	style.set_border_width_all(1)
	style.set_corner_radius_all(12)
	style.content_margin_left = 14
	style.content_margin_right = 14
	style.content_margin_top = 10
	style.content_margin_bottom = 10
	return style

func _on_player_health_changed(current: float, maximum: float) -> void:
	if player_health_bar:
		player_health_bar.value = current / maximum * 100.0

func _on_player_defeated() -> void:
	_finish_round(false)

func _on_enemy_defeated(is_boss: bool = false) -> void:
	defeated_count += 1
	total_score += 350 if is_boss else 100
	total_coins += 50 if is_boss else 10
	if is_boss:
		_update_status("BOSS DEFEATED • +350 SCORE • +50 COINS")
	_save_profile()
	_update_scoreboard()
	_prune_enemies()

func _boss_title_for_wave(value: int) -> String:
	var boss_names := ["IRON WARDEN", "VOLT TYRANT", "VOID REAPER", "FROST COLOSSUS", "ASHEN OVERLORD", "STORM EMPRESS"]
	return boss_names[(int(value / 5) - 1) % boss_names.size()]

func _enemy_archetype_for_wave(index: int) -> int:
	# Introduce enemy roles gradually, then mix the full roster.
	var unlock_level := int((wave_number - 1) / 2)
	var available_types := mini(5, 1 + unlock_level)
	if wave_number <= 2:
		return 0
	var pattern := (index * 2 + wave_number + int(index / 2)) % available_types
	return pattern

func _update_scoreboard() -> void:
	if is_instance_valid(coin_label):
		coin_label.text = "COINS  %05d" % total_coins
	if is_instance_valid(wave_label):
		wave_label.text = "WAVE %02d  •  %d / %d" % [wave_number, defeated_count, enemy_spawn_count]
	if is_instance_valid(score_label):
		score_label.text = "SCORE  %06d" % total_score

func _finish_round(won: bool) -> void:
	if round_over:
		return
	round_over = true
	last_round_won = won
	if won:
		rounds_since_interstitial += 1
		total_coins += 25
		_save_profile()
	_update_scoreboard()
	_update_status("ARENA CLEARED  •  TAP RESTART" if won else "DEFEATED  •  USE A TOKEN OR RESTART")
	restart_button = _make_touch_button("RESTART", Vector2(-92, -84), Vector2(184, 64), Vector2(0.5, 0.5))
	if not won and second_wind_tokens > 0:
		restart_button.text = "USE REVIVE"
		restart_button.pressed.connect(_use_second_wind)
	else:
		restart_button.pressed.connect(_restart_round)

func _use_second_wind() -> void:
	if not round_over or second_wind_tokens <= 0 or not is_instance_valid(player):
		return
	second_wind_tokens -= 1
	player.defeated_state = false
	player.health = 35.0
	player.velocity = Vector3.ZERO
	player.invulnerable_timer = 1.5
	player.health_changed.emit(player.health, player.max_health)
	if is_instance_valid(restart_button):
		restart_button.queue_free()
	restart_button = null
	round_over = false
	_save_profile()
	_update_scoreboard()
	_update_status("SECOND WIND • KEEP FIGHTING")

func _load_profile() -> void:
	var profile := ConfigFile.new()
	if profile.load(PROFILE_PATH) != OK:
		total_coins = 0
		return
	total_coins = maxi(0, int(profile.get_value("economy", "coins", 0)))
	second_wind_tokens = clampi(int(profile.get_value("economy", "revive_tokens", 0)), 0, MAX_REVIVE_TOKENS)
	owned_allies.clear()
	fighter_upgrades = profile.get_value("upgrades", "fighters", {})
	ally_upgrades = profile.get_value("upgrades", "allies", {})
	for ally_type in profile.get_value("progress", "owned_allies", []):
		var ally_id := int(ally_type)
		if ally_id >= 0 and ally_id <= 3 and not owned_allies.has(ally_id):
			owned_allies.append(ally_id)

func _save_profile() -> void:
	var profile := ConfigFile.new()
	profile.load(PROFILE_PATH)
	profile.set_value("economy", "coins", maxi(0, total_coins))
	profile.set_value("economy", "revive_tokens", clampi(second_wind_tokens, 0, MAX_REVIVE_TOKENS))
	profile.set_value("progress", "owned_allies", owned_allies)
	profile.set_value("upgrades", "fighters", fighter_upgrades)
	profile.set_value("upgrades", "allies", ally_upgrades)
	profile.set_value("progress", "best_wave", maxi(wave_number, int(profile.get_value("progress", "best_wave", 1))))
	profile.set_value("progress", "total_score", maxi(total_score, int(profile.get_value("progress", "total_score", 0))))
	profile.save(PROFILE_PATH)

func _update_status(value: String) -> void:
	if status_label:
		status_label.text = value

func _restart_round() -> void:
	_close_shop()
	if round_over and last_round_won and rounds_since_interstitial >= INTERSTITIAL_ROUND_INTERVAL:
		var now_msec := Time.get_ticks_msec()
		if now_msec - last_interstitial_time_msec >= INTERSTITIAL_MIN_INTERVAL_MSEC:
			if is_instance_valid(monetization_manager) and monetization_manager.show_interstitial():
				interstitial_restart_pending = true
				last_interstitial_time_msec = now_msec
				rounds_since_interstitial = 0
				return
	_restart_round_now()

func _restart_round_now() -> void:
	_close_shop()
	is_paused = false
	get_tree().paused = false
	if is_instance_valid(pause_overlay):
		pause_overlay.visible = false
	if is_instance_valid(pause_button):
		pause_button.text = "Ⅱ"
	if is_instance_valid(restart_button):
		restart_button.queue_free()
	restart_button = null
	if is_instance_valid(player):
		player.queue_free()
	_clear_allies()
	for enemy in enemies:
		if is_instance_valid(enemy):
			enemy.queue_free()
	enemies.clear()
	mobile_directions.clear()
	round_over = false
	round_started = false
	enemy_spawn_count += 1
	enemy_spawn_count = mini(enemy_spawn_count, 5)
	wave_number += 1
	if is_instance_valid(player):
		player = null
	_spawn_player()
	_start_round()
