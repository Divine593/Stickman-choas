extends CharacterBody3D

var ally_type: int = 0
var leader: Node3D
var health: float = 100.0
var max_health: float = 100.0
var move_speed: float = 5.2
var max_follow_distance: float = 7.0
var attack_timer: float = 0.0
var heal_timer: float = 0.0
var visual: Node3D
var body_mesh: MeshInstance3D
var facing_target: Vector3 = Vector3.FORWARD
var downed := false
var health_fill: MeshInstance3D
var health_back: MeshInstance3D
var hit_flash_timer := 0.0
var damage_cooldown := 0.0

func _ready() -> void:
	add_to_group("allies")
	if ally_type == 2:
		max_health = 160.0
	elif ally_type == 3:
		max_health = 85.0
	health = max_health
	var collision := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.32
	capsule.height = 1.8
	collision.shape = capsule
	add_child(collision)
	_build_visual()
	_build_health_bar()

func _physics_process(delta: float) -> void:
	if not is_instance_valid(leader) or downed:
		return
	hit_flash_timer = maxf(0.0, hit_flash_timer - delta)
	damage_cooldown = maxf(0.0, damage_cooldown - delta)
	attack_timer = maxf(0.0, attack_timer - delta)
	heal_timer = maxf(0.0, heal_timer - delta)
	var enemies := get_tree().get_nodes_in_group("enemies")
	var target: Node3D = null
	var nearest := 999.0
	for candidate in enemies:
		if not is_instance_valid(candidate) or not candidate is Node3D:
			continue
		if candidate.get("health") == null or float(candidate.get("health")) <= 0.0:
			continue
		var distance: float = global_position.distance_to(candidate.global_position)
		if distance < nearest:
			nearest = distance
			target = candidate
	if ally_type == 1 and heal_timer <= 0.0 and leader.get("health") != null:
		var current_health: float = float(leader.get("health"))
		var maximum_health: float = float(leader.get("max_health"))
		if current_health < maximum_health:
			leader.set("health", minf(maximum_health, current_health + 8.0))
			if leader.has_signal("health_changed"):
				leader.emit_signal("health_changed", float(leader.get("health")), maximum_health)
			heal_timer = 7.0
		else:
			heal_timer = 2.0
	var desired := leader.global_position + Vector3(-1.35 if ally_type == 0 else 1.35, 0.0, 1.15)
	if is_instance_valid(target) and nearest < max_follow_distance:
		var attack_range: float = 6.5 if ally_type == 3 else 1.8
		if ally_type == 3 and nearest > 5.0:
			desired = target.global_position + Vector3(0.0, 0.0, 4.2)
		elif nearest > attack_range:
			desired = target.global_position + Vector3(0.0, 0.0, 1.25)
		else:
			desired = global_position
		if nearest <= attack_range and attack_timer <= 0.0 and target.has_method("take_damage"):
			if ally_type == 3:
				_fire_ranger_arrow(target)
			else:
				target.take_damage(ally_damage(), Vector3.ZERO)
			attack_timer = [1.15, 1.8, 1.35, 1.55][ally_type]
			if visual:
				visual.scale = Vector3(1.18, 0.88, 1.18)
	var offset := desired - global_position
	offset.y = 0.0
	if offset.length() > 0.85:
		var direction := offset.normalized()
		velocity.x = direction.x * move_speed
		velocity.z = direction.z * move_speed
		facing_target = direction
	else:
		velocity.x = move_toward(velocity.x, 0.0, move_speed * delta * 7.0)
		velocity.z = move_toward(velocity.z, 0.0, move_speed * delta * 7.0)
	if visual:
		visual.rotation.y = atan2(-facing_target.x, -facing_target.z)
		visual.scale = visual.scale.lerp(Vector3.ONE, delta * 8.0)
	if health_fill:
		health_fill.scale.x = maxf(0.015, health / max_health)
		health_fill.position.x = -0.48 * (1.0 - health / max_health)
	if body_mesh:
		body_mesh.scale = body_mesh.scale.lerp(Vector3(1.08, 0.94, 1.08) if hit_flash_timer > 0.0 else Vector3.ONE, delta * 14.0)
	if not is_on_floor():
		velocity.y -= 24.0 * delta
	move_and_slide()

func take_damage(amount: float, knockback: Vector3 = Vector3.ZERO) -> void:
	if downed or health <= 0.0 or damage_cooldown > 0.0:
		return
	damage_cooldown = 0.28
	health = maxf(0.0, health - amount)
	hit_flash_timer = 0.18
	velocity += knockback * 2.0
	if health_fill:
		health_fill.scale.x = maxf(0.015, health / max_health)
		health_fill.position.x = -0.48 * (1.0 - health / max_health)
	if health <= 0.0:
		downed = true
		velocity = Vector3.ZERO
		if visual:
			visual.rotation.z = deg_to_rad(78.0)
			visual.position.y = -0.35

func _build_health_bar() -> void:
	var bar_root := Node3D.new()
	bar_root.name = "AllyHealthBar"
	bar_root.position = Vector3(0.0, 2.35, 0.0)
	add_child(bar_root)
	var back_mesh := BoxMesh.new()
	back_mesh.size = Vector3(1.0, 0.09, 0.045)
	health_back = MeshInstance3D.new()
	health_back.mesh = back_mesh
	var back_material := StandardMaterial3D.new()
	back_material.albedo_color = Color(0.025, 0.035, 0.05, 0.9)
	back_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	health_back.material_override = back_material
	bar_root.add_child(health_back)
	var fill_mesh := BoxMesh.new()
	fill_mesh.size = Vector3(0.96, 0.055, 0.055)
	health_fill = MeshInstance3D.new()
	health_fill.mesh = fill_mesh
	health_fill.position.z = -0.035
	var fill_material := StandardMaterial3D.new()
	fill_material.albedo_color = Color(0.25, 0.92, 0.48)
	fill_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	health_fill.material_override = fill_material
	bar_root.add_child(health_fill)

