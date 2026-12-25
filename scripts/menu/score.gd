extends Label
var score: int = 0

func update_label() -> void:
	text = "SCORE - " + str(score)

func _ready() -> void:
	update_label()

func _process(_delta: float) -> void:
	update_label()
