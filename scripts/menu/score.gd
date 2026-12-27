extends Label
var score: int = 0

func update_label() -> void:
	text = "SCORE - " + str(score)

func _ready() -> void:
	update_label()

func _process(_delta: float) -> void:
	update_label()

	#hide if in hub
	var player = get_tree().get_first_node_in_group("player_body")
	if player == null: return
	visible = player.current_level != "hub"
