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
	health = max_health
	_build_visual()
	health_changed.emit(health, max_health)

func _physics_process(delta: float) -> void:
	if defeated_state:
		return

	attack_cooldown = maxf(0.0, attack_cooldown - delta)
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

func _apply_gravity(delta: float) -> void:
	if not is_on_floor():
		velocity.y -= gravity * delta

func _resolve_attack() -> void:
	if not is_instance_valid(target) or not target.has_method("take_damage"):
		return
	var offset: Vector3 = target.global_position - global_position
	offset.y = 0.0
	if offset.length() <= attack_reach + 0.25:
		var direction := offset.normalized() if offset.length_squared() > 0.001 else Vector3.FORWARD
		target.take_damage(attack_damage, direction)
	if right_arm:
		right_arm.rotation.x = 0.65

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
	hit_flash_timer = 0.16
	windup_timer = 0.0
	velocity += knockback * 5.0
	health_changed.emit(health, max_health)
	if health <= 0.0:
		defeated_state = true
		defeated.emit()
		queue_free()

func _build_visual() -> void:
	visual = Node3D.new()
	add_child(visual)

	var armor := _material(Color(0.91, 0.25, 0.18))
	var dark := _material(Color(0.12, 0.045, 0.055))
	var trim := _material(Color(1.0, 0.57, 0.24))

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

	core_material = _material(Color(1.0, 0.45, 0.12))
	core_material.emission_enabled = true
	core_material.emission = Color(0.25, 0.035, 0.01)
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
