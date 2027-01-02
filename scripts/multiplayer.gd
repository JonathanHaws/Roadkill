extends VBoxContainer
const MAX_CLIENTS: int = 6
const PORT: int = 7777
@export_group("Menus")
@export var offline_ui: Control
@export var online_ui: Control
@export_subgroup("Offline Options")
@export var offline_options: Control
@export var host_options: Control
@export var join_options: Control
@export var host_options_button: Button
@export var join_options_button: Button
@export_subgroup("Host Options")
@export var hosting_option: OptionButton # [0 - steam, 1 - lan]
@export var host_button: Button
@export var host_back_button: Button
@export_subgroup("JoinOptions")
@export var ip_input: LineEdit
@export var join_button: Button
@export var join_back_button: Button
@export_subgroup("Online")
@export var leave_button: Button
@export var server_id_label: LineEdit
@export var player_slots: Array[Node] = []
@export_group("Player ")
@export var player_scene: PackedScene
@export var player_spawner_group: String = "player_spawner"

# Menu
func _on_host_options_button_pressed() -> void:
	offline_options.visible = false
	host_options.visible = true
	join_options.visible = false
func _on_join_options_button_pressed() -> void:
	offline_options.visible = false
	host_options.visible = false
	join_options.visible = true
func _on_host_back_button_pressed() -> void:
	offline_options.visible = true
	host_options.visible = false
	join_options.visible = false
func _on_join_back_button_pressed() -> void:
	offline_options.visible = true
	host_options.visible = false
	join_options.visible = false
func update_player_slots() -> void:
	var spawner: Node = get_tree().get_first_node_in_group(player_spawner_group)
	if spawner == null: return

	for index: int in range(player_slots.size()):
		var slot: HBoxContainer = player_slots[index]
		var label: Label = slot.get_node("Name")
		var role: Label = slot.get_node("Role")

		label.text = "Empty"
		slot.modulate.a = 0.5
		role.visible = false

		if index >= spawner.get_child_count(): continue

		var player: Node = spawner.get_child(index)
		var authority: int = player.get_multiplayer_authority()
		var is_local: bool = authority == multiplayer.get_unique_id()

		label.text = "Player " + str(index + 1)
		# label.text = str(player.name) # Display multiplayer ID instead
		slot.modulate.a = 1.0

		role.text = ("▶ " if is_local else "") + ("HOST " if authority == 1 else "CLIENT ")
		role.visible = true
		role.modulate.a = 0.5

func _ready() -> void:
	spawn_player(multiplayer.get_unique_id())
	host_button.pressed.connect(host)
	join_button.pressed.connect(join)
	leave_button.pressed.connect(leave_server)
	host_options_button.pressed.connect(_on_host_options_button_pressed)
	join_options_button.pressed.connect(_on_join_options_button_pressed)
	host_back_button.pressed.connect(_on_host_back_button_pressed)
	join_back_button.pressed.connect(_on_join_back_button_pressed)	
func _process(_delta: float) -> void:
	Steam.run_callbacks()
	update_player_slots()
	
	#var spawner = get_tree().get_first_node_in_group(player_spawner_group)
	#if spawner == null: return
	#var players: Array[String] = []
	#for player in spawner.get_children():
		#players.append(str(player.name))
	#print("Players: ", ", ".join(players))

	pass

func spawn_player(id: int) -> void:
	var spawner = get_tree().get_first_node_in_group(player_spawner_group)
	var player = player_scene.instantiate()
	player.name = str(id)
	spawner.add_child(player)

func host() -> void:
	if hosting_option.selected == 0: 
		host_steam()
	else: 
		host_lan()
func join() -> void:
	var address: String = ip_input.text.strip_edges()

	if address.is_valid_int():
		join_steam(address.to_int())
	else:
		join_lan(address)

