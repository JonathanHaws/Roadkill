extends Node

#region Config 

func load_setting(section: String, key: String, default_value: Variant) -> Variant:
	var config = ConfigFile.new()
	if config.load("user://settings.cfg") == OK:
		return config.get_value(section, key, default_value)
	return default_value

signal settings_updated
func save_setting(section: String, key: String, value: Variant) -> void:
	var config = ConfigFile.new()
	config.load("user://settings.cfg")
	config.set_value(section, key, value)
	config.save("user://settings.cfg")	
	settings_updated.emit()

#endregion

#region Language

#signal locale_changed
#@export var ui_theme: Theme = preload("res://shaders/themes/theme.tres") # theme to change the default font for
#var language_fonts: Dictionary = {
	#"en": {
		#"font": preload("res://translations/fonts/wrath_english/Wrath.otf"),
		#"size": 25
	#},
#}
#
#func load_languages(path: String = "res://translations") -> void:
	#
	##print('loading translations')
	#var directory: DirAccess = DirAccess.open(path)
	#if directory == null:
		#return
#
	#directory.list_dir_begin()
	#var filename: String = directory.get_next()
#
	#while filename != "":
		#var file_path: String = path.path_join(filename)
#
		#if directory.current_is_dir():
			#if filename != "." and filename != "..":
				#load_languages(file_path)
		#elif filename.ends_with(".translation"):
			#var translation: Translation = load(file_path)
			#if translation:
				#TranslationServer.add_translation(translation)
#
		#filename = directory.get_next()
#
	#directory.list_dir_end()
#
#func set_language_font(locale: String) -> void:
	#var font_data: Dictionary = language_fonts.get(locale, {})
	#ui_theme.default_font = font_data.get("font", null)
	#ui_theme.default_font_size = font_data.get("size", 16)
#
#func get_steam_locale() -> String:
	#var default_language: String = "en"
	#if not is_instance_valid(Steam): return default_language
#
	##print("Steam initialized: ", Steam.isSteamRunning())
	##if Steam.has_method("getCurrentGameLanguage"):
		##print("Steam game language: ", Steam.getCurrentGameLanguage())
		##default_language = Steam.getCurrentGameLanguage()
	#
	#if Steam.has_method("getSteamUILanguage"):
		##print("Steam UI language: ", Steam.getSteamUILanguage())
		#default_language = Steam.getSteamUILanguage()
#
	#match default_language:
		#"english": default_language = "en"
		#"spanish", "latam": default_language = "es"
		#"french": default_language = "fr"
		#"german": default_language = "de"
		#"portuguese", "brazilian": default_language = "pt"
		#"italian": default_language = "it"
		#"russian": default_language = "ru"
		#"polish": default_language = "pl"
		#"turkish": default_language = "tr"
		#"dutch": default_language = "nl"
		#"japanese": default_language = "ja"
		#"koreana": default_language = "ko"
		#"schinese", "tchinese": default_language = "zh"
		#"arabic": default_language = "ar"
#
	#return default_language
#
#func load_language() -> void:
	#var default_language: String = "en"
	#default_language = get_steam_locale()
	#
	#var locale: String = load_setting("language", "locale", default_language)
	#TranslationServer.set_locale(locale)
	#set_language_font(locale)
	#locale_changed.emit()
#
#func set_language(locale: String) -> void:
	#TranslationServer.set_locale(locale)
	#set_language_font(locale)
	#save_setting("language", "locale", locale)
	#locale_changed.emit()

#endregion

#region Dev Console
#const DEV_CONSOLE_SCENE: PackedScene = preload("res://scenes/ui/dev_console.tscn")
#var DEV_CONSOLE_OPEN: bool = false
#func _spawn_dev_console() -> void:
	#if not OS.is_debug_build(): return
	#var console := DEV_CONSOLE_SCENE.instantiate()
	#get_tree().root.add_child.call_deferred(console)

#endregion

#region Animations

# For triggering animations remotely like disabling input... 
# Also used by this script to trigger an animation only when the game first launches
func play_animation_by_group(animation_name: String, group_name: String = "input_anim") -> void:
	#print(animation_name)
	for p in get_tree().get_nodes_in_group(group_name):
		if p is AnimationPlayer:
			p.play(animation_name, 0)
			p.advance(p.current_animation_length)

#endregion

#region Audio

