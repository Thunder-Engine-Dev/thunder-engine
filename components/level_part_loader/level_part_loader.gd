extends Node

## Level Part Loader
##
## Use this script to load huge chunks of levels on demand.
## Recommended if your level is lagging due to the amount of objects, and it can be separated by sections.[br]
## A root node of a part can be any Node-derived class, but Node2D is recommended.[br][br]
## Do [b]NOT[/b] instantiate your parts in the level itself - this script automatically does that.

## Insert chunks of levels here, in the order they must appear.
@export var level_parts: Array[PackedScene]
## Checkpoint indexes, where each part must appear. [code]-1[/code] means no checkpoint.
@export var checkpoints_part_indexes: Array[int] = [-1]

var current_ref: Node

func _ready() -> void:
	var saved = Data.values.get("checkpoint", -1)
	var checkpoint := int(saved) if Data.is_save_integer(saved) else -1
	var part_index := checkpoints_part_indexes.find(checkpoint)
	if !_has_part(part_index):
		part_index = 0
	switch_to_part.call_deferred(part_index)


func _has_part(index: int) -> bool:
	return index >= 0 && index < level_parts.size() && level_parts[index] && level_parts[index].can_instantiate()


## Switch to the specified part, and remove the previous one if exists.[br]
## Example usage: [signal player_warped_to_pipe_out] signal of Pipe In.
func switch_to_part(index: int) -> void:
	if !_has_part(index):
		return
	var part = level_parts[index].instantiate()
	if !part:
		return
	Scenes.current_scene.add_child(part)
	if is_instance_valid(current_ref):
		current_ref.queue_free()
	current_ref = part
