extends GravityBody2D

signal activated
signal timed_out

const P_SWITCH_RUNOUT = preload("res://engine/objects/p_switch/p_switch_runout.wav")
const P_SWITCH_METADATA = "P_SWITCH_COUNT"

@export var is_once: bool
@export var source_coins: Array[PackedScene] = [preload("res://engine/objects/items/coin/coin.tscn")]
@export var source_bricks: Array[PackedScene] = [preload("res://engine/objects/bumping_blocks/brick/brick.tscn")]
@export var explosion_effect: PackedScene = preload("res://engine/objects/effects/smoke/smoke.tscn")
@export var p_switch_music = preload("res://engine/objects/p_switch/p_switch_music.ogg")
@export var p_switch_activation_sound = preload("res://engine/objects/core/checkpoint/sounds/switch.wav")
## When enabled, adding [Control] nodes as children will act as a working area for this P-Switch,
## toggling coins and bricks only in the area covered by [Control] child nodes.
@export var use_control_children_as_working_area: bool = true

@onready var collision_shape: CollisionShape2D = $Collision
@onready var collision_shape_stomped: CollisionShape2D = $Collision2
@onready var collision_shape_activator: CollisionShape2D = $Activator/CollisionShape2D
@onready var sprite: AnimatedSprite2D = $Sprite
@onready var duration: Timer = $Duration

@export var appear_distance: float = 32
@export var appear_speed: float = 0.5
@export var appear_visible: float = 28

var _music_faded: int = 0

func _physics_process(delta: float) -> void:
	if !appear_distance:
		motion_process(delta)
		modulate.a = 1
		z_index = 0
	else:
		appear_process(Thunder.get_delta(delta))
		z_index = -1
	
	if !duration.is_stopped() && \
		duration.time_left > 0.0 && \
		duration.time_left < 2 && \
		_music_faded == 0 && \
		_metadata_get_p_count() <= 1:
			_music_faded = 1
			var _snd = CharacterManager.get_sound_replace(P_SWITCH_RUNOUT, P_SWITCH_RUNOUT, "bonus_run_out", false)
			Audio.play_1d_sound(_snd, false)
	
	if !duration.is_stopped() && \
		duration.time_left > 0.0 && \
		duration.time_left < 1.5 && \
		_music_faded < 2 && \
		_metadata_get_p_count() <= 1:
			_music_faded = 2
			var pl: Player = Thunder._current_player
			if pl && !pl.is_starman():
				Audio.stop_music_channel(98, true)


func appear_process(delta: float) -> void:
	appear_distance = max(appear_distance - appear_speed * delta, 0)
	modulate.a = 0.01 if (appear_distance > appear_visible) else 1.0
	position -= Vector2(0, appear_speed).rotated(global_rotation) * delta


func active() -> void:
	collision_shape.set_deferred(&"disabled", true)
	collision_shape_stomped.set_deferred(&"disabled", false)
	collision_shape_activator.set_deferred(&"disabled", true)
	
	sprite.play(&"activated")
	var _sfx = CharacterManager.get_sound_replace(
		p_switch_activation_sound, p_switch_activation_sound, "p_switch_activate", false
	)
	Audio.play_sound(_sfx, self)
	duration.start()
	
	if _metadata_get_p_count() <= 0:
		_swap_coins_and_bricks.call_deferred()
	_metadata_add_p_count(1)
	
	if is_once:
		await get_tree().create_timer(1.5, false, true).timeout
		NodeCreator.prepare_2d(explosion_effect, self).bind_global_transform(Vector2.UP * 16).create_2d()
		set_deferred("collision", false)
		$Sprite.visible = false
		collision_shape_stomped.set_deferred(&"disabled", true)
		gravity_scale = 0


func _on_activation(player: Player) -> void:
	if !duration.is_stopped(): return
	
	_music_faded = 0
	var mus_loader = Scenes.current_scene.get_node_or_null("MusicLoader")
	if !mus_loader: return
	mus_loader.play_immediately = false
	mus_loader.pause_music()
	for i in Audio._music_tweens:
		i.kill()
	Audio._music_tweens.clear()
	if Audio._music_channels.has(98) && is_instance_valid(Audio._music_channels[98]):
		_stop_music()
	if !is_instance_valid(player): return
	if !player.died.is_connected(_stop_music):
		player.died.connect(_stop_music, CONNECT_ONE_SHOT)
	activated.emit()
	active()
	var _snd = CharacterManager.get_sound_replace(p_switch_music, p_switch_music, "p_switch", false)
	Audio.play_music(_snd, 98, { volume = 0 }, false, false)


