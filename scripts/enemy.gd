class_name Enemy
extends CharacterBody3D
## Swordsman placeholder: circles, asks the director for an attack token, then
## telegraphs (raised sword, red glow if unblockable), strikes, recovers.

signal died(enemy: Enemy)

enum S { APPROACH, WINDUP, STRIKE, RECOVER, STAGGER, DEAD }

const SPEED := 3.2
const ATTACK_DIST := 2.0
const REACH := 2.7
const IMPACT_DELAY := 0.12      # strike start -> damage lands
const GRAVITY := 25.0

var player: Player
var director                     # Main (token provider)
var rig: Humanoid
var state := S.APPROACH
var health := 100.0
var cooldown := 2.0
var t := 0.0
var windup_time := 0.85
var has_token := false
var charging := false
var charge_t := 0.0
var unblockable := false
var side_swing := false
var impact_done := false
var strafe_dir := 1.0
var _col: CollisionShape3D


func _ready() -> void:
	add_to_group("enemies")
	add_to_group("fighters")
	_col = CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.35
	cap.height = 1.8
	_col.shape = cap
	_col.position.y = 0.9
	add_child(_col)
	rig = Humanoid.new()
	add_child(rig)
	rig.setup(Color(0.30, 0.26, 0.22), Color(0.70, 0.62, 0.55))
	strafe_dir = 1.0 if randf() < 0.5 else -1.0
	cooldown = randf_range(0.8, 2.5) / Config.d("aggression")


func is_dead() -> bool:
	return state == S.DEAD


func is_staggered() -> bool:
	return state == S.STAGGER


func _physics_process(delta: float) -> void:
	if state == S.DEAD or player == null:
		return
	t += delta
	var to := player.global_position - global_position
	to.y = 0.0
	var dist := to.length()
	var dir := to / dist if dist > 0.01 else Vector3.ZERO
	if is_on_floor():
		velocity.y = 0.0
	else:
		velocity.y -= GRAVITY * delta
	match state:
		S.APPROACH: _approach(delta, dir, dist)
		S.WINDUP: _windup(delta, dir)
		S.STRIKE: _strike(delta, dir, dist)
		S.RECOVER: _recover(delta)
		S.STAGGER: _stagger(delta)
	move_and_slide()


func _face(dir: Vector3, delta: float, rate: float) -> void:
	if dir.length() < 0.01:
		return
	rotation.y = lerp_angle(rotation.y, atan2(-dir.x, -dir.z), clampf(rate * delta, 0.0, 1.0))


func _steer(desired: Vector3, delta: float, rate: float = 8.0) -> void:
	var w := clampf(rate * delta, 0.0, 1.0)
	velocity.x = lerpf(velocity.x, desired.x, w)
	velocity.z = lerpf(velocity.z, desired.z, w)


func _approach(delta: float, dir: Vector3, dist: float) -> void:
	_face(dir, delta, 8.0)
	cooldown -= delta
	var desired := Vector3.ZERO
	if charging:
		charge_t += delta
		if dist <= ATTACK_DIST:
			_begin_windup()
			return
		if charge_t >= Config.enemy_charge_timeout:
			_give_up_charge()
		else:
			desired = dir * SPEED * 1.3
	else:
		var tangent := dir.cross(Vector3.UP) * strafe_dir
		if dist < 3.2:
			desired = -dir * SPEED * 0.6 + tangent * SPEED * 0.4
		elif dist > 4.6:
			desired = dir * SPEED * 0.9
		else:
			desired = tangent * SPEED * 0.5
		if cooldown <= 0.0 and player.state != Player.State.DEAD:
			if director.request_attack_token(self):
				has_token = true
				charging = true
				charge_t = 0.0
			else:
				cooldown = 0.6
	_steer(desired, delta)


