extends Projectile

const explosion_effect = preload("res://engine/objects/effects/explosion/explosion.tscn")
const ENEMY_ATTACKED = preload("res://engine/scripts/nodes/enemies/enemy_attacked.gd")

@export var jumping_speed: float = -250.0


func _physics_process(delta: float) -> void:
	super(delta)
	if !sprite_node: return
	sprite_node.rotation_degrees += 12 * (-1 if speed.x < 0 else 1) * Thunder.get_delta(delta)
	if collision_mask == 0 || !collision: return
	if is_zero_approx(speed.x):
		explode()


func jump(jspeed:float = jumping_speed) -> void:
	super(jspeed)


## The ice is also melted by the body's contact, as the attack shape misses a block clipped by
## its top edge. Connected to [signal GravityBody2D.collided].
func _melt_collided_ice() -> void:
	for i in get_slide_collision_count():
		_melt_ice(get_slide_collision(i))


## Connected to [signal CorrectedCharacterBody2D.corrected_around].
func _melt_ice(collision_info: KinematicCollision2D) -> void:
	if belongs_to != Data.PROJECTILE_BELONGS.PLAYER:
		return
	var collider := collision_info.get_collider() as Node
	if !collider || !collider.has_method(&"break_ice"):
		return
	var enemy_attacked: Node = ENEMY_ATTACKED.from_killing_area(collider.get_node_or_null(^"Body") as Area2D)
	if !enemy_attacked:
		return
	if enemy_attacked.got_killed(Data.ATTACKERS.fireball).get(&"result", false):
		explode()


func explode():
	# Several contacts may happen in the same frame
	if is_queued_for_deletion():
		return
	NodeCreator.prepare_2d(explosion_effect, self).create_2d().bind_global_transform()
	queue_free()


func _on_level_end() -> void:
	if !Thunder.view.is_getting_closer(self, 32):
		if Thunder.view.is_getting_closer(self, 2048):
			queue_free()
		return
	Data.add_score(100)
	ScoreText.new(str(100), self)
	queue_free()


func _on_collided_wall() -> void:
	if belongs_to != Data.PROJECTILE_BELONGS.PLAYER:
		return
	var _sfx = CharacterManager.get_sound_replace(null, null, "fireball_bump", false)
	if _sfx:
		Audio.play_sound(_sfx, self, false)
