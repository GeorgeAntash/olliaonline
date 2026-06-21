extends Node3D
## WorldRoot — server-side spawning for a loaded map.
##
## The dedicated server is the only peer that creates player avatars. It
## instantiates a Player under the `Players` node for every connected client;
## the MultiplayerSpawner replicates those instances to every machine. Each
## Player claims multiplayer authority for its own peer (see player.gd), so the
## owning client drives its input while everyone else just receives its state.
##
## Phase 0 keeps this map-agnostic: any map scene that has a `Players` container,
## a `SpawnPoints` node, and a MultiplayerSpawner can reuse this script.

const PLAYER_SCENE: PackedScene = preload("res://scenes/player/player.tscn")

@onready var players: Node3D = $Players
@onready var spawn_points: Node3D = $SpawnPoints

var _next_spawn_index: int = 0


func _ready() -> void:
	# Only the authoritative server spawns avatars.
	if not multiplayer.is_server():
		return

	NetworkManager.peer_joined.connect(_spawn_player)
	NetworkManager.peer_left.connect(_despawn_player)

	# Catch any peers that connected before this world finished loading.
	for peer_id in multiplayer.get_peers():
		_spawn_player(peer_id)


func _spawn_player(peer_id: int) -> void:
	if players.has_node(str(peer_id)):
		return  # already spawned
	var player: CharacterBody3D = PLAYER_SCENE.instantiate()
	player.name = str(peer_id)  # name == peer id, used to assign authority
	player.position = _next_spawn_position()
	players.add_child(player, true)
	print("[WorldRoot] Spawned player for peer %d." % peer_id)


func _despawn_player(peer_id: int) -> void:
	var node: Node = players.get_node_or_null(str(peer_id))
	if node != null:
		node.queue_free()
		print("[WorldRoot] Despawned player for peer %d." % peer_id)


func _next_spawn_position() -> Vector3:
	var markers: Array[Node] = spawn_points.get_children()
	if markers.is_empty():
		return Vector3.ZERO
	var marker: Node3D = markers[_next_spawn_index % markers.size()] as Node3D
	_next_spawn_index += 1
	return marker.global_position
