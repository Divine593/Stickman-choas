extends CharacterBody3D
class_name ChaosEnemy

signal health_changed(current: float, maximum: float)
signal defeated

@export var max_health: float = 70.0
@export var move_speed: float = 3.6
@export var attack_damage: float = 9.0
@export var attack_reach: float = 1.55
@export var attack_interval: float = 1.35
@export var attack_windup: float = 0.32

var is_boss := false
var enemy_type := 0
var progression_level := 0
var retarget_timer := 0.0
var projectile_color := Color(1.0, 0.35, 0.18)
var boss_title := "IRON WARDEN"
var boss_phase_two := false
var boss_telegraph: MeshInstance3D
var boss_nameplate: Label3D
var health := 70.0
var target: Node3D
var gravity := 24.0
var attack_cooldown := 0.0
var windup_timer := 0.0
var hit_flash_timer := 0.0
var body_mesh: MeshInstance3D
var visual: Node3D
var left_arm: Node3D
var right_arm: Node3D
var core_material: StandardMaterial3D
var defeated_state := false

func _ready() -> void:
	add_to_group("enemies")
	_apply_archetype()
	_apply_wave_scaling()
	health = max_health
	_build_visual()
	health_changed.emit(health, max_health)

func _apply_wave_scaling() -> void:
	# Enemy growth is gradual and independent of player purchases.
	# Wave 1 is the baseline; each later wave adds a small, predictable increase.
	var level := maxi(0, progression_level)
	max_health *= 1.0 + float(level) * 0.02
	attack_damage *= 1.0 + float(level) * 0.01
	move_speed *= 1.0 + float(level) * 0.0035
	# Slightly tighter attack cadence over time, capped to avoid unfair rapid hits.
	attack_interval = maxf(0.78, attack_interval - float(level) * 0.008)

func _physics_process(delta: float) -> void:
	if defeated_state:
		return

	if is_boss and not boss_phase_two and health <= max_health * 0.5:
		boss_phase_two = true
		move_speed *= 1.32
		attack_damage *= 1.3
		attack_windup = 0.46
		if is_instance_valid(boss_nameplate):
			boss_nameplate.text = "ENRAGED • " + boss_title
		_spawn_boss_phase_burst()

	attack_cooldown = maxf(0.0, attack_cooldown - delta)
	retarget_timer = maxf(0.0, retarget_timer - delta)
	if retarget_timer <= 0.0:
		_select_combat_target()
		retarget_timer = 0.48
	hit_flash_timer = maxf(0.0, hit_flash_timer - delta)

	if not is_instance_valid(target) or health <= 0.0:
		_apply_gravity(delta)
		move_and_slide()
		return

	var offset := target.global_position - global_position
	offset.y = 0.0
	var distance := offset.length()
	var direction := offset.normalized() if distance > 0.001 else Vector3.FORWARD

	if windup_timer > 0.0:
		windup_timer = maxf(0.0, windup_timer - delta)
		velocity.x = move_toward(velocity.x, 0.0, move_speed * 8.0 * delta)
		velocity.z = move_toward(velocity.z, 0.0, move_speed * 8.0 * delta)
		if right_arm:
			right_arm.rotation.x = lerpf(right_arm.rotation.x, -1.9, delta * 16.0)
		if windup_timer <= 0.0:
			_resolve_attack()
	elif distance > attack_reach:
		velocity.x = direction.x * move_speed
		velocity.z = direction.z * move_speed
		visual.rotation.y = atan2(-direction.x, -direction.z)
		_animate_arms(delta, true)
	else:
		velocity.x = move_toward(velocity.x, 0.0, move_speed * 6.0 * delta)
		velocity.z = move_toward(velocity.z, 0.0, move_speed * 6.0 * delta)
		visual.rotation.y = atan2(-direction.x, -direction.z)
		if attack_cooldown <= 0.0:
			windup_timer = attack_windup
			attack_cooldown = attack_interval
			if is_boss:
				_spawn_boss_telegraph()
			if core_material:
				core_material.emission_enabled = true
				core_material.emission = Color(1.0, 0.18, 0.08)
				core_material.emission_energy_multiplier = 1.5

	_apply_gravity(delta)
	move_and_slide()

	if body_mesh:
		var target_scale := Vector3(1.08, 0.94, 1.08) if hit_flash_timer > 0.0 else Vector3.ONE
		body_mesh.scale = body_mesh.scale.lerp(target_scale, delta * 14.0)
	if core_material and windup_timer <= 0.0:
		core_material.emission_enabled = false

