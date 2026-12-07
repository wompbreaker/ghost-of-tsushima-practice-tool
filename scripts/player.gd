class_name Player
extends CharacterBody3D
## Player: movement, lock-on, light/heavy attacks, block/parry, dodge.

signal feedback(text: String, kind: int, duration: float)   # kind: 0 neutral, 1 good, 2 bad
signal died

enum State { FREE, ATTACK, DODGE, STAGGER, DEAD }

const STANCE_NAMES := ["Stone", "Water", "Wind", "Moon"]
const FREE_SPEED := 5.2
const LOCKED_SPEED := 4.0
const GRAVITY := 25.0
const START_POS := Vector3(0.0, 0.1, 6.0)

var state := State.FREE
var stance := 0
var health := 100.0
var max_health := 100.0
var clock := 0.0
var rig: Humanoid
var cam_rig: CameraRig
var target: Enemy = null
var lock_enabled := false

# block
var blocking := false
var block_since := 0.0             # parry timing starts here
var block_pressed_at := -10.0
var block_held := false
var block_ready_at := -1.0

# attack
var phase := 0            # 0 wind-up, 1 active, 2 recover
var phase_t := 0.0
var attack_heavy := false
var overhead := false
var combo := -1
var combo_clock := -10.0
var swing_dir := 1.0

# input buffer
var buffered := ""
var buffer_until := 0.0

# dodge / stagger
var dodge_t := 0.0
var dodge_dir := Vector3.ZERO
var dodge_origin := Vector3.ZERO
var dodge_input := Vector2.ZERO    # direction held when dodge was pressed
var dodge_steerable := false
var stagger_t := 0.0

# counters and timing feedback
var counter_until := -10.0
var counter_glow := false
var last_hit_clock := -10.0

var stats := {"parries": 0, "dodges": 0, "blocks": 0, "hits_taken": 0, "hits_landed": 0, "kills": 0}


func _ready() -> void:
	add_to_group("player")
	add_to_group("fighters")
	var col := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.35
	cap.height = 1.8
	col.shape = cap
	col.position.y = 0.9
	add_child(col)
	rig = Humanoid.new()
	add_child(rig)
	rig.setup(Color(0.13, 0.17, 0.30), Color(0.85, 0.78, 0.65))
	position = START_POS


func reset() -> void:
	health = max_health
	state = State.FREE
	blocking = false
	buffered = ""
	counter_until = -10.0
	counter_glow = false
	last_hit_clock = -10.0
	block_ready_at = -1.0
	block_pressed_at = -10.0
	combo = -1
	target = null
	velocity = Vector3.ZERO
	position = START_POS
	rotation = Vector3.ZERO
	rig.reset_visual()
	for k in stats:
		stats[k] = 0


# ------------------------------------------------------------------ input
func _unhandled_input(event: InputEvent) -> void:
	if state == State.DEAD:
		return
	if event.is_action_pressed("lock_on"):
		lock_enabled = not lock_enabled
		target = _best_target() if lock_enabled else null
	elif event.is_action_pressed("lock_switch") and lock_enabled:
		var t := _best_target(target)
		if t != null:
			target = t


func has_target() -> bool:
	return is_instance_valid(target) and not target.is_dead()


func _best_target(exclude: Enemy = null) -> Enemy:
	var best: Enemy = null
	var best_score := INF
	var cam_fwd := Vector3(-sin(cam_rig.yaw), 0.0, -cos(cam_rig.yaw))
	for n in get_tree().get_nodes_in_group("enemies"):
		var e := n as Enemy
		if e == null or e.is_dead() or e == exclude:
			continue
		var to := e.global_position - global_position
		to.y = 0.0
		var score := to.length() + rad_to_deg(cam_fwd.angle_to(to)) * 0.15
		if score < best_score:
			best_score = score
			best = e
	return best


