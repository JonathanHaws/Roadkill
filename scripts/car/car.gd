extends Node3D
@export var speed: float = 15.0
@export var max_distance: float = 100.0

var start_position: Vector3

func _ready() -> void:
	start_position = global_position

func _process(delta: float) -> void:
	position -= transform.basis.z * speed * delta
	if global_position.distance_to(start_position) >= max_distance:
		
		var score = get_tree().get_first_node_in_group("score")
		if score: score.score += 1
		
		queue_free()
