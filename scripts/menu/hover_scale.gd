extends Node
@export var hover_ui: String = "menu_hover_transform" ## The group to apply the hover tween to
@export var hover_speed: float = 0.05
@export var hover_scale: Vector2 = Vector2(1.1, 1.1)
@export var hover_rotation_degrees: float = 1.0

func _ready() -> void:
	for node in get_tree().get_nodes_in_group(hover_ui):
		if node is Control:
			node.mouse_entered.connect(_hover_enter.bind(node))
			node.mouse_exited.connect(_hover_exit.bind(node))

func _hover_enter(node: Control) -> void:
	var tween: Tween = node.create_tween()
	tween.set_ignore_time_scale(true)
	tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	tween.set_trans(Tween.TRANS_QUAD)
	tween.set_ease(Tween.EASE_OUT)
	node.offset_transform_enabled = true
	tween.parallel().tween_property(node, "offset_transform_scale", hover_scale, hover_speed)
	tween.parallel().tween_property(node, "offset_transform_rotation", randf_range(deg_to_rad(-hover_rotation_degrees), deg_to_rad(hover_rotation_degrees)), hover_speed)

func _hover_exit(node: Control) -> void:
	var tween: Tween = node.create_tween()
	tween.set_ignore_time_scale(true)
	tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	tween.set_trans(Tween.TRANS_QUAD)
	tween.set_ease(Tween.EASE_OUT)
	tween.parallel().tween_property(node, "offset_transform_scale", Vector2.ONE, hover_speed)
	tween.parallel().tween_property(node, "offset_transform_rotation", 0.0, hover_speed)
