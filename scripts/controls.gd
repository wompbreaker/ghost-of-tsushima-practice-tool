extends Node
## Input layer (autoload "Controls"). All gameplay reads Godot Input Map actions,
## never raw keys, so rebinding (and a future gamepad) only changes bindings here.

signal pause_changed(paused: bool)


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_register_defaults()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pause"):
		set_paused(not get_tree().paused)
		get_viewport().set_input_as_handled()


func set_paused(paused: bool) -> void:
	get_tree().paused = paused
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if paused else Input.MOUSE_MODE_CAPTURED
	pause_changed.emit(paused)


func capture_mouse(on: bool) -> void:
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED if on else Input.MOUSE_MODE_VISIBLE


## Replace all bindings of an action. The rebinding menu (milestone 7) will call this.
func rebind(action: String, event: InputEvent) -> void:
	InputMap.action_erase_events(action)
	InputMap.action_add_event(action, event)


func _register_defaults() -> void:
	_key("move_forward", KEY_W)
	_key("move_back", KEY_S)
	_key("move_left", KEY_A)
	_key("move_right", KEY_D)
	_mouse("light_attack", MOUSE_BUTTON_LEFT)
	_mouse("heavy_attack", MOUSE_BUTTON_RIGHT)
	_key("block", KEY_SHIFT)
	_key("dodge", KEY_SPACE)
	_key("lock_on", KEY_TAB)
	_mouse("lock_on", MOUSE_BUTTON_MIDDLE)
	_key("lock_switch", KEY_E)
	_key("stance_1", KEY_1)
	_key("stance_2", KEY_2)
	_key("stance_3", KEY_3)
	_key("stance_4", KEY_4)
	_key("reset", KEY_R)
	_key("pause", KEY_ESCAPE)
	_key("toggle_infinite_health", KEY_F1)
	_key("toggle_slow_motion", KEY_F2)
	_key("cycle_difficulty", KEY_F3)
	_key("enemy_count_down", KEY_F4)
	_key("enemy_count_up", KEY_F5)
	# Gamepad: add InputEventJoypadButton / InputEventJoypadMotion bindings here later.


func _ensure(action: String) -> void:
	if not InputMap.has_action(action):
		InputMap.add_action(action)


func _key(action: String, keycode: Key) -> void:
	_ensure(action)
	var ev := InputEventKey.new()
	ev.physical_keycode = keycode
	InputMap.action_add_event(action, ev)


func _mouse(action: String, button: MouseButton) -> void:
	_ensure(action)
	var ev := InputEventMouseButton.new()
	ev.button_index = button
	InputMap.action_add_event(action, ev)
