class_name Humanoid
extends Node3D
## Placeholder character visual. Combat code only talks to the pose_* / strike_* /
## flash / glow functions, so this whole class can later be swapped for a real
## model with an AnimationTree without touching gameplay.
## Convention: the character faces -Z; the sword pivot sits at the right hand.

var body_mat: StandardMaterial3D
var sword_mat: StandardMaterial3D
var sword_pivot: Node3D
var _tween: Tween
var _flash_tween: Tween
var _glow := Color.BLACK


func setup(body_color: Color, accent_color: Color) -> void:
	body_mat = _make_mat(body_color)
	var accent := _make_mat(accent_color)

	var body := MeshInstance3D.new()
	var cap := CapsuleMesh.new()
	cap.radius = 0.32
	cap.height = 1.8
	body.mesh = cap
	body.position.y = 0.9
	body.material_override = body_mat
	add_child(body)

	var head := MeshInstance3D.new()
	var sph := SphereMesh.new()
	sph.radius = 0.2
	sph.height = 0.4
	head.mesh = sph
	head.position.y = 2.0
	head.material_override = accent
	add_child(head)

	var nose := MeshInstance3D.new()   # marks which way the character faces
	var box := BoxMesh.new()
	box.size = Vector3(0.12, 0.12, 0.2)
	nose.mesh = box
	nose.position = Vector3(0.0, 2.0, -0.2)
	nose.material_override = accent
	add_child(nose)

	sword_pivot = Node3D.new()
	sword_pivot.position = Vector3(0.38, 1.3, -0.15)
	add_child(sword_pivot)
	sword_mat = _make_mat(Color(0.8, 0.82, 0.86))
	var blade := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(0.05, 0.03, 1.1)
	blade.mesh = bm
	blade.position = Vector3(0.0, 0.0, -0.55)
	blade.material_override = sword_mat
	sword_pivot.add_child(blade)
	pose_idle(0.0)


func _make_mat(c: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = 0.8
	m.emission_enabled = true
	m.emission = Color.BLACK
	m.emission_energy_multiplier = 1.6
	return m


func _sword_to(rot: Vector3, dur: float, ease_type: Tween.EaseType = Tween.EASE_OUT, trans: Tween.TransitionType = Tween.TRANS_CUBIC) -> void:
	if _tween and _tween.is_valid():
		_tween.kill()
	if dur <= 0.0:
		sword_pivot.rotation_degrees = rot
		return
	_tween = create_tween()
	_tween.set_trans(trans).set_ease(ease_type)
	_tween.tween_property(sword_pivot, "rotation_degrees", rot, dur)


# --- Poses (rotation in degrees; +X raises the blade, +Y sweeps it to the left) ---
func pose_idle(dur: float = 0.2) -> void:
	_sword_to(Vector3(10, -25, 0), dur)

func pose_block() -> void:
	_sword_to(Vector3(70, 10, 0), 0.08)

func pose_staggered() -> void:
	_sword_to(Vector3(-50, -50, 0), 0.15)

func windup_overhead(dur: float) -> void:
	_sword_to(Vector3(120, 0, 0), dur, Tween.EASE_OUT, Tween.TRANS_SINE)

func strike_overhead(dur: float) -> void:
	_sword_to(Vector3(-30, 0, 0), dur, Tween.EASE_IN, Tween.TRANS_QUAD)

func windup_side(dir: float, dur: float) -> void:
	_sword_to(Vector3(15, -85.0 * dir, 0), dur, Tween.EASE_OUT, Tween.TRANS_SINE)

func strike_side(dir: float, dur: float) -> void:
	_sword_to(Vector3(0, 70.0 * dir, 0), dur, Tween.EASE_IN, Tween.TRANS_QUAD)


func dodge_anim(dur: float) -> void:
	var tw := create_tween()
	tw.tween_property(self, "scale:y", 0.7, dur * 0.3)
	tw.tween_property(self, "scale:y", 1.0, dur * 0.7)


func die_anim() -> void:
	var tw := create_tween()
	tw.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_property(self, "rotation_degrees:x", -90.0, 0.5)


func reset_visual() -> void:
	rotation_degrees = Vector3.ZERO
	scale = Vector3.ONE
	position = Vector3.ZERO
	clear_glow()
	pose_idle(0.0)


# --- Glow / flash ---
func set_glow(c: Color) -> void:
	if _flash_tween and _flash_tween.is_valid():
		_flash_tween.kill()
	_glow = c
	body_mat.emission = c
	sword_mat.emission = c

func clear_glow() -> void:
	set_glow(Color.BLACK)

func flash(c: Color, dur: float = 0.2) -> void:
	if _flash_tween and _flash_tween.is_valid():
		_flash_tween.kill()
	body_mat.emission = c
	_flash_tween = create_tween()
	_flash_tween.tween_property(body_mat, "emission", _glow, dur)
