extends Node
## Global tuning data (autoload "Config").
## Every timing window lives here so the "feel" can be tuned without touching
## combat code. All values are best-guess approximations, in seconds.

const DIFFICULTY_ORDER := ["Easy", "Normal", "Hard", "Lethal"]
const DIFFICULTIES := {
	# window_scale: multiplies parry/dodge windows (smaller = harder)
	# aggression:   multiplies how often enemies attack
	# reaction:     multiplies enemy wind-up time (smaller = less time to react)
	# damage:       multiplies damage taken
	# unblockable:  chance an attack is a red-flash unblockable
	# tokens:       max enemies allowed to attack at the same time
	"Easy":   {"window_scale": 1.5, "aggression": 0.7, "reaction": 1.3, "damage": 0.6, "unblockable": 0.10, "tokens": 1},
	"Normal": {"window_scale": 1.0, "aggression": 1.0, "reaction": 1.0, "damage": 1.0, "unblockable": 0.20, "tokens": 1},
	"Hard":   {"window_scale": 0.8, "aggression": 1.3, "reaction": 0.85, "damage": 1.3, "unblockable": 0.30, "tokens": 2},
	"Lethal": {"window_scale": 0.6, "aggression": 1.7, "reaction": 0.7, "damage": 1.8, "unblockable": 0.40, "tokens": 3},
}

var difficulty := "Normal"
var enemy_count := 1
var infinite_health := false
var slow_motion := false
var mouse_sensitivity := 0.0025

# --- Player timing ---
var parry_window_base := 0.20     # block raised <= this long before impact = perfect parry
var dodge_iframes_base := 0.30    # invulnerable this long after pressing dodge
var dodge_duration := 0.55
var dodge_direction_grace := 0.08  # a direction pressed this soon after dodge still steers it
var counter_window := 1.2         # time to land a counter after a perfect dodge
var light := {"windup": 0.12, "active": 0.10, "recover": 0.28, "damage": 25.0, "range": 2.6, "cone": 70.0}
var heavy := {"windup": 0.30, "active": 0.12, "recover": 0.55, "damage": 50.0, "range": 2.8, "cone": 80.0}

# --- Enemy timing ---
var enemy_windup := 0.85
var enemy_recover := 0.8
var enemy_stagger := 1.6
var enemy_damage := 20.0
var enemy_charge_timeout := 4.0    # gives up the attack turn if it can't get in range by then


func d(key: String) -> float:
	return float(DIFFICULTIES[difficulty][key])


func parry_window() -> float:
	return parry_window_base * d("window_scale")


func dodge_iframes() -> float:
	return dodge_iframes_base * d("window_scale")


func cycle_difficulty() -> void:
	var i := DIFFICULTY_ORDER.find(difficulty)
	difficulty = DIFFICULTY_ORDER[(i + 1) % DIFFICULTY_ORDER.size()]


func set_slow_motion(on: bool) -> void:
	slow_motion = on
	Engine.time_scale = 0.35 if on else 1.0
