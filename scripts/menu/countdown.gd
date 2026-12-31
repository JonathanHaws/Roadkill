extends Label
@export var countdown: float = 60.0
var timer: float = 0.0

func update_label() -> void:
	text = "SURVIVE! - " + "%.1f" % timer

func _ready() -> void:
	timer = countdown
	update_label()

func _process(_delta: float) -> void:
	# countdown
	timer = maxf(timer - _delta, 0.0)
	update_label()

	#hide if in hub
	#var player = get_tree().get_first_node_in_group("player_body")
	#if player == null: return
	#visible = player.current_level != "hub"
