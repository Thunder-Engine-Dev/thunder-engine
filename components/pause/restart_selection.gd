extends MenuSelection

@onready var pause: Control = $"../.."
@onready var player: Player = Thunder._current_player
var can_restart: bool = true
var is_dead: bool = false
var _check_for_lives: bool = true

func _ready() -> void:
	Scenes.scene_ready.connect(_reset)

func _reset() -> void:
	is_dead = false
	modulate.v = 1
	can_restart = false

func _player_died() -> void:
	is_dead = true
	_check_for_lives = player.death_check_for_lives

func _physics_process(delta):
	player = Thunder._current_player
	var restart_enabled: bool = (
		is_instance_valid(Scenes.current_scene) &&
		&"enable_restart_in_pause" in Scenes.current_scene &&
		Scenes.current_scene.enable_restart_in_pause
	)
	if player && restart_enabled && !player.died.is_connected(_player_died):
		player.died.connect(_player_died, CONNECT_ONE_SHOT)
	
	if !get_tree().paused: return

	if is_dead:
		can_restart = restart_enabled && !Thunder.is_game_over_on_death(_check_for_lives)
	else:
		can_restart = restart_enabled && is_instance_valid(player) && !player.completed
	modulate.v = 1.0 if can_restart else 0.5
	super(delta)
	

func _handle_select(mouse_input: bool = false) -> void:
	if !can_restart: return
	if is_dead:
		Audio.stop_all_sounds()
		super()
		Thunder.prepare_player_respawn()
		Scenes.current_scene.restart()
		is_dead = false
		Scenes.custom_scenes.pause._no_unpause = false
		pause.toggle()
		return
	if !player: return
	super()
	Scenes.custom_scenes.pause._no_unpause = false
	pause.toggle()
	player.die()