func host_steam() -> void:
	#print("Steam running: ", Steam.isSteamRunning())
	var peer := SteamMultiplayerPeer.new()
	var result = peer.create_host(0)
	if result != OK:
		print("Failed to create Steam host peer. Error: ", result)
		return

	multiplayer.multiplayer_peer = peer
	
	Steam.createLobby(Steam.LOBBY_TYPE_FRIENDS_ONLY, MAX_CLIENTS)
	Steam.lobby_created.connect(func(connect_result: int, lobby_id: int):
		if connect_result != Steam.RESULT_OK:
			push_error("Failed to create Steam lobby.")
			return

		server_id_label.text = str(Steam.getSteamID())
		#print("Successfully hosting Steam lobby: ", lobby_id)
		
		offline_ui.visible = false
		online_ui.visible = true

		multiplayer.peer_connected.connect(func(id):
			spawn_player(id)
		)

		multiplayer.peer_disconnected.connect(func(id):
			var spawner = get_tree().get_first_node_in_group(player_spawner_group)
			var player = spawner.get_node_or_null(str(id))
			if player:
				spawner.remove_child(player)
				player.queue_free()
		)
		
	)
func host_lan() -> void:
	var peer := ENetMultiplayerPeer.new()
	if peer.create_server(PORT, MAX_CLIENTS) != OK:
		return
	multiplayer.multiplayer_peer = peer
	#print("Successfully hosting LAN on port: ", PORT)
	server_id_label.text = "127.0.0.1:" + str(PORT)
	
	offline_ui.visible = false
	online_ui.visible = true

	multiplayer.peer_connected.connect(func(id):
		spawn_player(id)
	)
	multiplayer.peer_disconnected.connect(func(id):
		var spawner = get_tree().get_first_node_in_group(player_spawner_group)
		var player = spawner.get_node_or_null(str(id))
		if player:
			spawner.remove_child(player)
			player.queue_free()
	)
	
func join_lan(address: String) -> void:
	var parts: PackedStringArray = address.split(":")
	var ip: String = parts[0]
	var port: int = PORT
	if parts.size() > 1: port = parts[1].to_int()

	var peer := ENetMultiplayerPeer.new()
	if peer.create_client(ip, port) != OK:
		return

	multiplayer.multiplayer_peer = peer

	multiplayer.connected_to_server.connect(func():
		offline_ui.visible = false
		online_ui.visible = true
	, CONNECT_ONE_SHOT)

	multiplayer.connection_failed.connect(leave_server, CONNECT_ONE_SHOT)
	multiplayer.server_disconnected.connect(leave_server, CONNECT_ONE_SHOT)
	
func join_steam(lobby_id: int) -> void:
	print(lobby_id)
	var peer := SteamMultiplayerPeer.new()
	var result = peer.create_client(lobby_id)

	if result != OK:
		print("Failed to join Steam lobby. Error: ", result)
		return

	multiplayer.multiplayer_peer = peer

	multiplayer.connected_to_server.connect(func():
		print("Connected to Steam host!")
		offline_ui.visible = false
		online_ui.visible = true
	, CONNECT_ONE_SHOT)

	multiplayer.connection_failed.connect(func():
		push_error("Steam connection failed.")
		leave_server()
	, CONNECT_ONE_SHOT)

	multiplayer.server_disconnected.connect(leave_server, CONNECT_ONE_SHOT)

	multiplayer.peer_disconnected.connect(func(id):
		var spawner = get_tree().get_first_node_in_group(player_spawner_group)
		var player = spawner.get_node_or_null(str(id))
		if player:
			spawner.remove_child(player)
			player.queue_free()
	)

func leave_server() -> void:

	for connection in multiplayer.peer_connected.get_connections():
		multiplayer.peer_connected.disconnect(connection.callable)
	for connection in multiplayer.peer_disconnected.get_connections():
		multiplayer.peer_disconnected.disconnect(connection.callable)
	for connection in multiplayer.connected_to_server.get_connections():
		multiplayer.connected_to_server.disconnect(connection.callable)
	for connection in multiplayer.connection_failed.get_connections():
		multiplayer.connection_failed.disconnect(connection.callable)
	for connection in multiplayer.server_disconnected.get_connections():
		multiplayer.server_disconnected.disconnect(connection.callable)
	
	var was_server = multiplayer.is_server()
	multiplayer.multiplayer_peer.close()
	multiplayer.multiplayer_peer = OfflineMultiplayerPeer.new()
	
	var spawner = get_tree().get_first_node_in_group(player_spawner_group)
	for player in spawner.get_children():
		if was_server and player.name == "1": continue
		spawner.remove_child(player)
		player.queue_free()

	if spawner.get_child_count() < 1:
		spawn_player(1)
	offline_ui.visible = true
	online_ui.visible = false
