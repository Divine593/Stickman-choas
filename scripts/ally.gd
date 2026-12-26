extends CharacterBody3D

# Four recruitable companions with independent combat roles and automatic signature skills.
var ally_type: int = 0
var leader: Node3D
var health: float = 100.0
var max_health: float = 100.0
var move_speed: float = 5.2
var max_follow_distance: float = 7.0
var attack_timer := 0.0
var skill_one_timer := 3.0
var skill_two_timer := 9.0
var skill_three_timer := 15.0
var heal_timer := 0.0
var revive_timer := 0.0
var visual: Node3D
var body_mesh: MeshInstance3D
var facing_target := Vector3.FORWARD
var downed := false
var health_fill: MeshInstance3D
var health_back: MeshInstance3D
var hit_flash_timer := 0.0
var damage_cooldown := 0.0
var skill_flash_timer := 0.0
var shield_timer := 0.0
var haste_timer := 0.0
var support_pulse_timer := 0.0
var upgrade_attack_bonus := 0.0
var upgrade_health_bonus := 0.0
var upgrade_speed_bonus := 0.0
var skill_cooldown_multiplier := 1.0
var upgrade_rank := 0
var upgrade_aura: MeshInstance3D
var upgrade_crown: MeshInstance3D

const ACCENTS := [Color(1.0, 0.55, 0.18), Color(0.2, 0.72, 1.0), Color(0.3, 0.82, 0.58), Color(0.72, 0.48, 1.0)]
const DARKS := [Color(0.12, 0.055, 0.025), Color(0.025, 0.07, 0.14), Color(0.035, 0.12, 0.075), Color(0.075, 0.035, 0.13)]

