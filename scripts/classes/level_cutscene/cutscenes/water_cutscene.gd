extends Node

@onready var player: Player = Thunder._current_player
@onready var jump_marker = $JumpMarker
var _player_speed: float = 150
var has_jumped: bool

func _ready() -> void:
	await get_parent().ready
	player = Thunder._current_player
	if !is_instance_valid(player):
		set_physics_process(false)
		return
	player.completed = true


func _physics_process(delta: float) -> void:
	if !is_instance_valid(player):
		set_physics_process(false)
		return
	player.speed.x = _player_speed
	
	if player.global_position.x > 360:
		_player_speed = move_toward(_player_speed, 100, delta * 80)
	
	if !has_jumped && player.global_position.x > jump_marker.global_position.x:
		player.jump(-500)
		player.coyote_time = 0.0
		var _sndfx: AudioStream = player.suit.physics_config.sound_jump[randi_range(0, len(player.suit.physics_config.sound_jump) - 1)]
		Audio.play_sound(_sndfx, player, false)
		has_jumped = true
	
	if player.global_position.y > 600:
		Scenes.current_scene._start_transition()
