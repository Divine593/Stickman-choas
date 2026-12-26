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
var hit_flash_timer := 0.0

func _ready() -> void:
	health = max_health
	motion_mode = CharacterBody3D.MOTION_MODE_GROUNDED
	floor_snap_length = 0.35
	_build_visual()
	health_changed.emit(health, max_health)

func _physics_process(delta: float) -> void:
	attack_timer = maxf(0.0, attack_timer - delta)
	invulnerable_timer = maxf(0.0, invulnerable_timer - delta)
	hit_flash_timer = maxf(0.0, hit_flash_timer - delta)

	var input_vector := move_vector
	if input_vector.length() < 0.05:
		input_vector = Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	input_vector = input_vector.limit_length()

	var direction := Vector3(input_vector.x, 0.0, input_vector.y)
	if direction.length_squared() > 0.01:
		facing_direction = direction.normalized()
		visual.rotation.y = atan2(-facing_direction.x, -facing_direction.z)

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

	move_and_slide()
	if body_mesh:
		var target_scale := Vector3.ONE * (1.06 if hit_flash_timer > 0.0 else 1.0)
		body_mesh.scale = body_mesh.scale.lerp(target_scale, delta * 14.0)

func set_mobile_move(value: Vector2) -> void:
	move_vector = value.limit_length()

func request_jump() -> void:
	mobile_jump_requested = true

func request_attack() -> void:
	mobile_attack_requested = true

func perform_attack() -> void:
	if attack_timer > 0.0 or health <= 0.0:
		return
	attack_timer = attack_cooldown
	var world := get_world_3d().direct_space_state
	var from := global_position + Vector3.UP * 1.0
	var to := from + facing_direction * attack_range
	var query := PhysicsRayQueryParameters3D.create(from, to)
	query.exclude = [get_rid()]
	query.collide_with_areas = true
	var result := world.intersect_ray(query)
	if not result.is_empty():
		var target: Object = result.get("collider")
		if target and target.has_method("take_damage"):
			target.take_damage(attack_damage, facing_direction)

func take_damage(amount: float, knockback: Vector3 = Vector3.ZERO) -> void:
	if invulnerable_timer > 0.0 or health <= 0.0:
		return
	health = maxf(0.0, health - amount)
	invulnerable_timer = 0.32
	hit_flash_timer = 0.16
	velocity += knockback * 3.0
	health_changed.emit(health, max_health)
	if health <= 0.0:
		defeated.emit()

func _build_visual() -> void:
	visual = Node3D.new()
	visual.name = "Visual"
	add_child(visual)

	var dark_material := _material(Color(0.035, 0.055, 0.09))
	var accent_material := _material(Color(0.18, 0.88, 0.72))
	var joint_material := _material(Color(0.12, 0.18, 0.24))

	body_mesh = _mesh_capsule(0.34, 0.78, accent_material, Vector3(0.0, 1.05, 0.0))
	body_mesh.name = "Torso"
	visual.add_child(body_mesh)
	_add_sphere(visual, 0.29, dark_material, Vector3(0.0, 1.78, 0.0))
	_add_box(visual, Vector3(0.16, 0.62, 0.18), joint_material, Vector3(-0.42, 0.92, 0.0))
	_add_box(visual, Vector3(0.16, 0.62, 0.18), joint_material, Vector3(0.42, 0.92, 0.0))
	_add_box(visual, Vector3(0.19, 0.66, 0.22), dark_material, Vector3(-0.17, 0.38, 0.0))
	_add_box(visual, Vector3(0.19, 0.66, 0.22), dark_material, Vector3(0.17, 0.38, 0.0))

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

func _add_box(parent: Node3D, size: Vector3, material: Material, at: Vector3) -> void:
	var mesh := BoxMesh.new()
	mesh.size = size
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	instance.material_override = material
	instance.position = at
	parent.add_child(instance)
