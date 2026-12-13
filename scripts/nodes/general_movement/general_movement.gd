extends GravityBody2D
class_name GeneralMovementBody2D

## Useful for creating a general purpose moving enemy in 2D that interacts with the world.
##
## This powerful class can be used as is for simple enemies like Goombas or Spinies, and can be extended
## with additional functionality to create more complex enemies.

## When instanced, changes its direction to look at player. Otherwise, the default direction is used.
@export var look_at_player: bool
## Forces the direction of the body.
@export_enum("Disabled: 0", "Left: -1", "Right: 1") var force_direction: int = 0
## When enabled, toggles the referenced sprite's [code]flip_h[/code] property when changing directions
## accordingly.
@export var turn_sprite: bool = true
@export var turn_sprite_force_on_zero_speed: bool = true
## When [code]true[/code], moving on slopes upwards retains the diagonal speed, making slopes act as "bounce pads".
@export var slide: bool
## How many seconds the enemy should live. When elapsed, disappears off-screen. 0 to disable.
## Time in seconds after which the body is removed (once it is off-screen).
## May be set both before and after the body enters the tree, the timer starts as soon as possible.
@export var life_time: float:
	set(value):
		life_time = value
		if _life_time_ready:
			_start_life_time_timer()
@export_group("References")
## Set this property to a valid Sprite2D or an AnimatedSprite2D child of this body.
@export var sprite: NodePath
@export_node_path("VisibleOnScreenEnabler2D") var visible_on_screen_enabler := NodePath("VisibleOnScreenEnabler2D")
@export_node_path("VisibleOnScreenNotifier2D") var visible_on_screen_notifier := NodePath("VisibleOnScreenNotifier2D")

var dir: int

var _life_time_ready: bool = false
var _life_time_started: bool = false

@onready var sprite_node: Node2D = get_node_or_null(sprite)
@onready var vis_enabler_node: VisibleOnScreenNotifier2D = get_node_or_null(visible_on_screen_enabler)
@onready var vis_notifier_node: VisibleOnScreenNotifier2D = get_node_or_null(visible_on_screen_notifier)


func _ready() -> void:
	if Engine.is_editor_hint(): return
	super()
	
	# Fix misdetection of being on wall when sloping down
	floor_max_angle += PI/180
	
	
	if force_direction:
		dir = force_direction
		speed_to_dir()
	elif look_at_player && Thunder._current_player:
		update_dir.call_deferred()
		speed_to_dir.call_deferred()
	_update_sprite_flip()


func _physics_process(delta: float) -> void:
	motion_process(delta, slide)
	_update_sprite_flip()


func update_dir() -> void:
	var player: Player = Thunder._current_player
	if !player: return
	dir = Thunder.Math.look_at(global_position, player.global_position, global_transform)
	if dir == 0: dir = -1


func speed_to_dir() -> void:
	speed.x = abs(speed.x) * dir


func stopwatch_pause(from_stopwatch: bool = false) -> void:
	var vis = Thunder.get_child_by_class_name(self, "VisibleOnScreenNotifier2D")
	if vis:
		vis.hide()
	process_mode = Node.PROCESS_MODE_DISABLED
	if has_node(^"Body"):
		get_node(^"Body").process_mode = Node.PROCESS_MODE_ALWAYS
	_update_sprite_flip()


func stopwatch_unpause(from_stopwatch: bool = false) -> void:
	var vis = Thunder.get_child_by_class_name(self, "VisibleOnScreenNotifier2D") as VisibleOnScreenNotifier2D
	if vis:
		vis.show()
	if vis && "enable_node_path" in vis && vis.enable_node_path == vis.get_path_to(self):
		if vis.is_on_screen():
			process_mode = Node.PROCESS_MODE_INHERIT
	else:
		process_mode = Node.PROCESS_MODE_INHERIT
	if has_node(^"Body"):
		get_node(^"Body").process_mode = Node.PROCESS_MODE_INHERIT


# Not _ready(): subclasses often override _ready() without calling super(), but _notification() is
# always called for the whole script chain.
func _notification(what: int) -> void:
	if what == NOTIFICATION_READY && !Engine.is_editor_hint():
		_life_time_ready = true
		_start_life_time_timer()


func _start_life_time_timer() -> void:
	if _life_time_started || life_time <= 0 || !is_inside_tree(): return
	_life_time_started = true
	print_verbose("[GMBody2D] Life time %s: %s" % [name, str(life_time)])
	get_tree().create_timer(life_time, false, true).timeout.connect(_life_time_ended)


func _life_time_ended() -> void:
	# Fallback to the notifier node for scenes that have only VisibleOnScreenNotifier2D
	var vis: VisibleOnScreenNotifier2D = vis_enabler_node if vis_enabler_node else vis_notifier_node
	if !is_inside_tree() || !vis: return
	if !vis.is_on_screen():
		queue_free()
		print_verbose("[GMBody2D] %s: freed by life time" % [name])
		return
	Thunder._connect(vis.screen_exited, queue_free, CONNECT_ONE_SHOT)
	print_verbose("[GMBody2D] %s: queued to free on screen exit" % [name])


func _update_sprite_flip() -> void:
	if turn_sprite && is_instance_valid(sprite_node):
		if turn_sprite_force_on_zero_speed || !is_zero_approx(speed.x):
			sprite_node.flip_h = speed.x < 0
