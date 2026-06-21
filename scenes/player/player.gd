extends CharacterBody3D
## Player — the controllable avatar.
##
## Phase 0 movement is client-driven for fast iteration: the peer that owns this
## node reads input, moves locally, and a MultiplayerSynchronizer replicates the
## transform to everyone else. Phase 2 replaces this with server-authoritative
## movement (client prediction + reconciliation); the input-gathering and
## motion code here is deliberately factored so that swap is contained.
##
## The visual model lives under `ModelPivot` and rotates toward the movement
## direction independently of the body, so the camera rig (a separate child)
## never inherits the character's facing.

const SPEED: float = 5.5
const ACCELERATION: float = 12.0
const JUMP_VELOCITY: float = 7.0
const MODEL_TURN_SPEED: float = 12.0  ## how fast the model swings to face travel

@onready var model_pivot: Node3D = $ModelPivot
@onready var camera_rig: Node3D = $CameraRig

var _gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity", 24.0)
var _model_yaw: float = 0.0


func _enter_tree() -> void:
	# The node name is the owning peer id (set by WorldRoot on the server and
	# replicated by the spawner). Every machine derives authority from it the
	# same way, recursively covering the MultiplayerSynchronizer too.
	set_multiplayer_authority(name.to_int())


func _ready() -> void:
	# Only the owning client drives input and runs a camera.
	var is_owner: bool = is_multiplayer_authority()
	set_physics_process(is_owner)
	camera_rig.set_active(is_owner)
	_model_yaw = rotation.y


func _physics_process(delta: float) -> void:
	# Gravity.
	if not is_on_floor():
		velocity.y -= _gravity * delta
	elif Input.is_action_just_pressed("jump"):
		velocity.y = JUMP_VELOCITY

	# Camera-relative movement input.
	var input_dir: Vector2 = Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	var move_basis: Basis = Basis(Vector3.UP, camera_rig.get_yaw())
	var direction: Vector3 = (move_basis * Vector3(input_dir.x, 0.0, input_dir.y)).normalized()

	var target_h: Vector3 = direction * SPEED
	velocity.x = move_toward(velocity.x, target_h.x, ACCELERATION * SPEED * delta)
	velocity.z = move_toward(velocity.z, target_h.z, ACCELERATION * SPEED * delta)

	move_and_slide()
	_update_model_facing(direction, delta)


## Rotate the visible model. Holding right-mouse makes the character face the
## camera (WoW "steer with the camera"); otherwise the model faces travel.
func _update_model_facing(direction: Vector3, delta: float) -> void:
	if camera_rig.is_steering():
		_model_yaw = camera_rig.get_yaw()
	elif direction.length() > 0.1:
		# Model forward is -Z (FaceMarker sits at -Z), matching the camera yaw
		# convention so steering and free movement agree.
		_model_yaw = atan2(-direction.x, -direction.z)

	model_pivot.rotation.y = lerp_angle(model_pivot.rotation.y, _model_yaw, MODEL_TURN_SPEED * delta)
