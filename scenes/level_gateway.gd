extends Area3D
@export var GROUP: String = "level_1"

func _ready() -> void:
	body_entered.connect(_on_body_entered)

func _on_body_entered(body: Node3D) -> void:
	if not body.is_in_group("player_body"): return
	body.teleport_player_to_spawn_group(GROUP)

	for level in get_tree().get_nodes_in_group(GROUP):
		if level.has_method("activate_level"):
			level.activate_level()
