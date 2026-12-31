extends Area3D
@export var GROUP: String = "England"
@export var ANIMATION: String = "activate"
@export var PREREQUISITE_KEY: String = ""
@export var PLAYER_SPAWNER_GROUP: String = "player_spawner"
@export_multiline var LABEL_TEXT: String = "Level 1\nEngland"
@onready var animation_player: AnimationPlayer = $AnimationPlayer
@onready var label: Label = $ColorRect/Label
var players_inside: int = 0
var player: Node3D

func _ready() -> void:
	label.text = LABEL_TEXT
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)
	
	update_players_required_label()
	Save.save_data_updated.connect(_on_save_data_updated)
	_on_save_data_updated()
	
func spawn_level() -> void:
	if multiplayer.is_server(): 
		for node in get_tree().get_nodes_in_group("level"):
			node.queue_free()
		
		for level in get_tree().get_nodes_in_group(GROUP):	
			if level.has_method("spawn"): level.spawn()
	
	for spawned_player: Node3D in get_tree().get_first_node_in_group(PLAYER_SPAWNER_GROUP).get_children():
		if spawned_player.is_in_group("player_body"): spawned_player.teleport_player_to_spawn_group(GROUP)

func _on_save_data_updated():
	if PREREQUISITE_KEY.is_empty():
		$Label3D.visible = false
		return
	if not Save.data.has(PREREQUISITE_KEY):
		$Label3D.visible = true
	else:
		$Label3D.visible = false
	
func _on_body_exited(body: Node3D) -> void:
	if not body.is_in_group("player_body"): return
	players_inside -= 1
	update_players_required_label()
		
func _on_body_entered(body: Node3D) -> void:
	if not body.is_in_group("player_body"): return
	if not PREREQUISITE_KEY.is_empty() and not Save.data.has(PREREQUISITE_KEY): return
	players_inside += 1
	update_players_required_label()

	var spawner: Node = get_tree().get_first_node_in_group(PLAYER_SPAWNER_GROUP)
	if players_inside == spawner.get_child_count():
		player = body
		animation_player.play(ANIMATION, 0)

func update_players_required_label() -> void:
	var spawner: Node = get_tree().get_first_node_in_group(PLAYER_SPAWNER_GROUP)
	if spawner == null: return

	var locked: bool = not PREREQUISITE_KEY.is_empty() and not Save.data.has(PREREQUISITE_KEY)
	if locked:
		$PlayersRequiredLabel3D.visible = false
		return

	var max_players: int = 0
	for spawned_player: Node3D in spawner.get_children():
		if spawned_player.is_in_group("player_body"): max_players += 1

	$PlayersRequiredLabel3D.visible = max_players > 1
	if max_players <= 1: return

	$PlayersRequiredLabel3D.text = "%d/%d" % [players_inside, max_players]

func _process(_delta: float) -> void:
	update_players_required_label()
