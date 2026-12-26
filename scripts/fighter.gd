extends CharacterBody3D
class_name ChaosFighter

signal health_changed(current: float, maximum: float)
signal defeated

@export var max_health: float = 100.0
@export var move_speed: float = 7.0
@export var jump_velocity: float = 9.5
@export var attack_damage: float = 24.0
@export var attack_range: float = 2.25
@export var attack_cooldown: float = 0.42

var health: float = 100.0
var gravity: float = 24.0
var attack_timer: float = 0.0
var invulnerable_timer: float = 0.0
var move_vector: Vector2 = Vector2.ZERO
var mobile_jump_requested := false
var mobile_attack_requested := false
var facing_direction := Vector3.FORWARD
var visual: Node3D
var body_mesh: MeshInstance3D
var left_arm: Node3D
var right_arm: Node3D
var left_leg: Node3D
var right_leg: Node3D
var hit_flash_timer := 0.0
var swing_timer := 0.0
var defeated_state := false
var mobile_dash_requested := false
var mobile_special_requested := false
var special_cooldown := 0.0
var power_buff_timer := 0.0
var speed_boost_timer := 0.0
var special_flash_timer := 0.0
@export_range(0, 8) var fighter_style := 0
var dash_timer := 0.0
var dash_cooldown := 0.0
var dash_direction := Vector3.ZERO
const DASH_DURATION := 0.20
const DASH_COOLDOWN := 1.05
const DASH_SPEED := 14.5

func _ready() -> void:
	health = max_health
	motion_mode = CharacterBody3D.MOTION_MODE_GROUNDED
	floor_snap_length = 0.35
	add_to_group("fighters")
	_build_visual()
	health_changed.emit(health, max_health)

func _physics_process(delta: float) -> void:
	if defeated_state:
		velocity.x = move_toward(velocity.x, 0.0, move_speed * delta * 3.0)
		velocity.z = move_toward(velocity.z, 0.0, move_speed * delta * 3.0)
		if not is_on_floor():
			velocity.y -= gravity * delta
		move_and_slide()
		return

	attack_timer = maxf(0.0, attack_timer - delta)
	dash_cooldown = maxf(0.0, dash_cooldown - delta)
	special_cooldown = maxf(0.0, special_cooldown - delta)
	power_buff_timer = maxf(0.0, power_buff_timer - delta)
	speed_boost_timer = maxf(0.0, speed_boost_timer - delta)
	move_speed = 12.5 if speed_boost_timer > 0.0 else 7.0
	special_flash_timer = maxf(0.0, special_flash_timer - delta)
	invulnerable_timer = maxf(0.0, invulnerable_timer - delta)
	hit_flash_timer = maxf(0.0, hit_flash_timer - delta)
	swing_timer = maxf(0.0, swing_timer - delta)

	var input_vector := move_vector
	if input_vector.length() < 0.05:
		input_vector = Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	input_vector = input_vector.limit_length()

	var direction := Vector3(input_vector.x, 0.0, input_vector.y)
	if direction.length_squared() > 0.01:
		facing_direction = direction.normalized()
		visual.rotation.y = atan2(-facing_direction.x, -facing_direction.z)

	if Input.is_action_just_pressed("dash") or mobile_dash_requested:
		_start_dash(direction)
		mobile_dash_requested = false

	if dash_timer > 0.0:
		dash_timer = maxf(0.0, dash_timer - delta)
		velocity.x = dash_direction.x * DASH_SPEED
		velocity.z = dash_direction.z * DASH_SPEED
	else:
		velocity.x = direction.x * move_speed
		velocity.z = direction.z * move_speed

	if not is_on_floor():
		velocity.y -= gravity * delta
	elif Input.is_action_just_pressed("jump") or mobile_jump_requested:
		velocity.y = jump_velocity
		mobile_jump_requested = false

	if Input.is_action_just_pressed("attack") or mobile_attack_requested:
		perform_attack()
		mobile_attack_requested = false
	if Input.is_action_just_pressed("special") or mobile_special_requested:
		activate_special()
		mobile_special_requested = false

	move_and_slide()
	_update_character_motion(input_vector.length(), delta)

