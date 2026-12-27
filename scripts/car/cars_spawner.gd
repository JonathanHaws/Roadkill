extends Node3D
@export var car_spawners: Array[Node]
@export var spawn_interval: float = 1.0
@export var active: bool = false
var spawn_timer: float = 0.0

func _process(_delta: float) -> void:
	if active == false: return
	print('test')

	# Spawn challenges
	spawn_timer += _delta
	if spawn_timer >= spawn_interval:
		spawn_timer = 0.0
		if not car_spawners.is_empty():
			car_spawners.pick_random().spawn()

	# deactivate levels if no player inside
	for player in get_tree().get_nodes_in_group("player_body"):
		if player.current_level in get_groups():
			return
	clear_cars()
	active = false
	print('deactivating level. no players left')

func clear_cars() -> void:
	for car in get_tree().get_nodes_in_group("car"):
		car.queue_free()

func activate_level() -> void:
	#print('activating level')
	clear_cars()
	active = true
