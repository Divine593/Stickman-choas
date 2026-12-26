extends Node3D

const FighterScript = preload("res://scripts/fighter.gd")
const EnemyScript = preload("res://scripts/enemy.gd")

var page := 0
var gallery_root: Node3D
var page_label: Label
var title_label: Label

func _ready() -> void:
	_build_stage()
	_build_ui()
	_show_page(0)

func _build_stage() -> void:
	var world := WorldEnvironment.new()
	var environment := Environment.new()
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = Color(0.018, 0.03, 0.055)
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color(0.55, 0.66, 0.82)
	environment.ambient_light_energy = 0.85
	world.environment = environment
	add_child(world)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-48, -28, 0)
	sun.light_energy = 1.35
	sun.shadow_enabled = true
	add_child(sun)
	var fill := OmniLight3D.new()
	fill.position = Vector3(0, 7, 5)
	fill.light_color = Color(0.12, 0.72, 0.9)
	fill.light_energy = 1.8
	fill.omni_range = 22.0
	add_child(fill)
	var floor_body := StaticBody3D.new()
	floor_body.position.y = -0.28
	var floor_shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(24, 0.5, 18)
	floor_shape.shape = box
	floor_body.add_child(floor_shape)
	var floor_mesh := MeshInstance3D.new()
	var floor_box := BoxMesh.new()
	floor_box.size = box.size
	floor_mesh.mesh = floor_box
	var floor_mat := StandardMaterial3D.new()
	floor_mat.albedo_color = Color(0.055, 0.085, 0.13)
	floor_mat.roughness = 0.8
	floor_mesh.material_override = floor_mat
	floor_body.add_child(floor_mesh)
	add_child(floor_body)
	var camera := Camera3D.new()
	camera.position = Vector3(0, 10.5, 18.5)
	camera.look_at(Vector3(0, 1.0, 0), Vector3.UP)
	camera.current = true
	camera.fov = 48
	add_child(camera)
	gallery_root = Node3D.new()
	gallery_root.name = "PreviewModels"
	add_child(gallery_root)

func _build_ui() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	var panel := PanelContainer.new()
	panel.position = Vector2(22, 18)
	panel.custom_minimum_size = Vector2(520, 90)
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.015, 0.03, 0.055, 0.9)
	style.border_color = Color(0.12, 0.78, 0.75)
	style.set_border_width_all(2)
	style.set_corner_radius_all(12)
	style.content_margin_left = 18
	style.content_margin_right = 18
	style.content_margin_top = 10
	style.content_margin_bottom = 10
	panel.add_theme_stylebox_override("panel", style)
	layer.add_child(panel)
	var stack := VBoxContainer.new()
	panel.add_child(stack)
	title_label = Label.new()
	title_label.add_theme_font_size_override("font_size", 25)
	title_label.add_theme_color_override("font_color", Color(0.92, 0.98, 1.0))
	stack.add_child(title_label)
	page_label = Label.new()
	page_label.add_theme_font_size_override("font_size", 14)
	page_label.add_theme_color_override("font_color", Color(0.3, 0.85, 0.83))
	stack.add_child(page_label)
	var controls := HBoxContainer.new()
	controls.position = Vector2(22, 118)
	layer.add_child(controls)
	for item in [["FIGHTERS", 0], ["ENEMIES", 1], ["BOSSES", 2]]:
		var button := Button.new()
		button.text = item[0]
		button.custom_minimum_size = Vector2(150, 46)
		button.pressed.connect(_show_page.bind(int(item[1])))
		controls.add_child(button)
	var hint := Label.new()
	hint.text = "STICKMAN CHAOS • MODEL GALLERY • ESC TO QUIT"
	hint.position = Vector2(22, 174)
	hint.add_theme_color_override("font_color", Color(0.68, 0.78, 0.9))
	layer.add_child(hint)

func _show_page(next_page: int) -> void:
	page = clampi(next_page, 0, 2)
	for child in gallery_root.get_children():
		child.queue_free()
	var names: Array[String] = []
	if page == 0:
		title_label.text = "PLAYABLE FIGHTERS"
		names = ["VANGUARD", "STRIKER", "PHANTOM", "SENTINEL", "VOLT", "REAPER", "VELOCITY", "TITAN", "TEMPEST"]
		for i in range(9):
			var fighter: CharacterBody3D = FighterScript.new()
			fighter.fighter_style = i
			fighter.position = Vector3(float(i % 3 - 1) * 5.3, 0, float(i / 3 - 1) * 5.2)
			gallery_root.add_child(fighter)
			_add_nameplate(fighter, names[i])
	elif page == 1:
		title_label.text = "ENEMY ARCHETYPES"
		names = ["RAIDER", "RUNNER", "BRUTE", "RANGER", "BOMBER"]
		for i in range(5):
			var enemy: CharacterBody3D = EnemyScript.new()
			enemy.enemy_type = i
			enemy.position = Vector3(float(i - 2) * 4.4, 0, 0)
			gallery_root.add_child(enemy)
			_add_nameplate(enemy, names[i])
	else:
		title_label.text = "BOSS ROSTER"
		names = ["IRON WARDEN", "VOLT TYRANT", "VOID REAPER", "FROST COLOSSUS", "ASHEN OVERLORD", "STORM EMPRESS"]
		for i in range(6):
			var boss: CharacterBody3D = EnemyScript.new()
			boss.is_boss = true
			boss.boss_title = names[i]
			boss.position = Vector3(float(i % 3 - 1) * 5.3, 0, float(i / 3 - 0.5) * 5.3)
			gallery_root.add_child(boss)
			_add_nameplate(boss, names[i])
	page_label.text = "PAGE %d / 3  •  %d MODELS" % [page + 1, names.size()]

func _add_nameplate(parent: Node3D, text_value: String) -> void:
	var plate := Label3D.new()
	plate.text = text_value
	plate.font_size = 34
	plate.outline_size = 8
	plate.modulate = Color(0.88, 0.96, 1.0)
	plate.position = Vector3(0, 3.0 if parent is ChaosEnemy and parent.is_boss else 2.5, 0)
	plate.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	plate.no_depth_test = true
	parent.add_child(plate)
