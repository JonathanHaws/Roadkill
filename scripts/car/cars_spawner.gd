extends Node3D
@export var car_spawners: Array[Node]
@export var spawn_interval: float = 1.0

func _ready() -> void:
	while true:
		if not car_spawners.is_empty():
			car_spawners.pick_random().spawn()
		await get_tree().create_timer(spawn_interval).timeout