func _read_buffer_inputs() -> void:
	if Input.is_action_just_pressed("light_attack"):
		_buffer("light")
	if Input.is_action_just_pressed("heavy_attack"):
		_buffer("heavy")
	if Input.is_action_just_pressed("dodge"):
		_buffer("dodge")
		dodge_input = Input.get_vector("move_left", "move_right", "move_forward", "move_back")
		_check_late("DODGE")
	# same source as the guard itself: "just pressed" can arrive a tick later
	var held := Input.is_action_pressed("block")
	if held and not block_held:
		block_pressed_at = clock
	block_held = held
	if Input.is_action_just_pressed("block"):
		_check_late("BLOCK")
	for i in 4:
		if Input.is_action_just_pressed("stance_%d" % (i + 1)):
			_set_stance(i)


func _buffer(action: String) -> void:
	buffered = action
	buffer_until = clock + 0.3


func _set_stance(i: int) -> void:
	if i == stance:
		return
	stance = i
	_say("%s Stance" % STANCE_NAMES[i], 0, 0.8)


func _say(text: String, kind: int = 0, duration: float = 1.3) -> void:
	feedback.emit(text, kind, duration)


# ------------------------------------------------------------------ main loop
func _physics_process(delta: float) -> void:
	if state == State.DEAD:
		return
	clock += delta
	if lock_enabled and not has_target():
		target = _best_target()
	if counter_glow and clock > counter_until:
		counter_glow = false
		rig.clear_glow()
	_read_buffer_inputs()
	if is_on_floor():
		velocity.y = 0.0
	else:
		velocity.y -= GRAVITY * delta
	match state:
		State.FREE: _state_free(delta)
		State.ATTACK: _state_attack(delta)
		State.DODGE: _state_dodge(delta)
		State.STAGGER: _state_stagger(delta)
	move_and_slide()


func _try_buffered() -> void:
	if buffered == "" or clock > buffer_until:
		buffered = ""
		return
	var a := buffered
	buffered = ""
	match a:
		"light": _start_attack(false)
		"heavy": _start_attack(true)
		"dodge": _start_dodge()


# ------------------------------------------------------------------ free / block
func _state_free(delta: float) -> void:
	var want_block := Input.is_action_pressed("block") and (blocking or clock >= block_ready_at)
	if want_block and not blocking:
		blocking = true
		# timed from the key press: a guard that comes back while the key is
		# still held (after an attack, dodge or hit) blocks but cannot parry
		block_since = block_pressed_at
		rig.pose_block()
	elif not want_block and blocking:
		blocking = false
		block_ready_at = clock + 0.35      # anti-spam: guard needs a moment to re-raise
		rig.pose_idle(0.15)
	_move(delta, 0.45 if blocking else 1.0)
	_try_buffered()


func _move(delta: float, speed_mult: float) -> void:
	var input := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	var dir := Basis(Vector3.UP, cam_rig.yaw) * Vector3(input.x, 0.0, input.y)
	var speed := (LOCKED_SPEED if has_target() else FREE_SPEED) * speed_mult
	var w := clampf(12.0 * delta, 0.0, 1.0)
	velocity.x = lerpf(velocity.x, dir.x * speed, w)
	velocity.z = lerpf(velocity.z, dir.z * speed, w)
	if has_target():
		_face_yaw(_yaw_of(target.global_position - global_position), delta, 14.0)
	elif blocking:
		_face_yaw(cam_rig.yaw, delta, 14.0)
	elif dir.length() > 0.1:
		_face_yaw(_yaw_of(dir), delta, 12.0)
	# procedural walk bob + lean
	var spd := Vector2(velocity.x, velocity.z).length()
	var k := clampf(spd / 4.0, 0.0, 1.0)
	rig.position.y = absf(sin(clock * 9.0)) * 0.05 * k
	rig.rotation.x = lerpf(rig.rotation.x, deg_to_rad(-6.0) * k, 0.15)


func _yaw_of(v: Vector3) -> float:
	return atan2(-v.x, -v.z)


func _face_yaw(yaw: float, delta: float, rate: float) -> void:
	rotation.y = lerp_angle(rotation.y, yaw, clampf(rate * delta, 0.0, 1.0))