func _apply_archetype() -> void:
	if is_boss:
		return
	match enemy_type:
		0: # Raider: balanced frontline fighter.
			max_health = 70.0
			move_speed = 3.6
			attack_damage = 9.0
			attack_reach = 1.55
			attack_interval = 1.35
			projectile_color = Color(1.0, 0.34, 0.16)
		1: # Runner: fragile but relentless flanker.
			max_health = 48.0
			move_speed = 5.7
			attack_damage = 7.0
			attack_reach = 1.35
			attack_interval = 0.92
			projectile_color = Color(1.0, 0.78, 0.18)
		2: # Brute: slow, armoured and punishing.
			max_health = 155.0
			move_speed = 2.45
			attack_damage = 17.0
			attack_reach = 1.9
			attack_interval = 1.85
			projectile_color = Color(0.75, 0.28, 0.18)
		3: # Ranger: keeps distance and fires energy bolts.
			max_health = 62.0
			move_speed = 3.0
			attack_damage = 11.0
			attack_reach = 6.2
			attack_interval = 1.65
			attack_windup = 0.55
			projectile_color = Color(0.3, 0.82, 1.0)
		4: # Bomber: rushes the squad and detonates at close range.
			max_health = 58.0
			move_speed = 4.35
			attack_damage = 22.0
			attack_reach = 1.5
			attack_interval = 99.0
			projectile_color = Color(1.0, 0.22, 0.08)

func _select_combat_target() -> void:
	var best: Node3D = null
	var best_score := INF
	var candidates: Array[Node] = []
	for unit in get_tree().get_nodes_in_group("player"):
		if is_instance_valid(unit):
			candidates.append(unit)
	for unit in get_tree().get_nodes_in_group("allies"):
		if is_instance_valid(unit):
			candidates.append(unit)
	for candidate in candidates:
		if not candidate is Node3D:
			continue
		var candidate_health: Variant = candidate.get("health")
		if candidate_health == null or float(candidate_health) <= 0.0:
			continue
		var is_downed: Variant = candidate.get("downed")
		if is_downed != null and bool(is_downed):
			continue
		var distance := global_position.distance_to(candidate.global_position)
		var score := distance
		if candidate.is_in_group("player"):
			score *= 0.92
		elif candidate.get("ally_type") != null and int(candidate.get("ally_type")) == 2:
			score *= 0.72
		if score < best_score:
			best_score = score
			best = candidate
	target = best

func _apply_gravity(delta: float) -> void:
	if not is_on_floor():
		velocity.y -= gravity * delta