func _update_character_motion(move_amount: float, delta: float) -> void:
	if not visual:
		return
	var moving := move_amount > 0.1 and is_on_floor()
	var gait := sin(Time.get_ticks_msec() * 0.012) * 0.48 if moving else 0.0
	if left_arm:
		left_arm.rotation.x = lerpf(left_arm.rotation.x, gait * 0.65, delta * 12.0)
	if right_arm:
		right_arm.rotation.x = lerpf(right_arm.rotation.x, -gait * 0.65, delta * 12.0)
	if left_leg:
		left_leg.rotation.x = lerpf(left_leg.rotation.x, -gait, delta * 12.0)
	if right_leg:
		right_leg.rotation.x = lerpf(right_leg.rotation.x, gait, delta * 12.0)
	if swing_timer > 0.0 and right_arm:
		right_arm.rotation.x = lerpf(right_arm.rotation.x, -2.0, delta * 20.0)
	if body_mesh:
		var target_scale := Vector3(1.06, 0.94, 1.06) if hit_flash_timer > 0.0 else (Vector3(0.88, 1.12, 0.88) if dash_timer > 0.0 else Vector3.ONE)
		body_mesh.scale = body_mesh.scale.lerp(target_scale, delta * 14.0)

func set_mobile_move(value: Vector2) -> void:
	move_vector = value.limit_length()

func request_jump() -> void:
	mobile_jump_requested = true

func request_attack() -> void:
	mobile_attack_requested = true

func request_dash() -> void:
	mobile_dash_requested = true

func request_special() -> void:
	mobile_special_requested = true

