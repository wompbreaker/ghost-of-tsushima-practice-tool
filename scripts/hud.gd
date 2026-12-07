class_name Hud
extends CanvasLayer
## Practice HUD: health, stance, counters, timing feedback, controls cheat-sheet.

var player: Player
var _health: ProgressBar
var _stance: Label
var _status: Label
var _stats: Label
var _feedback: Label
var _pause: Label
var _fb_left := 0.0

const HELP := "WASD move    Mouse camera\nLMB light attack    RMB heavy attack\nShift (hold) block / parry    Space dodge\nTab or MMB lock-on    E switch target\n1-4 stance (Stone / Water / Wind / Moon)\nR reset    Esc pause\nF1 infinite HP    F2 slow-mo    F3 difficulty    F4/F5 enemies -/+"


func _ready() -> void:
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)

	_health = ProgressBar.new()
	_health.position = Vector2(24, 24)
	_health.size = Vector2(320, 18)
	_health.show_percentage = false
	root.add_child(_health)

	_stance = _label(root, 20, HORIZONTAL_ALIGNMENT_LEFT)
	_stance.position = Vector2(24, 48)
	_status = _label(root, 16, HORIZONTAL_ALIGNMENT_LEFT)
	_status.position = Vector2(24, 80)

	_stats = _label(root, 18, HORIZONTAL_ALIGNMENT_RIGHT)
	_stats.anchor_left = 1.0
	_stats.anchor_right = 1.0
	_stats.offset_left = -320.0
	_stats.offset_right = -24.0
	_stats.offset_top = 24.0

	_feedback = _label(root, 34, HORIZONTAL_ALIGNMENT_CENTER)
	_feedback.anchor_right = 1.0
	_feedback.offset_top = 150.0
	_feedback.offset_bottom = 210.0

	var help := _label(root, 14, HORIZONTAL_ALIGNMENT_LEFT)
	help.text = HELP
	help.anchor_top = 1.0
	help.anchor_bottom = 1.0
	help.offset_left = 24.0
	help.offset_right = 700.0
	help.offset_top = -170.0
	help.offset_bottom = -16.0
	help.modulate = Color(1, 1, 1, 0.65)

	_pause = _label(root, 48, HORIZONTAL_ALIGNMENT_CENTER)
	_pause.text = "PAUSED  (Esc to resume)"
	_pause.anchor_right = 1.0
	_pause.anchor_top = 0.4
	_pause.anchor_bottom = 0.6
	_pause.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_pause.visible = false

	player.feedback.connect(_on_feedback)
	Controls.pause_changed.connect(func(p: bool) -> void: _pause.visible = p)


func _label(parent: Control, size: int, align: HorizontalAlignment) -> Label:
	var l := Label.new()
	l.horizontal_alignment = align
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_constant_override("outline_size", 6)
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(l)
	return l


func _on_feedback(text: String, kind: int, duration: float) -> void:
	_feedback.text = text
	var c := Color(1, 1, 1)
	if kind == 1:
		c = Color(0.45, 1.0, 0.55)
	elif kind == 2:
		c = Color(1.0, 0.42, 0.36)
	_feedback.add_theme_color_override("font_color", c)
	_feedback.modulate.a = 1.0
	_fb_left = duration


func _process(delta: float) -> void:
	_health.max_value = player.max_health
	_health.value = player.health
	var lock := "  [LOCKED]" if player.lock_enabled else ""
	_stance.text = "%s Stance%s" % [Player.STANCE_NAMES[player.stance], lock]
	_status.text = "Difficulty: %s   Enemies: %d   Infinite HP: %s   Slow-mo: %s" % [
		Config.difficulty, Config.enemy_count,
		"On" if Config.infinite_health else "Off",
		"On" if Config.slow_motion else "Off"]
	var s := player.stats
	_stats.text = "Perfect parries: %d\nPerfect dodges: %d\nBlocks (not parried): %d\nHits taken: %d\nHits landed: %d\nKills: %d" % [
		s["parries"], s["dodges"], s["blocks"], s["hits_taken"], s["hits_landed"], s["kills"]]
	if _fb_left > 0.0:
		_fb_left -= delta / maxf(Engine.time_scale, 0.05)
		_feedback.modulate.a = clampf(_fb_left / 0.4, 0.0, 1.0)
