# Node should be placed as a child of _area2D
extends Node

## Node that made the node [member center_node] an enemy that can be damaged
##
## This node is used in objectial scenes, like enemies, to give them capability of being damaged
## via attackers like projectiles, shells, the starman, etc.

const COIN_EFFECT = preload("res://engine/objects/effects/coin_effect/coin_effect.tscn")
const COIN = preload("res://engine/objects/items/coin/coin.wav")
const DEFAULT_KICK = preload("res://engine/objects/players/prefabs/sounds/kick.wav")
const DEFAULT_STOMP = preload("res://engine/objects/enemies/_sounds/stomp.wav")
const DEFAULT_BUMP = preload("res://engine/objects/bumping_blocks/_sounds/bump.wav")

const ICEBLOCK_PATH = "res://engine/objects/items/ice_block/ice_block.tscn"
# Cannot preload: ice_block.tscn references this script (circular). Cached + warmed instead.
static var _iceblock_scene: PackedScene

@export_category("EnemyAttacked")
@export_group("General")
## The node that you are going to define as an enemy capable to be damaged
@export_node_path("Node2D") var center_node: NodePath = ^"../.."
@export_group("Stomping","stomping_")
## If [code]true[/code], the enemy can be damaged via player's stomping
@export var stomping_enabled: bool = true
## If [code]true[/code], the enemy will hurt player if the player fails
## stomping or directly touches it
@export var stomping_hurtable: bool = true
## If [code]true[/code], the enemy will instakill player if the player fails
## stomping or directly touches it. Only effective if [member stomping_hurtable]
## is [code]true[/code].
@export var stomping_instakillable: bool = false
## The normal that defines the success and failure of player's stomping[br]
## For example, if you set this to Vector2(0,-1) and the player stomps onto it, the
## player will fail stomping and get hurt[br]
## [b]Note:[/b] It's recommended to normalize this vector
@export var stomping_standard: Vector2 = Vector2.DOWN
## Offset of detection of stomping, used to make the detection
## more precise and flexible
@export var stomping_offset: Vector2
## If [code]false[/code], rotated enemy's stomping will count from the player's transform.[br]
## If [code]true[/code], rotated enemy's stomping will count from the enemy's transform
## (legacy behavior).
@export var stomping_use_self_rotation: bool = false
## Corpse of the enemy stomped by the player
@export var stomping_creation: InstanceNode2D
## Scores given to the player when the enemy gets stomped
@export var stomping_scores: int
## Sound triggered when the enemy gets stomped
@export var stomping_sound: AudioStream
## Minimum of player's jumping speed, triggered when player stomps onto
## the enemy and you [b]aren't[/b] holding the jumping key
@export var stomping_player_jumping_min: float = 450
## Maximum of player's jumping speed, triggered when player stomps onto
## the enemy and you [b]are[/b] holding the jumping key
@export var stomping_player_jumping_max: float = 700
@export var stomping_only_from_above: bool = false
@export var stomping_delay_frames: float = 5
@export_group("Killing","killing_")
## If [code]true[/code], the enemy will be able to be killed by attackers
## like projectiles, shells, the starman, etc
@export var killing_enabled: bool = true
## Attackers listed with [code]false[/code] will be blocked by the enemy
## and the attack will be regarded as failed one
## [b]Note:[/b] For the attack of shells, there is a "shell_defence" as integer that
## determines the enemy killed if the shell's one is greater than this one
@export var killing_immune: Dictionary = {
	Data.ATTACKERS.head: false,
	Data.ATTACKERS.starman: false,
	Data.ATTACKERS.shell: false,
	&"shell_defence": 0, # Available only when Data.ATTACKERS.shell is "true"
	&"shell_forced": false, # DO NOT REMOVE THIS!!
	Data.ATTACKERS.fireball: false,
	Data.ATTACKERS.beetroot: false,
	Data.ATTACKERS.iceball: false,
	Data.ATTACKERS.iceblock: false,
	Data.ATTACKERS.hammer: false,
	Data.ATTACKERS.boomerang: false,
	Data.ATTACKERS.lava: false,
	
}
## Corpse of the enemy killed by the attacker
@export var killing_creation: InstanceNode2D
## Body override for enemy killing using the specified Area2D.[br]
## Only attackers using [code]projectile_attack.gd[/code] look for such overrides
## (includes all projectiles, but also koopa shells, starman, and head attackers).[br][br]
## [b]Note[/b]: some enemies may not respect this property, especially if they are complex, like Bowser.
@export_node_path("Area2D") var killing_body_override: NodePath
## Scores given by the enemy when the enemy gets killed
@export var killing_scores: int
## Special attackers, such as starman and koopa shells, can progress combo and earn extra lives
@export var killing_can_combo: bool = true
## If [code]true[/code], only player-related attackers can kill the enemy.
## Disable to allow attackers of other enemies to kill the enemy too.
@export var killing_only_by_player: bool = true
## Sound triggered when the enemy gets killed successfully
@export var killing_sound_succeeded: AudioStream
## Sound triggered when the enemy blocks the attacker
@export var killing_sound_failed: AudioStream
## Will turn the enemy on screen into a coin upon touching the goal gate
@export var turn_into_coin_on_level_end: bool = true
@export_group("Frozen")
## If [code]true[/code], the enemy will be able to be frozen into ice block by special attackers
@export var frozen_enabled: bool = true
## Path to the sprite that used for the item contained in the ice block created on being frozen.
@export_node_path("CanvasItem") var ice_sprite: NodePath
## Take the ice sprite from the root node's sprite variable.[br][br]
## [b]Note:[/b] The root node should have a property named [code]sprite[/code] so that this property may work as expected.
## In case this occurs, please set [member ice_sprite] manually.
@export var ice_sprite_autoset: bool = true
## Offset of what [member ice_sprite] refers to in the ice block.
@export var ice_sprite_offset: Vector2
## If [code]true[/code], the enemy will be killed even if the ice is not get heavily broken.
@export var ice_fragile: bool
## If [code]true[/code], the ice is fallable (with gravity) till it is grabbed.
@export var ice_fallable: bool = true
## Sound triggered when the enemy becomes frozen.
@export var frozen_sound: AudioStream = preload("res://engine/objects/items/ice_block/sfx/ice_break.mp3")
@export_group("Sound", "sound_")
@export var sound_pitch: float = 1.0
@export var sound_ignore_pitch_modification: bool = false
@export_group("Extra")
## Custom vars for [member custom_scipt][br]
@export var custom_vars: Dictionary
## Custom [ByNodeScript] to extend functions
@export var custom_script: Script

