extends Node

## Autoload that stores and resolves character data: suits, voice lines, misc textures,
## suit tweaks/sounds, and helpers for skins and sound replacement.

## This Dictionary contains all suits for all characters available in the game.[br]
## To add your own suits and characters, use [method add_suits] in an autoload script inside of your project.
## [br][br]
## The dictionary is stored like this:[br]
##   (list of power names) => dictionary of character names => suit resources[br]
## i.e. "suits.Mario.small" returns a PlayerSuit of small Mario.
var suits: Dictionary = {}
## Contains all voice lines for all characters in the game.[br][br]
## Add new ones with [method add_voice_line].
var voice_lines: Dictionary = {}
## Miscelleneous textures for all characters, like the menu player head selector.[br]
## This Dictionary is not limited to just textures, as it can also contain [SpriteFrames],
## [JSON], and other [Resource] files.[br]
## This is also where Global Skin Tweaks are stored.
## [br][br]
## Add new ones with [method add_misc_texture].
var misc_textures: Dictionary = {}
var suit_tweaks: Dictionary = {}
var suit_sounds: Dictionary = {}

## Base suits for Mario
const MARIO_SUITS: Dictionary = {
	"small": preload("res://engine/objects/players/prefabs/suits/mario/suit_mario_small.tres"),
	"super": preload("res://engine/objects/players/prefabs/suits/mario/suit_mario_super.tres"),
	"fireball": preload("res://engine/objects/players/prefabs/suits/mario/suit_mario_fireball.tres"),
	"beetroot": preload("res://engine/objects/players/prefabs/suits/mario/suit_mario_beetroot.tres"),
	"green_lui": preload("res://engine/objects/players/prefabs/suits/mario/suit_mario_green_lui.tres"),
	"iceball": preload("res://engine/objects/players/prefabs/suits/mario/suit_mario_iceball.tres"),
	"boomerang": preload("res://engine/objects/players/prefabs/suits/mario/suit_mario_boomerang.tres"),
	"frog": preload("res://engine/objects/players/prefabs/suits/mario/suit_mario_frog.tres"),
}
## Base suits for Luigi
const LUIGI_SUITS: Dictionary = {
	"small": preload("res://engine/objects/players/prefabs/suits/luigi/suit_luigi_small.tres"),
	"super": preload("res://engine/objects/players/prefabs/suits/luigi/suit_luigi_super.tres"),
	"fireball": preload("res://engine/objects/players/prefabs/suits/luigi/suit_luigi_fireball.tres"),
	"beetroot": preload("res://engine/objects/players/prefabs/suits/luigi/suit_luigi_beetroot.tres"),
	"green_lui": preload("res://engine/objects/players/prefabs/suits/luigi/suit_luigi_green_lui.tres"),
	"iceball": preload("res://engine/objects/players/prefabs/suits/luigi/suit_luigi_iceball.tres"),
	"boomerang": preload("res://engine/objects/players/prefabs/suits/luigi/suit_luigi_boomerang.tres"),
	"frog": preload("res://engine/objects/players/prefabs/suits/luigi/suit_luigi_frog.tres"),
}

## Base global sound effects for all default players
const GLOBAL_SOUNDS_BASE: Dictionary = {
	"coin": [],
	"enemy_stomp": [],
	"enemy_bump": [],
	"enemy_kick": [],
	"spring_bounce": [],
	"block_appear": [],
	"block_bump": [],
	"block_break": [],
	"hud_time_hurry": [],
	"hud_time_score": [],
	"hud_pause_open": [],
	"hud_pause_close": [],
	"menu_start_song": [],
	"menu_enter": [],
	"level_complete": [],
	"level_cutscene_song": [],
	"pipe_cutscene": [],
	"1up": [],
	"head_bump": [],
	"hud_acceptance": [],
	"message_box": [],
	"bonus_activate": [],
	"bonus_reserve": [],
	"checkpoint_switch": [],
	"menu_select": [],
	"menu_mouse_hover": [],
	"menu_failure": [],
	"menu_toggle": [],
	"menu_fade_out": [],
	"map_level_enter": [],
	"game_over": [],
	"menu_select_short": [],
	"fireball_bump": [],
	"stun": [],
	"stun_beetroot": [],
	"starman": [],
	"bowser_hurt": [],
	#"bowser_fall": [],
	"bowser_be_happy": [],
	#"bowser_lava_love": [],
	"water_splash_in": [],
	"water_splash_out": [],
	"boomerang_spin": [],
	"p_switch": [],
	"p_switch_activate": [],
	"bonus_run_out": [],
	"bonus_stopwatch": [],
	"enemy_freeze": [],
}