class Bus: # Wrapper class which makes buses easily savable and tweenable
	var name: String
	var index: int
	var saved: float
	var multiplier: float
	var tween: Tween = null
	func _init(bus_name: String, saved_value: float = 100.0, multiplier_value: float = 1.0) -> void:
		name = bus_name
		index = AudioServer.get_bus_index(bus_name)
		saved = saved_value
		multiplier = multiplier_value
	func apply() -> void:
		var final_volume = clamp((saved / 100.0) * multiplier, 0.0001, 1.0)
		AudioServer.set_bus_volume_db(index, linear_to_db(final_volume))

# Set default audio bus volumes here
var BUSES: Dictionary = {
	"Master":   Bus.new("Master"),
	"Music":    Bus.new("Music", 100.0),
	"SFX":      Bus.new("SFX", 100.0),
	}

func load_audio_settings() -> void:
	for bus_name in BUSES.keys():
		var bus = BUSES[bus_name]
		bus.saved = load_setting("audio", bus_name, bus.saved)
		bus.apply() 

func tween_bus_volume(bus_name: String, target_multiplier: float, duration_seconds: float) -> void:
	if not BUSES.has(bus_name): return
	var bus = BUSES[bus_name]
	if bus.tween:
		bus.tween.kill()
		bus.tween = null

	var start_multiplier = bus.multiplier
	var tween = create_tween()
	tween.set_trans(Tween.TRANS_CUBIC)
	tween.set_ease(Tween.EASE_IN_OUT)
	bus.tween = tween
	tween.tween_method( func(t):
		#print(bus.multiplier)
		bus.multiplier = lerp(start_multiplier, target_multiplier, t)
		bus.apply(),  
		0.0, 1.0, duration_seconds)
	tween.finished.connect(func(): bus.tween = null)
	
#endregion

#region Video

#region UI

#region Hiding

var HIDE_UI: bool = false
signal hide_ui_changed(hidden: bool)

func set_hide_ui(hidden: bool) -> void:
	HIDE_UI = hidden
	save_setting("ui", "hide_ui", hidden)
	hide_ui_changed.emit(hidden)

	for node in get_tree().get_nodes_in_group("ui_hideable"):
		if node is CanvasItem:
			node.visible = !hidden

func load_ui_settings() -> void:
	set_hide_ui(load_setting("ui", "hide_ui", false))

#endregion

#region Scale 

var BASE_UI_SCALE = 1.0
var UI_SCALE = 1
signal ui_scale_changed(new_scale: Vector2)
func set_ui_scale(value: float) -> void:
	for node in get_tree().get_nodes_in_group("ui_scalable"):
		node.scale = Vector2(value, value)
		#print('being changed')
		#print(get_parent().name)
	UI_SCALE = value
	emit_signal("ui_scale_changed", Vector2(value, value))
	#reduce_ui_scale_until_contained()

#func reduce_ui_scale_until_contained() -> void:
	#var win_size = get_window().content_scale_size
	#while true:
		#var rect = Rect2()
		#for node in get_tree().get_nodes_in_group("ui_scalable"):
			#if node is Control:
				#rect = rect.merge(node.get_global_rect())
		#if rect.end.x <= win_size.x and rect.end.y <= win_size.y: break
		#Config.UI_SCALE -= 0.05
		#for node in get_tree().get_nodes_in_group("ui_scalable"):
			#node.scale = Vector2(Config.UI_SCALE, Config.UI_SCALE)

#endregion

#endregion

#region Resolution
var BASE_RES 
func set_resolution(res_size: Vector2) -> void: 
	get_window().content_scale_size = res_size
	save_setting("display", "resolution_width", res_size.x)
	save_setting("display", "resolution_height", res_size.y)
	var diff = (res_size.x / BASE_RES.x + res_size.y / BASE_RES.y) * 0.5
	UI_SCALE = BASE_UI_SCALE * diff
	set_ui_scale(UI_SCALE)
func load_resolution() -> void:
	BASE_RES = Vector2( ## Force max resolution to be 1920*1080 memoery seems to run out for audio otherwise
		ProjectSettings.get_setting("display/window/size/viewport_width"),
		ProjectSettings.get_setting("display/window/size/viewport_height"))
	var width = load_setting("display", "resolution_width", get_window().size.x)
	var height = load_setting("display", "resolution_height", get_window().size.y)
	set_resolution(Vector2i(min(width, 1920), min(height, 1080))) 
#endregion

#region Window
var _window_save_timer: Timer = null
var _window_save_time: float = 0.3
func get_window_mode() -> int: return DisplayServer.window_get_mode()

func set_window_mode(index: int) -> void:
	save_setting("display", "window_mode", index)
	match index:
		0:
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
		1:
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
			DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_BORDERLESS, false)
		2:	
			#DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
			DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_BORDERLESS, true)	

