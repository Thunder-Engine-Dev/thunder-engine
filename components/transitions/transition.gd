extends Control
class_name Transition
## This is the generic transition class

signal start
signal middle
signal end

var correct_aspect_ratio: bool = true
## If [code]true[/code], the transition calls [method Scenes.goto_scene] itself
## (e.g. crossfade). [method Scenes.goto_scene_with_transition] will only set the
## scene path and start the transition, without awaiting [signal middle].
var switches_scene: bool = false
## Set by [method cancel]. Awaiters must check this after [signal middle] or [code]await[/code].
var cancelled: bool = false

## Adds the transition globally and emits start if _ready() didn't already do so.
func build() -> void:
	TransitionManager.accept_transition(self)
	# Built-ins consume the manager's one-shot connection in _ready().
	if start.is_connected(TransitionManager.transition_start.emit):
		start.emit()


## Stops this transition immediately and removes it from the tree.[br]
## Does not emit [signal middle] or [signal end]; [method TransitionManager.clear_transition]
## handles waking [code]await trans.middle[/code] callers after disconnecting global forwarders.
func cancel() -> void:
	if cancelled:
		return
	cancelled = true
	set_process(false)
	set_physics_process(false)
	hide()
	if is_inside_tree():
		get_parent().remove_child(self)
	queue_free()

## Run this every process frame
var _prev_delta: float = -1
func _calculate_delta_lag(delta: float) -> bool:
	if _prev_delta == -1:
		_prev_delta = delta
	var _lag_spike: bool = false
	if delta / _prev_delta > 2:
		_lag_spike = true
	_prev_delta = delta
	return _lag_spike
