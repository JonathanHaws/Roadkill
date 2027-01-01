extends Node3D
@export var CAR_SPAWNERS: Array[Node]
@export var SPAWN_INTERVAL: float = 1.25
@export var LEVEL_COMPLETE_KEY: String = "England"
@export var SPAWN_POINTS_GROUP: String = "level"
var spawn_timer: float = 0.0

func level_complete() -> void:
	Save.data[LEVEL_COMPLETE_KEY] = true
	Save.save_game()

func teleport_players_to_hub() -> void:
	for player in get_tree().get_nodes_in_group("player_body"):
		player.teleport_player_to_spawn_group("hub")

func _ready() -> void:
	
	# should only ever be one level at a time
	for node in get_tree().get_nodes_in_group("level"):
		if node == self or is_ancestor_of(node):
			continue
		node.queue_free()
	

	for player in get_tree().get_nodes_in_group("player_body"):
		player.teleport_player_to_spawn_group(SPAWN_POINTS_GROUP)

func _process(_delta: float) -> void:
	queue_free_if_level_abandoned()

	# Spawn challenges
	if not multiplayer.is_server(): return
	spawn_timer += _delta
	if spawn_timer >= SPAWN_INTERVAL:
		spawn_timer = 0.0
		if not CAR_SPAWNERS.is_empty():
			CAR_SPAWNERS.pick_random().spawn()

func queue_free_if_level_abandoned() -> void:
	if not multiplayer.is_server(): return

	for player in get_tree().get_nodes_in_group("player_body"):
		if player.spawn_point != "hub":
			return
	
	queue_free()