func activate_special() -> void:
	if special_cooldown > 0.0 or defeated_state or health <= 0.0:
		return
	special_cooldown = 8.0
	special_flash_timer = 0.42
	var sound_manager := get_tree().get_first_node_in_group("sound_manager")
	if sound_manager and sound_manager.has_method("play_fighter_special"):
		sound_manager.play_fighter_special(fighter_style)
	else:
		_play_combat_sound("special")
	if fighter_style == 0:
		# Vanguard: a close-range shockwave that clears space around the fighter.
		_spawn_special_ring(Color(0.18, 0.95, 0.78), 3.5)
		var sphere := SphereShape3D.new()
		sphere.radius = 3.25
		var query := PhysicsShapeQueryParameters3D.new()
		query.shape = sphere
		query.transform = Transform3D(Basis.IDENTITY, global_position + Vector3.UP * 1.0)
		query.exclude = [get_rid()]
		query.collision_mask = 1
		for hit in get_world_3d().direct_space_state.intersect_shape(query, 16):
			var target: Object = hit.get("collider")
			if target != null and target.has_method("take_damage"):
				var away: Vector3 = target.global_position - global_position
				away.y = 0.0
				if away.length_squared() > 0.01:
					target.take_damage(18.0, away.normalized() * 1.8)
	elif fighter_style == 1:
		# Striker: temporary damage surge for a short aggressive window.
		power_buff_timer = 4.5
		_spawn_special_ring(Color(1.0, 0.55, 0.16), 2.2)
	elif fighter_style == 2:
		# Phantom: phase-step forward and gain a longer invulnerability window.
		var blink_direction := facing_direction.normalized()
		var destination := global_position + blink_direction * 3.8
		destination.x = clampf(destination.x, -10.4, 10.4)
		destination.z = clampf(destination.z, -10.4, 10.4)
		global_position = destination
		velocity = blink_direction * 5.0
		invulnerable_timer = maxf(invulnerable_timer, 0.95)
		_spawn_special_ring(Color(0.68, 0.42, 1.0), 2.8)
	elif fighter_style == 3:
		# Sentinel: defensive barrier, restoring health and granting a longer guard window.
		health = minf(max_health, health + 28.0)
		invulnerable_timer = maxf(invulnerable_timer, 1.35)
		health_changed.emit(health, max_health)
		_spawn_special_ring(Color(0.25, 0.68, 1.0), 3.0)
	elif fighter_style == 4:
		# Volt: chain lightning jumps between nearby opponents.
		var targets: Array[Node3D] = []
		for candidate in get_tree().get_nodes_in_group("enemies"):
			if candidate is Node3D and is_instance_valid(candidate) and candidate.has_method("take_damage"):
				if candidate.global_position.distance_to(global_position) <= 6.0:
					targets.append(candidate)
		targets.sort_custom(func(a: Node3D, b: Node3D) -> bool: return a.global_position.distance_squared_to(global_position) < b.global_position.distance_squared_to(global_position))
		for i in range(mini(3, targets.size())):
			var target := targets[i]
			var knockback: Vector3 = (target.global_position - global_position).normalized()
			target.take_damage(22.0, knockback * 1.2)
			_spawn_lightning_arc(target.global_position + Vector3.UP * 1.2, Color(0.3, 0.78, 1.0))
		_spawn_special_ring(Color(0.3, 0.78, 1.0), 2.5)
	elif fighter_style == 5:
		# Reaper: drain nearby opponents and convert part of the damage into health.
		var total_drained := 0.0
		for candidate in get_tree().get_nodes_in_group("enemies"):
			if candidate is Node3D and is_instance_valid(candidate) and candidate.has_method("take_damage"):
				var distance: float = candidate.global_position.distance_to(global_position)
				if distance <= 3.8:
					candidate.take_damage(20.0, (candidate.global_position - global_position).normalized() * 0.8)
					total_drained += 20.0
		if total_drained > 0.0:
			health = minf(max_health, health + total_drained * 0.35)
			health_changed.emit(health, max_health)
		_spawn_special_ring(Color(0.95, 0.18, 0.35), 3.2)
	elif fighter_style == 6:
		# Velocity: a sustained burst of extreme movement speed for repositioning and combos.
		speed_boost_timer = 3.5
		invulnerable_timer = maxf(invulnerable_timer, 0.35)
		_spawn_special_ring(Color(0.72, 1.0, 0.22), 3.4)
	elif fighter_style == 7:
		# Titan: earthbreaker slam damages nearby foes and grants a brief guard.
		_spawn_special_ring(Color(0.95, 0.48, 0.22), 4.2)
		invulnerable_timer = maxf(invulnerable_timer, 0.8)
		for candidate in get_tree().get_nodes_in_group("enemies"):
			if candidate is Node3D and is_instance_valid(candidate) and candidate.has_method("take_damage") and candidate.global_position.distance_to(global_position) <= 4.8:
				candidate.take_damage(32.0, (candidate.global_position - global_position).normalized() * 2.4)
	else:
		# Tempest: cyclone burst damages enemies in a wider radius.
		_spawn_special_ring(Color(0.28, 0.72, 1.0), 4.0)
		for candidate in get_tree().get_nodes_in_group("enemies"):
			if candidate is Node3D and is_instance_valid(candidate) and candidate.has_method("take_damage"):
				var offset: Vector3 = candidate.global_position - global_position
				if offset.length() <= 5.5:
					candidate.take_damage(26.0, offset.normalized() * 3.0)

func _spawn_lightning_arc(at: Vector3, color: Color) -> void:
	var arc := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = Vector3(0.12, 0.12, 2.0)
	arc.mesh = mesh
	arc.position = (global_position + at) * 0.5
	arc.position.y = maxf(global_position.y, at.y) + 0.25
	arc.look_at(at, Vector3.UP)
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.emission_enabled = true
	material.emission = color
	material.emission_energy_multiplier = 2.0
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	arc.material_override = material
	get_tree().current_scene.add_child(arc)
	var tween := create_tween()
	tween.tween_property(material, "albedo_color:a", 0.0, 0.22)
	tween.tween_callback(arc.queue_free)

func _spawn_special_ring(color: Color, expansion: float) -> void:
	var ring := MeshInstance3D.new()
	var mesh := TorusMesh.new()
	mesh.inner_radius = 0.78
	mesh.outer_radius = 0.9
	mesh.rings = 32
	mesh.ring_segments = 8
	ring.mesh = mesh
	ring.position = global_position + Vector3.UP * 0.12
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.emission_enabled = true
	material.emission = color
	material.emission_energy_multiplier = 1.4
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	ring.material_override = material
	get_tree().current_scene.add_child(ring)
	var tween := create_tween()
	tween.set_parallel(true)
	tween.tween_property(ring, "scale", Vector3.ONE * expansion, 0.38).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tween.tween_property(material, "albedo_color:a", 0.0, 0.38)
	tween.chain().tween_callback(ring.queue_free)