## Base voice lines for Mario
const MARIO_VOICE_LINES: Dictionary = {
	"checkpoint": [
		preload("res://engine/objects/players/prefabs/sounds/mario/checkpoint_1.ogg"),
		preload("res://engine/objects/players/prefabs/sounds/mario/checkpoint_2.ogg"),
		preload("res://engine/objects/players/prefabs/sounds/mario/checkpoint_3.ogg"),
	],
	"oh_no": [ preload("res://engine/objects/players/prefabs/sounds/mario/oh_no.wav") ],
	"fall": [ preload("res://engine/objects/players/prefabs/sounds/mario/uwaah.wav") ],
	"fall_death": [ preload("res://engine/objects/players/prefabs/sounds/mario/uwaah.wav") ],
	"death": [ preload("res://engine/objects/players/prefabs/sounds/music-die.ogg") ],
}
## Base voice lines for Luigi
const LUIGI_VOICE_LINES: Dictionary = {
	"checkpoint": [
		preload("res://engine/objects/players/prefabs/sounds/luigi/checkpoint_1.wav"),
		preload("res://engine/objects/players/prefabs/sounds/luigi/checkpoint_2.wav"),
		preload("res://engine/objects/players/prefabs/sounds/luigi/checkpoint_3.wav"),
	],
	"oh_no": [ preload("res://engine/objects/players/prefabs/sounds/luigi/oh_no.wav") ],
	"fall": [ preload("res://engine/objects/players/prefabs/sounds/luigi/uwaah.wav") ],
	"fall_death": [ preload("res://engine/objects/players/prefabs/sounds/luigi/uwaah.wav") ],
	"death": [ preload("res://engine/objects/players/prefabs/sounds/music-die.ogg") ],
}

const DEFAULT_SUIT_SOUNDS: Dictionary = {
	"jump": [ preload("res://engine/objects/players/prefabs/sounds/jump.wav") ],
	"swim": [ preload("res://engine/objects/players/prefabs/sounds/swim.wav") ],
	"hurt": [ preload("res://engine/objects/players/prefabs/sounds/pipe.wav") ],
	"powerup": [],
	"powerup_no_transform": [],
	"pipe_in": [],
	"pipe_out": [],
	"look_up": [],
	"attack": [],
	"skid": [],
	"grab": [ preload("res://engine/objects/players/prefabs/sounds/grab.wav") ],
	"kick": [ preload("res://engine/objects/players/prefabs/sounds/kick.wav") ],
	"ice_slide": [],
	"jump_small": [],
}

