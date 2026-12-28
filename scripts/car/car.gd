extends Node3D
@export var speed: float = 15.0
@export var max_distance: float = 300.0
@export var body_mesh: MeshInstance3D
@export var colors: Array[Color] = []

var start_position: Vector3

func _ready() -> void:
	start_position = global_position
	
	if body_mesh and not colors.is_empty():
		var material = body_mesh.get_active_material(0).duplicate()
		material.albedo_color = colors.pick_random()
		body_mesh.set_surface_override_material(0, material)
	

func _process(delta: float) -> void:
	position -= transform.basis.z * speed * delta
	if global_position.distance_to(start_position) >= max_distance:
		queue_free()
