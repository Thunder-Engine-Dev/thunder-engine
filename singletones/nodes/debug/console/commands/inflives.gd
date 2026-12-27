extends Command

static func register() -> Command:
	return new().set_name("inflives").set_description("Infinite lives!")

func execute(args:Array) -> Command.ExecuteResult:
	Console.cv.infinite_lives = !Console.cv.infinite_lives
	return Command.ExecuteResult.new("Success, Enabled" if Console.cv.infinite_lives else "Success, Disabled")
