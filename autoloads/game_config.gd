extends Node
## GameConfig — parses launch mode and network settings once at startup.
##
## Ollia Online runs in one of three modes, decided here from command-line
## arguments and export features. Everything else in the game reads these
## values instead of re-parsing the command line.
##
##   * SERVER  — the authoritative dedicated server (usually headless).
##   * CLIENT  — a player's game client; connects to a server.
##   * MENU    — no networking yet (reserved for the Phase 1 main menu).
##
## Command-line usage (from the Godot editor "Run" args or an exported binary):
##
##   Run as server : --server [--port=24565]
##   Run as client : --client [--address=127.0.0.1] [--port=24565]
##
## A headless export (the real dedicated server) is detected automatically and
## defaults to SERVER mode, so you can also just run the headless binary with
## no flags.

enum Mode { MENU, SERVER, CLIENT }

const DEFAULT_PORT: int = 24565
const DEFAULT_ADDRESS: String = "127.0.0.1"

var mode: Mode = Mode.CLIENT
var port: int = DEFAULT_PORT
var address: String = DEFAULT_ADDRESS


func _ready() -> void:
	_parse_command_line()
	print("[GameConfig] mode=%s address=%s port=%d" % [Mode.keys()[mode], address, port])


func is_server() -> bool:
	return mode == Mode.SERVER


func is_client() -> bool:
	return mode == Mode.CLIENT


func _parse_command_line() -> void:
	var args: PackedStringArray = OS.get_cmdline_args()

	# A headless / dedicated-server export is authoritative by default.
	if DisplayServer.get_name() == "headless" or OS.has_feature("dedicated_server"):
		mode = Mode.SERVER

	for arg in args:
		if arg == "--server" or arg == "--dedicated":
			mode = Mode.SERVER
		elif arg == "--client":
			mode = Mode.CLIENT
		elif arg == "--menu":
			mode = Mode.MENU
		elif arg.begins_with("--port="):
			port = int(arg.get_slice("=", 1))
		elif arg.begins_with("--address="):
			address = arg.get_slice("=", 1)