func save_window_position() -> void:
	# avoid fullscreen or boderless setting impossible position top left. Making it impossible grab top bar of window 
	if DisplayServer.window_get_mode() != DisplayServer.WINDOW_MODE_WINDOWED: return 
	save_setting("display", "window_x", get_window().position.x)
	save_setting("display", "window_y", get_window().position.y)

func save_window_size() -> void:
	save_setting("display", "window_width", get_window().size.x)
	save_setting("display", "window_height", get_window().size.y)

func load_window_position() -> void:
	var x = load_setting("display", "window_x", get_window().position.x)
	var y = load_setting("display", "window_y", get_window().position.y)
	get_window().position = Vector2(x, y)

func load_window_size() -> void:
	var w = load_setting("display", "window_width", get_window().size.x)
	var h = load_setting("display", "window_height", get_window().size.y)
	get_window().size = Vector2(w, h)	

func save_window_transform() -> void:
	save_window_position()
	save_window_size()

func load_window_transform() -> void:
	load_window_position()
	load_window_size()

func _on_window_size_changed() -> void:
	
	if not _window_save_timer:
		_window_save_timer = Timer.new()
		_window_save_timer.one_shot = true
		_window_save_timer.autostart = false
		_window_save_timer.process_mode = Node.PROCESS_MODE_ALWAYS
		add_child(_window_save_timer)
		_window_save_timer.timeout.connect(func() -> void:
			save_window_transform()
			_window_save_timer.queue_free()
			_window_save_timer = null
			#print('saving window position and scale')
		)
	_window_save_timer.start(_window_save_time) 

func load_graphics_settings() -> void:
	set_window_mode(load_setting("display", "window_mode", 1))
	load_window_transform()
	load_resolution()
#endregion

#region Graphics
const auto_load_enviroment_group: String = "auto_load_graphics" #
var default_environment_settings: Dictionary = {} # used for caching the default so graphics can reset them
var graphics_keys: Array[String] = [
	"adjustment_brightness",
	"adjustment_contrast",
	"adjustment_saturation",
	"ssao_enabled",
	"ssil_enabled",
	"ssao_radius",
	"ssao_intensity",
	"glow_enabled",
	"glow_intensity",
	"glow_bloom"
	]

func _cache_default_environment_settings(environment) -> void:
	for key in graphics_keys:
		if not default_environment_settings.has(key):
			default_environment_settings[key] = environment.get(key)

func _load_enviroment(environment) -> void:
	#print('loading graphics onto current environment')
	environment.adjustment_enabled = true
	for key in graphics_keys:
		environment.set(key, load_setting("graphics", key, environment.get(key)))

func poll_for_new_environments_and_load_graphics_settings() -> void:
	for world in get_tree().get_nodes_in_group(auto_load_enviroment_group):
		if not world.has_meta("graphics_loaded"):
			_cache_default_environment_settings(world.environment)
			_load_enviroment(world.environment)
			world.set_meta("graphics_loaded", true)

func get_current_environment() -> Environment:
	var env: Environment = get_viewport().get_world_3d().environment
	return env

func connect_graphics_control(setting: String, toggle_button: CheckButton = null, slider: HSlider = null, label: Label = null, reset_button: Button = null) -> void:
	var saved_value = load_setting("graphics", setting, get_current_environment().get(setting))
		
	if toggle_button:
		toggle_button.button_pressed = saved_value
		toggle_button.toggled.connect(func(v):
			get_current_environment().set(setting, v)
			save_setting("graphics", setting, v)
		)
	
	if slider: 
		slider.value = saved_value
		label.text = str(round(saved_value / slider.step) * slider.step)
		slider.value_changed.connect(func(v):
			get_current_environment().set(setting, v)
			save_setting("graphics", setting, v)
			if label: label.text = str(v)
		)
		
	if reset_button:
		
		var update_reset_visibility = func(): # dont show reset button if already reset
			var current_value = get_current_environment().get(setting)
			reset_button.visible = current_value != default_environment_settings[setting]
		
		if toggle_button: toggle_button.toggled.connect(func(_v): update_reset_visibility.call()) # check if reset 
		if slider: slider.value_changed.connect(func(_v): update_reset_visibility.call())
		
		update_reset_visibility.call() # check if reset
		
		reset_button.pressed.connect(func():
			var value = default_environment_settings[setting]
			#print(default_environment_settings)
			if toggle_button: 
				toggle_button.button_pressed = value
			if slider:
				slider.value = value
				if label: label.text = str(round(value / slider.step) * slider.step)
		)

