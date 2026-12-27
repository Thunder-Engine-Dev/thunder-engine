extends Node

signal music_started(music_id: int)
signal music_paused
signal music_unpaused
signal music_buffered(music_id: int)
signal music_resumed_buffered()

enum GLOBAL_TYPE {
	NO,
	CHECK_FOR_ONETIME_BLOCKS,
	ALWAYS_PLAY_GLOBALLY
}

## Tracks available in this scene. Per-track arrays below (`volume_db`, `start_from_sec`, etc.) use the same indices.
@export var music: Array[Resource]
## Currently selected track in `music`. Changing this at runtime switches to that track.
@export var index: int = 0:
	set(i):
		if index == i: return
		index = i
		_change_music(i, channel_id)

## `Audio` music channel used by this loader. Channel 98 is reserved for bonus music (Starman / P-Switch).
@export var channel_id: int = 1
## Start playing right away on load or track change. If disabled, the track is buffered until resumed.
@export var play_immediately: bool = true
## Stop all currently playing music channels when this loader starts up.
@export var stop_all_music_on_start: bool = true
## Keep the track playing across scene changes. `CHECK_FOR_ONETIME_BLOCKS` avoids restarting the same track on retries; `ALWAYS_PLAY_GLOBALLY` always carries it over.
@export var play_globally: GLOBAL_TYPE = GLOBAL_TYPE.NO
## On Game Over, stop the level music and use the player's default death sound and delay.
## Other deaths keep the level's custom settings. Pairs well with quick-respawn levels.
@export var use_default_death_on_game_over: bool = false
## Pause the music when the game is paused. Leave off if the track should keep playing in pause menus.
@export var can_pause: bool = false
## Per-track volume offset in dB (0.0 by default).
@export var volume_db: Array[float]
## Per-track starting playback offset in seconds (0.0 by default).
@export var start_from_sec: Array[float]
## If [code]true[/code] for a track, its pitch/speed follows [member Engine.time_scale]
## so the music stays in sync with game speed.
@export var sync_with_time_scale: Array[bool]
## Module subsong index. Module format only (MPT). Set to -1 for default.
@export var subsong: Array[int]
@export_group(&"Custom Script")
@export var custom_vars: Dictionary
@export var custom_script: GDScript

@onready var extra_script: Script = ByNodeScript.activate_script(custom_script, self, custom_vars)

var buffer: Array = []
var is_paused: bool = false

const BONUS_CHANNEL := 98
const BONUS_FADE_SEC := 1.5
var _star_music: AudioStream
var _star_timer: Timer
var _switch_music: AudioStream
var _switch_timer: Timer
var _switch_position := 0.0
var _bonus_music: AudioStream

var _crossfade: bool = SettingsManager.get_tweak("replace_circle_transitions_with_fades", false)
var _sync_time_scale: bool = false
var _synced_player: AudioStreamPlayer
var _synced_stream: AudioStream


func _ready() -> void:
	_init_array(volume_db)
	_init_array(start_from_sec)
	_init_array(subsong)
	if sync_with_time_scale.size() < music.size():
		sync_with_time_scale.resize(music.size())
	set_process(false)
	set_physics_process(false)
	Audio.music_started.connect(_on_audio_music_started)
	Audio.music_stopped.connect(_on_audio_music_stopped)
	if use_default_death_on_game_over:
		# The player may enter the tree after this loader, even on a music-preserving retry.
		Scenes.scene_ready.connect(_connect_player_death, CONNECT_ONE_SHOT)
	
	# Named method (not a capturing lambda): scene changes can free this node
	# before idle, and deferred lambdas then hit "Bad address index"
	_sync_global_music_connection.call_deferred()
	
	if play_globally == GLOBAL_TYPE.CHECK_FOR_ONETIME_BLOCKS && !Data.values.onetime_blocks:
		# A retry can also start with no surviving music or another level's track.
		var player = Audio._music_channels.get(channel_id)
		if is_instance_valid(player) && !player.is_queued_for_deletion() \
				&& player.playing && !player.stream_paused \
				&& player.stream == track_at(index):
			return
	
	if stop_all_music_on_start:
		Audio.stop_all_musics()
	
	_change_music(index, channel_id)


func _connect_player_death() -> void:
	var player := Thunder._current_player
	if player:
		player.dying.connect(_on_player_dying.bind(player))


func _on_player_dying(game_over: bool, player: Player) -> void:
	if game_over:
		player.death_music_override = null
		player.death_stop_music = true
		player.death_wait_time = 3.5


func _music_tracks() -> Array[Resource]:
	return music