func _ready() -> void:
	add_to_group("allies")
	if ally_type == 1:
		max_health = 112.0
	elif ally_type == 2:
		max_health = 190.0
	elif ally_type == 3:
		max_health = 92.0
	health = max_health + upgrade_health_bonus
	max_health += upgrade_health_bonus
	if ally_type == 0:
		move_speed = 5.8
	elif ally_type == 1:
		move_speed = 5.0
	elif ally_type == 2:
		move_speed = 4.5
	else:
		move_speed = 5.5
	move_speed += upgrade_speed_bonus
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
	skill_one_timer = maxf(0.0, skill_one_timer - delta)
	skill_two_timer = maxf(0.0, skill_two_timer - delta)
	skill_three_timer = maxf(0.0, skill_three_timer - delta)
	heal_timer = maxf(0.0, heal_timer - delta)
	revive_timer = maxf(0.0, revive_timer - delta)
	shield_timer = maxf(0.0, shield_timer - delta)
	haste_timer = maxf(0.0, haste_timer - delta)
	support_pulse_timer = maxf(0.0, support_pulse_timer - delta)
	skill_flash_timer = maxf(0.0, skill_flash_timer - delta)

	var enemies := get_tree().get_nodes_in_group("enemies")
	var target: Node3D = _nearest_enemy(enemies)
	var nearest := 999.0
	if is_instance_valid(target):
		nearest = global_position.distance_to(target.global_position)

	# Passive role effects.
	if ally_type == 1:
		_medic_support(delta)
	elif ally_type == 2:
		# Guardian naturally attracts enemy targeting and is harder to stagger.
		if shield_timer > 0.0:
			damage_cooldown = maxf(damage_cooldown, 0.0)
	elif ally_type == 3:
		# Ranger keeps a safer firing lane rather than standing inside the melee.
		pass

	# Skill one: each role has a distinct, automatically triggered combat move.
	if skill_one_timer <= 0.0 and is_instance_valid(target) and nearest < 8.5:
		match ally_type:
			0:
				_blade_whirl(enemies)
				skill_one_timer = 8.0 * skill_cooldown_multiplier
			1:
				_medic_burst()
				skill_one_timer = 10.0 * skill_cooldown_multiplier
			2:
				_guardian_bash(enemies)
				skill_one_timer = 9.0 * skill_cooldown_multiplier
			3:
				_ranger_volley(target)
				skill_one_timer = 7.5 * skill_cooldown_multiplier

	# Skill two: stronger signature move on a longer cooldown.
	if skill_two_timer <= 0.0:
		match ally_type:
			0:
				if is_instance_valid(target) and nearest < 10.0:
					_blade_lunge(target)
					skill_two_timer = 17.0 * skill_cooldown_multiplier
			1:
				_medic_revival()
				skill_two_timer = 22.0 * skill_cooldown_multiplier
			2:
				if is_instance_valid(target) and nearest < 9.0:
					_guardian_aegis(enemies)
					skill_two_timer = 20.0 * skill_cooldown_multiplier
			3:
				if is_instance_valid(target) and nearest < 13.0:
					_ranger_marked_shot(target)
					skill_two_timer = 16.0 * skill_cooldown_multiplier

	# Skill three: a second distinct signature move for every companion.
	# These are automatic combat decisions; no cooldown text or extra HUD is shown.
	if skill_three_timer <= 0.0:
		match ally_type:
			0:
				if is_instance_valid(target) and nearest < 12.0:
					_blade_rush(enemies, target)
					skill_three_timer = 24.0 * skill_cooldown_multiplier
			1:
				_medic_surge()
				skill_three_timer = 28.0 * skill_cooldown_multiplier
			2:
				if is_instance_valid(target) and nearest < 8.0:
					_guardian_fortress(enemies)
					skill_three_timer = 26.0 * skill_cooldown_multiplier
			3:
				if is_instance_valid(target) and nearest < 16.0:
					_ranger_piercing_line(enemies, target)
					skill_three_timer = 22.0 * skill_cooldown_multiplier

	# Basic attacks and formation movement.
	var desired := _formation_position()
	if is_instance_valid(target) and nearest < max_follow_distance:
		match ally_type:
			0:
				if nearest > 1.8:
					desired = target.global_position + Vector3(0.0, 0.0, 1.1)
				else:
					desired = global_position
			1:
				# Medic stays near the player and allies, not in the enemy's face.
				desired = _formation_position()
			2:
				if nearest > 1.9:
					desired = target.global_position + Vector3(0.0, 0.0, 1.2)
				else:
					desired = global_position
			3:
				if nearest < 4.0:
					desired = target.global_position + Vector3(0.0, 0.0, 5.2)
				elif nearest > 7.0:
					desired = target.global_position + Vector3(0.0, 0.0, 6.0)
				else:
					desired = global_position
		var attack_range := 1.9 if ally_type != 3 else 7.2
		if nearest <= attack_range and attack_timer <= 0.0 and target.has_method("take_damage"):
			if ally_type == 3:
				_fire_ranger_arrow(target, ally_damage())
			else:
				target.take_damage(ally_damage(), (target.global_position - global_position).normalized() * 0.25)
				_play_ally_sound("punch", -2.0, randf_range(0.94, 1.06))
				_spawn_hit_spark(target.global_position + Vector3.UP * 0.9, ACCENTS[ally_type])
			attack_timer = [1.05, 1.55, 1.25, 1.3][ally_type]
			_play_attack_pose()

	var offset := desired - global_position
	offset.y = 0.0
	if offset.length() > 0.85:
		var direction := offset.normalized()
		var speed := move_speed * (1.28 if haste_timer > 0.0 else 1.0)
		velocity.x = direction.x * speed
		velocity.z = direction.z * speed
		facing_target = direction
	else:
		velocity.x = move_toward(velocity.x, 0.0, move_speed * delta * 7.0)
		velocity.z = move_toward(velocity.z, 0.0, move_speed * delta * 7.0)
	if visual:
		visual.rotation.y = atan2(-facing_target.x, -facing_target.z)
		visual.scale = visual.scale.lerp(Vector3.ONE, delta * 7.0)
	if health_fill:
		health_fill.scale.x = maxf(0.015, health / max_health)
		health_fill.position.x = -0.48 * (1.0 - health / max_health)
	if body_mesh:
		var body_scale := Vector3(1.1, 0.9, 1.1) if hit_flash_timer > 0.0 else Vector3.ONE
		body_mesh.scale = body_mesh.scale.lerp(body_scale, delta * 14.0)
	if not is_on_floor():
		velocity.y -= 24.0 * delta
	move_and_slide()