#endregion

#endregion

#region Post Process

var post_process_rect: ColorRect

func create_post_process_color_rect() -> void:
	var layer = CanvasLayer.new()
	layer.layer = 1000
	add_child(layer)
	post_process_rect = ColorRect.new()
	post_process_rect.add_to_group("post_process_color_rect")
	post_process_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	post_process_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var material = ShaderMaterial.new()
	material.shader = preload("res://shaders/post_processing.gdshader")
	material.set_shader_parameter("lut_texture_1", preload("res://textures/lut.png"))
	material.set_shader_parameter("lut_enabled", true)
	material.set_shader_parameter("lut_strength", 0.5)
	
	
	material.set_shader_parameter("grain_texture", preload("res://textures/grain_texture.tres"))
	post_process_rect.material = material
	layer.add_child(post_process_rect)

func _post_process_process() -> void:
	#if Input.is_action_just_pressed("toggle_post_process"): for seeing difference
		#print("toggling")
		#post_process_rect.visible = not post_process_rect.visible
	
	if not post_process_rect.material: return
	post_process_rect.material.set_shader_parameter("realtime", Time.get_ticks_msec() / 1000.0)

#endregion

#region Controls

signal controls_changed(action: String)

const JOYPAD_BUTTON_NAMES := {
	0: "PAD A",
	1: "PAD B",
	2: "PAD X",
	3: "PAD Y",
	4: "Select",
	5: "Start",
	6: "Select",
	7: "LS",
	8: "RS",
	9: "LB",
	10: "RB",
	11: "DP Up",
	12: "DP Down",
	13: "DP Left",
	14: "DP Right",
	}

const JOYPAD_AXIS_NAMES := {
	2: "LStick",
	3: "RStick",
	4: "LT",
	5: "RT",
	}

func get_event_from_string(s: String) -> InputEvent:
	var event: InputEvent = null
	if s.begins_with("Mouse "):
		event = InputEventMouseButton.new()
		event.button_index = int(s.split(" ")[1])
	elif JOYPAD_BUTTON_NAMES.values().has(s):
		event = InputEventJoypadButton.new()
		event.button_index = JOYPAD_BUTTON_NAMES.find_key(s)
	elif JOYPAD_AXIS_NAMES.values().has(s):
		event = InputEventJoypadMotion.new()
		event.axis = JOYPAD_AXIS_NAMES.find_key(s)
		event.axis_value = 1.0  # trigger press
	else:
		var code: int = OS.find_keycode_from_string(s)
		if code != 0:
			event = InputEventKey.new()
			event.keycode = code
	return event

func get_string_from_event(event: InputEvent) -> String:
	if event is InputEventKey:
		var code = event.keycode if event.keycode != 0 else event.physical_keycode
		return OS.get_keycode_string(code)
	elif event is InputEventJoypadButton:
		return JOYPAD_BUTTON_NAMES.get(event.button_index, str(event.button_index))
	elif event is InputEventJoypadMotion:
		return JOYPAD_AXIS_NAMES.get(event.axis, str(event.axis))
	elif event is InputEventMouseButton:
		return "Mouse " + str(event.button_index)
	return "(Unknown)"

func get_string_from_action(action: String) -> String:
	var keys := []
	for event in InputMap.action_get_events(action):
		keys.append(get_string_from_event(event))
	return ", ".join(keys) if keys.size() > 0 else "(Unassigned)"
	
func get_strings_from_action(action: String) -> Array[String]:
	var keys: Array[String] = []
	for event in InputMap.action_get_events(action):
		keys.append(get_string_from_event(event))
	return keys if not keys.is_empty() else ["(Unassigned)"]	

func get_events_from_string(s: String) -> Array[InputEvent]:
	var events: Array[InputEvent] = []
	for part in s.split(","):
		var event = get_event_from_string(part.strip_edges())
		if event: events.append(event)
	return events

func load_action_setting(action: String) -> void:
	var saved_string: String = load_setting("controls", action, "default")
	if saved_string != "default":
		InputMap.action_erase_events(action)
		var events = get_events_from_string(saved_string)
		for event in events: InputMap.action_add_event(action, event)

func save_action_setting(action: String) -> void:
	# Convert current InputMap state to a string and save
	var current_binds: String = get_string_from_action(action)
	save_setting("controls", action, current_binds)
	controls_changed.emit(action)