func _start_dash(direction: Vector3) -> void:
	if dash_cooldown > 0.0 or defeated_state:
		return
	if direction.length_squared() < 0.01:
		direction = facing_direction
	dash_direction = direction.normalized()
	facing_direction = dash_direction
	visual.rotation.y = atan2(-facing_direction.x, -facing_direction.z)
	dash_timer = DASH_DURATION
	dash_cooldown = DASH_COOLDOWN
	_play_combat_sound("dash")
	invulnerable_timer = maxf(invulnerable_timer, DASH_DURATION + 0.08)
	swing_timer = 0.0

func perform_attack() -> void:
	if attack_timer > 0.0 or health <= 0.0 or defeated_state:
		return
	attack_timer = attack_cooldown
	swing_timer = 0.2
	_play_combat_sound("punch", -2.0, randf_range(0.94, 1.06))
	_face_nearest_opponent()

	var sphere := SphereShape3D.new()
	sphere.radius = 1.05
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = sphere
	query.transform = Transform3D(Basis.IDENTITY, global_position + Vector3.UP * 1.05 + facing_direction * 1.05)
	query.exclude = [get_rid()]
	query.collision_mask = 1
	query.collide_with_areas = false
	var hits := get_world_3d().direct_space_state.intersect_shape(query, 12)
	var hit_ids: Dictionary = {}
	for hit in hits:
		var target: Object = hit.get("collider")
		if target == null or not target.has_method("take_damage"):
			continue
		var target_id := target.get_instance_id()
		if hit_ids.has(target_id):
			continue
		hit_ids[target_id] = true
		var target_position: Vector3 = target.global_position
		var direction := target_position - global_position
		direction.y = 0.0
		if direction.length_squared() > 0.001 and direction.normalized().dot(facing_direction) < -0.05:
			continue
		var damage := attack_damage * (1.8 if power_buff_timer > 0.0 else 1.0)
		target.take_damage(damage, facing_direction)

func _face_nearest_opponent() -> void:
	var nearest: Node3D = null
	var nearest_distance := attack_range + 1.0
	for candidate in get_tree().get_nodes_in_group("enemies"):
		if not is_instance_valid(candidate) or not candidate is Node3D:
			continue
		var offset: Vector3 = candidate.global_position - global_position
		offset.y = 0.0
		var distance := offset.length()
		if distance < nearest_distance and distance > 0.05:
			nearest = candidate
			nearest_distance = distance
	if nearest:
		var aim: Vector3 = nearest.global_position - global_position
		aim.y = 0.0
		facing_direction = aim.normalized()
		visual.rotation.y = atan2(-facing_direction.x, -facing_direction.z)

func take_damage(amount: float, knockback: Vector3 = Vector3.ZERO) -> void:
	if invulnerable_timer > 0.0 or health <= 0.0 or defeated_state:
		return
	health = maxf(0.0, health - amount)
	_play_combat_sound("hit", -1.0, randf_range(0.96, 1.04))
	invulnerable_timer = 0.32
	hit_flash_timer = 0.16
	velocity += knockback * 3.0
	health_changed.emit(health, max_health)
	if health <= 0.0:
		defeated_state = true
		defeated.emit()

