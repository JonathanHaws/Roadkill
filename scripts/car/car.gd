extends Node3D

@export var speed: float = 15.0
@export var max_distance: float = 100.0

var start_position: Vector3
var rigid_bodies: Array[RigidBody3D] = []

func _ready() -> void:
	start_position = global_position

	for child in find_children("*", "RigidBody3D", true, false):
		rigid_bodies.append(child)

func _physics_process(_delta: float) -> void:
	for body in rigid_bodies:
		body.linear_velocity = -global_basis.z * speed

	if global_position.distance_to(start_position) >= max_distance:
		var score = get_tree().get_first_node_in_group("score")
		if score:
			score.score += 1

		queue_free()
