extends Powerup

@export var starman_duration: float = 10
@export var starman_music: AudioStream = Player.STARMAN_MUSIC

@onready var player = Thunder._current_player
@onready var _first_jump: bool = true

func _physics_process(delta: float) -> void:
	super(delta)
	if is_on_floor():
		jump(175 if _first_jump else 250)
		_first_jump = false
	if !appear_distance:
		$Sprite.speed_scale = 5

func collect() -> void:
	if appear_distance: return
	
	if score > 0:
		ScoreText.new(str(score), self)
		Data.add_score(score)
	
	queue_free()
	
	Audio.play_sound(pickup_powerup_sound, self, false, {pitch = sound_pitch})
	player.starman(starman_duration, starman_music)