const DEFAULT_SUIT_TWEAKS: Dictionary = {
	"look_up_animation": false, # "look_up"
	"attack_air_animation": false, # "attack_air"
	"separate_run_animation": false, # "p_run", "p_jump", "p_fall"
	"idle_animation": false, # "idle"
	"idle_activate_after_sec": 10.0, # from 0.1 to 9999; no effect if idle animation is disabled
	#"stomp_animation": false, # after stomping an enemy or jumping on springboard
	"kick_ground_animation": false, # for shells, etc
	"warp_animation": true, # "warp"; if false, warping vertically will use "jump", and "crouch" or "default"
	"skid_sound_loop_delay": 0.1, # from 0.05 to 2.0
	"head_bump_sound": false, # play global sound "block_bump" on every touch of ceiling
	"fall_animation": true, # if false, "fall" animation and the derivatives are replaced by "jump"
	"separate_swim_idle_animation": false, # "swim_idle"
	"frog_restart_swim_on_direction_change": false, # frog: restart swim/swim_up/swim_down from frame 0 on direction change; play vertical swim fully before swim_idle
	"emit_particles": {
		"enabled": false, # if no texture is set, the default texture will be starman particles
		"color": "#ffffffff", # HTML color, corresponds to HEX #RRGGBBAA, where A is alpha transparency
		"show_behind": true, # show_behind_parent
		"lifetime_sec": 0.5, # from 0.04 to 600; the more the value, the less frequently new particles will be generated
		"amount_ratio": 0.5, # from 0 to 1.0; the maximum particle amount is 48, and this tweak multiplies it
		"local_coords": false, # should the particles follow player's position? also if true, may fix jitter on movement
		"offset": [0, 0], # offset particles by this Vector2
	},
	"loop_frame_offsets": { # add any animation to the list to set a frame where the animation will continue after looping; 0-based. negative values are ignored
		"appear": -1,
		"attack": -1,
		"attack_air": -1,
		"back": -1,
		"climb": -1,
		"crouch": -1,
		"default": -1,
		"fall": -1,
		"grab": -1,
		"hold_crouch": -1,
		"hold_default": -1,
		"hold_fall": -1,
		"hold_jump": -1,
		"hold_walk": -1,
		"jump": -1,
		"kick": -1,
		"skid": -1,
		"slide": -1,
		"swim": 6,
		"swim_idle": -1,
		"swim_up": -1,
		"swim_down": -1,
		"walk": -1,
		"warp": -1,
		"win": -1,
		"look_up": -1,
		"p_run": -1,
		"p_jump": -1,
		"p_fall": -1,
		"idle": -1,
		#"stomp": -1,
		"hold_swim": -1,
		"hold_look_up": -1,
	},
}

const DEFAULT_GLOBAL_SKIN_TWEAKS: Dictionary = {
	"particles_process_material": { # anything wider than 128 pixels in all sides may be cut off and disappear, be aware.
		"particle_flag_disable_z": true, # should the texture rotate along its velocity?
		"emission_shape": "sphere", # can be either "point", "box", or "sphere"
		"emission_sphere_radius": 24, # from 0.01 to 128; in pixels, it will be double that value
		"emission_box_extents": [1, 1], # from 0.01 to 100; in pixels, it will be double that value
		"angle_min": -180, # from -180 to 180
		"angle_max": 180,  # ^
		"direction": [1, 0], # the first value corresponds to left and right, the second to up and down, as negative and positive values respectively
		"spread": 180, # from 0 to 180
		"initial_velocity_min": 25, # from 0 to 1000
		"initial_velocity_max": 75, # ^
		"gravity": [0, 0], # any positive or negative value
		"scale_min": 0.1, # from 0 to 1000
		"scale_max": 0.3, # ^
		"hue_variation_min": 0.0, # from -1.0 to 1.0; both -1.0, 0.0, and 1.0 correspond to white color, choose in-between
		"hue_variation_max": 0.0, # ^
	},
	"force_override_death_sound": false, # should the custom death sound also override any level-specific death sound overrides? otherwise, only the default SMW death sound is overriden
	"load_sounds_from_siblings_on_fallback": true, # to decrease unnecessary duplication of sounds, if the sound has a sibling and only one of them is provided in a skin, the sibling will use it too (pipe_in - pipe_out, enemy_bump - block_bump, etc)
	"checkpoint_sound_delay_sec": 0.5,
	"force_override_menu_select_sound": true,
	"force_override_level_complete_music": false,
	"boomerang_spin_sound_delay_sec": 0.5,
	"enable_starman_run_out_sound": false,
	"stopwatch_sound_delay_sec": 0.55,
}

const DEFAULT_STORY_TEXT = ["they", "them", "plumber", "their"]

## When non-empty, overrides the character from settings (see [method get_character_name]).
## Setting this emits [signal character_updated].
var forced_character: String:
	set(value):
		forced_character = value
		character_updated.emit()

## Emitted when [member forced_character] changes.
signal character_updated