func track_at(ind: int) -> AudioStream:
	var tracks := _music_tracks()
	return tracks[ind] as AudioStream if ind >= 0 && ind < tracks.size() else null


func _init_array(arr: Array) -> void:
	if arr.size() < music.size():
		arr.resize(music.size())
	for i in arr.size():
		if arr[i] == null: 
			arr[i] = 0.0


func _change_music(ind: int, ch_id: int) -> void:
	var track := track_at(ind)
	if !track: return
	var options = [
		track,
		ch_id, 
		{
			&"ignore_pause": !can_pause, 
			&"volume": volume_db[ind] if volume_db.size() > ind else 0.0,
			&"start_from_sec": start_from_sec[ind] if start_from_sec.size() > ind else 0.0,
			&"subsong": subsong[ind] if subsong.size() > ind else 0,
		}
	]
	if play_immediately:
		music_started.emit(ind)
		var _trans = TransitionManager.current_transition
		if _crossfade && is_instance_valid(_trans) && _trans.name == "crossfade_transition":
			await _trans.end
			if !is_inside_tree():
				return
		var player = await Audio.play_music(options[0], options[1], options[2], play_globally)
		if !is_inside_tree():
			return
		# Pass player as an argument. A lambda capturing it after await lives on
		# the coroutine stack and crashes with "Bad address index" if this node
		# is freed during a fast scene switch.
		_apply_global_music_meta.call_deferred(player)
		_begin_time_scale_sync(ind, player)
		is_paused = false
	else:
		music_buffered.emit(ind)
		buffer = options


func _sync_global_music_connection() -> void:
	if play_globally && Scenes.pre_scene_changed.is_connected(Audio._stop_all_musics_scene_changed):
		Scenes.pre_scene_changed.disconnect(Audio._stop_all_musics_scene_changed)
	if !play_globally && !Scenes.pre_scene_changed.is_connected(Audio._stop_all_musics_scene_changed):
		Scenes.pre_scene_changed.connect(Audio._stop_all_musics_scene_changed)


func _apply_global_music_meta(player: AudioStreamPlayer) -> void:
	if play_globally && is_instance_valid(player):
		player.set_meta(&"play_when_scene_changed", true)


func set_starman_music(track: AudioStream, timer: Timer = null) -> void:
	if track && !_star_music && _switch_music:
		var channel: AudioStreamPlayer = Audio._music_channels.get(BONUS_CHANNEL)
		if is_instance_valid(channel) && channel.playing && channel.stream == _switch_music:
			_switch_position = channel.get_playback_position()
	_star_music = track
	_star_timer = timer
	_update_bonus_music()


func set_p_switch_music(track: AudioStream, timer: Timer = null) -> void:
	_switch_music = track
	# Only fade as the last active switch runs out.
	if !timer || !is_instance_valid(_switch_timer) || timer.time_left >= _switch_timer.time_left:
		_switch_timer = timer
	_switch_position = 0.0
	# Another switch extends the timer beyond the end of the non-looping track.
	_update_bonus_music(track != null && !_star_music)


func clear_bonus_music() -> void:
	_star_music = null
	_star_timer = null
	_switch_music = null
	_switch_timer = null
	_update_bonus_music()


func _physics_process(_delta: float) -> void:
	# Follow the active timer. A stop-after-fade tween could stop the next
	# track on this same player, or keep fading after a second star.
	var timer := _star_timer if _star_music else _switch_timer
	if !is_instance_valid(timer) || timer.is_stopped():
		return
	var channel: AudioStreamPlayer = Audio._music_channels.get(BONUS_CHANNEL)
	if !is_instance_valid(channel) || channel.stream != _bonus_music:
		return
	var volume := minf(1.0, timer.time_left / BONUS_FADE_SEC)
	if !is_equal_approx(channel.volume_linear, volume):
		channel.volume_linear = volume


func _update_bonus_music(restart: bool = false) -> void:
	var next := _star_music if _star_music else _switch_music
	if next == _bonus_music && !restart:
		return
	if !_bonus_music:
		play_immediately = false
		pause_music()
	_bonus_music = next
	set_physics_process(next != null)
	if next:
		# Let Audio replace the stream in place, including a pending same-frame request.
		var offset := 0.0 if _star_music else _switch_position
		Audio.play_music(next, BONUS_CHANNEL, {volume = 0, start_from_sec = offset})
		return

	Audio.stop_music_channel(BONUS_CHANNEL, false)
	play_immediately = true
	if !buffer.is_empty():
		var pending := buffer
		buffer = []
		is_paused = false
		play_buffered(pending)
	elif is_paused:
		unpause_music()


