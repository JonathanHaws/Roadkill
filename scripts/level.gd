extends Node3D
@export var CAR_SPAWNERS: Array[Node]
@export var SPAWN_INTERVAL: float = 1.25
@export var LEVEL_COMPLETE_KEY: String = "england"
var spawn_timer: float = 0.0

func level_complete() -> void:
	Save.data[LEVEL_COMPLETE_KEY] = true
	Save.save_game()

func teleport_players_to_hub() -> void:
	for player in get_tree().get_nodes_in_group("player_body"):
		player.teleport_player_to_spawn_group("hub")

func _process(_delta: float) -> void:
	# Spawn challenges
	spawn_timer += _delta
	if spawn_timer >= SPAWN_INTERVAL:
		spawn_timer = 0.0
		if not CAR_SPAWNERS.is_empty():
			CAR_SPAWNERS.pick_random().spawn()

func clear_cars() -> void:
	for car in get_tree().get_nodes_in_group("car"):
		car.queue_free()
