extends Area3D
@export var GROUP: String = "England"
@export var ANIMATION: String = "activate"
@export var PREREQUISITE_KEY: String = ""
@export_multiline var LABEL_TEXT: String = "Level 1\nEngland"
@onready var animation_player: AnimationPlayer = $AnimationPlayer
@onready var label: Label = $ColorRect/Label
var player: Node3D

func _ready() -> void:
	label.text = LABEL_TEXT
	body_entered.connect(_on_body_entered)
	Save.save_data_updated.connect(_on_save_data_updated)
	_on_save_data_updated()
	
func spawn_level() -> void:
	
	for level in get_tree().get_nodes_in_group(GROUP):	
		if level.has_method("spawn"):
			level.spawn()
	
	if is_instance_valid(player):
		player.teleport_player_to_spawn_group(GROUP)

func _on_save_data_updated():
	if PREREQUISITE_KEY.is_empty():
		$Label3D.visible = false
		return
	if not Save.data.has(PREREQUISITE_KEY):
		$Label3D.visible = true
	else:
		$Label3D.visible = false
		
func _on_body_entered(body: Node3D) -> void:
	if not body.is_in_group("player_body"): return
	if not PREREQUISITE_KEY.is_empty() and not Save.data.has(PREREQUISITE_KEY): return

	player = body
	animation_player.play(ANIMATION, 0)
