extends Button

func _ready() -> void:
	pressed.connect(_on_pressed)

func _on_pressed() -> void:
	var player_spawner = get_tree().get_first_node_in_group("player_spawner")
	if not player_spawner: return
	var peer_id = multiplayer.get_unique_id()
	for player in player_spawner.get_children():
		if int(str(player.name)) == peer_id:
			player.teleport_player_to_spawn_group()
			return