## Blocked or outrun: hand the turn to someone else. The cooldown is long enough
## for a waiting enemy, which retries every 0.6 s, to take it first.
func _give_up_charge() -> void:
	_release_token()
	charging = false
	cooldown = randf_range(1.5, 3.5) / Config.d("aggression")


func _begin_windup() -> void:
	state = S.WINDUP
	t = 0.0
	impact_done = false
	velocity.x = 0.0
	velocity.z = 0.0
	unblockable = randf() < Config.d("unblockable")
	side_swing = randf() < 0.4
	windup_time = Config.enemy_windup * Config.d("reaction")
	if unblockable:
		windup_time += 0.15
		rig.set_glow(Color(1.0, 0.08, 0.04))
	if side_swing:
		rig.windup_side(-1.0, windup_time)
	else:
		rig.windup_overhead(windup_time)


func _windup(delta: float, dir: Vector3) -> void:
	_face(dir, delta, 6.0)
	_steer(Vector3.ZERO, delta)
	if t >= windup_time:
		state = S.STRIKE
		t = 0.0
		if side_swing:
			rig.strike_side(-1.0, IMPACT_DELAY)
		else:
			rig.strike_overhead(IMPACT_DELAY)


func _strike(delta: float, dir: Vector3, dist: float) -> void:
	var fwd := -global_transform.basis.z
	var speed := 4.0 if dist > 1.6 else 0.0
	_steer(fwd * speed, delta, 20.0)
	if t >= IMPACT_DELAY and not impact_done:
		impact_done = true
		_impact()
		if state != S.STRIKE:
			return
	if t >= IMPACT_DELAY + 0.1:
		state = S.RECOVER
		t = 0.0
		_release_token()
		charging = false


func _impact() -> void:
	var to := player.threat_position() - global_position
	to.y = 0.0
	if to.length() > REACH:
		return        # whiff: player moved out of range
	var fwd := -global_transform.basis.z
	if rad_to_deg(fwd.angle_to(to.normalized())) > 70.0:
		return
	var result := player.receive_attack(self, unblockable, Config.enemy_damage)
	if result == "parried":
		get_parried()


func _recover(delta: float) -> void:
	_steer(Vector3.ZERO, delta)
	if t >= Config.enemy_recover / Config.d("aggression"):
		_back_to_idle()


func _back_to_idle() -> void:
	state = S.APPROACH
	unblockable = false
	charging = false
	rig.clear_glow()
	rig.pose_idle(0.3)
	cooldown = randf_range(1.5, 3.5) / Config.d("aggression")


func get_parried() -> void:
	_release_token()
	charging = false
	unblockable = false
	state = S.STAGGER
	t = 0.0
	rig.clear_glow()
	rig.pose_staggered()
	rig.flash(Color(1.0, 0.85, 0.3), 0.4)
	var fwd := -global_transform.basis.z
	velocity = Vector3(-fwd.x * 3.0, velocity.y, -fwd.z * 3.0)


func _stagger(delta: float) -> void:
	_steer(Vector3.ZERO, delta, 6.0)
	if t >= Config.enemy_stagger:
		_back_to_idle()
		cooldown = 0.8


## A hit on a staggered (parried) enemy is a guaranteed kill.
func take_hit(dmg: float) -> void:
	if state == S.DEAD:
		return
	rig.flash(Color(1, 1, 1), 0.15)
	if state == S.STAGGER:
		dmg = health
	health -= dmg
	var away := global_position - player.global_position
	away.y = 0.0
	away = away.normalized()
	velocity += Vector3(away.x * 3.0, 0.0, away.z * 3.0)
	if health <= 0.0:
		_die()


func _die() -> void:
	state = S.DEAD
	_release_token()
	remove_from_group("enemies")
	_col.set_deferred("disabled", true)
	rig.clear_glow()
	rig.die_anim()
	died.emit(self)
	get_tree().create_timer(2.0).timeout.connect(queue_free)


func _release_token() -> void:
	if has_token:
		has_token = false
		director.release_attack_token()