func _nearest_enemy(enemies: Array) -> Node3D:
	var best: Node3D = null
	var best_distance := INF
	for candidate in enemies:
		if not is_instance_valid(candidate) or not candidate is Node3D:
			continue
		var hp: Variant = candidate.get("health")
		if hp == null or float(hp) <= 0.0:
			continue
		var distance := global_position.distance_to(candidate.global_position)
		if distance < best_distance:
			best_distance = distance
			best = candidate
	return best

func _formation_position() -> Vector3:
	var side := -1.0 if ally_type % 2 == 0 else 1.0
	var row := 1.25 + float(ally_type / 2) * 1.35
	return leader.global_position + Vector3(side * (1.5 + float(ally_type % 2) * 0.55), 0.0, row)

func _medic_support(delta: float) -> void:
	if heal_timer > 0.0:
		return
	var healed := false
	var units := get_tree().get_nodes_in_group("player") + get_tree().get_nodes_in_group("allies")
	for unit in units:
		if not is_instance_valid(unit) or not unit is Node3D or unit == self:
			continue
		if unit.get("health") == null or unit.get("max_health") == null:
			continue
		if unit.get("downed") != null and bool(unit.get("downed")):
			continue
		if global_position.distance_to(unit.global_position) > 8.0:
			continue
		var hp := float(unit.get("health"))
		var max_hp := float(unit.get("max_health"))
		if hp < max_hp:
			unit.set("health", minf(max_hp, hp + 1.6 * delta))
			if unit.has_signal("health_changed"):
				unit.emit_signal("health_changed", float(unit.get("health")), max_hp)
			healed = true
	if healed:
		heal_timer = 0.25


func _blade_whirl(enemies: Array) -> void:
	_play_ally_sound("metal_heavy", 0.0, 0.98)
	_spawn_ring(global_position + Vector3.UP * 0.12, ACCENTS[0], 2.8, 0.42)
	for enemy in enemies:
		if _valid_enemy(enemy) and global_position.distance_to(enemy.global_position) < 3.0:
			enemy.take_damage(27.0, (enemy.global_position - global_position).normalized() * 1.8)
	_play_attack_pose(true)

func _blade_lunge(target: Node3D) -> void:
	_play_ally_sound("dash", -1.0, 1.04)
	_play_ally_sound("metal_heavy", -2.0, 1.08)
	var direction := (target.global_position - global_position).normalized()
	global_position += direction * minf(2.6, global_position.distance_to(target.global_position) - 1.0)
	target.take_damage(48.0, direction * 3.0)
	_spawn_slash(target.global_position + Vector3.UP, ACCENTS[0], 1.7)
	_play_attack_pose(true)

func _medic_burst() -> void:
	_play_ally_sound("force_field_alt", 0.0, 1.02)
	_spawn_ring(global_position, ACCENTS[1], 5.2, 0.7)
	var units := get_tree().get_nodes_in_group("player") + get_tree().get_nodes_in_group("allies")
	for unit in units:
		if not is_instance_valid(unit) or not unit is Node3D or unit == self:
			continue
		if global_position.distance_to(unit.global_position) > 7.5:
			continue
		if unit.get("health") == null or unit.get("max_health") == null:
			continue
		if unit.get("downed") != null and bool(unit.get("downed")):
			continue
		var maximum := float(unit.get("max_health"))
		unit.set("health", minf(maximum, float(unit.get("health")) + 18.0))
		if unit.has_signal("health_changed"):
			unit.emit_signal("health_changed", float(unit.get("health")), maximum)