func _resolve_attack() -> void:
	if is_boss:
		var sound_manager := get_tree().get_first_node_in_group("sound_manager")
		if sound_manager and sound_manager.has_method("play_boss_attack"):
			sound_manager.play_boss_attack(boss_title)
		else:
			_play_combat_sound("impact")
	else:
		_play_combat_sound("explosion" if enemy_type == 4 else "punch", -2.0, randf_range(0.94, 1.06))
	if not is_instance_valid(target) or not target.has_method("take_damage"):
		return
	var offset: Vector3 = target.global_position - global_position
	offset.y = 0.0
	var direction := offset.normalized() if offset.length_squared() > 0.001 else Vector3.FORWARD
	if enemy_type == 3 and not is_boss:
		_spawn_enemy_projectile(target, attack_damage, projectile_color)
	elif enemy_type == 4 and not is_boss:
		_spawn_bomber_blast()
		take_damage(health + 1.0)
	elif is_boss and (boss_title == "STORM EMPRESS" or boss_title == "VOLT TYRANT"):
		var bolt_color := Color(0.62, 0.68, 1.0) if boss_title == "STORM EMPRESS" else Color(0.2, 0.9, 1.0)
		var bolt_damage := attack_damage * 1.25 if boss_title == "STORM EMPRESS" else attack_damage * 1.15
		_spawn_enemy_projectile(target, bolt_damage, bolt_color)
		_spawn_boss_slam_effect()
	elif is_boss and boss_title == "VOID REAPER":
		var drained := 0.0
		for unit in get_tree().get_nodes_in_group("player") + get_tree().get_nodes_in_group("allies"):
			if is_instance_valid(unit) and unit is Node3D and unit.has_method("take_damage"):
				if unit.global_position.distance_to(global_position) <= 4.2:
					unit.take_damage(attack_damage, (unit.global_position - global_position).normalized() * 1.2)
					drained += attack_damage
		if drained > 0.0:
			health = minf(max_health, health + drained * 0.32)
			health_changed.emit(health, max_health)
		_spawn_boss_phase_burst()
	elif is_boss:
		var blast_radius := 5.2 if boss_title == "FROST COLOSSUS" else 4.7
		var blast_damage := attack_damage * 1.2 if boss_title == "ASHEN OVERLORD" else attack_damage
		for unit in get_tree().get_nodes_in_group("player") + get_tree().get_nodes_in_group("allies"):
			if is_instance_valid(unit) and unit is Node3D and unit.has_method("take_damage"):
				if unit.global_position.distance_to(global_position) <= blast_radius:
					var push: Vector3 = unit.global_position - global_position
					push.y = 0.0
					unit.take_damage(blast_damage, push.normalized() * 2.0)
		_spawn_boss_slam_effect()
	else:
		if offset.length() <= attack_reach + 0.25:
			target.take_damage(attack_damage, direction)
	if right_arm:
		right_arm.rotation.x = 0.65
	if is_boss:
		_spawn_boss_signature_effect()
	if is_instance_valid(boss_telegraph):
		boss_telegraph.queue_free()
		boss_telegraph = null

func _spawn_enemy_projectile(victim: Node3D, damage: float, color: Color) -> void:
	_play_combat_sound("projectile", -2.0, randf_range(0.96, 1.04))
	if not is_instance_valid(victim):
		return
	var bolt := MeshInstance3D.new()
	var mesh := SphereMesh.new()
	mesh.radius = 0.19
	mesh.height = 0.38
	bolt.mesh = mesh
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.emission_enabled = true
	material.emission = color
	material.emission_energy_multiplier = 2.2
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	bolt.material_override = material
	bolt.global_position = global_position + Vector3.UP * 1.15
	get_tree().current_scene.add_child(bolt)
	var destination := victim.global_position + Vector3.UP * 0.9
	var tween := create_tween()
	tween.tween_property(bolt, "global_position", destination, 0.28)
	tween.tween_callback(func():
		if is_instance_valid(victim) and victim.has_method("take_damage") and victim.global_position.distance_to(destination) < 1.8:
			victim.take_damage(damage, (destination - global_position).normalized() * 0.65)
		if is_instance_valid(bolt):
			bolt.queue_free()
	)

