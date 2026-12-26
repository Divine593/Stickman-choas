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

func _ready() -> void:
	_build_visual()

func _physics_process(delta: float) -> void:
	if not is_instance_valid(leader):
		return
	attack_timer = maxf(0.0, attack_timer - delta)
	if ally_type == 2:
		max_health = 160.0
	elif ally_type == 3:
		max_health = 85.0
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
	if ally_type == 1 and heal_timer <= 0.0 and leader.has_method("take_damage") == false:
		pass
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
	if not is_on_floor():
		velocity.y -= 24.0 * delta
	move_and_slide()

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