func _medic_revival() -> void:
	# The revive sound is played only when a teammate is actually restored.
	var units := get_tree().get_nodes_in_group("allies")
	for unit in units:
		if not is_instance_valid(unit) or unit == self or not unit is Node3D:
			continue
		if unit.get("downed") == null or not bool(unit.get("downed")):
			continue
		if global_position.distance_to(unit.global_position) <= 5.0:
			unit.set("downed", false)
			unit.set("health", maxf(30.0, float(unit.get("max_health")) * 0.35))
			unit.set("damage_cooldown", 2.0)
			var unit_visual: Variant = unit.get("visual")
			if unit_visual is Node3D:
				unit_visual.rotation.z = 0.0
				unit_visual.position.y = 0.0
			_spawn_ring(unit.global_position, ACCENTS[1], 2.5, 0.65)
			_play_ally_sound("force_field", 1.0, 0.92)
			if unit.get("health_fill") is MeshInstance3D:
				var bar: MeshInstance3D = unit.get("health_fill")
				bar.scale.x = maxf(0.015, float(unit.get("health")) / float(unit.get("max_health")))
			return
	# If nobody is down, the medic gives the squad a temporary regeneration surge.
	for unit in get_tree().get_nodes_in_group("player") + units:
		if is_instance_valid(unit) and unit is Node3D and unit != self and global_position.distance_to(unit.global_position) < 7.0:
			if unit.get("health") != null and unit.get("max_health") != null:
				var maximum := float(unit.get("max_health"))
				unit.set("health", minf(maximum, float(unit.get("health")) + 12.0))
				if unit.has_signal("health_changed"):
					unit.emit_signal("health_changed", float(unit.get("health")), maximum)
	_spawn_ring(global_position, ACCENTS[1], 4.5, 0.8)

func _guardian_bash(enemies: Array) -> void:
	_play_ally_sound("plate_heavy", 0.0, 0.96)
	_spawn_ring(global_position, ACCENTS[2], 3.4, 0.5)
	for enemy in enemies:
		if _valid_enemy(enemy) and global_position.distance_to(enemy.global_position) < 3.5:
			enemy.take_damage(22.0, (enemy.global_position - global_position).normalized() * 3.2)

func _guardian_aegis(enemies: Array) -> void:
	_play_ally_sound("force_field", 0.0, 0.98)
	shield_timer = 5.0
	_spawn_ring(global_position, ACCENTS[2], 5.8, 0.8)
	var units := get_tree().get_nodes_in_group("player") + get_tree().get_nodes_in_group("allies")
	for unit in units:
		if is_instance_valid(unit) and unit is Node3D and global_position.distance_to(unit.global_position) < 6.0:
			if unit.has_method("grant_ally_shield"):
				unit.call("grant_ally_shield", 4.0)
	for enemy in enemies:
		if _valid_enemy(enemy) and global_position.distance_to(enemy.global_position) < 3.0:
			enemy.take_damage(16.0, (enemy.global_position - global_position).normalized() * 2.0)

func _ranger_volley(target: Node3D) -> void:
	_play_ally_sound("projectile", -2.0, 1.08)
	if not is_instance_valid(target):
		return
	for shot in range(3):
		var damage := 12.0
		_fire_ranger_arrow(target, damage, float(shot) * 0.09)
	_spawn_slash(global_position + Vector3.UP * 1.2, ACCENTS[3], 1.2)

func _ranger_marked_shot(target: Node3D) -> void:
	_play_ally_sound("laser_large_alt", 0.0, 0.94)
	if not is_instance_valid(target):
		return
	_fire_ranger_arrow(target, 58.0)
	_spawn_hit_spark(target.global_position + Vector3.UP, ACCENTS[3])

func _blade_rush(enemies: Array, target: Node3D) -> void:
	_play_ally_sound("dash", 1.0, 1.08)
	_play_ally_sound("metal_heavy", -1.0, 1.02)
	if not is_instance_valid(target):
		return
	var start := global_position
	var direction := target.global_position - start
	direction.y = 0.0
	if direction.length() < 0.1:
		return
	direction = direction.normalized()
	var destination := target.global_position - direction * 1.15
	destination.y = global_position.y
	# The sword ally visibly tears through the battlefield, striking enemies
	# along the dash lane instead of teleporting to a single target.
	var steps := 7
	for step in range(1, steps + 1):
		var point: Vector3 = start.lerp(destination, float(step) / float(steps))
		_spawn_slash(point + Vector3.UP * 1.0, ACCENTS[0], 1.35)
		for enemy in enemies:
			if _valid_enemy(enemy):
				var to_enemy: Vector3 = enemy.global_position - point
				to_enemy.y = 0.0
				if to_enemy.length() < 1.05:
					enemy.take_damage(13.0, direction * 1.15)
	var dash_tween := create_tween()
	dash_tween.tween_property(self, "global_position", destination, 0.28).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	facing_target = direction
	_play_attack_pose(true)

