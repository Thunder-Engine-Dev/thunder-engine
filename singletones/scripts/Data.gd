extends Node

## Singleton that stores general data in the game

## Defines enemies' type of receiving attack
const ATTACKERS: Dictionary = {
	head = &"head",
	starman = &"starman",
	shell = &"shell",
	fireball = &"fireball",
	beetroot = &"beetroot",
	iceball = &"iceball",
	iceblock = &"iceblock",
	hammer = &"hammer",
	boomerang = &"boomerang",
	lava = &"lava",
}

var LIFE_SOUND = preload("res://engine/objects/players/prefabs/sounds/1up.wav")

## Defines player's basic power-up status
enum PLAYER_POWER {
	SMALL, ## Self-explanable, e.g. small Mario
	SUPER, ## e.g. big Mario
	FULL   ## e.g. fire Mario
}

## Defines which type a projectile belongs to.[br]
## Projectiles can be items thrown, or items with damage
enum PROJECTILE_BELONGS {
	PLAYER, ## Player thrown and attacks enemies
	ENEMY ## Enemy thrown and attacks players
}

## Defines basic information of a player
var values: Dictionary = {
	lives = -1,
	score = 0,
	prev_score = 0,
	coins = 0,
	time = -1,
	checkpoint = -1,
	checked_cps = [],
	onetime_blocks = true,
	stopwatch = 0.0,
}

## Internal values that require preservation between scenes, but don't have to be saved.
## If inside "custom_saved_values", then they are saved in the suspended profile.
## It is adviced not to erase/replace the whole Dictionary. (custom_saved_values can be replaced)
var technical_values: Dictionary = {
	impulse_progress_continue = false,
	remaining_continues = ProjectSettings.get_setting(
		"application/thunder_settings/player/gameover_continues", -1
	),
	custom_saved_values = {}
}

@warning_ignore("unused_private_class_variable")
@onready var _default_values: Dictionary = values.duplicate(true)

signal coin_added
signal coin_added_arg(amount: int)
signal score_added
signal score_added_arg(amount: int)
signal life_added
signal life_added_arg(amount: int)
signal checkpoint_set
signal checkpoint_set_arg(to_id: int)
signal stopwatch_activated
signal stopwatch_cancelled
signal values_reset

const SAVE_COUNTERS := ["coins", "lives", "score", "prev_score", "checkpoint", "deaths"]

var life_on_hundred_coins: bool = true

## JSON numbers are floats. Reject fractions and overflow before converting counters.
func is_save_integer(value: Variant) -> bool:
	return value is int || (value is float && value >= -(2.0 ** 63) && value < 2.0 ** 63 && value == floorf(value))


func valid_saved_values(saved: Variant) -> bool:
	if !(saved is Dictionary) || !saved.has_all(["coins", "lives"]):
		return false
	for key in SAVE_COUNTERS:
		if saved.has(key) && !is_save_integer(saved[key]):
			return false
	var checked = saved.get("checked_cps", [])
	return (checked is Array && checked.all(is_save_integer)
		&& saved.get("onetime_blocks", true) is bool
		&& typeof(saved.get("stopwatch", 0.0)) in [TYPE_INT, TYPE_FLOAT]
		&& typeof(saved.get("time", -1)) in [TYPE_INT, TYPE_FLOAT])


## Preserve fractional timers and custom values, including those from minigames.
func restore_saved_values(saved: Dictionary) -> void:
	if !valid_saved_values(saved):
		return
	saved.merge(_default_values.duplicate(true))
	for key in SAVE_COUNTERS:
		if saved.has(key):
			saved[key] = int(saved[key])
	if is_save_integer(saved.time):
		saved.time = int(saved.time)
	for i in saved.checked_cps.size():
		saved.checked_cps[i] = int(saved.checked_cps[i])


func add_coin(amount: int = 1) -> void:
	coin_added.emit()
	var total := int(values.coins) + amount
	values.coins = total
	if total >= 100 && life_on_hundred_coins:
		@warning_ignore("integer_division")
		var extra_lives := total / 100
		values.coins = total % 100
		# Thunder.add_lives accepts at most ten lives per call.
		while extra_lives > 0:
			var count := mini(extra_lives, 10)
			Thunder.add_lives(count)
			extra_lives -= count
		var _sfx = CharacterManager.get_sound_replace(LIFE_SOUND, LIFE_SOUND, "1up", false)
		Audio.play_1d_sound(_sfx, false)
		if is_instance_valid(Thunder._current_hud):
			Thunder._current_hud.pulse_label(Thunder._current_hud.coins)
	coin_added_arg.emit(amount)


func add_score(amount: int) -> void:
	score_added.emit()
	values.score = int(values.score) + amount
	score_added_arg.emit(amount)


func add_lives(amount: int = 1) -> void:
	life_added.emit()
	values.lives = int(values.lives) + amount
	life_added_arg.emit(amount)


func reset_all_values() -> void:
	values_reset.emit()
	Thunder._current_player_state = null
	Thunder._current_player_state_path = ""
	values = _default_values.duplicate(true)