func _on_duration_timeout() -> void:
	_metadata_add_p_count(-1)
	if sprite.animation == &"default":
		return
	if !is_once:
		collision_shape.set_deferred(&"disabled", false)
		collision_shape_stomped.set_deferred(&"disabled", true)
		collision_shape_activator.set_deferred(&"disabled", false)
	timed_out.emit()
	sprite.play(&"default")
	if _metadata_get_p_count() <= 0:
		_swap_coins_and_bricks.call_deferred()
		_stop_music()
	if !duration.is_stopped():
		duration.stop()
	
	var player = Thunder._current_player
	if !is_instance_valid(player): return
	if player.completed: return
	if _metadata_get_p_count() > 0: return
	if player.died.is_connected(_stop_music):
		player.died.disconnect(_stop_music)
	_music_faded = 0
	var mus_loader = Scenes.current_scene.get_node_or_null("MusicLoader")
	if !mus_loader: return
	if mus_loader.is_paused:
		mus_loader.play_immediately = true
		mus_loader.unpause_music()
	elif !mus_loader.buffer.is_empty():
		mus_loader.play_immediately = true
		mus_loader.play_buffered()
		print("Played buffered")


func _stop_music() -> void:
	Audio.stop_music_channel(98, false)


func _swap_coins_and_bricks() -> void:
	var rects: Array[Rect2]
	if use_control_children_as_working_area:
		for rect in get_children():
			if rect is Control:
				rects.append(rect.get_global_rect())
	
	# Coins -> bricks
	var new_bricks: Array[Node2D] = []
	for i in get_tree().get_nodes_in_group(&"coin"):
		if !i is Node2D:
			continue
		
		if use_control_children_as_working_area && (rects && !rects.any(
			func(rect):
				return rect.has_point(i.global_position)
		)):
			continue
		
		var brick: PackedScene = null
		for j in source_coins:
			if i.scene_file_path == j.resource_path:
				brick = source_bricks[source_coins.find(j)]
				break
		
		if !is_instance_valid(brick):
			continue
		var new_brick = brick.instantiate()
		new_brick.global_transform = i.global_transform
		Scenes.current_scene.add_child(new_brick)
		# Prevents newly created brick from turning into a coin
		new_brick.remove_from_group(&"brick")
		new_brick.add_to_group.call_deferred(&"brick")
		new_bricks.append(new_brick)
		i.queue_free()
	
	# Bricks -> coins
	for k in get_tree().get_nodes_in_group(&"brick"):
		if !k is Node2D:
			continue
		
		if use_control_children_as_working_area && (rects && !rects.any(
			func(rect):
				return rect.has_point(k.global_position)
		)):
			continue
		
		var coin: PackedScene = null
		if &"result" in k && k.result != null: continue
		for l in source_bricks:
			if k.scene_file_path == l.resource_path:
				coin = source_coins[source_bricks.find(l)]
				break
		
		if !is_instance_valid(coin):
			continue
		var new_coin = coin.instantiate()
		new_coin.global_transform = k.global_transform
		Scenes.current_scene.add_child(new_coin)
		k.queue_free()

## Function that adds the specified amount to the current scene's P-Count metadata.
## P-Count should be used to check how many P-Switches are currently active.
func _metadata_add_p_count(amount: int = 1) -> void:
	var new_metadata: int = _metadata_get_p_count() + amount
	if new_metadata < 0: new_metadata = 0
	Scenes.current_scene.set_meta(P_SWITCH_METADATA, new_metadata)

## Function that returns the current scene's P-Count metadata.
## P-Count should be used to check how many P-Switches are currently active.
func _metadata_get_p_count() -> int:
	return Scenes.current_scene.get_meta(P_SWITCH_METADATA, 0)
