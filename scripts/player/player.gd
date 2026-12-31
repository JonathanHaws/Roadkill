extends CharacterBody3D
@export var mesh: Node3D
@export var move_speed: float = 3.0
@export var sprint_speed: float = 8.0
@export var acceleration: float = 40.0
@export var friction: float = 5.0
@export var jump_velocity: float = 4.5
@export var current_level: String = "hub"
@export var hats: Array[Node3D] = []
var falling_time: float = 0.0

func get_hat(direction: int = 0) -> String:
	var index := -1
	for i in range(hats.size()):
		if hats[i].visible:
			index = i
			break

	for i in range(hats.size() + 1):
		index = posmod(index + direction + 1, hats.size() + 1) - 1
		if index == -1 or Save.data.has(hats[index].name):
			if index == -1:
				return "none"
			return str(hats[index].name)
	return "none"
	
func set_hat(hat_name: String) -> void:
	for hat in hats:
		hat.visible = false
		if hat.name == hat_name and Save.data.has(hat.name):
			hat.visible = true

func set_player_transform(new_transform: Transform3D) -> void:
	global_transform = new_transform
	mesh.rotation = Vector3.ZERO
	velocity = Vector3.ZERO
	$Camera3D.restore_initial_transform()

func is_in_uninterruptible_animation() -> bool:
	return $AnimationPlayer.current_animation in [
		"death",
		"fire",
		"stun"
	]

func update_animation(input_vector: Vector3) -> void:
	
	if is_in_uninterruptible_animation(): return
	
	var animation: String = "idle"
	
	if not is_on_floor():
		animation = "jump" if velocity.y > 0.0 else "fall"
	
	elif input_vector != Vector3.ZERO:
		animation = "run" if Input.is_action_pressed("sprint") else "walk"

	if $AnimationPlayer.current_animation != animation:
		$AnimationPlayer.play(animation, 0)

func _on_area_entered(area: Area3D) -> void:
	#print('test ', area.is_in_group("fatal"))
	if area.is_in_group("fatal"):
		$AnimationPlayer.play("death")
		$AnimationPlayer.advance(0.0)

func teleport_player_to_spawn_group(group: String = "hub") -> void:
	#print(group)
	
	if group == "hub":
		for node in get_tree().get_nodes_in_group("level"):
			node.queue_free()
	
	
	var spawn = get_tree().get_first_node_in_group(group)	
	if spawn == null: return
	set_player_transform(spawn.global_transform)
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
	
func _ready() -> void:
	
	#for testing
	Save.data.clear()
	Save.save_game()
	
	Save.data["Sheisty"] = true
	Save.data["Antartica"] = true
	Save.data["Mexico"] = true
	
	#Save.data["England"] = true
	#Save.data["America"] = true
	#Save.data["France"] = true
	#Save.data["Russia"] = true
	#Save.data["Japan"] = true
	Save.save_game()
	
	teleport_player_to_spawn_group()
	set_hat("none")
	$Area3D.area_entered.connect(_on_area_entered)

func activate_camera() -> void:
	if is_multiplayer_authority():
		$Camera3D.make_current()

func _enter_tree():
	set_multiplayer_authority(int(str(name)))
	activate_camera()

func _physics_process(delta: float) -> void:
	
	if is_multiplayer_authority():
		$Camera3D.make_current()
	else:
		$Camera3D.clear_current()
		return

		
	
	#print(current_level)
	if $AnimationPlayer.current_animation in ["fire"]: return
	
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
		velocity.x += direction.x * acceleration * delta
		velocity.z += direction.z * acceleration * delta
		rotate_mesh_towards_direction(direction, delta)
	else:
		velocity.x = lerp(velocity.x, 0.0, friction * delta)
		velocity.z = lerp(velocity.z, 0.0, friction * delta)

	var horizontal_velocity: Vector2 = Vector2(velocity.x, velocity.z).limit_length(current_speed)
	velocity.x = horizontal_velocity.x
	velocity.z = horizontal_velocity.y

	if not is_on_floor():
		velocity += get_gravity() * delta
	
	elif Input.is_action_just_pressed("jump"):
		velocity.y = jump_velocity
		$Audio/Jump.play_random_child()

	move_and_slide()
	
	if not is_on_floor():
		falling_time += delta
	else:
		if falling_time > 0.2:
			$Audio/Land.play_random_child()
		falling_time = 0.0

	
	update_animation(direction)
