extends Transition

const SCREEN_CENTER := Vector2(0.5, 0.5)
const SCREEN_RECT := Rect2(Vector2.ZERO, Vector2.ONE)

var paused: bool = false
var speed_closing: float = 0.05
var speed_opening: float = -0.05
var circle: float = 1.0
var circle_multiplier: float = 1.0
var middle_switch: bool = false
var _middle_started: bool = false

var _is_with_pause: bool = false
var _on_player_after_middle: bool = false

@onready var color_rect: ColorRect = $ColorRect

func _init() -> void:
	correct_aspect_ratio = true


func _ready() -> void:
	name = "circle_transition"
	# Each instance must own its shader params. The .tres is shared, so a cancelled
	# transition would otherwise leak its center/size into the next one for a frame.
	if color_rect.material:
		color_rect.material = color_rect.material.duplicate()
	_set_center(SCREEN_CENTER)
	color_rect.material.set_shader_parameter(&"circle_size", circle * circle_multiplier)
	#var rect = get_rect()
	#color_rect.material.set_shader_parameter("screen_width", rect.size.x)
	#color_rect.material.set_shader_parameter("screen_height", rect.size.y)
	set_deferred(&"position", position - Vector2.ONE)
	set_deferred(&"size", size + Vector2.ONE * 2)
	var vp_size = GlobalViewport.vp.size
	color_rect.material.set_shader_parameter("screen_width", vp_size.x)
	color_rect.material.set_shader_parameter("screen_height", vp_size.y)
	
	start.emit()


func cancel() -> void:
	if Scenes.scene_ready.is_connected(_on_scene_ready_after_pause):
		Scenes.scene_ready.disconnect(_on_scene_ready_after_pause)
	super.cancel()


func _set_center(ratio: Vector2) -> void:
	color_rect.material.set_shader_parameter(&"center", ratio)
	var distance := (SCREEN_CENTER - ratio).abs()
	circle_multiplier = 1.0 + maxf(distance.x, distance.y)


## Sets the center of transition on some node
func on(ref: Variant, direct = false, unpause = false) -> Transition:
	if cancelled || !is_instance_valid(color_rect):
		return self
	if ref is Node2D && is_instance_valid(ref):
		_set_center(Thunder.view.get_pos_ratio_in_screen(ref))
		await get_tree().physics_frame
		if cancelled || !is_inside_tree():
			return self
		var opening_on_player: bool = paused && unpause && _on_player_after_middle
		var value := Thunder.view.get_pos_ratio_in_screen(ref) if is_instance_valid(ref) else SCREEN_CENTER
		if opening_on_player && !SCREEN_RECT.has_point(value):
			# A checkpoint can move the player before the camera updates its canvas transform.
			# Retry after physics, but never let a stale position enlarge the opening circle.
			await get_tree().process_frame
			if cancelled || !is_inside_tree():
				return self
			if is_instance_valid(ref):
				value = Thunder.view.get_pos_ratio_in_screen(ref)
			if !SCREEN_RECT.has_point(value):
				value = SCREEN_CENTER
		if opening_on_player || is_instance_valid(ref):
			_set_center(value)
	elif ref is Vector2 && direct:
		_set_center(ref)
	elif ref is Vector2:
		_set_center(Thunder.view.get_pos_ratio_in_screen_by_pos(
			get_viewport_transform(), get_viewport_rect().size, ref
		))

	if unpause:
		paused = false
	
	return self


func on_player_after_middle(enabled: bool) -> Transition:
	if !enabled:
		return self
	_on_player_after_middle = true
	return self


## Sets the speeds
func with_speeds(s_closing: float, s_opening: float) -> Transition:
	speed_closing = s_closing
	speed_opening = s_opening
	return self


func with_pause() -> Transition:
	_is_with_pause = true
	return self

func _process(delta: float) -> void:
	if cancelled: return
	if _calculate_delta_lag(delta): return
	if paused: return
	
	if circle >= 0:
		circle = max(circle - speed_closing * Thunder.get_delta(delta), 0)
	
	color_rect.material.set_shader_parameter("circle_size", circle * circle_multiplier)


func _physics_process(delta: float) -> void:
	if cancelled || paused: return
	
	if circle == 0 && !_middle_started:
		_middle_started = true
		if _is_with_pause:
			paused = true
		await get_tree().physics_frame
		if cancelled || !is_inside_tree():
			return
		middle.emit()
		if _is_with_pause:
			Thunder._connect(Scenes.scene_ready, _on_scene_ready_after_pause, CONNECT_ONE_SHOT)
		await get_tree().physics_frame
		if cancelled || !is_inside_tree():
			return
		middle_switch = true
		speed_closing = speed_opening
	
	if middle_switch && circle > 2:
		end.emit()


func _on_scene_ready_after_pause() -> void:
	if cancelled || !is_inside_tree():
		return
	var pl = Thunder._current_player
	#print("R: " + str(Time.get_ticks_msec() - aaa))
	if _on_player_after_middle && is_instance_valid(pl):
		on(pl)
	else:
		on(SCREEN_CENTER, true)
		await get_tree().physics_frame
		if cancelled || !is_inside_tree():
			return
		#print("P: " + str(Time.get_ticks_msec() - aaa))
		paused = false
