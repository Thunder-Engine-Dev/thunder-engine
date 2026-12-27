extends ByNodeScript


func _ready() -> void:
	var enemy_attacked: Node = vars.enemy_attacked as Node
	var death: NodePath = vars.death as NodePath
	
	if !enemy_attacked || death.is_empty(): return
	
	var death_source: Node2D = enemy_attacked.get_node_or_null(death) as Node2D
	if !death_source: return
	var death_node: Node2D = death_source.duplicate() as Node2D
	if !death_node: return
	
	death_node.visible = true
	death_node.play_anim.call_deferred()
	node.add_child(death_node)
	
