extends Area2D

const WATER_SPRAY: PackedScene = preload("res://engine/objects/effects/sprays/water_spray.tscn")

@export var can_swim: bool = true:
	set(value):
		if can_swim == value:
			return
		can_swim = value
		if !is_inside_tree() || !monitoring:
			return
		# Toggling swimming does not produce new overlap notifications.
		for body in get_overlapping_bodies():
			var underwater := body.get_node_or_null(^"Underwater")
			if !underwater:
				continue
			if can_swim && underwater.has_method(&"register_swimming_area"):
				underwater.register_swimming_area(self)
			elif !can_swim && underwater.has_method(&"unregister_swimming_area"):
				underwater.unregister_swimming_area(self)

var _is_ready: bool

signal body_got_in_water_at(pos: Vector2)
signal area_got_in_water_at(pos: Vector2)

func _ready() -> void:
	# Body in/out of water
	body_entered.connect(
		func(body: Node2D) -> void:
			if !is_instance_valid(body) || body.is_queued_for_deletion():
				return
			if body.has_node("Underwater"):
				var underwater: Node = body.get_node("Underwater")
				var entering: bool = !body.get(&"is_underwater")
				if can_swim && underwater.has_method(&"register_swimming_area"):
					entering = underwater.register_swimming_area(self)
				elif can_swim && entering && underwater.has_method(&"in_water"):
					# Specialized handlers such as beetroot_drown take no arguments.
					underwater.in_water()
				if entering:
					if !_is_ready || ("warp" in body && body.warp != 0):
						return
					if "spray_offset" in underwater:
						self._spray.call_deferred(body, underwater.spray_offset)
			if body.is_in_group(&"#water_body"):
				if body is Player && body.warp != Player.Warp.NONE:
					return
				if _is_ready:
					self._spray.call_deferred(body, Vector2(0, 8))
				if body.has_method(&"got_in_water"):
					body.got_in_water()
					body_got_in_water_at.emit(body.global_position)
	)
	body_exited.connect(
		func(body: Node2D) -> void:
			if !is_instance_valid(body) || body.is_queued_for_deletion():
				return
			if body.has_node("Underwater"):
				var underwater: Node = body.get_node("Underwater")
				var leaving: bool = body.get(&"is_underwater") == true
				if can_swim && underwater.has_method(&"unregister_swimming_area"):
					leaving = underwater.unregister_swimming_area(self)
				elif can_swim && leaving && underwater.has_method(&"out_of_water"):
					underwater.out_of_water()
				if leaving:
					if !_is_ready || ("warp" in body && body.warp != 0):
						return
					if "spray_offset" in underwater:
						self._spray.call_deferred(body, underwater.spray_offset)
			if body.is_in_group(&"#water_body"):
				if body is Player && body.warp != Player.Warp.NONE:
					return
				if _is_ready:
					self._spray.call_deferred(body, Vector2(0, 8))
	)
	area_entered.connect(
		func(area: Area2D) -> void:
			if area.is_in_group(&"#water_body"):
				if _is_ready:
					self._spray.call_deferred(area, Vector2(0, 8))
				if area.has_method(&"got_in_water"):
					area.got_in_water()
					area_got_in_water_at.emit(area.global_position)
	)
	var stage := Scenes.current_scene
	if stage is Stage2D && !stage._is_stage_ready:
		await stage.stage_ready
		if !is_inside_tree():
			return
	await get_tree().physics_frame
	if is_inside_tree():
		_is_ready = true


func _spray(on: Node2D, offset: Vector2) -> void:
	if !is_instance_valid(on) || !on.is_inside_tree():
		return
	NodeCreator.prepare_2d(WATER_SPRAY, on).bind_global_transform(offset).create_2d().call_method(
		func(spray: Node2D) -> void:
			if on is GravityBody2D:
				spray.translate(Vector2.UP * on.speed.y * on.get_physics_process_delta_time())
	)
