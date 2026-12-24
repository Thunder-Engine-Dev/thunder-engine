extends Node2D

const LoopOffsetBehaviorScript = preload("uid://cdwp13k80fepv")

@export var speed: float = 40
@export var faster_ex: int = 15
@export var dots: PackedScene
@export var x: PackedScene = preload("res://engine/scenes/map/prefabs/x.tscn")

var direction: Vector2
var reached: bool = false

var current_marker: MapPlayerMarker

var ex: int = 1
var is_faster: bool = false
var fast_forwarding: bool = false
var _resume_frame: int = -1

var loop_offset_behavior_script: GDScript

@onready var map = Scenes.current_scene
@onready var player: AnimatedSprite2D = $Player
@onready var camera: Camera2D = $Camera2D
@onready var bubbles = $Player/bubbles

func _ready() -> void:
	Scenes.custom_scenes.pause.unpaused.connect(_on_pause_unpaused)
	# Sets powerup state to sprite
	var _suit: PlayerSuit
	if Thunder._current_player_state != null:
		_suit = Thunder._current_player_state
	else:
		_suit = CharacterManager.get_suit("small")
	player.sprite_frames = SkinsManager.apply_player_skin(_suit).duplicate()
	
	loop_offset_behavior_script = ByNodeScript.activate_script(LoopOffsetBehaviorScript, player, {suit = _suit.name})
	player.play(&"walk")
	player.sprite_frames.set_animation_loop_mode(&"walk", SpriteFrames.LoopMode.LOOP_LINEAR)
	
	await get_tree().physics_frame
	if !current_marker:
		initial_pos.call_deferred()


func initial_pos() -> void:
	var first_space = Scenes.current_scene.get_first_marker_space()
	var first_marker = first_space.get_first_marker()
	current_marker = first_marker


func _physics_process(delta: float) -> void:
	if !reached:
		for i in range(ex):
			move(delta)
	
	animate()
	
	if reached: return
	_process_fastforward(delta)


func _on_pause_unpaused() -> void:
	if Input.is_action_just_pressed(&"ui_accept"):
		_resume_frame = Engine.get_physics_frames()


func _process_fastforward(delta) -> void:
	if !is_faster && Engine.get_physics_frames() != _resume_frame:
		if Input.is_action_just_pressed(&"m_jump") || Input.is_action_just_pressed(&"m_attack"):
			is_faster = true
			map.player_fast_forwarded.emit()
	
	if is_faster:
		ex = min(ex + ex, faster_ex)


func move(delta: float) -> void:
	if current_marker != null:
		# If it level player doll stops at marker
		if global_position.is_equal_approx(current_marker.global_position):
			global_position = current_marker.global_position
			reached = true # When done movement we can show start label and etc.
			
		if !reached:
			var old_pos: Vector2 = position
			position = position.move_toward(current_marker.position, speed * delta)
			direction = old_pos.direction_to(position)
			if !is_zero_approx(direction.x):
				player.flip_h = direction.x < 0.0
		
		if current_marker.is_level() && reached:
			map.to_level = Scenes.get_scene_path(current_marker.level)
			current_marker.level_reached.emit()
			
		
		if !current_marker.is_level() && reached:
			current_marker = current_marker.get_next_marker()
			reached = false


func animate() -> void:
	if player.animation == &"swim":
		player.speed_scale = 1
		bubbles.emitting = true
		return
	if !reached:
		player.speed_scale = 3
		bubbles.emitting = false
	else:
		player.speed_scale = 1


func _on_hitbox_area_entered(area: Area2D) -> void:
	var par = area.get_parent()
	if par.is_in_group(&"map_dot"):
		par.is_appearing = true
		par.appear_sec = (12 / speed) / ex
