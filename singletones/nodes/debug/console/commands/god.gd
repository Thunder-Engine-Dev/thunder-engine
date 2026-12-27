extends Command

static func register() -> Command:
	return new().set_name("god").add_param("on/off", TYPE_STRING, true).set_description("Grants invincibility to the player.")

func execute(args:Array) -> Command.ExecuteResult:
	var player: Player = Thunder._current_player
	if !player:
		return Command.ExecuteResult.new("ERROR: No player is available!")
	
	var set_to: String = "Success"
	if len(args) == 0:
		if !player.debug_invincible:
			set_on(player)
			set_to += ": ON"
		else:
			set_off(player)
			set_to += ": OFF"
		return Command.ExecuteResult.new(set_to)
	
	match args[0]:
		"on":
			set_on(player)
		"off":
			set_off(player)
		_:
			return Command.ExecuteResult.new("ERROR: Invalid argument provided")
	
	return Command.ExecuteResult.new(set_to)


func set_on(player: Player) -> void:
	player.debug_invincible = true
	player.invincible(99999)


func set_off(player: Player) -> void:
	player.debug_invincible = false
	player.timer_invincible.stop()
	player.stop_flashing()
	if player.is_starman():
		player.timer_invincible.start(player.timer_starman.time_left)
	else:
		player.underwater.check_lava_contact()


func get_argument_options(args: PackedStringArray, index: int) -> Array:
	var result: Array
	if index == 0:
		result = ["on", "off"]
	return result
