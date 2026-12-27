extends RigidBody3D
@export var mesh: Node3D
@export var move_speed: float = 3.0
@export var sprint_speed: float = 8.0
@export var acceleration: float = 40.0
@export var friction: float = 5.0
@export var jump_velocity: float = 4.5
@export var current_level: String = "hub"
@export var skeleton: Skeleton3D
@export var ragdoll: PhysicalBoneSimulator3D

func _ready() -> void:
	$Area3D.area_entered.connect(_on_area_entered)

func set_ragdoll_active(active: bool) -> void:
	if active:
		ragdoll.active = true
		set_physics_process(false)
		$CollisionShape3D.disabled = true
		ragdoll.physical_bones_start_simulation()

		#for bone in ragdoll.get_children():
			#if bone is PhysicalBone3D:
				#bone.apply_central_impulse(Vector3(
					#randf_range(-3.0, 3.0),
					#randf_range(1.0, 4.0),
					#randf_range(-3.0, 3.0)
				#))
	else:
		ragdoll.active = false
		ragdoll.physical_bones_stop_simulation()
		set_physics_process(true)
		$CollisionShape3D.disabled = false
		$AnimationPlayer.play("idle")

func is_in_uninterruptible_animation() -> bool:
	return $AnimationPlayer.current_animation in [
		"death",
		"stun"
	]

func is_on_floor() -> bool:
	var ray := PhysicsRayQueryParameters3D.create(
		global_position,
		global_position + Vector3.DOWN * 1.2
	)

	ray.exclude = [get_rid()]

	return not get_world_3d().direct_space_state.intersect_ray(ray).is_empty()

func update_animation(input_vector: Vector3) -> void:
	
	if is_in_uninterruptible_animation(): return
	var animation: String = "idle"
	
	if not is_on_floor():
		animation = "jump" if linear_velocity.y > 0.0 else "fall"
	
	elif input_vector != Vector3.ZERO:
		animation = "run" if Input.is_action_pressed("sprint") else "walk"

	if $AnimationPlayer.current_animation != animation:
		$AnimationPlayer.play(animation, 0)


func _on_area_entered(area: Area3D) -> void:
	#print('test ', area.is_in_group("fatal"))
	if area.is_in_group("fatal"):
		#$AnimationPlayer.play("death")
		pass

func teleport_player_to_spawn_group(group: String = "hub") -> void:
	#print(group)

	var spawn = get_tree().get_first_node_in_group(group)	
	if spawn == null: return
	global_transform = spawn.global_transform
	mesh.rotation = Vector3.ZERO
	$Camera3D.restore_initial_transform()
	linear_velocity = Vector3.ZERO
	angular_velocity = Vector3.ZERO
	current_level = group

	#print("teleporting ", name, " to ", spawn.name, " in group ", group)
	
func reload_scene():
	if not get_tree().current_scene: return
	get_tree().call_deferred("reload_current_scene")

func rotate_mesh_towards_direction(direction: Vector3, delta: float) -> void:
	if mesh == null or direction.is_zero_approx(): return
	var original_rotation: Vector3 = mesh.global_rotation
	mesh.look_at(mesh.global_position + direction, Vector3.UP)
	var target_rotation: float = mesh.global_rotation.y
	mesh.global_rotation = original_rotation
	mesh.global_rotation.y = lerp_angle(original_rotation.y, target_rotation, 10.0 * delta)

func _physics_process(delta: float) -> void:
	#print(current_level)

	var camera: Camera3D = get_viewport().get_camera_3d()
	var forward_input: float = Input.get_axis("forward", "back")
	var right_input: float = Input.get_axis("left", "right")
	var direction: Vector3 = Vector3.ZERO
	var current_speed: float = sprint_speed if Input.is_action_pressed("sprint") else move_speed

	if camera != null:
		var forward: Vector3 = -camera.global_basis.z
		var right: Vector3 = camera.global_basis.x
		forward.y = 0.0
		right.y = 0.0
		direction = (forward.normalized() * -forward_input + right.normalized() * right_input).normalized()

	if direction != Vector3.ZERO:
		linear_velocity.x += direction.x * acceleration * delta
		linear_velocity.z += direction.z * acceleration * delta
		rotate_mesh_towards_direction(direction, delta)
	else:
		linear_velocity.x = move_toward(linear_velocity.x, 0.0, friction * delta)
		linear_velocity.z = move_toward(linear_velocity.z, 0.0, friction * delta)

	var horizontal_velocity: Vector2 = Vector2(linear_velocity.x, linear_velocity.z).limit_length(current_speed)
	linear_velocity.x = horizontal_velocity.x
	linear_velocity.z = horizontal_velocity.y


	linear_velocity += get_gravity() * delta

	if Input.is_action_just_pressed("jump"):
		linear_velocity.y = jump_velocity

	update_animation(direction)
