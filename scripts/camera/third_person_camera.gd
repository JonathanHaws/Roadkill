extends Camera3D
@export var DISABLED: bool = false
@export var Root: Node3D
@export var Body: Node3D
@export var Visual: Node3D
@export var SpringArm: SpringArm3D
@export var MOUSE_SENSITIVITY: float = 0.003
@export var CONTROLLER_SENSITIVITY: float = 0.07
@export var SENSITIVITY_MULTIPLIER: float = 1.0
@export var SNAP_TIME: float = 0.0 # How quickly the camera moves to the spring arm hit position

@export_subgroup("Fov")
@export var FOV_LERP_SPEED: float = 0.08
@export var FOV_DEFAULT: float = 65.0
@export var FOV_RUNNING: float = 74.0
@export var target_fov: float = 65.0
@export_subgroup("Control")
@export var CONTROL_MULTIPLIER: float = 0
@export var REGAIN_CONTROL_SECONDS: float = 0.75 ## When camera becomes current such as after a cutscene or something else. How quickly does the player gain the ability to move it
@export_subgroup("Limitations")
@export_range(-90.0, 90.0, 1.0, "Degrees") var pitch_min_deg: float = -80.0
@export_range(-90.0, 90.0, 1.0, "Degrees") var pitch_max_deg: float = 80.0
var mouse_delta = Vector2.ZERO
var free_cam_mouse_delta: Vector2 = Vector2.ZERO
var initial_spring_arm_transform: Transform3D

@export_subgroup("Free Cam")
@export var FREE_CAM: bool = false
@export var FREE_CAM_SPEED: float = 8.0
@export var FREE_CAM_SPRINT_MULTIPLIER: float = 3.0
@export var FREE_CAM_SMOOTHING: float = 5.0
var free_cam_target_position: Vector3
var free_cam_target_rotation: Vector2
var free_cam_smooth_position: Vector3
var free_cam_smooth_rotation: Vector2
var free_cam_last_time: int = Time.get_ticks_usec()
var free_cam_was_enabled: bool = false
func _process_free_cam() -> void: 
	if not free_cam_was_enabled: 
		free_cam_target_position = global_position 
		free_cam_target_rotation = Vector2(global_rotation.x, global_rotation.y) 
		free_cam_smooth_position = global_position 
		free_cam_smooth_rotation = Vector2(global_rotation.x, global_rotation.y) 
		free_cam_last_time = Time.get_ticks_usec() 
		free_cam_was_enabled = true 
		return 
 
	var current_time := Time.get_ticks_usec() 
	var delta := float(current_time - free_cam_last_time) / 1000000.0 
	free_cam_last_time = current_time 
	delta = minf(delta, 0.1) 
 
	if not Config.DEV_CONSOLE_OPEN: 
		var speed: float = FREE_CAM_SPEED 
		if Input.is_key_pressed(KEY_SHIFT): speed *= FREE_CAM_SPRINT_MULTIPLIER 
		var direction := Vector3.ZERO 
		var free_cam_basis: Basis = Basis.from_euler(Vector3(free_cam_target_rotation.x, free_cam_target_rotation.y, 0.0)) 
		if Input.is_key_pressed(KEY_W): direction -= free_cam_basis.z 
		if Input.is_key_pressed(KEY_S): direction += free_cam_basis.z 
		if Input.is_key_pressed(KEY_D): direction += free_cam_basis.x 
		if Input.is_key_pressed(KEY_A): direction -= free_cam_basis.x 
		if Input.is_key_pressed(KEY_SPACE): direction.y += 1.0 
		if Input.is_key_pressed(KEY_CTRL): direction.y -= 1.0 
		if direction.length_squared() > 0.0: direction = direction.normalized() 
		free_cam_target_position += direction * speed * delta 
		free_cam_target_rotation.x = clamp(free_cam_target_rotation.x - free_cam_mouse_delta.y * MOUSE_SENSITIVITY, deg_to_rad(-89.0), deg_to_rad(89.0)) 
		free_cam_target_rotation.y -= free_cam_mouse_delta.x * MOUSE_SENSITIVITY 
 
	free_cam_mouse_delta = Vector2.ZERO 
 
	if FREE_CAM_SMOOTHING <= 0.0: 
		free_cam_smooth_position = free_cam_target_position 
		free_cam_smooth_rotation = free_cam_target_rotation 
	else: 
		var smoothing := 1.0 - exp(-FREE_CAM_SMOOTHING * delta) 
		free_cam_smooth_position = free_cam_smooth_position.lerp(free_cam_target_position, smoothing) 
		free_cam_smooth_rotation.x = lerp_angle(free_cam_smooth_rotation.x, free_cam_target_rotation.x, smoothing) 
		free_cam_smooth_rotation.y = lerp_angle(free_cam_smooth_rotation.y, free_cam_target_rotation.y, smoothing) 
 
	global_position = free_cam_smooth_position 
	global_rotation = Vector3(free_cam_smooth_rotation.x, free_cam_smooth_rotation.y, 0.0)

func _input(event: InputEvent) -> void:
	
	#if event is InputEventKey and event.pressed and event.keycode == KEY_T:
		#get_tree().physics_interpolation = !get_tree().physics_interpolation
		#print("Physics interpolation: ", get_tree().physics_interpolation)
		
	#if event is InputEventKey and event.pressed and event.keycode == KEY_R:
		#Input.use_accumulated_input = !Input.use_accumulated_input
		#print("Mouse accumulation: ", Input.use_accumulated_input)	
		
	if event is InputEventMouseMotion:
		mouse_delta += event.screen_relative * Engine.time_scale
		if FREE_CAM: free_cam_mouse_delta += event.screen_relative	

