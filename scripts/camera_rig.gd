class_name CameraRig
extends Node3D
## Third-person camera: mouse look when free, auto-orbits to keep the target
## framed when locked on (mouse look is ignored while locked, as in the original).

var player: Player
var yaw := 0.0
var pitch := -0.3
var camera: Camera3D
var _pitch_node: Node3D


func _ready() -> void:
	_pitch_node = Node3D.new()
	add_child(_pitch_node)
	camera = Camera3D.new()
	camera.position = Vector3(0.7, 0.0, 5.0)    # slight over-the-shoulder offset
	camera.fov = 70.0
	_pitch_node.add_child(camera)
	camera.make_current()


func _unhandled_input(event: InputEvent) -> void:
	var m := event as InputEventMouseMotion
	if m == null or Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		return
	if player != null and player.has_target():
		return
	yaw -= m.relative.x * Config.mouse_sensitivity
	pitch = clampf(pitch - m.relative.y * Config.mouse_sensitivity, -1.2, 0.25)      # higher puts the camera underground


func _process(delta: float) -> void:
	if player == null:
		return
	var focus := player.global_position + Vector3(0.0, 1.5, 0.0)
	global_position = global_position.lerp(focus, 1.0 - exp(-20.0 * delta))
	if player.has_target():
		var to := player.target.global_position - player.global_position
		yaw = lerp_angle(yaw, atan2(-to.x, -to.z), 1.0 - exp(-7.0 * delta))
		pitch = lerpf(pitch, -0.32, 1.0 - exp(-5.0 * delta))
	rotation.y = yaw
	_pitch_node.rotation.x = pitch
