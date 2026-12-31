extends VBoxContainer
@export var offline_ui: Control
@export var online_ui: Control
@export var host_button: Button
@export var join_button: Button
@export var leave_button: Button
@export var ip_input: LineEdit
const PORT := 7777
const MAX_CLIENTS := 4
var online := false

# Debug > Customize Run Instances (for easy testing with multiple windows)
# Project settings > Windows > Viewport 600, 400 > Center of screen
# --position 300,200
# --position 900,200
# --position 900,650
# --position 300,650

func _ready() -> void:
	host_button.pressed.connect(host_server)
	join_button.pressed.connect(join_server)
	leave_button.pressed.connect(leave_server)
	multiplayer.connected_to_server.connect(_on_connected)
	multiplayer.connection_failed.connect(leave_server)
	multiplayer.server_disconnected.connect(leave_server)
	multiplayer.peer_connected.connect(_on_peer_connected)
	update_ui()

func host_server() -> void:
	var peer := ENetMultiplayerPeer.new()
	if peer.create_server(PORT, MAX_CLIENTS) != OK:
		return
	multiplayer.multiplayer_peer = peer
	online = true
	update_ui()
		
func join_server() -> void:
	var peer := ENetMultiplayerPeer.new()
	if peer.create_client(ip_input.text.strip_edges(), PORT) != OK:
		return
	multiplayer.multiplayer_peer = peer
func _on_connected() -> void:
	online = true
	update_ui()
func leave_server() -> void:
	multiplayer.multiplayer_peer = OfflineMultiplayerPeer.new()
	online = false
	update_ui()
func update_ui() -> void:
	offline_ui.visible = not online
	online_ui.visible = online
func _on_peer_connected(_id: int) -> void:
	var spawner = get_tree().get_first_node_in_group("player_spawner")
	var player = spawner.spawn()
	player.name = str(multiplayer.get_unique_id())
	print(multiplayer.get_unique_id())
