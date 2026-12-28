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
	var player_anim_player: AnimationPlayer = get_tree().get_first_node_in_group("player_anim_player")
	if player_anim_player == null: return

	player_anim_player.play(animation_name)

func _on_exit_button_pressed() -> void:
	active = false
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	play_player_state_animation(player_state_exit_animation)
	animation_player.play(animation_exit_name, 0)

func _on_body_entered(body: Node3D) -> void:
	if body.is_in_group("player_body"):
		active = true
		body.set_player_transform($PlayerSpot.global_transform)
		play_player_state_animation(player_state_enter_animation)
		animation_player.play(animation_enter_name, 0)

func _on_previous_hat_pressed() -> void:
	var player = get_tree().get_first_node_in_group("player_body")
	if player == null or not player.has_method("set_hat"): return
	current_hat = wrapi(current_hat - 1, -1, player.hats.size())
	player.set_hat(current_hat)

func _on_next_hat_pressed() -> void:
	var player = get_tree().get_first_node_in_group("player_body")
	if player == null or not player.has_method("set_hat"): return
	current_hat = wrapi(current_hat + 1, -1, player.hats.size())
	player.set_hat(current_hat)