func pause_music(ind: int = index, ch_id: int = channel_id) -> void:
	if !Audio._music_channels.has(ch_id) || !is_instance_valid(Audio._music_channels[ch_id]):
		return
	var music_player = Audio._music_channels[ch_id]
	if music_player.process_mode != Node.ProcessMode.PROCESS_MODE_DISABLED:
		music_player.set_meta("old_process_mode", music_player.process_mode)
	music_player.process_mode = Node.ProcessMode.PROCESS_MODE_DISABLED
	is_paused = true
	music_paused.emit()


func unpause_music(ind: int = index, ch_id: int = channel_id) -> void:
	if !Audio._music_channels.has(ch_id) || !is_instance_valid(Audio._music_channels[ch_id]):
		return
	var music_player = Audio._music_channels[ch_id]
	index = ind
	music_player.process_mode = music_player.get_meta("old_process_mode", 3)
	is_paused = false
	music_unpaused.emit()


func play_or_buffer(ind: int = index, ch_id: int = channel_id) -> void:
	var track := track_at(ind)
	if !track: return
	if !Audio._music_channels.has(ch_id) || !is_instance_valid(Audio._music_channels[ch_id]):
		return
	if !buffer.is_empty():
		buffer[0] = track
		buffer[1] = ch_id
	
	index = ind
	

func play_buffered(buffered_to_play: Array = buffer) -> bool:
	if buffered_to_play.is_empty(): return false
	if buffered_to_play.size() < 3: return false
	if is_paused:
		Audio.stop_all_musics()
	var _trans = TransitionManager.current_transition
	if _crossfade && is_instance_valid(_trans) && _trans.name == "crossfade_transition":
		await _trans.end
		if !is_inside_tree():
			return false
	var player = await Audio.play_music(buffered_to_play[0], buffered_to_play[1], buffered_to_play[2], play_globally)
	if !is_inside_tree():
		return false
	music_resumed_buffered.emit()
	_begin_time_scale_sync(index, player)
	buffered_to_play = []
	is_paused = false
	return true

func set_index(ind: int) -> void:
	index = ind


func _exit_tree() -> void:
	if Audio.music_started.is_connected(_on_audio_music_started):
		Audio.music_started.disconnect(_on_audio_music_started)
	if Audio.music_stopped.is_connected(_on_audio_music_stopped):
		Audio.music_stopped.disconnect(_on_audio_music_stopped)


func _is_time_scale_sync(ind: int) -> bool:
	return ind >= 0 && sync_with_time_scale.size() > ind && sync_with_time_scale[ind]


func _begin_time_scale_sync(ind: int, player: AudioStreamPlayer = null) -> void:
	_stop_time_scale_sync()
	if !_is_time_scale_sync(ind) || !is_instance_valid(player):
		return
	_sync_time_scale = true
	_synced_player = player
	_synced_stream = player.stream
	set_process(true)
	_apply_time_scale_pitch()


func _stop_time_scale_sync() -> void:
	_sync_time_scale = false
	_synced_player = null
	_synced_stream = null
	set_process(false)


func _on_audio_music_started(ch_id: int) -> void:
	if !_sync_time_scale || ch_id != channel_id:
		return
	if !_is_synced_player_current():
		_stop_time_scale_sync()


func _on_audio_music_stopped(ch_id: int, _fading: bool) -> void:
	if ch_id == BONUS_CHANNEL:
		# An external fade (e.g. a boss encounter) owns the channel now.
		set_physics_process(false)
	if !_sync_time_scale || ch_id != channel_id:
		return
	_stop_time_scale_sync()


func _is_synced_player_current() -> bool:
	if !is_instance_valid(_synced_player):
		return false
	if Audio._music_channels.get(channel_id) != _synced_player:
		return false
	if _synced_player.stream != _synced_stream:
		return false
	return true


func _apply_time_scale_pitch() -> void:
	if !_sync_time_scale:
		return
	if !_is_synced_player_current():
		_stop_time_scale_sync()
		return
	var ts: float = maxf(Engine.time_scale, 0.001)
	# OpenMPT playback treats AudioStreamPlayer.pitch_scale inverted.
	if _synced_player.stream is AudioStreamMPT:
		_synced_player.pitch_scale = 1.0 / ts
	else:
		_synced_player.pitch_scale = ts


func _process(_delta: float) -> void:
	if !_sync_time_scale:
		set_process(false)
		return
	_apply_time_scale_pitch()
