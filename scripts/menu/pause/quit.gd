extends Node
@export var button: Button

func _ready() -> void:
	if button: button.connect("pressed", _on_quit_pressed)

func _on_quit_pressed() -> void:
	print('test')
	get_tree().quit()
