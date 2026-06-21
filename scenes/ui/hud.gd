extends CanvasLayer
## HUD — a minimal on-screen overlay for the Phase 0 client.
##
## Shows the connection status and the camera/movement controls so the slice is
## easy to test. This is throwaway scaffolding; Phase 1 introduces the real
## menus and gameplay UI.

@onready var status_label: Label = $Margin/VBox/Status
@onready var controls_label: Label = $Margin/VBox/Controls


func _ready() -> void:
	controls_label.text = "WASD: move    RMB-drag: orbit + steer    LMB-drag: orbit only    Wheel: zoom    Space: jump"
	_set_status("Connecting...", Color(0.95, 0.8, 0.3))

	NetworkManager.client_connected.connect(_on_connected)
	NetworkManager.client_connection_failed.connect(_on_failed)
	NetworkManager.client_disconnected.connect(_on_disconnected)


func _on_connected() -> void:
	_set_status("Connected (peer %d)" % multiplayer.get_unique_id(), Color(0.4, 0.85, 0.4))


func _on_failed() -> void:
	_set_status("Connection failed", Color(0.9, 0.35, 0.35))


func _on_disconnected() -> void:
	_set_status("Disconnected from server", Color(0.9, 0.35, 0.35))


func _set_status(text: String, color: Color) -> void:
	status_label.text = text
	status_label.add_theme_color_override("font_color", color)