var _stomping_delayer: SceneTreeTimer:
	get = get_stomping_delayer

@warning_ignore("unused_private_class_variable")
@onready var _extra_script: Script = ByNodeScript.activate_script(custom_script, self, custom_vars)
@onready var _center: Node2D = get_node_or_null(center_node)
@onready var _ice_sprite: Node2D = get_node_or_null(ice_sprite)
@onready var _killing_body_override: Area2D = get_node_or_null(killing_body_override)

@onready var _stomping_combo_enabled: bool = SettingsManager.get_tweak("stomping_combo", false)

## Emitted when the enemy gets stomped by the player
signal stomped
## Emitted when the enemy gets stomped successfully
signal stomped_succeeded
## Emitted when the enemy touches the player directly
signal stomped_failed
## Emitted when the enemy gets killed by the attacker
signal killed
## Emitted when the enemy gets killed successfully
signal killed_succeeded
## Emitted when the enemy blocks the attacker
signal killed_failed
## Emitted when the type of enemy attack is marked as "signal"
signal attack_custom_signal
## Emitted when the enemy gets frozen
signal killed_frozen
## Emitted when the enemy gets killed successfully, with attacker name
signal killed_succeeded_by(attacker: StringName)
## Emitted when the enemy blocks the attacker, with attacker name
signal killed_failed_by(attacker: StringName)