func _spawn_bomber_blast() -> void:
	var blast := MeshInstance3D.new()
	var mesh := SphereMesh.new()
	mesh.radius = 0.55
	mesh.height = 1.1
	blast.mesh = mesh
	blast.position = Vector3(0.0, 0.8, 0.0)
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(1.0, 0.28, 0.06, 0.85)
	material.emission_enabled = true
	material.emission = Color(1.0, 0.12, 0.025)
	material.emission_energy_multiplier = 2.4
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	blast.material_override = material
	add_child(blast)
	var pulse := create_tween()
	pulse.tween_property(blast, "scale", Vector3.ONE * 3.2, 0.24)
	pulse.tween_callback(blast.queue_free)
	for unit in get_tree().get_nodes_in_group("player") + get_tree().get_nodes_in_group("allies"):
		if is_instance_valid(unit) and unit is Node3D and unit.has_method("take_damage"):
			if unit.global_position.distance_to(global_position) <= 2.7:
				unit.take_damage(attack_damage, (unit.global_position - global_position).normalized() * 2.2)

func _animate_arms(delta: float, moving: bool) -> void:
	var gait := sin(Time.get_ticks_msec() * 0.009) * 0.35 if moving else 0.0
	if left_arm:
		left_arm.rotation.x = lerpf(left_arm.rotation.x, gait, delta * 9.0)
	if right_arm and windup_timer <= 0.0:
		right_arm.rotation.x = lerpf(right_arm.rotation.x, -gait, delta * 9.0)

func take_damage(amount: float, knockback: Vector3 = Vector3.ZERO) -> void:
	if health <= 0.0 or defeated_state:
		return
	health = maxf(0.0, health - amount)
	_play_combat_sound("hit", -3.0, randf_range(0.92, 1.08))
	hit_flash_timer = 0.16
	windup_timer = 0.0
	velocity += knockback * 5.0
	health_changed.emit(health, max_health)
	if health <= 0.0:
		defeated_state = true
		_play_combat_sound("defeat", -1.0)
		defeated.emit()
		queue_free()