## Registers base Mario/Luigi suits, voice lines, misc textures, tweaks, and suit sounds.
func _ready() -> void:
	add_suits(MARIO_SUITS, "Mario")
	add_suits(LUIGI_SUITS, "Luigi")
	
	voice_lines = add_voice_lines(MARIO_VOICE_LINES, voice_lines, "Mario")
	voice_lines = add_voice_lines(LUIGI_VOICE_LINES, voice_lines, "Luigi")
	voice_lines = add_voice_lines(GLOBAL_SOUNDS_BASE, voice_lines, "Mario")
	voice_lines = add_voice_lines(GLOBAL_SOUNDS_BASE, voice_lines, "Luigi")
	
	add_misc_texture(preload("res://engine/objects/players/prefabs/animations/mario/selector.tres"), "selector", "Mario")
	add_misc_texture(preload("res://engine/objects/players/prefabs/animations/luigi/selector.tres"), "selector", "Luigi")
	add_misc_texture(preload("res://engine/scenes/map/textures/mario_icon.png"), "map_icon", "Mario")
	add_misc_texture(preload("res://engine/scenes/map/textures/luigi_icon.png"), "map_icon", "Luigi")
	add_misc_texture(preload("res://engine/objects/players/prefabs/textures/mario/mario_dead.png"), "death", "Mario")
	add_misc_texture(preload("res://engine/objects/players/prefabs/textures/luigi/luigi_dead.png"), "death", "Luigi")
	add_misc_texture(preload("res://engine/objects/core/checkpoint/textures/cp_star.png"), "particle", "Mario")
	add_misc_texture(preload("res://engine/objects/core/checkpoint/textures/cp_star.png"), "particle", "Luigi")
	add_misc_texture(preload("res://engine/objects/core/checkpoint/textures/max_checkpoint_mario.png"), "checkpoint_max", "Mario")
	add_misc_texture(preload("res://engine/objects/core/checkpoint/textures/max_checkpoint_luigi.png"), "checkpoint_max", "Luigi")
	
	add_misc_texture(DEFAULT_GLOBAL_SKIN_TWEAKS, "global_skin_tweaks", "Mario")
	add_misc_texture(DEFAULT_GLOBAL_SKIN_TWEAKS, "global_skin_tweaks", "Luigi")
	
	for i in MARIO_SUITS.keys():
		if i == "frog":
			var suit_tweaks_frog = DEFAULT_SUIT_TWEAKS.duplicate()
			suit_tweaks_frog.separate_swim_idle_animation = true
			add_suit_tweaks(suit_tweaks_frog, "Mario", i)
			continue
		add_suit_tweaks(DEFAULT_SUIT_TWEAKS, "Mario", i)
	
	for i in LUIGI_SUITS.keys():
		if i == "frog":
			var suit_tweaks_frog = DEFAULT_SUIT_TWEAKS.duplicate()
			suit_tweaks_frog.separate_swim_idle_animation = true
			add_suit_tweaks(suit_tweaks_frog, "Luigi", i)
			continue
		add_suit_tweaks(DEFAULT_SUIT_TWEAKS, "Luigi", i)
	
	add_default_suit_sounds(MARIO_SUITS, "Mario")
	add_default_suit_sounds(LUIGI_SUITS, "Luigi")


## Returns the active character name, preferring forced_character over settings.
func get_character_name() -> String:
	if !forced_character.is_empty():
		return forced_character
	return SettingsManager.settings.character


## Returns the display name, using a custom skin nickname when available.
func get_character_display_name() -> String:
	var character: String = SkinsManager.custom_nicknames.get(SkinsManager.current_skin, "")
	if character.is_empty():
		character = get_character_name()
	return character


## Returns a story pronoun/role string by index for the current skin (or Mario defaults).
func get_character_story_text(index: int) -> String:
	var text: Array = SkinsManager.custom_story_text.get(SkinsManager.current_skin, [])
	if text.is_empty():
		text = DEFAULT_STORY_TEXT.duplicate()
		text[0] = "he"
		text[1] = "him"
		text[3] = "his"
	return text[index]