func _build_visual() -> void:
	visual = Node3D.new()
	visual.name = "Visual"
	add_child(visual)

	var accent_color := Color(0.12, 0.86, 0.72)
	var trim_color := Color(0.82, 0.96, 0.92)
	var dark_color := Color(0.025, 0.04, 0.065)
	if fighter_style == 1:
		accent_color = Color(1.0, 0.55, 0.16)
		trim_color = Color(1.0, 0.86, 0.58)
		dark_color = Color(0.12, 0.055, 0.025)
	elif fighter_style == 2:
		accent_color = Color(0.62, 0.36, 1.0)
		trim_color = Color(0.88, 0.78, 1.0)
		dark_color = Color(0.045, 0.025, 0.09)
	elif fighter_style == 3:
		accent_color = Color(0.22, 0.62, 1.0)
		trim_color = Color(0.72, 0.9, 1.0)
		dark_color = Color(0.025, 0.07, 0.14)
	elif fighter_style == 4:
		accent_color = Color(0.25, 0.82, 1.0)
		trim_color = Color(0.78, 0.98, 1.0)
		dark_color = Color(0.025, 0.08, 0.13)
	elif fighter_style == 5:
		accent_color = Color(0.9, 0.18, 0.34)
		trim_color = Color(1.0, 0.72, 0.78)
		dark_color = Color(0.13, 0.025, 0.055)
	elif fighter_style == 6:
		accent_color = Color(0.72, 1.0, 0.22)
		trim_color = Color(0.92, 1.0, 0.68)
		dark_color = Color(0.07, 0.12, 0.025)
	elif fighter_style == 7:
		accent_color = Color(0.95, 0.43, 0.18)
		trim_color = Color(1.0, 0.78, 0.48)
		dark_color = Color(0.14, 0.055, 0.025)
	else:
		accent_color = Color(0.24, 0.72, 1.0)
		trim_color = Color(0.76, 0.92, 1.0)
		dark_color = Color(0.025, 0.065, 0.14)
	var dark_material := _material(dark_color)
	var accent_material := _material(accent_color)
	var joint_material := _material(accent_color.darkened(0.72))
	var trim_material := _material(trim_color)

	body_mesh = _mesh_capsule(0.34, 0.78, accent_material, Vector3(0.0, 1.05, 0.0))
	body_mesh.name = "Torso"
	visual.add_child(body_mesh)
	_add_sphere(visual, 0.29, dark_material, Vector3(0.0, 1.78, 0.0))
	_add_sphere(visual, 0.09, trim_material, Vector3(0.0, 1.82, -0.255))

	left_arm = _add_limb(visual, Vector3(-0.42, 1.35, 0.0), Vector3(0.16, 0.62, 0.18), joint_material)
	right_arm = _add_limb(visual, Vector3(0.42, 1.35, 0.0), Vector3(0.16, 0.62, 0.18), joint_material)
	left_leg = _add_limb(visual, Vector3(-0.17, 0.68, 0.0), Vector3(0.19, 0.66, 0.22), dark_material)
	right_leg = _add_limb(visual, Vector3(0.17, 0.68, 0.0), Vector3(0.19, 0.66, 0.22), dark_material)
	_build_style_gear(accent_material, trim_material, dark_material)