func load_controls_settings() -> void:
	var actions = [
		"lock_on", 
		"keyboard_forward", 
		"keyboard_back", 
		"keyboard_left", 
		"keyboard_right", 
		"jump", 
		"walk", 
		"attack", 
		"block", 
		"shoot", 
		"descend", 
		"interact", 
		"heal", 
		"dash", 
		"rest", 
		"interact", 
		]
	for action in actions: load_action_setting(action)
	
#endregion

#region Hidden Cursor
var last_position_visible: Vector2 = Vector2.ZERO ## Used to keep continuinity as capturing the cursor resets its position
var last_mouse_visible: bool = false ## Wether the mouse was visible last frame. Used in juction with ^^^ to keep mouse position continuity
var last_time = 0 ## Last timestamp used to manually calcualte delta reliabley as it can be changed by various things
var mouse_tolerance: float = 10.0  ## How far the mouse has to be moved to be shown in pixels
var idle_timeout_seconds: float = 3.0 ## How long the mouse has to be still to automatically hide
var idle_time_seconds: float = 0.0

func hidden_cursor_ready() -> void:
	last_position_visible = get_viewport().get_mouse_position()
	await get_tree().process_frame
	idle_time_seconds = idle_timeout_seconds + 1

func hidden_cursor_process(_delta):
	var now = Time.get_ticks_msec() / 1000.0
	var delta = now - last_time
	last_time = now
	
	#print(delta)
	#print(Input.get_mouse_mode())
	#print(idle_time_seconds)

	var mouse_visible: bool = Input.get_mouse_mode() == Input.MOUSE_MODE_VISIBLE
	
	if !mouse_visible: # Reset count down if the cursor is not visible
		idle_time_seconds = 0.0 

	if mouse_visible:
		idle_time_seconds += delta
		if idle_time_seconds >= idle_timeout_seconds:
			Input.set_mouse_mode(Input.MOUSE_MODE_HIDDEN)
			idle_time_seconds = 0
			
	#if mouse_visible and not last_mouse_visible:
		#print('restoring mouse position', last_position_visible )
		#Input.warp_mouse(last_position_visible)	
		
	last_mouse_visible = mouse_visible	
			
func hidden_cursor_input(event):
	if Input.get_mouse_mode() == Input.MOUSE_MODE_VISIBLE:
		last_position_visible = get_viewport().get_mouse_position()
		
	if Input.get_mouse_mode() == Input.MOUSE_MODE_CAPTURED: return
	if event is InputEventMouseMotion:
		var current_pos = get_viewport().get_mouse_position()
		if last_position_visible.distance_to(current_pos) > mouse_tolerance:
			Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
#endregion

#region FPS 
func set_fps_limit(fps: int) -> void:
	Engine.max_fps = fps
	save_setting("display", "fps_limit", fps)

func load_fps_limit() -> void:
	set_fps_limit(load_setting("display", "fps_limit", 0))
#endregion

#region Time Scale

var time_scale: float = 1.0
var time_scale_multiplier: float = 1.0
var paused: bool = false

func _debug_time_scale_input(event: InputEvent) -> void:
	if not OS.is_debug_build(): return
	if not event is InputEventKey or not event.pressed: return
	#print(time_scale_multiplier)
	match event.keycode:
		KEY_BRACKETLEFT:
			if time_scale_multiplier <= 0.01:
				time_scale_multiplier = 0.0
			else:
				time_scale_multiplier /= 2.0

		KEY_BRACKETRIGHT:
			if time_scale_multiplier == 0.0:
				time_scale_multiplier = 0.01
			else:
				time_scale_multiplier = minf(time_scale_multiplier * 2.0, 1.0)

## Engine.time_scale can not be relied on for a delta of 0 for physics. get_tree().paused must be used.
func _update_time_scale() -> void:
	Engine.time_scale = time_scale * time_scale_multiplier
	
	if paused: 
		get_tree().paused = true
		Engine.time_scale = 1
	else: 
		get_tree().paused = false

#endregion

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS # Ensure process functions still get called when the game is paused
	
	get_window().size_changed.connect(_on_window_size_changed)
	load_audio_settings()
	#load_graphics_settings()
	load_controls_settings()
	load_ui_settings()
	load_fps_limit()
	hidden_cursor_ready()
	play_animation_by_group("only_on_launch", "game_start_player")
	create_post_process_color_rect()
	#_spawn_dev_console()
	#load_languages()
	#load_language()

func _process(_delta):
	hidden_cursor_process(_delta)
	poll_for_new_environments_and_load_graphics_settings()
	_update_time_scale()
	_post_process_process()
	
func _input(event):
	hidden_cursor_input(event)
	_debug_time_scale_input(event)
