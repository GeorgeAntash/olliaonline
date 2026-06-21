extends Node
## Main — the application entry point.
##
## Decides, from GameConfig, whether this process is the dedicated server or a
## client, loads the shared world scene, and brings the network up. Both the
## server and the clients load the SAME world scene so that the
## MultiplayerSpawner node paths line up on every machine.
##
## Phase 0 loads a single test world directly. From Phase 1 the CLIENT path
## will instead show a character-creation menu before entering a world.

const TEST_WORLD: PackedScene = preload("res://scenes/world/overworld_test.tscn")
const HUD_SCENE: PackedScene = preload("res://scenes/ui/hud.tscn")

var _world: Node = null


func _ready() -> void:
	match GameConfig.mode:
		GameConfig.Mode.SERVER:
			_start_server()
		GameConfig.Mode.CLIENT:
			_start_client()
		GameConfig.Mode.MENU:
			# Reserved for the Phase 1 main menu; for now behave like a client.
			_start_client()


func _start_server() -> void:
	_load_world()
	var err: int = NetworkManager.create_server(GameConfig.port)
	if err != OK:
		push_error("[Main] Server failed to start; quitting.")
		get_tree().quit(1)


func _start_client() -> void:
	# Load the world up front so the spawner's target node exists before the
	# server replicates any players into it.
	_load_world()
	add_child(HUD_SCENE.instantiate())
	NetworkManager.client_connection_failed.connect(_on_client_connection_failed)
	NetworkManager.create_client(GameConfig.address, GameConfig.port)


func _load_world() -> void:
	_world = TEST_WORLD.instantiate()
	add_child(_world)


func _on_client_connection_failed() -> void:
	push_error("[Main] Could not connect to %s:%d." % [GameConfig.address, GameConfig.port])
