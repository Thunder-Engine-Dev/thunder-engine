extends Command

static func register() -> Command:
	return new().set_name("starman") \
	.add_param("duration_sec", TYPE_FLOAT, true) \
	.set_description("Give starman invincibility")

func execute(args:Array) -> Command.ExecuteResult:
	var player: Player = Thunder._current_player
	if !player:
		return Command.ExecuteResult.new("ERROR: No player is available!")
	
	var starman_duration = 10.0
	if !args.is_empty() && float(args[0]):
		starman_duration = float(args[0])
	player.starman(starman_duration)
	player._starman_runout_played = false
	player._starman_faded = false
	return Command.ExecuteResult.new("Success")