func _build_visual() -> void:
	visual = Node3D.new()
	add_child(visual)

	var armor_color := Color(0.91, 0.25, 0.18)
	var dark_color := Color(0.12, 0.045, 0.055)
	var trim_color := Color(1.0, 0.57, 0.24)
	if not is_boss:
		match enemy_type:
			1:
				armor_color = Color(0.95, 0.68, 0.16)
				trim_color = Color(1.0, 0.9, 0.42)
				dark_color = Color(0.16, 0.09, 0.025)
			2:
				armor_color = Color(0.38, 0.22, 0.19)
				trim_color = Color(0.95, 0.3, 0.18)
				dark_color = Color(0.08, 0.045, 0.04)
			3:
				armor_color = Color(0.12, 0.48, 0.72)
				trim_color = Color(0.35, 0.9, 1.0)
				dark_color = Color(0.025, 0.08, 0.15)
			4:
				armor_color = Color(0.48, 0.12, 0.08)
				trim_color = Color(1.0, 0.2, 0.045)
				dark_color = Color(0.12, 0.025, 0.015)
	if is_boss:
		armor_color = Color(0.24, 0.29, 0.38)
		dark_color = Color(0.025, 0.035, 0.065)
		trim_color = Color(1.0, 0.22, 0.12)
		if boss_title == "VOLT TYRANT":
			armor_color = Color(0.035, 0.28, 0.38)
			trim_color = Color(0.2, 0.9, 1.0)
		elif boss_title == "VOID REAPER":
			armor_color = Color(0.22, 0.09, 0.34)
			trim_color = Color(0.82, 0.32, 1.0)
		elif boss_title == "FROST COLOSSUS":
			armor_color = Color(0.18, 0.48, 0.62)
			trim_color = Color(0.55, 0.92, 1.0)
		elif boss_title == "ASHEN OVERLORD":
			armor_color = Color(0.36, 0.13, 0.09)
			trim_color = Color(1.0, 0.38, 0.12)
		elif boss_title == "STORM EMPRESS":
			armor_color = Color(0.24, 0.18, 0.52)
			trim_color = Color(0.62, 0.68, 1.0)
	var armor := _material(armor_color)
	var dark := _material(dark_color)
	var trim := _material(trim_color)

	var torso_mesh := CapsuleMesh.new()
	torso_mesh.radius = 0.32
	torso_mesh.height = 1.48
	body_mesh = MeshInstance3D.new()
	body_mesh.mesh = torso_mesh
	body_mesh.material_override = armor
	body_mesh.position.y = 1.0
	visual.add_child(body_mesh)

	var head := SphereMesh.new()
	head.radius = 0.27
	head.height = 0.54
	var head_instance := MeshInstance3D.new()
	head_instance.mesh = head
	head_instance.material_override = dark
	head_instance.position.y = 1.83
	visual.add_child(head_instance)

	var core_color := Color(1.0, 0.45, 0.12)
	if is_boss:
		if boss_title == "VOLT TYRANT":
			core_color = Color(0.2, 0.9, 1.0)
		elif boss_title == "VOID REAPER":
			core_color = Color(0.82, 0.32, 1.0)
		elif boss_title == "FROST COLOSSUS":
			core_color = Color(0.55, 0.92, 1.0)
		elif boss_title == "ASHEN OVERLORD":
			core_color = Color(1.0, 0.3, 0.08)
		elif boss_title == "STORM EMPRESS":
			core_color = Color(0.62, 0.68, 1.0)
	core_material = _material(core_color)
	core_material.emission_enabled = true
	core_material.emission = core_color.darkened(0.7)
	core_material.emission_energy_multiplier = 0.2
	var core_mesh := SphereMesh.new()
	core_mesh.radius = 0.105
	core_mesh.height = 0.21
	var core := MeshInstance3D.new()
	core.mesh = core_mesh
	core.material_override = core_material
	core.position = Vector3(0.0, 1.1, -0.29)
	visual.add_child(core)

	left_arm = _add_limb(Vector3(-0.4, 1.38, 0.0), Vector3(0.17, 0.64, 0.18), dark)
	right_arm = _add_limb(Vector3(0.4, 1.38, 0.0), Vector3(0.17, 0.64, 0.18), dark)
	_add_limb(Vector3(-0.17, 0.7, 0.0), Vector3(0.2, 0.68, 0.22), trim)
	_add_limb(Vector3(0.17, 0.7, 0.0), Vector3(0.2, 0.68, 0.22), trim)
	if is_boss:
		_add_boss_armor(trim, dark)
		visual.scale = Vector3.ONE * 1.55
		boss_nameplate = Label3D.new()
		boss_nameplate.text = boss_title
		boss_nameplate.font_size = 48
		boss_nameplate.outline_size = 10
		boss_nameplate.modulate = trim_color
		boss_nameplate.position = Vector3(0.0, 3.15, 0.0)
		boss_nameplate.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		boss_nameplate.no_depth_test = true
		visual.add_child(boss_nameplate)

func _add_boss_armor(trim: Material, dark: Material) -> void:
	for side in [-1.0, 1.0]:
		var shoulder := MeshInstance3D.new()
		var shoulder_mesh := BoxMesh.new()
		shoulder_mesh.size = Vector3(0.62, 0.3, 0.48)
		shoulder.mesh = shoulder_mesh
		shoulder.material_override = dark
		shoulder.position = Vector3(side * 0.48, 1.48, 0.0)
		shoulder.rotation.z = deg_to_rad(side * -12.0)
		visual.add_child(shoulder)
		var spike := MeshInstance3D.new()
		var spike_mesh := CylinderMesh.new()
		spike_mesh.top_radius = 0.0
		spike_mesh.bottom_radius = 0.17
		spike_mesh.height = 0.62
		spike.mesh = spike_mesh
		spike.material_override = trim
		spike.position = Vector3(side * 0.58, 1.82, 0.0)
		spike.rotation.z = deg_to_rad(side * -28.0)
		visual.add_child(spike)
	var crown := MeshInstance3D.new()
	var crown_mesh := CylinderMesh.new()
	crown_mesh.top_radius = 0.08
	crown_mesh.bottom_radius = 0.34
	crown_mesh.height = 0.52
	crown.mesh = crown_mesh
	crown.material_override = trim
	crown.position = Vector3(0.0, 2.22, 0.0)
	visual.add_child(crown)