func _build_style_gear(accent: Material, trim: Material, dark: Material) -> void:
	# Lightweight procedural equipment gives every fighter a recognisable silhouette.
	if fighter_style == 0:
		_add_gear_box(visual, Vector3(0.34, 0.22, 0.42), Vector3(-0.43, 1.48, 0.0), trim, Vector3(0, 0, -18))
		_add_gear_box(visual, Vector3(0.34, 0.22, 0.42), Vector3(0.43, 1.48, 0.0), trim, Vector3(0, 0, 18))
	elif fighter_style == 1:
		_add_gear_box(visual, Vector3(0.12, 0.58, 0.16), Vector3(-0.53, 1.03, -0.12), trim, Vector3(0, 0, -24))
		_add_gear_box(visual, Vector3(0.12, 0.58, 0.16), Vector3(0.53, 1.03, -0.12), trim, Vector3(0, 0, 24))
	elif fighter_style == 2:
		_add_gear_sphere(visual, 0.34, dark, Vector3(0.0, 1.91, 0.02))
		_add_gear_box(visual, Vector3(0.18, 0.62, 0.12), Vector3(-0.29, 1.48, 0.16), accent, Vector3(0, 0, -24))
		_add_gear_box(visual, Vector3(0.18, 0.62, 0.12), Vector3(0.29, 1.48, 0.16), accent, Vector3(0, 0, 24))
	elif fighter_style == 3:
		_add_gear_box(visual, Vector3(0.52, 0.72, 0.16), Vector3(-0.66, 1.12, -0.12), accent, Vector3(0, 0, -8))
		_add_gear_box(visual, Vector3(0.58, 0.12, 0.2), Vector3(-0.66, 1.12, -0.22), trim)
	elif fighter_style == 4:
		_add_gear_box(visual, Vector3(0.12, 0.48, 0.12), Vector3(-0.44, 1.56, 0.0), trim, Vector3(0, 0, -28))
		_add_gear_box(visual, Vector3(0.12, 0.48, 0.12), Vector3(0.44, 1.56, 0.0), trim, Vector3(0, 0, 28))
		_add_gear_sphere(visual, 0.09, trim, Vector3(0.0, 2.12, 0.0))
	elif fighter_style == 5:
		_add_gear_box(visual, Vector3(0.10, 1.05, 0.10), Vector3(0.58, 0.96, -0.12), dark, Vector3(0, 0, -18))
		_add_gear_box(visual, Vector3(0.48, 0.18, 0.12), Vector3(0.76, 1.48, -0.12), accent, Vector3(0, 0, 32))
		_add_gear_box(visual, Vector3(0.30, 0.14, 0.12), Vector3(0.91, 1.34, -0.12), trim, Vector3(0, 0, -25))
	elif fighter_style == 6:
		_add_gear_box(visual, Vector3(0.18, 0.72, 0.16), Vector3(-0.35, 1.44, 0.18), accent, Vector3(0, 0, -32))
		_add_gear_box(visual, Vector3(0.18, 0.72, 0.16), Vector3(0.35, 1.44, 0.18), accent, Vector3(0, 0, 32))
		_add_gear_box(visual, Vector3(0.22, 0.46, 0.12), Vector3(0.0, 1.48, 0.38), trim, Vector3(-18, 0, 0))
	elif fighter_style == 7:
		_add_gear_box(visual, Vector3(0.64, 0.3, 0.38), Vector3(-0.43, 1.46, 0.0), trim, Vector3(0, 0, -12))
		_add_gear_box(visual, Vector3(0.64, 0.3, 0.38), Vector3(0.43, 1.46, 0.0), trim, Vector3(0, 0, 12))
		_add_gear_box(visual, Vector3(0.72, 0.18, 0.2), Vector3(0.0, 1.93, 0.0), accent)
	else:
		_add_gear_box(visual, Vector3(0.16, 0.9, 0.14), Vector3(-0.48, 1.3, 0.12), accent, Vector3(0, 0, -20))
		_add_gear_box(visual, Vector3(0.16, 0.9, 0.14), Vector3(0.48, 1.3, 0.12), accent, Vector3(0, 0, 20))
		_add_gear_box(visual, Vector3(0.18, 0.58, 0.14), Vector3(0.0, 1.54, 0.32), trim, Vector3(-22, 0, 0))

func _add_gear_box(parent: Node3D, size: Vector3, at: Vector3, material: Material, rotation: Vector3 = Vector3.ZERO) -> void:
	var mesh := BoxMesh.new()
	mesh.size = size
	var piece := MeshInstance3D.new()
	piece.mesh = mesh
	piece.material_override = material
	piece.position = at
	piece.rotation_degrees = rotation
	parent.add_child(piece)

func _add_gear_sphere(parent: Node3D, radius: float, material: Material, at: Vector3) -> void:
	var mesh := SphereMesh.new()
	mesh.radius = radius
	mesh.height = radius * 2.0
	var piece := MeshInstance3D.new()
	piece.mesh = mesh
	piece.material_override = material
	piece.position = at
	parent.add_child(piece)

func _add_limb(parent: Node3D, at: Vector3, size: Vector3, material: Material) -> Node3D:
	var pivot := Node3D.new()
	pivot.position = at
	parent.add_child(pivot)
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
	material.roughness = 0.72
	return material

func _mesh_capsule(radius: float, height: float, material: Material, at: Vector3) -> MeshInstance3D:
	var mesh := CapsuleMesh.new()
	mesh.radius = radius
	mesh.height = height
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	instance.material_override = material
	instance.position = at
	return instance

func _add_sphere(parent: Node3D, radius: float, material: Material, at: Vector3) -> void:
	var mesh := SphereMesh.new()
	mesh.radius = radius
	mesh.height = radius * 2.0
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	instance.material_override = material
	instance.position = at
	parent.add_child(instance)

func _play_combat_sound(key: String, volume_db: float = 0.0, pitch: float = 1.0) -> void:
	var manager := get_tree().get_first_node_in_group("sound_manager")
	if manager and manager.has_method("play_sfx"):
		manager.play_sfx(key, volume_db, pitch)
