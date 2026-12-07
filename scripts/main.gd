class_name Main
extends Node3D
## Builds the arena, spawns the player and enemies, and acts as the enemy
## director (attack tokens limit how many enemies attack at once).

const ARENA_RADIUS := 20.0
const WALK_LIMIT := 18.5

var player: Player
var cam_rig: CameraRig
var hud: Hud
var marker: MeshInstance3D
var attackers_active := 0
var max_attackers := 1
var respawn_timer := -1.0


func _ready() -> void:
	_build_environment()
	_build_arena()
	player = Player.new()
	add_child(player)
	cam_rig = CameraRig.new()
	add_child(cam_rig)
	cam_rig.player = player
	player.cam_rig = cam_rig
	hud = Hud.new()
	hud.player = player
	add_child(hud)
	_build_marker()
	Controls.capture_mouse(true)
	reset_session()


# ------------------------------------------------------------------ session
func reset_session() -> void:
	for n in get_tree().get_nodes_in_group("enemies"):
		n.remove_from_group("enemies")
		n.set_physics_process(false)    # or it ticks once more and can take a token or hit
		n.queue_free()
	attackers_active = 0
	respawn_timer = -1.0
	player.reset()
	cam_rig.yaw = 0.0
	cam_rig.pitch = -0.3
	spawn_wave()


func spawn_wave() -> void:
	var count := Config.enemy_count
	max_attackers = mini(int(Config.d("tokens")), count)
	var offset := randf() * TAU
	for i in count:
		var e := Enemy.new()
		e.player = player
		e.director = self
		var a := offset + TAU * float(i) / float(count)
		e.position = Vector3(cos(a) * 10.0, 0.1, sin(a) * 10.0)
		e.died.connect(_on_enemy_died)
		add_child(e)
	player.target = null


func _on_enemy_died(_e: Enemy) -> void:
	player.stats["kills"] += 1
	if get_tree().get_nodes_in_group("enemies").is_empty():
		respawn_timer = 3.0


# ------------------------------------------------------------------ director
func request_attack_token(_e: Enemy) -> bool:
	if attackers_active < max_attackers:
		attackers_active += 1
		return true
	return false


func release_attack_token() -> void:
	attackers_active = maxi(attackers_active - 1, 0)


# ------------------------------------------------------------------ loop / input
func _process(delta: float) -> void:
	if respawn_timer > 0.0:
		respawn_timer -= delta
		if respawn_timer <= 0.0:
			respawn_timer = -1.0
			spawn_wave()
	marker.visible = player.has_target()
	if marker.visible:
		marker.global_position = player.target.global_position + Vector3(0.0, 2.6, 0.0)


func _physics_process(_delta: float) -> void:
	for n in get_tree().get_nodes_in_group("fighters"):
		var p: Vector3 = n.global_position
		var flat := Vector2(p.x, p.z)
		if flat.length() > WALK_LIMIT:
			flat = flat.normalized() * WALK_LIMIT
			n.global_position = Vector3(flat.x, p.y, flat.y)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("reset"):
		reset_session()
	elif event.is_action_pressed("cycle_difficulty"):
		Config.cycle_difficulty()
		reset_session()
	elif event.is_action_pressed("enemy_count_up"):
		Config.enemy_count = clampi(Config.enemy_count + 1, 1, 8)
		reset_session()
	elif event.is_action_pressed("enemy_count_down"):
		Config.enemy_count = clampi(Config.enemy_count - 1, 1, 8)
		reset_session()
	elif event.is_action_pressed("toggle_infinite_health"):
		Config.infinite_health = not Config.infinite_health
	elif event.is_action_pressed("toggle_slow_motion"):
		Config.set_slow_motion(not Config.slow_motion)


# ------------------------------------------------------------------ world building
func _mat(c: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = 0.95
	return m


func _build_environment() -> void:
	var sky_mat := ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Color(0.45, 0.55, 0.68)
	sky_mat.sky_horizon_color = Color(0.82, 0.78, 0.72)
	sky_mat.ground_horizon_color = Color(0.82, 0.78, 0.72)
	sky_mat.ground_bottom_color = Color(0.3, 0.3, 0.28)
	var sky := Sky.new()
	sky.sky_material = sky_mat
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.fog_enabled = true
	env.fog_light_color = Color(0.78, 0.75, 0.7)
	env.fog_density = 0.006
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50.0, -30.0, 0.0)
	sun.light_color = Color(1.0, 0.93, 0.82)
	sun.shadow_enabled = true
	add_child(sun)


func _build_arena() -> void:
	var ground := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var cs := CylinderShape3D.new()
	cs.radius = ARENA_RADIUS + 4.0
	cs.height = 1.0
	shape.shape = cs
	shape.position.y = -0.5
	ground.add_child(shape)
	var mesh := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = ARENA_RADIUS + 4.0
	cm.bottom_radius = ARENA_RADIUS + 4.0
	cm.height = 1.0
	mesh.mesh = cm
	mesh.position.y = -0.5
	mesh.material_override = _mat(Color(0.33, 0.40, 0.24))
	ground.add_child(mesh)
	add_child(ground)

	var ring := MeshInstance3D.new()   # lighter dueling circle
	var rm := CylinderMesh.new()
	rm.top_radius = 12.0
	rm.bottom_radius = 12.0
	rm.height = 0.04
	ring.mesh = rm
	ring.position.y = 0.02
	ring.material_override = _mat(Color(0.62, 0.56, 0.42))
	add_child(ring)

	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var bamboo := _mat(Color(0.45, 0.58, 0.3))
	for i in 56:
		var a := TAU * float(i) / 56.0 + rng.randf_range(-0.05, 0.05)
		var r := ARENA_RADIUS + rng.randf_range(-0.5, 2.5)
		var h := rng.randf_range(7.0, 11.0)
		var stalk := MeshInstance3D.new()
		var sm := CylinderMesh.new()
		sm.top_radius = 0.09
		sm.bottom_radius = 0.11
		sm.height = h
		stalk.mesh = sm
		stalk.position = Vector3(cos(a) * r, h * 0.5, sin(a) * r)
		stalk.material_override = bamboo
		add_child(stalk)


func _build_marker() -> void:
	marker = MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 0.1
	sm.height = 0.2
	marker.mesh = sm
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(1.0, 0.9, 0.3)
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	marker.material_override = m
	marker.visible = false
	add_child(marker)
