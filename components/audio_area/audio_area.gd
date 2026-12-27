extends Area2D

@export_category("Audio Area")
@export var audio_effects: Array[AudioEffect]
@export var keep_without_player: bool = true
@export_category("Keep only on these Quality Settings")
@export var maximum: bool = true
@export var medium: bool = true
@export var minimum: bool = false

@onready var quality: SettingsManager.QUALITY = SettingsManager.settings.quality
@onready var QUALITY = SettingsManager.QUALITY

var audio := AudioServer
var has_filter: bool
# Instances of the same cave scene can share a single AudioEffect resource.
static var _owners: Dictionary[AudioEffect, int] = {}
var _applied: Array[AudioEffect] = []

func _ready() -> void:
	SettingsManager.settings_updated.connect(_update_visibility)
	_update_visibility()
	body_entered.connect(_add_effect)
	body_exited.connect(_remove_effects)


func _update_visibility() -> void:
	var player = Thunder._current_player
	if is_shown() && !has_filter && get_overlapping_bodies().has(player):
		_add_effect(player)
		return
	if !is_shown() && has_filter && get_overlapping_bodies().has(player):
		_remove_effects(null)


func is_shown() -> bool:
	if SettingsManager.get_tweak("no_audio_effects", false):
		return false
	quality = SettingsManager.settings.quality
	var res: bool = (
		(maximum && quality == QUALITY.MAX) ||
		(medium && quality == QUALITY.MID) ||
		(minimum && quality == QUALITY.MIN)
	)
	return res


func _exit_tree() -> void:
	_remove_effects(null)


func _add_effect(player: Node2D) -> void:
	if has_filter || !is_instance_valid(player) || player != Thunder._current_player || !is_shown():
		return
	
	var sound_channel := audio.get_bus_index(&"Sound")
	if sound_channel < 0 || sound_channel >= audio.bus_count:
		return
	var existing: Array[AudioEffect] = []
	for i in audio.get_bus_effect_count(sound_channel):
		existing.append(audio.get_bus_effect(sound_channel, i))
	for effect in audio_effects:
		if !effect || effect in _applied:
			continue
		if effect not in existing:
			audio.add_bus_effect(sound_channel, effect)
		elif !_owners.has(effect):
			continue # Installed by another system.
		_owners[effect] = _owners.get(effect, 0) + 1
		_applied.append(effect)
	has_filter = true

func _remove_effects(_p: Node2D = null) -> void:
	if !has_filter: return
	if keep_without_player && _p != null && Thunder._current_player && Thunder._current_player.is_dying:
		return
	if _p != null && !_p is Player:
		return
	var sound_channel := audio.get_bus_index(&"Sound")
	for effect in _applied:
		_owners[effect] -= 1
		if _owners[effect] > 0:
			continue
		_owners.erase(effect)
		if sound_channel < 0 || sound_channel >= audio.bus_count:
			continue
		for i in range(audio.get_bus_effect_count(sound_channel) - 1, -1, -1):
			if audio.get_bus_effect(sound_channel, i) == effect:
				audio.remove_bus_effect(sound_channel, i)
				break
	_applied.clear()
	has_filter = false
