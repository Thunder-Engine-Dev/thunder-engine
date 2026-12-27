extends Control

var opened: bool = false

@export var skip_to_save: bool = false
@export var custom_resume_scene: String
@export var reset_custom_scene_after_resume: bool = true

@onready var animation_player: AnimationPlayer = $AnimationPlayer
@onready var v_box_container: VBoxContainer = $VBoxContainer
var cancelled: bool
var _save_transition: Transition

signal remaining_continues(count: String)
signal no_remaining_continues
signal infinite_continues
signal have_continues
signal screen_opened

func _ready() -> void:
	Scenes.scene_shortcut_pressed.connect(reset_state)
	Scenes.pre_scene_changed.connect(_cancel_save_transition)
	animation_player.play(&"init")
	Scenes.custom_scenes.game_over = self
	Scenes.scene_ready.connect(func():
		if !Thunder._current_hud: return
		Thunder._current_hud.game_over_finished.connect(_on_game_over_finished)
	)

func reset_state() -> void:
	cancelled = true
	_cancel_save_transition()
	if opened:
		opened = false
		v_box_container.focused = false
		v_box_container.move_selector(0, true)
		animation_player.play(&"init")
	custom_resume_scene = ""
	

func _exit_tree() -> void:
	_cancel_save_transition()


func _cancel_save_transition() -> void:
	if is_instance_valid(_save_transition) && TransitionManager.current_transition == _save_transition:
		TransitionManager.clear_transition()
	_save_transition = null


func _on_save_middle(trans: Transition, path: String) -> void:
	if cancelled || !is_inside_tree() || trans.cancelled || trans != TransitionManager.current_transition:
		return
	_save_transition = null
	Scenes.goto_scene(path)


func _on_game_over_finished() -> void:
	cancelled = false
	var temp_skip_to_save: bool
	if Scenes.current_scene is Level:
		temp_skip_to_save = Scenes.current_scene.game_over_disable_continue
	
	if skip_to_save || temp_skip_to_save:
		var sgr_path = ProjectSettings.get_setting("application/thunder_settings/save_game_room_path")

		if SettingsManager.get_tweak("replace_circle_transitions_with_fades", false):
			TransitionManager.accept_transition(
				load("res://engine/components/transitions/crossfade_transition/crossfade_transition.tscn")
					.instantiate()
					.with_scene(sgr_path)
			)
			return

		_save_transition = TransitionManager.create_transition(&"circle")
		_save_transition.with_speeds(0.03, -0.1).with_pause().on_player_after_middle(true)
		TransitionManager.accept_transition(_save_transition)
		_save_transition.middle.connect(_on_save_middle.bind(_save_transition, sgr_path), CONNECT_ONE_SHOT)
	else:
		toggle()


func toggle(no_resume: bool = false) -> void:
	while Scenes.custom_scenes.pause.opened:
		if !is_inside_tree():
			return
		await get_tree().physics_frame
		if cancelled:
			return
		
		if !Scenes.custom_scenes.pause._no_unpause:
			break
	if cancelled:
		return
	opened = !opened

	if opened:
		v_box_container.move_selector(0, true)
		animation_player.play("open")
		#Audio.play_1d_sound(open_sound, true, { "ignore_pause": true })
		#Audio.play_music(music, 99, { "ignore_pause": true })
		SettingsManager.show_mouse()
		screen_opened.emit()
		if Data.technical_values.remaining_continues == 0:
			no_remaining_continues.emit()
		elif Data.technical_values.remaining_continues > 0:
			remaining_continues.emit(str(int(Data.technical_values.remaining_continues)))
			have_continues.emit()
		else:
			infinite_continues.emit()
	else:
		animation_player.play_backwards("open")
		Audio.stop_music_channel(99, false)
		SettingsManager.hide_mouse()

		Data.reset_all_values()
		Data.values.lives = ProjectSettings.get_setting("application/thunder_settings/player/default_lives", 4)
		if !no_resume:
			if Data.technical_values.remaining_continues > 0:
				Data.technical_values.remaining_continues -= 1
			if Scenes.current_scene is Level:
				var temp_resume_scene: String
				temp_resume_scene = Scenes.current_scene.game_over_continue_scene_override
				if temp_resume_scene.is_absolute_path():
					custom_resume_scene = temp_resume_scene
			if custom_resume_scene.is_empty():
				Scenes.current_scene.restart()
			else:
				Scenes.goto_scene(custom_resume_scene)
				if reset_custom_scene_after_resume:
					custom_resume_scene = ""

	get_tree().paused = opened
	await get_tree().physics_frame
	v_box_container.focused = false
	if opened:
		await get_tree().physics_frame
		v_box_container.focused = opened