func _spawn_boss_signature_effect() -> void:
	var tint := Color(1.0, 0.28, 0.12)
	match boss_title:
		"IRON WARDEN":
			tint = Color(1.0, 0.38, 0.16)
			_spawn_boss_ground_spikes(tint, 10, 3.8)
		"VOLT TYRANT":
			tint = Color(0.18, 0.88, 1.0)
			for i in range(5):
				var angle := TAU * float(i) / 5.0
				_spawn_boss_arc(global_position + Vector3(cos(angle) * 4.0, 1.35, sin(angle) * 4.0), tint)
		"VOID REAPER":
			tint = Color(0.78, 0.25, 1.0)
			_spawn_boss_energy_pulse(tint, 4.2, true)
		"FROST COLOSSUS":
			tint = Color(0.45, 0.88, 1.0)
			_spawn_boss_ground_spikes(tint, 14, 4.8)
		"ASHEN OVERLORD":
			tint = Color(1.0, 0.24, 0.06)
			_spawn_boss_ground_spikes(tint, 8, 4.2)
			_spawn_boss_energy_pulse(tint, 3.5, false)
		"STORM EMPRESS":
			tint = Color(0.62, 0.68, 1.0)
			for i in range(8):
				var angle := TAU * float(i) / 8.0
				_spawn_boss_arc(global_position + Vector3(cos(angle) * 5.0, 1.5, sin(angle) * 5.0), tint)
	_spawn_boss_energy_pulse(tint, 2.4, false)

func _spawn_boss_ground_spikes(color: Color, count: int, radius: float) -> void:
	for i in range(count):
		var angle := TAU * float(i) / float(count)
		var spike := MeshInstance3D.new()
		var mesh := PrismMesh.new()
		mesh.size = Vector3(0.42, randf_range(0.9, 1.8), 0.48)
		spike.mesh = mesh
		spike.position = global_position + Vector3(cos(angle) * radius * 0.55, 0.0, sin(angle) * radius * 0.55)
		spike.material_override = _boss_glow_material(color)
		get_tree().current_scene.add_child(spike)
		var tween := create_tween()
		tween.tween_property(spike, "position:y", 0.9, 0.2)
		tween.tween_property(spike, "position:y", -0.2, 0.5)
		tween.tween_callback(spike.queue_free)

func _spawn_boss_arc(at: Vector3, color: Color) -> void:
	var arc := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = Vector3(0.16, 0.16, 3.4)
	arc.mesh = mesh
	arc.global_position = (global_position + at) * 0.5
	arc.look_at(at, Vector3.UP)
	arc.material_override = _boss_glow_material(color)
	get_tree().current_scene.add_child(arc)
	var tween := create_tween()
	tween.tween_property(arc, "scale", Vector3(1.0, 1.0, 0.08), 0.28)
	tween.tween_callback(arc.queue_free)

func _spawn_boss_energy_pulse(color: Color, radius: float, inward: bool) -> void:
	var pulse := MeshInstance3D.new()
	var mesh := SphereMesh.new()
	mesh.radius = 0.8
	mesh.height = 1.6
	pulse.mesh = mesh
	pulse.global_position = global_position + Vector3.UP * 1.0
	pulse.material_override = _boss_glow_material(Color(color.r, color.g, color.b, 0.28))
	get_tree().current_scene.add_child(pulse)
	var tween := create_tween()
	tween.set_parallel(true)
	tween.tween_property(pulse, "scale", Vector3.ONE * radius, 0.42)
	tween.tween_property(pulse, "rotation:y", TAU, 0.42)
	tween.tween_callback(pulse.queue_free).set_delay(0.45)