# ------------------------------------------------------------------ attacks
func _start_attack(heavy: bool) -> void:
	blocking = false
	state = State.ATTACK
	attack_heavy = heavy
	phase = 0
	phase_t = 0.0
	if not heavy:
		combo = (combo + 1) % 3 if clock - combo_clock < 0.7 else 0
	overhead = heavy or combo == 2
	swing_dir = 1.0 if combo % 2 == 0 else -1.0
	_face_attack_dir()
	var data: Dictionary = Config.heavy if heavy else Config.light
	if overhead:
		rig.windup_overhead(data["windup"])
	else:
		rig.windup_side(swing_dir, data["windup"])


func _face_attack_dir() -> void:
	if has_target():
		rotation.y = _yaw_of(target.global_position - global_position)
		return
	var input := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	if input.length() > 0.1:
		rotation.y = _yaw_of(Basis(Vector3.UP, cam_rig.yaw) * Vector3(input.x, 0.0, input.y))
	else:
		rotation.y = cam_rig.yaw


func _state_attack(delta: float) -> void:
	phase_t += delta
	var data: Dictionary = Config.heavy if attack_heavy else Config.light
	var fwd := -global_transform.basis.z
	match phase:
		0:
			_lunge(fwd, delta)
			if phase_t >= data["windup"]:
				phase = 1
				phase_t = 0.0
				if overhead:
					rig.strike_overhead(data["active"])
				else:
					rig.strike_side(swing_dir, data["active"])
				_do_hit(data)
		1:
			_lunge(fwd, delta)
			if phase_t >= data["active"]:
				phase = 2
				phase_t = 0.0
		2:
			velocity.x = lerpf(velocity.x, 0.0, clampf(12.0 * delta, 0.0, 1.0))
			velocity.z = lerpf(velocity.z, 0.0, clampf(12.0 * delta, 0.0, 1.0))
			if buffered == "dodge" and clock <= buffer_until:
				_try_buffered()          # dodge-cancel out of recovery
			elif phase_t >= data["recover"] * 0.55:
				combo_clock = clock      # chaining keeps the combo going
				_try_buffered()          # chain next attack
			if state == State.ATTACK and phase_t >= data["recover"]:
				state = State.FREE
				combo_clock = clock
				rig.pose_idle(0.2)


func _lunge(fwd: Vector3, delta: float) -> void:
	var speed := 3.2
	if has_target():
		var to := target.global_position - global_position
		to.y = 0.0
		if to.length() < 1.8:
			speed = 0.0
	velocity.x = lerpf(velocity.x, fwd.x * speed, clampf(14.0 * delta, 0.0, 1.0))
	velocity.z = lerpf(velocity.z, fwd.z * speed, clampf(14.0 * delta, 0.0, 1.0))


func _do_hit(data: Dictionary) -> void:
	var fwd := -global_transform.basis.z
	var countering := clock <= counter_until
	var hit_any := false
	for n in get_tree().get_nodes_in_group("enemies"):
		var e := n as Enemy
		if e == null or e.is_dead():
			continue
		var to := e.global_position - global_position
		to.y = 0.0
		if to.length() > float(data["range"]):
			continue
		if to.length() > 0.01 and rad_to_deg(fwd.angle_to(to.normalized())) > float(data["cone"]):
			continue
		var was_staggered := e.is_staggered()
		e.take_hit(float(data["damage"]) * (2.0 if countering else 1.0))
		hit_any = true
		if was_staggered:
			_say("PARRY COUNTER", 1, 0.9)
	if hit_any:
		stats["hits_landed"] += 1
		if countering:
			counter_until = -10.0
			_say("DODGE COUNTER", 1, 0.9)


# ------------------------------------------------------------------ dodge
func _start_dodge() -> void:
	blocking = false
	state = State.DODGE
	dodge_t = 0.0
	dodge_origin = global_position
	var input := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	if input.length() <= 0.1:
		input = dodge_input          # buffered dodge: the key may be released by now
	dodge_steerable = input.length() <= 0.1
	if dodge_steerable:
		dodge_dir = global_transform.basis.z    # backstep
	else:
		dodge_dir = _camera_relative(input)
	rig.dodge_anim(Config.dodge_duration)
	rig.pose_idle(0.1)


