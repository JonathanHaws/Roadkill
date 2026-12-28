extends Area3D
@export var GROUP: String = "level_1"
@export var ANIMATION: String = "activate"
@export_multiline var LABEL_TEXT: String = "Level 1\nEngland"
@onready var animation_player: AnimationPlayer = $AnimationPlayer
@onready var label: Label = $ColorRect/Label
var player: Node3D

func _ready() -> void:
	label.text = LABEL_TEXT
	body_entered.connect(_on_body_entered)

func activate_group() -> void:
	if is_instance_valid(player):
		player.teleport_player_to_spawn_group(GROUP)

	for level in get_tree().get_nodes_in_group(GROUP):
		if level.has_method("activate_level"):
			level.activate_level()

func _on_body_entered(body: Node3D) -> void:
	if not body.is_in_group("player_body"): return

	player = body
	animation_player.play(ANIMATION, 0)
