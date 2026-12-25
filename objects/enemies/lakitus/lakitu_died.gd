extends "res://engine/objects/enemies/_dead/prefabs/do_killed.gd"


func _ready() -> void:
	var body: Node2D = vars.enemy_attacked.owner
	if !body.does_respawn:
		super()
		return
	node.body = _duplicate_for_respawn(body)
	node.pos = body.global_position
	node.respawn_delay = body.respawn_delay
	node.respawn_offset = body.respawn_offset
	node.recalculate_y_pos_on_respawn = body.recalculate_y_pos_on_respawn
	
	super()
