extends Area3D
@export var animation_enter_name: String = "fire_enter"
@export var animation_exit_name: String = "fire_exit"
@export var player_state_enter_animation: String = "fire"
@export var player_state_exit_animation: String = "idle"
@export var camera: Camera3D
@onready var animation_player: AnimationPlayer = $AnimationPlayer
@export var exit_button: Button
@export var previous_hat_button: Button
@export var next_hat_button: Button
var active: bool = false
var current_hat: int = 0

func _ready() -> void:
	body_entered.connect(_on_body_entered)
	exit_button.pressed.connect(_on_exit_button_pressed)
	previous_hat_button.pressed.connect(_on_previous_hat_pressed)
	next_hat_button.pressed.connect(_on_next_hat_pressed)

func _process(_delta: float) -> void:
	if active:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

func play_player_state_animation(animation_name: String) -> void:
	for player_anim_player in get_tree().get_nodes_in_group("player_anim_player"):
		if player_anim_player.get_multiplayer_authority() != multiplayer.get_unique_id(): continue
		player_anim_player.play(animation_name)
		return

func _on_exit_button_pressed() -> void:
	active = false
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	play_player_state_animation(player_state_exit_animation)
	animation_player.play(animation_exit_name, 0)

func _on_body_entered(body: Node3D) -> void:
	if not body.is_in_group("player_body"): return
	if body.get_multiplayer_authority() != multiplayer.get_unique_id(): return
	
	active = true
	body.set_player_transform($PlayerSpot.global_transform)
	play_player_state_animation(player_state_enter_animation)
	animation_player.play(animation_enter_name, 0)

func restore_player_camera() -> void:
	for player in get_tree().get_nodes_in_group("player_body"):
		if player.get_multiplayer_authority() != multiplayer.get_unique_id(): continue
		player.activate_camera()
		return

func _on_previous_hat_pressed() -> void:
	for player in get_tree().get_nodes_in_group("player_body"):
		if player.get_multiplayer_authority() != multiplayer.get_unique_id(): continue
		if not player.has_method("get_hat") or not player.has_method("set_hat"): return
		player.set_hat(player.get_hat(-1))
		return

func _on_next_hat_pressed() -> void:
	for player in get_tree().get_nodes_in_group("player_body"):
		if player.get_multiplayer_authority() != multiplayer.get_unique_id(): continue
		if not player.has_method("get_hat") or not player.has_method("set_hat"): return
		player.set_hat(player.get_hat(1))
		return
