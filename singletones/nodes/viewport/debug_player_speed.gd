extends Label

const PLAYER_STATS := "%d\n%.2f\n%.2f\n%d\n%.2f\n%.2f\n%.2f\n%.2f\n%.1f"

var _last_seed: int

func _ready() -> void:
	hide()
	if !OS.get_cmdline_user_args().has("--speedrun-stats"):
		set_physics_process(false)
		queue_free()
		return
	_log_seed(Thunder.rng.rng_inst.seed)
	show()

func _log_seed(value: int) -> void:
	_last_seed = value
	print("[Speedrun Stats] Thunder RNG seed: %d" % value)

func _physics_process(_delta: float) -> void:
	var rng := Thunder.rng.rng_inst
	if rng.seed != _last_seed:
		_log_seed(rng.seed)
	var pl := Thunder._current_player
	if !is_instance_valid(pl):
		text = "%d\n--" % rng.state
		return
	var real_vel = pl.get_real_velocity()
	text = PLAYER_STATS % [
		rng.state,
		pl.speed.x, pl.speed.y, Thunder.autosplitter.il_frame,
		real_vel.x, real_vel.y,
		pl.global_position.x, pl.global_position.y,
		pl.get("ghost_speed_y")
	]
