extends Node3D
## CameraRig — the WoW-style third-person orbit camera.
##
## Node layout (set up in player.tscn):
##
##   CameraRig (this, Node3D)   — yaw pivot, follows the player position
##     └── PitchPivot (Node3D)  — pitch
##           └── SpringArm3D    — auto pulls the camera in when geometry clips
##                 └── Camera3D
##
## Controls (WoW conventions):
##   * Right mouse drag — orbit the camera AND steer the character to match.
##   * Left mouse drag  — orbit the camera only (character keeps its facing).
##   * Mouse wheel      — zoom between over-shoulder and pulled-back, clamped.
##
## While a drag button is held the mouse is captured so the orbit feels 1:1 and
## the cursor doesn't leave the window.

const MOUSE_SENSITIVITY: float = 0.005
const PITCH_MIN: float = deg_to_rad(-80.0)
const PITCH_MAX: float = deg_to_rad(70.0)

const ZOOM_MIN: float = 1.5   ## close over-shoulder
const ZOOM_MAX: float = 10.0  ## pulled-back tactical
const ZOOM_STEP: float = 0.5
const ZOOM_SPEED: float = 10.0

@onready var pitch_pivot: Node3D = $PitchPivot
@onready var spring_arm: SpringArm3D = $PitchPivot/SpringArm3D
@onready var camera: Camera3D = $PitchPivot/SpringArm3D/Camera3D

var _active: bool = false
var _yaw: float = 0.0
var _pitch: float = deg_to_rad(-20.0)
var _target_zoom: float = 5.0
var _steering: bool = false  ## true while right-mouse orbit is held


func _ready() -> void:
	_target_zoom = clampf(_target_zoom, ZOOM_MIN, ZOOM_MAX)
	# The rig is an ordinary child of the player and inherits its position. The
	# player body never rotates (only ModelPivot does), so the rig's own yaw is
	# free to be driven entirely by the mouse below.


func set_active(active: bool) -> void:
	_active = active
	set_process(active)
	set_process_input(active)
	if camera != null:
		camera.current = active
	# A non-active rig (remote players / dedicated server) does nothing.
	if not active and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func get_yaw() -> float:
	return _yaw


func is_steering() -> bool:
	return _steering


func _input(event: InputEvent) -> void:
	if not _active:
		return

	if event is InputEventMouseButton:
		var mb: InputEventMouseButton = event
		match mb.button_index:
			MOUSE_BUTTON_WHEEL_UP:
				_target_zoom = clampf(_target_zoom - ZOOM_STEP, ZOOM_MIN, ZOOM_MAX)
			MOUSE_BUTTON_WHEEL_DOWN:
				_target_zoom = clampf(_target_zoom + ZOOM_STEP, ZOOM_MIN, ZOOM_MAX)
			MOUSE_BUTTON_RIGHT:
				_steering = mb.pressed
				_set_drag(mb.pressed)
			MOUSE_BUTTON_LEFT:
				_set_drag(mb.pressed)

	elif event is InputEventMouseMotion and _is_dragging():
		var mm: InputEventMouseMotion = event
		_yaw -= mm.relative.x * MOUSE_SENSITIVITY
		_pitch = clampf(_pitch - mm.relative.y * MOUSE_SENSITIVITY, PITCH_MIN, PITCH_MAX)


func _process(delta: float) -> void:
	if not _active:
		return
	# Smoothly approach the desired zoom distance.
	spring_arm.spring_length = lerpf(spring_arm.spring_length, _target_zoom, ZOOM_SPEED * delta)
	_apply_rotation()


func _apply_rotation() -> void:
	rotation.y = _yaw
	pitch_pivot.rotation.x = _pitch


func _is_dragging() -> bool:
	return Input.mouse_mode == Input.MOUSE_MODE_CAPTURED


func _set_drag(pressed: bool) -> void:
	# Capture while either drag button is held; release only when both are up.
	if pressed:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	elif not Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT) \
			and not Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT):
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
