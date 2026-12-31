# Make sure process mode for this node is 'always' so when game pauses it doesnt pause this scripts functions aswell
# That way if the player is coming back to the main menu from a pause menu the game will be unpaused 
# If this is not done menu will seem unresponsive and glitchy

extends Node

func toggle(paused: bool) -> void:
	self.visible = paused
	#Engine.time_scale = 0 if paused else 1
	#if Config: Config.paused = paused
	
	if paused: # Already visible no need to change (More seamless)
		if Input.get_mouse_mode() != Input.MOUSE_MODE_VISIBLE: 
			Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
	else: 
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	
	if self.visible:
		if Config and Config.has_method("save_window_transform"): Config.save_window_transform()

func _ready() -> void:
	if not self.visible: toggle(false)

func _process(_delta: float) -> void:
	if Input.is_action_just_pressed("ui_cancel"):
		toggle(not self.visible) 