## Returns the PlayerSuit resource for a power-up name and character.
func get_suit(suit_name: String, character_name: String = "") -> PlayerSuit:
	return _get_something(suit_name, character_name, suits, {})


## Returns all power-up suit names registered for a character.
func get_suit_names(character_name: String = "") -> Array:
	var chara: String = character_name
	if chara.is_empty(): chara = get_character_name()
	
	var suit_name_arr: Array = []
	if chara && chara in suits:
		for key in suits[chara].keys():
			suit_name_arr.append(key)
	return suit_name_arr


## Returns voice/global sound streams for a line name, optionally preferring the current skin.
func get_voice_line(voice_line: String, character_name: String = "", skinned: bool = true) -> Array:
	var skinned_dict = SkinsManager.misc_sounds if skinned else {}
	var out = _get_something(voice_line, character_name, voice_lines, skinned_dict)
	return out if out else []


## Returns a misc texture (or other variant) by name, optionally preferring the current skin.
func get_misc_texture(texture_name: String, character_name: String = "", skinned: bool = true) -> Variant:
	var skinned_dict = SkinsManager.misc_textures if skinned else {}
	return _get_something(texture_name, character_name, misc_textures, skinned_dict)


## Returns a single global skin tweak value by key.
func get_global_tweak(tweak: String) -> Variant:
	var global_skin_tweaks = get_misc_texture("global_skin_tweaks")
	if !global_skin_tweaks || !global_skin_tweaks is Dictionary: return null
	return global_skin_tweaks.get(tweak)


## Returns a suit-specific tweak value, optionally preferring the current skin.
func get_suit_tweak(tweak: String, character_name: String = "", suit: String = "", skinned: bool = true) -> Variant:
	var skinned_dict = SkinsManager.suit_tweaks if skinned else {}
	return _get_something_suit(tweak, character_name, suit, suit_tweaks, skinned_dict)


## Returns suit-specific sound streams, optionally preferring the current skin.
func get_suit_sound(sound: String, character_name: String = "", suit: String = "", skinned: bool = true) -> Array:
	var skinned_dict = SkinsManager.suit_sounds if skinned else {}
	var out = _get_something_suit(sound, character_name, suit, suit_sounds, skinned_dict)
	return out if out else []


## Returns the names of all registered characters.
func get_character_names() -> Array:
	var chara_name_arr: Array = []
	for key in suits.keys():
		chara_name_arr.append(key)
	return chara_name_arr


## Resolves which sound to play when skins/characters can override SFX.
## [br][br]
## [param sound] is the stream you are about to play (often an @export or const on the object).[br]
## [param default_sound] is the stock/builtin stream for that action.
## [br][br]
## If [param sound] equals [param default_sound], a character/skin custom sound for
## [param sound_name] is returned (random pick if several). If they differ, [param sound]
## is returned unchanged so level-specific overrides are kept.[br]
## Set [param from_suit] to [code]true[/code] for suit sounds, [code]false[/code] for voice/global sounds.
## [br][br]
## Example - only replace when still using the default coin sound:
## [codeblock]
## const DEFAULT_SOUND = preload("res://engine/.../coin.wav")
## @export var sound: AudioStream = DEFAULT_SOUND
##
## func _play_sound() -> void:
##     var sfx := CharacterManager.get_sound_replace(sound, DEFAULT_SOUND, "coin", false)
##     Audio.play_sound(sfx, self)
## [/codeblock]
## Pass the same stream twice to always allow skin replacement:
## [codeblock]
## var sfx := CharacterManager.get_sound_replace(STUN, STUN, "stun", false)
## [/codeblock]
func get_sound_replace(sound: AudioStream, default_sound: AudioStream, sound_name: String, from_suit: bool) -> AudioStream:
	var _custom_snd: Array = (
		CharacterManager.get_suit_sound(sound_name) if from_suit else CharacterManager.get_voice_line(sound_name)
	)
	if !_custom_snd:
		_custom_snd = [sound]
	return sound if sound != default_sound else _custom_snd[randi_range(0, len(_custom_snd) - 1)]


