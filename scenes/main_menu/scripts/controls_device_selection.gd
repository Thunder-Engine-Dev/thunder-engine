extends MenuSelection

@onready var value = $Value
var changing: bool = false
var old_device_name: String = ""

const toggle_sound = preload("res://engine/scenes/main_menu/sounds/change.wav")

func _ready() -> void:
	SettingsManager.mouse_pressed.connect(_on_mouse_pressed)


func _handle_select(mouse_input: bool = false) -> void:
	return


func _physics_process(delta: float) -> void:
	super(delta)

	if !get_parent().focused: return

	if SettingsManager.device_keyboard:
		value.texture.region.position.y = 60
	else:
		value.texture.region.position.y = 30

	if !focused: return

	var joy_name: String = Input.get_joy_name(0)
	if old_device_name != joy_name:
		old_device_name = joy_name
		SettingsManager.refresh_input_device()
		if joy_name.is_empty():
			print("Gamepad not connected, using keyboard by default.")
		else:
			print(SettingsManager.device_name)

	if Input.is_action_just_pressed("ui_right") || Input.is_action_just_pressed("ui_left"):
		_toggler()
	

func _toggler() -> void:
	SettingsManager.choose_input_device(!SettingsManager.device_keyboard)
	var _sfx = CharacterManager.get_sound_replace(toggle_sound, toggle_sound, "menu_toggle", false)
	Audio.play_1d_sound(_sfx, true, { "ignore_pause": true, "bus": "1D Sound" })
	
func _on_mouse_pressed(index: MouseButton) -> void:
	if !mouse_hovered || !focused || !get_parent().focused: return
	if index != MOUSE_BUTTON_LEFT: return
	
	_toggler()