func _medic_surge() -> void:
	_play_ally_sound("force_field_alt", 1.0, 0.92)
	# A squad-wide burst of recovery plus a short movement boost.
	_spawn_ring(global_position, ACCENTS[1], 6.2, 0.9)
	var units := get_tree().get_nodes_in_group("player") + get_tree().get_nodes_in_group("allies")
	for unit in units:
		if not is_instance_valid(unit) or not unit is Node3D or unit == self:
			continue
		if unit.get("health") == null or unit.get("max_health") == null:
			continue
		if unit.get("downed") != null and bool(unit.get("downed")):
			continue
		if global_position.distance_to(unit.global_position) > 9.0:
			continue
		var maximum := float(unit.get("max_health"))
		unit.set("health", minf(maximum, float(unit.get("health")) + 26.0))
		if unit.has_signal("health_changed"):
			unit.emit_signal("health_changed", float(unit.get("health")), maximum)
		if unit.get("haste_timer") != null:
			unit.set("haste_timer", maxf(float(unit.get("haste_timer")), 4.0))

func _guardian_fortress(enemies: Array) -> void:
	_play_ally_sound("low_explosion", 0.0, 0.94)
	_play_ally_sound("force_field", -2.0, 1.02)
	# Briefly becomes an immovable frontline anchor and knocks enemies away.
	shield_timer = maxf(shield_timer, 7.0)
	_spawn_ring(global_position, ACCENTS[2], 6.8, 1.0)
	for enemy in enemies:
		if _valid_enemy(enemy) and global_position.distance_to(enemy.global_position) < 5.2:
			var push: Vector3 = (enemy.global_position - global_position).normalized()
			enemy.take_damage(30.0, push * 5.0)
	_play_attack_pose(true)

func _ranger_piercing_line(enemies: Array, target: Node3D) -> void:
	_play_ally_sound("laser_large", 0.0, 1.04)
	if not is_instance_valid(target):
		return
	var origin := global_position + Vector3.UP * 1.15
	var direction := target.global_position - global_position
	direction.y = 0.0
	if direction.length() < 0.1:
		return
	direction = direction.normalized()
	_spawn_slash(origin + direction * 3.0, ACCENTS[3], 3.2)
	for enemy in enemies:
		if not _valid_enemy(enemy):
			continue
		var relative: Vector3 = enemy.global_position - global_position
		relative.y = 0.0
		var along: float = relative.dot(direction)
		var sideways: float = (relative - direction * along).length()
		if along > 0.0 and along < 15.0 and sideways < 1.25:
			_fire_ranger_arrow(enemy, 34.0)

func _valid_enemy(enemy: Variant) -> bool:
	return is_instance_valid(enemy) and enemy is Node3D and enemy.get("health") != null and float(enemy.get("health")) > 0.0 and enemy.has_method("take_damage")

func take_damage(amount: float, knockback: Vector3 = Vector3.ZERO) -> void:
	if downed or health <= 0.0 or damage_cooldown > 0.0:
		return
	damage_cooldown = 0.28
	var reduction := 0.55 if ally_type == 2 else 1.0
	if ally_type == 2 and shield_timer > 0.0:
		reduction *= 0.45
	health = maxf(0.0, health - amount * reduction)
	hit_flash_timer = 0.18
	velocity += knockback * (0.7 if ally_type == 2 else 2.0)
	if health_fill:
		health_fill.scale.x = maxf(0.015, health / max_health)
		health_fill.position.x = -0.48 * (1.0 - health / max_health)
	if health <= 0.0:
		downed = true
		velocity = Vector3.ZERO
		if visual:
			visual.rotation.z = deg_to_rad(78.0)
			visual.position.y = -0.35

func _play_ally_sound(key: String, volume_db: float = 0.0, pitch: float = 1.0) -> void:
	var manager := get_tree().get_first_node_in_group("sound_manager")
	if manager and manager.has_method("play_sfx"):
		manager.play_sfx(key, volume_db, pitch)