## Registers a single suit for a character power-up name.
func add_suit(suit: PlayerSuit, power: String, character: String, override: bool = false) -> void:
	var new_suit_dict: Dictionary = suits.duplicate(true) 
	if !character in new_suit_dict:
		new_suit_dict[character] = {}
	if !override && power in new_suit_dict[character]:
		return
	new_suit_dict[character][power] = suit
	suits = new_suit_dict


## Merges a dictionary of suits into a character's suit list.
func add_suits(dict: Dictionary, character: String, override: bool = false) -> void:
	var new_suit_dict: Dictionary = suits.duplicate(true)
	if !character in new_suit_dict:
		new_suit_dict[character] = {}
	new_suit_dict[character].merge(dict, override)
	suits = new_suit_dict


## Merges voice/global sound entries for a character into from_dict and returns the result.
func add_voice_lines(dict: Dictionary, from_dict: Dictionary, character: String, override: bool = false) -> Dictionary:
	var new_voice_dict: Dictionary = from_dict.duplicate(true)
	if !character in new_voice_dict:
		new_voice_dict[character] = {}
	new_voice_dict[character].merge(dict, override)
	return new_voice_dict


## Registers a misc texture (or other value) under a name for a character.
func add_misc_texture(texture: Variant, texture_name: String, character: String, override: bool = false) -> void:
	var new_texture_dict: Dictionary = misc_textures.duplicate(true)
	if !character in new_texture_dict:
		new_texture_dict[character] = {}
	if !override && texture_name in new_texture_dict[character]:
		return
	new_texture_dict[character][texture_name] = texture
	misc_textures = new_texture_dict


## Merges suit tweak values for a character's power-up suit.
func add_suit_tweaks(dict: Dictionary, character: String, suit: String, override: bool = false) -> void:
	var new_tweak_dict: Dictionary = suit_tweaks.duplicate(true)
	if !character in new_tweak_dict:
		new_tweak_dict[character] = {}
	if !suit in new_tweak_dict[character]:
		new_tweak_dict[character][suit] = {}
	new_tweak_dict[character][suit].merge(dict, override)
	suit_tweaks = new_tweak_dict


## Fills DEFAULT_SUIT_SOUNDS for every suit in suits_dict for the given character.
func add_default_suit_sounds(suits_dict: Dictionary, character: String) -> void:
	for i in suits_dict.keys():
		if !character in suit_sounds:
			suit_sounds[character] = {}
		suit_sounds[character] = add_voice_lines(DEFAULT_SUIT_SOUNDS, suit_sounds[character], i)


## Looks up a character-scoped entry, preferring the current skin when skinned_dict has it.
func _get_something(what: String, character_name: String, dict_ref: Dictionary, skinned_dict: Dictionary = {}) -> Variant:
	var chara: String = character_name
	if chara.is_empty(): chara = get_character_name()
	
	if chara && chara in dict_ref && what in dict_ref[chara]:
		if skinned_dict && what in skinned_dict.get(SkinsManager.current_skin, ""):
			return skinned_dict[SkinsManager.current_skin][what]
		return dict_ref[chara][what]
	return null

## Looks up a character+suit-scoped entry, preferring the current skin when available.
func _get_something_suit(what: String, character_name: String, suit: String, dict_ref: Dictionary, skinned_dict: Dictionary = {}) -> Variant:
	var chara: String = character_name
	if chara.is_empty(): chara = get_character_name()
	if !suit:
		suit = Thunder._current_player_state.name
	var _cur_skin = SkinsManager.current_skin if SkinsManager.current_skin else "none"
	
	if chara && chara in dict_ref && suit in dict_ref[chara] && what in dict_ref[chara][suit]:
		if skinned_dict && _cur_skin in skinned_dict && suit in skinned_dict[_cur_skin] && what in skinned_dict[_cur_skin][suit]:
			return skinned_dict[_cur_skin][suit][what]
		return dict_ref[chara][suit][what]
	return null