func _fire_ranger_arrow(target: Node3D) -> void:
	if not is_instance_valid(target):
		return
	var arrow := MeshInstance3D.new()
	var arrow_mesh := BoxMesh.new()
	arrow_mesh.size = Vector3(0.075, 0.075, 0.62)
	arrow.mesh = arrow_mesh
	var arrow_material := StandardMaterial3D.new()
	arrow_material.albedo_color = Color(0.72, 0.48, 1.0)
	arrow_material.emission_enabled = true
	arrow_material.emission = Color(0.58, 0.3, 1.0)
	arrow_material.emission_energy_multiplier = 1.6
	arrow_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	arrow.material_override = arrow_material
	arrow.global_position = global_position + Vector3(0.42, 1.28, -0.12)
	var destination := target.global_position + Vector3.UP * 0.9
	arrow.look_at(destination, Vector3.UP)
	get_tree().current_scene.add_child(arrow)
	var tween := create_tween()
	tween.tween_property(arrow, "global_position", destination, 0.3)
	tween.tween_callback(func():
		if is_instance_valid(target) and target.has_method("take_damage") and target.global_position.distance_to(destination) < 1.9:
			target.take_damage(ally_damage(), (destination - global_position).normalized() * 0.5)
		if is_instance_valid(arrow):
			arrow.queue_free()
	)

func ally_damage() -> float:
	return [17.0, 9.0, 15.0, 14.0][ally_type]

func _build_visual() -> void:
	visual = Node3D.new()
	add_child(visual)
	var accents := [Color(1.0, 0.55, 0.18), Color(0.2, 0.72, 1.0), Color(0.3, 0.82, 0.58), Color(0.72, 0.48, 1.0)]
	var darks := [Color(0.12, 0.055, 0.025), Color(0.025, 0.07, 0.14), Color(0.035, 0.12, 0.075), Color(0.075, 0.035, 0.13)]
	var accent: Color = accents[ally_type]
	var dark: Color = darks[ally_type]
	var armor := StandardMaterial3D.new()
	armor.albedo_color = accent
	var shadow := StandardMaterial3D.new()
	shadow.albedo_color = dark
	var torso := CapsuleMesh.new()
	torso.radius = 0.29
	torso.height = 1.35
	body_mesh = MeshInstance3D.new()
	body_mesh.mesh = torso
	body_mesh.material_override = armor
	body_mesh.position.y = 1.0
	visual.add_child(body_mesh)
	var head := SphereMesh.new()
	head.radius = 0.25
	head.height = 0.5
	var head_node := MeshInstance3D.new()
	head_node.mesh = head
	head_node.material_override = shadow
	head_node.position.y = 1.8
	visual.add_child(head_node)
	for side in [-1.0, 1.0]:
		var limb := MeshInstance3D.new()
		var mesh := BoxMesh.new()
		mesh.size = Vector3(0.16, 0.62, 0.18)
		limb.mesh = mesh
		limb.material_override = shadow
		limb.position = Vector3(side * 0.38, 1.15, 0.0)
		visual.add_child(limb)
	var badge := MeshInstance3D.new()
	var badge_mesh := SphereMesh.new()
	badge_mesh.radius = 0.11
	badge_mesh.height = 0.22
	badge.mesh = badge_mesh
	badge.material_override = armor
	badge.position = Vector3(0.0, 1.15, -0.28)
	visual.add_child(badge)
	if ally_type == 0:
		var blade := MeshInstance3D.new()
		var blade_mesh := BoxMesh.new()
		blade_mesh.size = Vector3(0.09, 0.78, 0.13)
		blade.mesh = blade_mesh
		blade.material_override = armor
		blade.position = Vector3(0.52, 0.95, -0.12)
		blade.rotation.z = deg_to_rad(-20.0)
		visual.add_child(blade)
	elif ally_type == 1:
		var halo := MeshInstance3D.new()
		var halo_mesh := TorusMesh.new()
		halo_mesh.inner_radius = 0.28
		halo_mesh.outer_radius = 0.36
		halo.mesh = halo_mesh
		halo.material_override = armor
		halo.position.y = 2.12
		visual.add_child(halo)
	elif ally_type == 2:
		var shield := MeshInstance3D.new()
		var shield_mesh := BoxMesh.new()
		shield_mesh.size = Vector3(0.62, 0.88, 0.18)
		shield.mesh = shield_mesh
		shield.material_override = armor
		shield.position = Vector3(-0.48, 1.12, -0.12)
		visual.add_child(shield)
		var crest := MeshInstance3D.new()
		var crest_mesh := BoxMesh.new()
		crest_mesh.size = Vector3(0.72, 0.16, 0.2)
		crest.mesh = crest_mesh
		crest.material_override = armor
		crest.position = Vector3(0.0, 1.92, 0.0)
		visual.add_child(crest)
	else:
		var bow := MeshInstance3D.new()
		var bow_mesh := TorusMesh.new()
		bow_mesh.inner_radius = 0.22
		bow_mesh.outer_radius = 0.29
		bow.mesh = bow_mesh
		bow.material_override = armor
		bow.position = Vector3(0.48, 1.15, -0.08)
		visual.add_child(bow)