var _on_killed: bool # To prevent multiple creation by multiple attackers


func _ready() -> void:
	stomped_succeeded.connect(_lss, CONNECT_DEFERRED)
	killed_succeeded.connect(_lks, CONNECT_DEFERRED)
	killed_failed.connect(_lkf, CONNECT_DEFERRED)
	killed_frozen.connect(_lkfz, CONNECT_DEFERRED)
	stomping_delay()
	if turn_into_coin_on_level_end:
		add_to_group(&"end_level_sequence")
	
	if _killing_body_override:
		_killing_body_override.set_meta(&"enemy_attacked", self)
	
	if (
		!is_instance_valid(_ice_sprite) &&
		ice_sprite_autoset &&
		is_instance_valid(_center) &&
		"sprite" in _center &&
		_center.sprite
	):
		_ice_sprite = _center.get_node_or_null(_center.sprite)
	
	if frozen_enabled:
		_initialize_iceblock()


static func _initialize_iceblock() -> void:
	if _iceblock_scene:
		return
	if Thunder.is_single_threaded() || ResourceLoader.has_cached(ICEBLOCK_PATH):
		_iceblock_scene = ResourceLoader.load(ICEBLOCK_PATH) as PackedScene
		return
	match ResourceLoader.load_threaded_get_status(ICEBLOCK_PATH):
		ResourceLoader.THREAD_LOAD_INVALID_RESOURCE:
			ResourceLoader.load_threaded_request(ICEBLOCK_PATH, "PackedScene", true)
		ResourceLoader.THREAD_LOAD_LOADED:
			_iceblock_scene = ResourceLoader.load_threaded_get(ICEBLOCK_PATH) as PackedScene


static func _get_iceblock_scene() -> PackedScene:
	if _iceblock_scene:
		return _iceblock_scene
	if Thunder.is_single_threaded():
		_iceblock_scene = ResourceLoader.load(ICEBLOCK_PATH) as PackedScene
		return _iceblock_scene
	if ResourceLoader.load_threaded_get_status(ICEBLOCK_PATH) == ResourceLoader.THREAD_LOAD_LOADED:
		_iceblock_scene = ResourceLoader.load_threaded_get(ICEBLOCK_PATH) as PackedScene
	else:
		# Sync fallback if freeze races ahead of the warm load (load waits on in-progress requests).
		_iceblock_scene = ResourceLoader.load(ICEBLOCK_PATH) as PackedScene
	return _iceblock_scene


func _lss():
	var _custom_sound = CharacterManager.get_sound_replace(stomping_sound, DEFAULT_STOMP, "enemy_stomp", false)
	Audio.play_sound(_custom_sound, _center, false, {pitch = sound_pitch} if !sound_ignore_pitch_modification else {})

func _lks():
	var _custom_sound = CharacterManager.get_sound_replace(killing_sound_succeeded, DEFAULT_KICK, "enemy_kick", false)
	Audio.play_sound(_custom_sound, _center, false, {pitch = sound_pitch} if !sound_ignore_pitch_modification else {})

func _lkf():
	var _custom_sound = CharacterManager.get_sound_replace(killing_sound_failed, DEFAULT_BUMP, "enemy_bump", false)
	Audio.play_sound(_custom_sound, _center, false, {pitch = sound_pitch} if !sound_ignore_pitch_modification else {})

func _lkfz():
	var _custom_sound = CharacterManager.get_sound_replace(frozen_sound, frozen_sound, "enemy_freeze", false)
	Audio.play_sound(_custom_sound, _center, false, {pitch = sound_pitch} if !sound_ignore_pitch_modification else {})


