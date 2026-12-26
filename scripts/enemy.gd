extends CharacterBody3D
class_name ChaosEnemy

signal health_changed(current: float, maximum: float)
signal defeated

@export var max_health: float = 70.0
@export var move_speed: float = 3.6
@export var attack_damage: float = 9.0

var health := 70.0
var target: Node3D
var gravity := 24.0
var attack_cooldown := 0.0
var hit_flash_timer := 0.0
var body_mesh: MeshInstance3D
var visual: Node3D

func _ready() -> void:
	add_to_group("enemies")
	health = max_health
	_build_visual()
	health_changed.emit(health, max_health)

func _physics_process(delta: float) -> void:
	attack_cooldown = maxf(0.0, attack_cooldown - delta)
	hit_flash_timer = maxf(0.0, hit_flash_timer - delta)

	if not is_instance_valid(target) or health <= 0.0:
		return

	var offset := target.global_position - global_position
	offset.y = 0.0
	var distance := offset.length()
	if distance > 1.35:
		var direction := offset.normalized()
		velocity.x = direction.x * move_speed
		velocity.z = direction.z * move_speed
		visual.rotation.y = atan2(-direction.x, -direction.z)
	else:
		velocity.x = move_toward(velocity.x, 0.0, move_speed * 5.0 * delta)
		velocity.z = move_toward(velocity.z, 0.0, move_speed * 5.0 * delta)
		if attack_cooldown <= 0.0 and target.has_method("take_damage"):
			attack_cooldown = 1.15
			target.take_damage(attack_damage, offset.normalized())

	if not is_on_floor():
		velocity.y -= gravity * delta
	move_and_slide()

	if body_mesh:
		var target_scale := Vector3.ONE * (1.07 if hit_flash_timer > 0.0 else 1.0)
		body_mesh.scale = body_mesh.scale.lerp(target_scale, delta * 14.0)

func take_damage(amount: float, knockback: Vector3 = Vector3.ZERO) -> void:
	if health <= 0.0:
		return
	health = maxf(0.0, health - amount)
	hit_flash_timer = 0.16
	velocity += knockback * 5.0
	health_changed.emit(health, max_health)
	if health <= 0.0:
		defeated.emit()
		queue_free()

func _build_visual() -> void:
	visual = Node3D.new()
	add_child(visual)

	var armor := _material(Color(0.92, 0.31, 0.22))
	var dark := _material(Color(0.12, 0.045, 0.055))
	var mesh := CapsuleMesh.new()
	mesh.radius = 0.32
	mesh.height = 1.48
	body_mesh = MeshInstance3D.new()
	body_mesh.mesh = mesh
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

func _material(color: Color) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 0.78
	return material