func ally_damage() -> float:
	return [19.0, 8.0, 17.0, 16.0][ally_type] + upgrade_attack_bonus

func _play_attack_pose(powerful: bool = false) -> void:
	if visual:
		visual.scale = Vector3(1.25, 0.82, 1.25) if powerful else Vector3(1.13, 0.92, 1.13)
		skill_flash_timer = 0.22

func _spawn_ring(at: Vector3, tint: Color, radius: float, duration: float) -> void:
	var ring := MeshInstance3D.new()
	var mesh := TorusMesh.new()
	mesh.inner_radius = radius * 0.82
	mesh.outer_radius = radius
	ring.mesh = mesh
	var material := StandardMaterial3D.new()
	material.albedo_color = tint
	material.emission_enabled = true
	material.emission = tint
	material.emission_energy_multiplier = 1.8
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	ring.material_override = material
	ring.position = at
	ring.rotation.x = deg_to_rad(90.0)
	get_tree().current_scene.add_child(ring)
	var tween := create_tween()
	tween.set_parallel(true)
	tween.tween_property(ring, "scale", Vector3(1.35, 1.35, 1.35), duration)
	tween.tween_property(ring, "transparency", 1.0, duration)
	tween.chain().tween_callback(func():
		if is_instance_valid(ring):
			ring.queue_free()
	)

func _spawn_slash(at: Vector3, tint: Color, size: float) -> void:
	var slash := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = Vector3(size, 0.075, 0.12)
	slash.mesh = mesh
	var material := StandardMaterial3D.new()
	material.albedo_color = tint
	material.emission_enabled = true
	material.emission = tint
	material.emission_energy_multiplier = 2.2
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	slash.material_override = material
	slash.global_position = at
	slash.rotation.y = randf_range(-0.65, 0.65)
	get_tree().current_scene.add_child(slash)
	var tween := create_tween()
	tween.set_parallel(true)
	tween.tween_property(slash, "scale", Vector3(1.25, 1.0, 1.0), 0.22)
	tween.tween_property(slash, "transparency", 1.0, 0.22)
	tween.chain().tween_callback(func():
		if is_instance_valid(slash):
			slash.queue_free()
	)

func _spawn_hit_spark(at: Vector3, tint: Color) -> void:
	var spark := MeshInstance3D.new()
	var mesh := SphereMesh.new()
	mesh.radius = 0.14
	mesh.height = 0.28
	spark.mesh = mesh
	var material := StandardMaterial3D.new()
	material.albedo_color = tint
	material.emission_enabled = true
	material.emission = tint
	material.emission_energy_multiplier = 2.4
	spark.material_override = material
	spark.global_position = at
	get_tree().current_scene.add_child(spark)
	var tween := create_tween()
	tween.tween_property(spark, "scale", Vector3(2.5, 2.5, 2.5), 0.18)
	tween.parallel().tween_property(spark, "transparency", 1.0, 0.18)
	tween.tween_callback(func():
		if is_instance_valid(spark):
			spark.queue_free()
	)

func _fire_ranger_arrow(target: Node3D, damage: float = 16.0, delay: float = 0.0) -> void:
	if not is_instance_valid(target):
		return
	var arrow := MeshInstance3D.new()
	var arrow_mesh := BoxMesh.new()
	arrow_mesh.size = Vector3(0.075, 0.075, 0.72)
	arrow.mesh = arrow_mesh
	var arrow_material := StandardMaterial3D.new()
	arrow_material.albedo_color = ACCENTS[3]
	arrow_material.emission_enabled = true
	arrow_material.emission = ACCENTS[3]
	arrow_material.emission_energy_multiplier = 2.0
	arrow_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	arrow.material_override = arrow_material
	arrow.global_position = global_position + Vector3(0.42, 1.28, -0.12)
	var destination := target.global_position + Vector3.UP * 0.9
	arrow.look_at(destination, Vector3.UP)
	get_tree().current_scene.add_child(arrow)
	var tween := create_tween()
	if delay > 0.0:
		tween.tween_interval(delay)
	tween.tween_property(arrow, "global_position", destination, 0.28)
	tween.tween_callback(func():
		if is_instance_valid(target) and target.has_method("take_damage") and target.global_position.distance_to(destination) < 2.1:
			target.take_damage(damage, (destination - global_position).normalized() * 0.8)
		if is_instance_valid(arrow):
			arrow.queue_free()
	)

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