## Makes the enemy stomped by the player, usually triggered
## by the player[br]
## If [param offset] set, the actual offset will be [member stomping_offset]
## + [param offset]
func got_stomped(
	by: Node2D,
	vel: Vector2,
	offset: Vector2 = Vector2(0, -16),
	from_global_position: Vector2 = Vector2.INF,
	enemy_global_origin: Vector2 = Vector2.INF,
) -> Dictionary:
	var result: Dictionary
	
	if !stomping_enabled || _stomping_delayer: return result
	
	if !_center:
		push_error("[No Center Node Error] No _center node set. Please check if you have set the _center node of EnemyAttacked. At " + str(get_path()))
		return result
	
	var from_pos: Vector2 = from_global_position if from_global_position != Vector2.INF else by.global_position
	var from_rot: float = by.global_rotation
	var stomp_dots: Vector2 = _get_stomp_dots(from_pos, vel, offset, enemy_global_origin, from_rot)
	
	stomped.emit()
	if stomp_dots.x > 0 && !(stomping_only_from_above && stomp_dots.y < 0):
		stomping_delay()
		stomped_succeeded.emit()
		if stomping_scores > 0:
			if !_stomping_combo_enabled:
				ScoreText.new(str(stomping_scores), _center)
				Data.add_score(stomping_scores)
			elif is_instance_valid(by):
				var _do_combo: bool = true
				if by.stomping_combo.get_combo() == 0:
					var try = Combo.STOMP_COMBO_ARRAY.find(stomping_scores)
					if try > 0:
						by.stomping_combo._combo = try
					else:
						var combo_size: int = len(Combo.STOMP_COMBO_ARRAY)
						for i in combo_size:
							if stomping_scores < Combo.STOMP_COMBO_ARRAY[i]:
								by.stomping_combo._combo = max(0, i)
								_do_combo = false
								ScoreText.new(str(stomping_scores), by)
								Data.add_score(stomping_scores)
								break
				if _do_combo:
					by.stomping_combo.combo()
		
		_creation(stomping_creation)
		
		result = {
			result = true,
			jumping_min = stomping_player_jumping_min,
			jumping_max = stomping_player_jumping_max
		}
	elif stomping_hurtable:
		if by is Player:
			if by.is_invincible() && !stomping_instakillable: return result
		stomped_failed.emit()
		result = {result = false}
		if stomping_instakillable:
			result.instakill = true
	
	return result


func can_stomp_succeed(
	from_global_position: Vector2,
	vel: Vector2,
	offset: Vector2 = Vector2(0, -16),
	enemy_global_origin: Vector2 = Vector2.INF,
	from_rotation: float = 0,
) -> bool:
	if !stomping_enabled || _stomping_delayer || !_center:
		return false
	
	var stomp_dots: Vector2 = _get_stomp_dots(
		from_global_position, vel, offset, enemy_global_origin, from_rotation
	)
	return stomp_dots.x > 0 && !(stomping_only_from_above && stomp_dots.y < 0)


func _get_stomp_dots(
	from_global_position: Vector2,
	vel: Vector2,
	offset: Vector2,
	enemy_global_origin: Vector2,
	from_rotation: float,
) -> Vector2:
	var origin: Vector2 = (
		enemy_global_origin if enemy_global_origin != Vector2.INF else
		_center.global_transform.translated(stomping_offset + offset).get_origin()
	)
	var standard: Vector2 = stomping_standard.rotated(
		_center.global_rotation if stomping_use_self_rotation else from_rotation
	)
	return Vector2(
		from_global_position.direction_to(origin).dot(standard),
		vel.dot(standard)
	)


