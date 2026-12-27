extends Node

signal got_into_water
signal got_out_of_water

@export var gravity_scale_override: float
@export var max_falling_speed_override: float
@export var spray_offset: Vector2

var _gravity_scale: float
var _max_falling_speed: float
# Each source contributes to swimming once. Only lava is lethal on star expiry.
var _swimming_areas: Dictionary[Area2D, bool] = {}

@onready var par: Node2D = get_parent() as Node2D

func _ready() -> void:
	if par is Player:
		par.suit_changed.connect(_on_suit_changed)
		par.warp_finished.connect(check_lava_contact, CONNECT_DEFERRED)


func register_swimming_area(area: Area2D, is_lava: bool = false) -> bool:
	if !is_instance_valid(area) || !area.is_inside_tree() || area.is_queued_for_deletion():
		return false
	if _swimming_areas.has(area) || (!is_lava && area.get(&"can_swim") == false):
		return false
	_swimming_areas[area] = is_lava
	area.tree_exiting.connect(unregister_swimming_area.bind(area))
	if is_lava && par is Player && !par.timer_starman.timeout.is_connected(_on_starman_timeout):
		par.timer_starman.timeout.connect(_on_starman_timeout)
	if _swimming_areas.size() != 1:
		return false
	in_water()
	return true


func unregister_swimming_area(area: Area2D) -> bool:
	if !is_instance_valid(area) || !_swimming_areas.erase(area):
		return false
	area.tree_exiting.disconnect(unregister_swimming_area.bind(area))
	if !_swimming_areas.is_empty():
		return false
	out_of_water()
	return true


func _exit_tree() -> void:
	for area in _swimming_areas:
		if is_instance_valid(area):
			area.tree_exiting.disconnect(unregister_swimming_area.bind(area))
	_swimming_areas.clear()


func _on_starman_timeout() -> void:
	if !is_inside_tree() || !_swimming_areas.find_key(true):
		return
	await get_tree().physics_frame
	check_lava_contact()


func check_lava_contact() -> void:
	if !is_inside_tree() || par != Thunder._current_player || par.completed || par.is_starman() || par.debug_invincible:
		return
	for area in _swimming_areas:
		if _swimming_areas[area] && is_instance_valid(area) && !area.is_queued_for_deletion() && area.overlaps_body(par):
			par.die()
			return


func in_water() -> void:
	_gravity_scale = par.get(&"gravity_scale")
	_max_falling_speed = par.get(&"max_falling_speed")
	var conf_gravity = par.suit.physics_config.get("swim_gravity_scale") if par is Player else gravity_scale_override
	var conf_falling = par.suit.physics_config.get("swim_max_falling_speed") if par is Player else max_falling_speed_override
	par.set(&"gravity_scale", conf_gravity)
	par.set(&"max_falling_speed", conf_falling)
	got_into_water.emit()


func out_of_water() -> void:
	par.set(&"gravity_scale", _gravity_scale)
	par.set(&"max_falling_speed", _max_falling_speed)
	_gravity_scale = 0
	_max_falling_speed = 0
	got_out_of_water.emit()


func _on_suit_changed(_s = null) -> void:
	if par.is_underwater:
		var conf_gravity = par.suit.physics_config.get("swim_gravity_scale")
		var conf_falling = par.suit.physics_config.get("swim_max_falling_speed")
		par.set(&"gravity_scale", conf_gravity)
		par.set(&"max_falling_speed", conf_falling)
