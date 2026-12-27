extends Area2D

const LAVA_SPRAY: PackedScene = preload("res://engine/objects/effects/sprays/lava_spray.tscn")

signal body_got_in_lava_at(pos: Vector2)
signal area_got_in_lava_at(pos: Vector2)

func _ready() -> void:
	# Body in/out of water
	body_entered.connect(_on_body_entered)
	area_entered.connect(_on_area_entered)
	body_exited.connect(_on_body_exited)


func _on_area_entered(area: Area2D) -> void:
	if area.is_in_group(&"#lava_body"):
		self._spray.call_deferred(area, Vector2.ZERO)
		if area.has_method(&"got_in_lava"):
			area.got_in_lava()
			area_got_in_lava_at.emit(area.global_position)
	if area.has_node(^"EnemyAttacked"):
		var enemy_att = area.get_node(^"EnemyAttacked")
		if enemy_att.killing_immune.has(&"lava"):
			if enemy_att.killing_immune.lava == false:
				enemy_att.got_killed(&"lava", [&"no_score"])


func _on_body_entered(body: Node2D) -> void:
	if !is_instance_valid(body) || body.is_queued_for_deletion():
		return
	if body == Thunder._current_player:
		if !body.is_starman():
			body.die()
		elif body.has_node("Underwater"):
			body.get_node("Underwater").register_swimming_area(self, true)
	if body.is_in_group(&"#lava_body"):
		if body is Player && body.warp != Player.Warp.NONE:
			return
		self._spray.call_deferred(body, Vector2.ZERO)
		if body.has_method(&"got_in_lava"):
			body.got_in_lava()
			body_got_in_lava_at.emit(body.global_position)


func _on_body_exited(body: Node2D) -> void:
	if !is_instance_valid(body) || body.is_queued_for_deletion():
		return
	if body is Player && body.has_node("Underwater"):
		body.get_node("Underwater").unregister_swimming_area(self)
	if body.is_in_group(&"#lava_body"):
		if body is Player && body.warp != Player.Warp.NONE:
			return
		self._spray.call_deferred(body, Vector2.ZERO)


func _spray(on: Node2D, offset: Vector2) -> void:
	if !is_instance_valid(on) || !on.is_inside_tree():
		return
	NodeCreator.prepare_2d(LAVA_SPRAY, on).bind_global_transform(offset).create_2d().call_method(
		func(spray: Node2D) -> void:
			if on is GravityBody2D:
				spray.translate(Vector2.UP * on.speed.y * on.get_physics_process_delta_time())
	)