## Makes the enemy killed by a certain attacker[br]
## [param by] is type of the attacker, see [member killing_immune][br]
## You can give the extra behavior by inputting [param special_tags]
func got_killed(by: StringName, special_tags: Array = [], trigger_killed_failed: bool = true) -> Dictionary:
	var result: Dictionary
	
	if !killing_enabled || (by != &"self" && !by in killing_immune) || _on_killed: 
		return result
	
	_on_killed = true
	var shell_attack: bool = &"shell_attack" in special_tags
	
	# Immune
	if by != &"self" && (killing_immune[by] || (shell_attack && special_tags.any(
		func(e: StringName): 
			if !e.begins_with(&"shell_sharpness:"):
				return false
			return int(e.trim_prefix(&"shell_sharpness:")) < killing_immune.get(&"shell_defence", 0)
	))):
		if trigger_killed_failed:
			killed_failed.emit()
			killed_failed_by.emit(by)
		
		result = {
			result = false,
			attackee = self
		}
	# Frozen
	elif &"freezible" in special_tags && frozen_enabled:
		var _add_pos = Vector2.ZERO
		if is_instance_valid(_ice_sprite):
			_add_pos = _ice_sprite.position
		
		var ice := NodeCreator.prepare_2d(_get_iceblock_scene(), _center) \
			.bind_global_transform(_add_pos.rotated(_center.global_rotation)) \
			.create_2d() \
			.get_node() as PhysicsBody2D
		ice.ready.connect(ice.move_and_collide.bind(ice.get_global_gravity_dir()))
		
		_finish_freeze.call_deferred(ice.get_instance_id(), _add_pos)
		
		result = {
			result = true,
			attackee = self
		}
		
		killed_frozen.emit()
	# Killed
	else:
		killed_succeeded.emit()
		killed_succeeded_by.emit(by)
		
		_creation(killing_creation)
		
		var no_score: bool = &"no_score" in special_tags
		if killing_scores > 0 && !no_score:
			ScoreText.new(str(killing_scores), _center)
			Data.add_score(killing_scores)
		
		result = {
			result = true,
			attackee = self
		}
		
		if shell_attack:
			result.type = &"shell"
	
	# Reset _on_killed status to allow killing
	get_tree().physics_frame.connect(func():
		_on_killed = false
	, CONNECT_ONE_SHOT)
	
	return result


func _finish_freeze(ice_id: int, sprite_position: Vector2) -> void:
	var ice := instance_from_id(ice_id) as PhysicsBody2D
	if !ice || !is_instance_valid(_center): return

	ice.unfreeze_offset = -sprite_position
	ice.destroy_enabled = true
	ice.forced_heavy_break = ice_fragile
	ice.ice_fallable = ice_fallable

	var in_ice_spr: Node2D = null
	if is_instance_valid(_ice_sprite):
		in_ice_spr = _ice_sprite.duplicate()
	ice.draw_sprite(in_ice_spr, ice_sprite_offset)
	ice.contain_item(_center, self)


func _creation(creation: InstanceNode2D) -> void:
	if !creation: return
	
	var vars: Dictionary = {
		enemy_attacked = self,
	}
	NodeCreator.prepare_ins_2d(creation, _center).execute_instance_script(vars).create_2d()


func stomping_delay() -> void:
	if !is_inside_tree(): return
	_stomping_delayer = get_tree().create_timer(get_physics_process_delta_time() * stomping_delay_frames)
	_stomping_delayer.timeout.connect(
		func() -> void:
			_stomping_delayer = null
	)


func get_stomping_delayer() -> SceneTreeTimer:
	return _stomping_delayer


static func from_killing_area(area: Area2D) -> Node:
	if !area:
		return null
	
	var enemy_attacked: Node = area.get_node_or_null(^"EnemyAttacked")
	if enemy_attacked:
		if is_instance_valid(enemy_attacked.get(&"_killing_body_override")):
			return null
		return enemy_attacked
	
	if area.has_meta(&"enemy_attacked"):
		return area.get_meta(&"enemy_attacked")
	return null


func _on_level_end() -> void:
	if !killing_enabled: return
	if !Thunder.view.is_getting_closer(_center, 32):
		if Thunder.view.is_getting_closer(_center, 2048):
			_center.queue_free.call_deferred()
		return
	
	var _custom_sound = CharacterManager.get_sound_replace(COIN, COIN, "coin", false)
	Audio.play_1d_sound(_custom_sound)
	NodeCreator.prepare_2d(COIN_EFFECT, _center).bind_global_transform().create_2d().call_method(func(node):
		node.score_given = 1000
		node.global_rotation = 0
	)
	Data.add_coin()
	_center.queue_free.call_deferred()