func _boss_glow_material(color: Color) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.emission_enabled = true
	material.emission = Color(color.r, color.g, color.b)
	material.emission_energy_multiplier = 2.2
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA if color.a < 1.0 else BaseMaterial3D.TRANSPARENCY_DISABLED
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	return material

func _spawn_boss_telegraph() -> void:
	if is_instance_valid(boss_telegraph):
		boss_telegraph.queue_free()
	boss_telegraph = MeshInstance3D.new()
	var mesh := TorusMesh.new()
	mesh.inner_radius = 4.15
	mesh.outer_radius = 4.32
	mesh.rings = 40
	mesh.ring_segments = 8
	boss_telegraph.mesh = mesh
	boss_telegraph.position = Vector3(global_position.x, 0.035, global_position.z)
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(1.0, 0.12, 0.08, 0.82)
	material.emission_enabled = true
	material.emission = Color(1.0, 0.08, 0.035)
	material.emission_energy_multiplier = 1.8
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	boss_telegraph.material_override = material
	get_tree().current_scene.add_child(boss_telegraph)
	var tween := create_tween()
	tween.tween_property(boss_telegraph, "scale", Vector3.ONE * 1.08, maxf(0.2, attack_windup))
	tween.tween_callback(func():
		if is_instance_valid(boss_telegraph):
			boss_telegraph.queue_free()
		boss_telegraph = null
	)

func _spawn_boss_slam_effect() -> void:
	var ring := MeshInstance3D.new()
	var mesh := TorusMesh.new()
	mesh.inner_radius = 0.35
	mesh.outer_radius = 0.55
	mesh.rings = 40
	mesh.ring_segments = 8
	ring.mesh = mesh
	ring.position = Vector3(global_position.x, 0.08, global_position.z)
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(1.0, 0.22, 0.08, 0.9)
	material.emission_enabled = true
	material.emission = Color(1.0, 0.12, 0.04)
	material.emission_energy_multiplier = 2.0
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	ring.material_override = material
	get_tree().current_scene.add_child(ring)
	var tween := create_tween()
	tween.set_parallel(true)
	tween.tween_property(ring, "scale", Vector3.ONE * 4.8, 0.42).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tween.tween_property(material, "albedo_color:a", 0.0, 0.42)
	tween.chain().tween_callback(ring.queue_free)

func _spawn_boss_phase_burst() -> void:
	var ring := MeshInstance3D.new()
	var mesh := TorusMesh.new()
	mesh.inner_radius = 0.7
	mesh.outer_radius = 0.9
	ring.mesh = mesh
	ring.position = global_position + Vector3.UP * 0.15
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(1.0, 0.08, 0.04, 0.95)
	material.emission_enabled = true
	material.emission = Color(1.0, 0.06, 0.02)
	material.emission_energy_multiplier = 2.5
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	ring.material_override = material
	get_tree().current_scene.add_child(ring)
	var tween := create_tween()
	tween.set_parallel(true)
	tween.tween_property(ring, "scale", Vector3.ONE * 3.2, 0.5)
	tween.tween_property(material, "albedo_color:a", 0.0, 0.5)
	tween.chain().tween_callback(ring.queue_free)

func _add_limb(at: Vector3, size: Vector3, material: Material) -> Node3D:
	var pivot := Node3D.new()
	pivot.position = at
	visual.add_child(pivot)
	var mesh := BoxMesh.new()
	mesh.size = size
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	instance.material_override = material
	instance.position.y = -size.y * 0.5
	pivot.add_child(instance)
	return pivot

func _material(color: Color) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 0.78
	return material

func _play_combat_sound(key: String, volume_db: float = 0.0, pitch: float = 1.0) -> void:
	var manager := get_tree().get_first_node_in_group("sound_manager")
	if manager and manager.has_method("play_sfx"):
		manager.play_sfx(key, volume_db, pitch)
