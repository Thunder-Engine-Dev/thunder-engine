extends Area2D

var player: Player


func _ready() -> void:
	body_entered.connect(
		func(body: Node2D) -> void:
			if body != Thunder._current_player: return
			if player != body:
				_clear_player()
			player = body
			player.enter_climbable_area(self)
	)
	body_exited.connect(
		func(body: Node2D) -> void:
			if body == player:
				_clear_player()
	)


func _exit_tree() -> void:
	_clear_player()


func _clear_player() -> void:
	if is_instance_valid(player):
		player.leave_climbable_area(self)
	player = null


func _physics_process(delta: float) -> void:
	if is_instance_valid(player) && !player.is_dying && !player.is_holding && (
		player.up_down < -0.3 ||
		(player.up_down > 0.3 && !player.is_on_floor())
	):
		player.is_climbing = true
		player._has_jumped = false
