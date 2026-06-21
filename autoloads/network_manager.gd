extends Node
## NetworkManager — owns the ENet transport and peer lifecycle.
##
## This autoload is the single place that creates the multiplayer peer for both
## the dedicated server and the clients. It keeps the transport concerns
## (listen / connect / disconnect, who is connected) separate from gameplay.
## World-spawning logic lives on the world scene (see WorldRoot), which listens
## to the signals re-broadcast here.
##
## Design note: the server is authoritative. Clients create a client peer and
## connect; they never host. A listen-server is intentionally NOT supported
## here — the dedicated server is always a distinct process.

signal server_started
signal server_start_failed(error: int)
signal client_connected            ## this client finished connecting
signal client_connection_failed
signal client_disconnected         ## this client lost the server
signal peer_joined(peer_id: int)   ## server-side: a client connected
signal peer_left(peer_id: int)     ## server-side: a client disconnected

const MAX_CLIENTS: int = 8

var _peer: ENetMultiplayerPeer = null


func _ready() -> void:
	multiplayer.peer_connected.connect(_on_peer_connected)
	multiplayer.peer_disconnected.connect(_on_peer_disconnected)
	multiplayer.connected_to_server.connect(_on_connected_to_server)
	multiplayer.connection_failed.connect(_on_connection_failed)
	multiplayer.server_disconnected.connect(_on_server_disconnected)


## Start listening as the authoritative server. Returns OK or an error code.
func create_server(port: int) -> int:
	_peer = ENetMultiplayerPeer.new()
	var err: int = _peer.create_server(port, MAX_CLIENTS)
	if err != OK:
		push_error("[NetworkManager] Failed to create server on port %d (error %d)." % [port, err])
		_peer = null
		server_start_failed.emit(err)
		return err
	multiplayer.multiplayer_peer = _peer
	print("[NetworkManager] Server listening on port %d (max %d clients)." % [port, MAX_CLIENTS])
	server_started.emit()
	return OK


## Connect to an authoritative server as a client. Returns OK or an error code.
func create_client(address: String, port: int) -> int:
	_peer = ENetMultiplayerPeer.new()
	var err: int = _peer.create_client(address, port)
	if err != OK:
		push_error("[NetworkManager] Failed to start client to %s:%d (error %d)." % [address, port, err])
		_peer = null
		client_connection_failed.emit()
		return err
	multiplayer.multiplayer_peer = _peer
	print("[NetworkManager] Connecting to %s:%d ..." % [address, port])
	return OK


func disconnect_peer() -> void:
	if _peer != null:
		_peer.close()
		_peer = null
	multiplayer.multiplayer_peer = null


func connected_peers() -> PackedInt32Array:
	return multiplayer.get_peers()


# --- Multiplayer signal relays -------------------------------------------------

func _on_peer_connected(peer_id: int) -> void:
	# Only meaningful on the server: a client has joined.
	print("[NetworkManager] Peer %d connected." % peer_id)
	peer_joined.emit(peer_id)


func _on_peer_disconnected(peer_id: int) -> void:
	print("[NetworkManager] Peer %d disconnected." % peer_id)
	peer_left.emit(peer_id)


func _on_connected_to_server() -> void:
	print("[NetworkManager] Connected to server as peer %d." % multiplayer.get_unique_id())
	client_connected.emit()


func _on_connection_failed() -> void:
	push_error("[NetworkManager] Connection to server failed.")
	disconnect_peer()
	client_connection_failed.emit()


func _on_server_disconnected() -> void:
	push_warning("[NetworkManager] Server disconnected.")
	disconnect_peer()
	client_disconnected.emit()