func _camera_relative(input: Vector2) -> Vector3:
	return (Basis(Vector3.UP, cam_rig.yaw) * Vector3(input.x, 0.0, input.y)).normalized()


func _state_dodge(delta: float) -> void:
	dodge_t += delta
	if dodge_steerable and dodge_t <= Config.dodge_direction_grace:
		var input := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
		if input.length() > 0.1:
			dodge_dir = _camera_relative(input)
			dodge_steerable = false
	var k := 1.0 - dodge_t / Config.dodge_duration
	var speed := 2.0 + 8.0 * maxf(k, 0.0)
	velocity.x = dodge_dir.x * speed
	velocity.z = dodge_dir.z * speed
	if dodge_t >= Config.dodge_duration:
		state = State.FREE


func _state_stagger(delta: float) -> void:
	stagger_t -= delta
	velocity.x = lerpf(velocity.x, 0.0, clampf(8.0 * delta, 0.0, 1.0))
	velocity.z = lerpf(velocity.z, 0.0, clampf(8.0 * delta, 0.0, 1.0))
	if stagger_t <= 0.0:
		state = State.FREE
		rig.pose_idle(0.15)


func _check_late(kind: String) -> void:
	var late := clock - last_hit_clock
	if late >= 0.0 and late < 0.5:
		_say("%s TOO LATE  (%d ms after impact)" % [kind, int(late * 1000.0)], 2)


# ------------------------------------------------------------------ being attacked
## Where a strike must reach to connect. During i-frames this is where the dodge
## began, so moving out of range still counts as a perfect dodge.
func threat_position() -> Vector3:
	if state == State.DODGE and dodge_t <= Config.dodge_iframes():
		return dodge_origin
	return global_position


## Called by an enemy at the instant its strike lands.
## Returns "parried", "dodged", "blocked", "hit" or "none".
func receive_attack(attacker: Enemy, unblockable: bool, base_damage: float) -> String:
	if state == State.DEAD:
		return "none"
	var msg := ""

	if state == State.DODGE:
		if dodge_t <= Config.dodge_iframes():
			stats["dodges"] += 1
			counter_until = clock + Config.counter_window
			counter_glow = true
			rig.set_glow(Color(0.95, 0.75, 0.2))
			_say("PERFECT DODGE  (%d ms before impact)" % int(dodge_t * 1000.0), 1)
			return "dodged"
		msg = "DODGE TOO EARLY  (%d ms)" % int((dodge_t - Config.dodge_iframes()) * 1000.0)

	elif blocking and state == State.FREE:
		if unblockable:
			msg = "UNBLOCKABLE - DODGE IT"
		else:
			var held := clock - block_since
			if held <= Config.parry_window():
				stats["parries"] += 1
				_say("PERFECT PARRY  (%d ms of %d ms window)" % [int(held * 1000.0), int(Config.parry_window() * 1000.0)], 1)
				return "parried"
			stats["blocks"] += 1
			_say("BLOCKED - TOO EARLY by %d ms" % int((held - Config.parry_window()) * 1000.0), 0)
			var back := -(attacker.global_position - global_position).normalized()
			velocity = Vector3(back.x * 3.0, velocity.y, back.z * 3.0)
			return "blocked"

	# Took the hit
	last_hit_clock = clock
	stats["hits_taken"] += 1
	if msg == "":
		msg = "UNBLOCKABLE - DODGE IT" if unblockable else "HIT"
	_say(msg, 2)
	if not Config.infinite_health:
		health = maxf(health - base_damage * Config.d("damage"), 0.0)
	if health <= 0.0:
		_die()
		return "hit"
	blocking = false
	state = State.STAGGER
	stagger_t = 0.35
	rig.flash(Color(1.0, 0.15, 0.1), 0.3)
	var away := (global_position - attacker.global_position)
	away.y = 0.0
	away = away.normalized()
	velocity = Vector3(away.x * 4.0, velocity.y, away.z * 4.0)
	return "hit"


func _die() -> void:
	state = State.DEAD
	blocking = false
	rig.die_anim()
	_say("DEFEATED - press R to restart", 2, 5.0)
	died.emit()