func add_mouse_delta(delta: Vector2) -> void: ## used in lock on script 
	mouse_delta += delta

func get_look_delta() -> Vector2:
	if Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		mouse_delta = Vector2.ZERO
		return Vector2.ZERO
	
	var mouse_sens: float = MOUSE_SENSITIVITY * SENSITIVITY_MULTIPLIER
	var controller_sens: float = CONTROLLER_SENSITIVITY * SENSITIVITY_MULTIPLIER
	mouse_delta.x *= mouse_sens
	mouse_delta.y *= mouse_sens
	var look_left_right: float = Input.get_axis("look_left", "look_right") if InputMap.has_action("look_left") and InputMap.has_action("look_right") else 0.0
	var look_up_down: float = Input.get_axis("look_down", "look_up") if InputMap.has_action("look_down") and InputMap.has_action("look_up") else 0.0
	mouse_delta.x += look_left_right * controller_sens
	mouse_delta.y -= look_up_down * controller_sens
	if DISABLED: mouse_delta = Vector2.ZERO
	return mouse_delta	

func restore_initial_transform() -> void:
	global_basis = Visual.global_basis
	SpringArm.global_basis = Visual.global_basis
	
	if Root: Root.reset_physics_interpolation()
	if Body: Body.reset_physics_interpolation()
	SpringArm.reset_physics_interpolation()
	reset_physics_interpolation()
	
	#print("Camera position: ", global_position)
	#print("Root position: ", Root.global_position)
	#print("Body position: ", Body.global_position)
	#print("SpringArm position: ", SpringArm.global_position)

func update_control_multiplier(delta: float) -> void:
	if not current: CONTROL_MULTIPLIER = 0.0
	else: CONTROL_MULTIPLIER = move_toward(CONTROL_MULTIPLIER, 1.0, delta / REGAIN_CONTROL_SECONDS)
	mouse_delta *= CONTROL_MULTIPLIER

func rotate_mesh_towards_camera_xz(delta: float, mesh: Node3D, input_vector: Vector2, camera: Camera3D, turn_speed: float = 16) -> void:
	if input_vector.length() == 0: return
	var input_angle = atan2(-input_vector.x, -input_vector.y)
	mesh.global_rotation.y = lerp_angle(mesh.global_rotation.y, camera.global_rotation.y + input_angle, turn_speed * delta)

func lerp_fov(delta: float, target_fov_value: float, fov_lerp_speed: float) -> void:
	if fov_lerp_speed <= 0.0: fov = target_fov_value
	else: fov = lerp(fov, target_fov_value, 1.0 - pow(1.0 - fov_lerp_speed, delta * 60.0))

#func reset_camera_physics_interpolation()  -> void: ## Used for when loading a position and wanting instant snap
	#Root.global_position = Body.global_position
	#Body.position = Vector3.ZERO
	#Root.reset_physics_interpolation()
	#Body.reset_physics_interpolation()
	#SpringArm.reset_physics_interpolation()

func lerp_camera_transform_towards(delta: float, snap_speed: float, target: Transform3D) -> void:
	if snap_speed <= 0.0:
		global_transform = target
		return

	var weight := 1.0 - exp(-delta / snap_speed)
	global_position = target.origin
	global_basis = global_basis.slerp(target.basis, weight)

func get_spring_arm_raycast_hit_transform(_interpolated: bool = true) -> Transform3D:
	
	var target: Transform3D = SpringArm.get_global_transform_interpolated()
	var body_transform := Body.get_global_transform_interpolated()
	target.origin = body_transform.origin + initial_spring_arm_transform.origin
	
	var origin: Vector3 = target.origin
	var ray_target: Vector3 = origin + target.basis.z * SpringArm.spring_length
	var query: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(origin, ray_target)
	query.exclude = []
	if is_instance_valid(Root): query.exclude.append(Root)
	if is_instance_valid(Body): query.exclude.append(Body)
	var hit: Dictionary = get_world_3d().direct_space_state.intersect_ray(query)
	if not hit.is_empty(): ray_target = hit.position - target.basis.z * 0.2
	target.origin = ray_target
	return target
	
func _ready() -> void:
	initial_spring_arm_transform = SpringArm.transform
	fov = target_fov
	top_level = true
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	lerp_camera_transform_towards(0, 0, get_spring_arm_raycast_hit_transform(false))
	if Config: MOUSE_SENSITIVITY = Config.load_setting("controls", "mouse_sensitivity", MOUSE_SENSITIVITY)
	if Config: CONTROLLER_SENSITIVITY = Config.load_setting("controls", "controller_sensitivity", CONTROLLER_SENSITIVITY)

func _process(_delta: float) -> void:

	if FREE_CAM:
		_process_free_cam()
		return
	else: free_cam_was_enabled = false
		
	update_control_multiplier(_delta)
	var look_delta = get_look_delta() * CONTROL_MULTIPLIER
	
	SpringArm.global_position = Body.global_position
	
	if look_delta.length() > 0.0:
		var camera_rotation: Vector3 = SpringArm.basis.get_euler()
		camera_rotation.x -= look_delta.y
		camera_rotation.y -= look_delta.x
		camera_rotation.x = clamp(camera_rotation.x, deg_to_rad(pitch_min_deg), deg_to_rad(pitch_max_deg))
		SpringArm.basis = Basis.from_euler(camera_rotation)
		mouse_delta = Vector2.ZERO
	
	lerp_fov(_delta, target_fov, FOV_LERP_SPEED)
	lerp_camera_transform_towards(_delta, SNAP_TIME, get_spring_arm_raycast_hit_transform())		
	#print("POS:", global_position, "ROT:", global_rotation_degrees)