func _build_visual() -> void:
	visual = Node3D.new()
	add_child(visual)
	var accent: Color = ACCENTS[ally_type]
	var dark: Color = DARKS[ally_type]
	var armor := StandardMaterial3D.new()
	armor.albedo_color = accent
	armor.emission_enabled = true
	armor.emission = accent * 0.16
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
	match ally_type:
		0:
			var blade := MeshInstance3D.new()
			var blade_mesh := BoxMesh.new()
			blade_mesh.size = Vector3(0.09, 0.9, 0.13)
			blade.mesh = blade_mesh
			blade.material_override = armor
			blade.position = Vector3(0.52, 0.95, -0.12)
			blade.rotation.z = deg_to_rad(-20.0)
			visual.add_child(blade)
		1:
			var halo := MeshInstance3D.new()
			var halo_mesh := TorusMesh.new()
			halo_mesh.inner_radius = 0.28
			halo_mesh.outer_radius = 0.36
			halo.mesh = halo_mesh
			halo.material_override = armor
			halo.position.y = 2.12
			visual.add_child(halo)
			var staff := MeshInstance3D.new()
			var staff_mesh := CylinderMesh.new()
			staff_mesh.top_radius = 0.045
			staff_mesh.bottom_radius = 0.045
			staff_mesh.height = 1.15
			staff.mesh = staff_mesh
			staff.material_override = armor
			staff.position = Vector3(0.48, 0.9, -0.05)
			visual.add_child(staff)
		2:
			var shield := MeshInstance3D.new()
			var shield_mesh := BoxMesh.new()
			shield_mesh.size = Vector3(0.72, 0.95, 0.2)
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
		3:
			var bow := MeshInstance3D.new()
			var bow_mesh := TorusMesh.new()
			bow_mesh.inner_radius = 0.22
			bow_mesh.outer_radius = 0.29
			bow.mesh = bow_mesh
			bow.material_override = armor
			bow.position = Vector3(0.48, 1.15, -0.08)
			visual.add_child(bow)
	_refresh_upgrade_visuals()

func set_upgrade_rank(rank: int) -> void:
	upgrade_rank = clampi(rank, 0, 20)
	if is_instance_valid(visual):
		_refresh_upgrade_visuals()

func _refresh_upgrade_visuals() -> void:
	if not is_instance_valid(visual):
		return
	var accent: Color = ACCENTS[ally_type]
	var glow := StandardMaterial3D.new()
	glow.albedo_color = accent
	glow.emission_enabled = true
	glow.emission = accent
	glow.emission_energy_multiplier = 1.25
	glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	if not is_instance_valid(upgrade_aura):
		upgrade_aura = MeshInstance3D.new()
		upgrade_aura.name = "CompanionUpgradeAura"
		var ring := TorusMesh.new()
		ring.inner_radius = 0.48
		ring.outer_radius = 0.58
		upgrade_aura.mesh = ring
		upgrade_aura.position.y = 0.08
		visual.add_child(upgrade_aura)
	upgrade_aura.material_override = glow
	upgrade_aura.visible = upgrade_rank >= 2
	upgrade_aura.scale = Vector3.ONE * (1.0 + float(upgrade_rank) * 0.012)
	if not is_instance_valid(upgrade_crown):
		upgrade_crown = MeshInstance3D.new()
		upgrade_crown.name = "CompanionAscensionHalo"
		var halo := TorusMesh.new()
		halo.inner_radius = 0.22
		halo.outer_radius = 0.29
		upgrade_crown.mesh = halo
		upgrade_crown.position.y = 2.12
		visual.add_child(upgrade_crown)
	upgrade_crown.material_override = glow
	upgrade_crown.visible = upgrade_rank >= 8
