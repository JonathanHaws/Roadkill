extends Node
var game_file_name: String = "FIRST_PLAYTHROUGH.json"
var default_scene: String = ProjectSettings.get_setting_with_override("application/run/main_scene")
var data: Dictionary = {}
var loading: bool = false
signal save_data_updated

func has_content(scene_path: String) -> bool: ## for demo versions with excluded exported resources
	if scene_path.is_empty() or not ResourceLoader.exists(scene_path):
		return false

	for dependency in ResourceLoader.get_dependencies(scene_path):
		var path: String = dependency.get_slice("::", 0)
		if not ResourceLoader.exists(path):
			return false

	return true

func get_unique_key(node: Node, suffix: String = "") -> String:
	var scene_path = node.get_tree().current_scene.scene_file_path
	var node_path = node.get_path()
	var node_name = node.name
	return "%s|%s_%s_%s" % [scene_path, node_path, node_name, suffix]

func get_dictionary_from_file(file_name: String) -> Dictionary:
	var file = FileAccess.open("user://" + file_name, FileAccess.READ)
	if file:
		var json = JSON.new()
		if json.parse(file.get_as_text()) == OK:
			return json.get_data()
	return {}

func delete_save(file_name: String) -> void:
	var dir = DirAccess.open("user://")
	dir.remove("user://" + file_name)

func load_default_scene() -> void:
	get_tree().change_scene_to_file.call_deferred(default_scene)

func save_game() -> void:
	var file = FileAccess.open("user://" + game_file_name, FileAccess.WRITE)
	if file: file.store_string(JSON.stringify(data, "\t"))
	if file: file.close()
	emit_signal("save_data_updated")

func load_game(file_name: String, reload_scene: bool = true) -> void:
	game_file_name = file_name
	data = get_dictionary_from_file(game_file_name)
	data["load_checkpoint_scene"] = true
	data["rests"] = data.get("rests", 0) + 1
	
	## Any script that uses exit_tree must early return if loading to avoid save mixing
	loading = true 
	if reload_scene:
		get_tree().change_scene_to_file.call_deferred(default_scene)
		await get_tree().scene_changed
	loading = false
	
func get_save_files(exclude_active_file = false) -> Array:
	
	var dir = DirAccess.open("user://")
	var save_files = []	
	dir.list_dir_begin()
	var file_name = dir.get_next()
	
	while file_name != "":
		if file_name.ends_with(".json"):
			var file_data = get_dictionary_from_file(file_name)
			file_data["file_name"] = file_name
			file_data["modified_time"] = FileAccess.get_modified_time(file_name)
			save_files.append(file_data)
		file_name = dir.get_next()
	
	dir.list_dir_end()
		
	for i in range(save_files.size()): 
		for j in range(i + 1, save_files.size()): # Sort By Modifed Time
			var file_path_i = "user://" + save_files[i]["file_name"]
			var file_path_j = "user://" + save_files[j]["file_name"]
			var modified_time_i = FileAccess.get_modified_time(file_path_i)
			var modified_time_j = FileAccess.get_modified_time(file_path_j)
			#print(modified_time_i, " ", modified_time_j)
			if modified_time_i < modified_time_j:
				var tmp = save_files[i]
				save_files[i] = save_files[j]
				save_files[j] = tmp
	
	if exclude_active_file: 
		#print('test')
		for i in range(save_files.size()):	
			#print(game_file_name, save_files[i]["file_name"] )
			if save_files[i]["file_name"] == game_file_name:
				#print('removing', save_files[i]["file_name"] )
				save_files.remove_at(i)
				break
		
	return save_files

func _continue() -> void:
	var save_files = get_save_files()
	if save_files.size() < 1: return
	load_game(save_files[0]["file_name"], false)
	#print(save_files)
	#print(game_file_name)

func _ready() -> void:
	_continue()
	#print(game_file_name)
	
	# For testing
	#Save.data.clear()
	#Save.save_game()

	Save.data["Sheisty"] = true
	Save.data["Antartica"] = true
	Save.data["Mexico"] = true

	#Save.data["England"] = true
	#Save.data["America"] = true
	#Save.data["France"] = true
	#Save.data["Russia"] = true
	#Save.data["Japan"] = true

	Save.save_game()
	
	
	pass
