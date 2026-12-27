extends Node
## Class that can load and save profiles, as well as store them in memory.

signal all_profiles_loaded
signal profile_created(name: String)
signal profile_data_saved(name: String)
signal profile_data_saved_user_display(name: String)
signal profile_deleted(name: String)
signal current_profile_set(name: String)
signal current_profile_saved

class Profile:
	var name: String
	var data: Dictionary
	
	func has_completed(level_name: StringName) -> bool:
		if data.has(&"completed_levels"):
			return data.completed_levels.has(level_name)
		return false
	
	func complete_level(level_name: StringName) -> void:
		if !data.has(&"completed_levels"):
			data.completed_levels = []
		
		data.completed_levels.append(level_name)
	
	
	func has_completed_world(world_name: StringName) -> bool:
		if data.has(&"completed_worlds"):
			return data.completed_worlds.has(world_name)
		return false
	
	func complete_world(world_name: StringName) -> void:
		if !data.has(&"completed_worlds"):
			data.completed_worlds = []
		
		data.completed_worlds.append(world_name)
	
	
	func get_next_level_name() -> StringName:
		if data.has(&"next_level"):
			return data.next_level
		return &""
	
	func set_next_level_name(level_name: StringName) -> void:
		data.next_level = level_name
	
	
	func get_world_numbers() -> StringName:
		return StringName(world_text(data.get("world_numbers")))

	static func world_text(value: Variant) -> String:
		if value is Array:
			var parts := PackedStringArray()
			for part in value:
				if part is Array:
					return ""
				var text := world_text(part)
				if text.is_empty():
					return ""
				parts.append(text)
			return "-".join(parts)
		if value is String || value is StringName:
			return value
		# Legacy saves may contain only a numeric world.
		return str(int(value)) if Data.is_save_integer(value) else ""
	
	func set_world_numbers(world: int, level: int) -> void:
		data.world_numbers = &"%d-%d" % [world, level]


var profiles: Dictionary
var current_profile: Profile

const SAVE_FILE_EX = ".ths"

func _ready() -> void:
	load_all_profiles()
	
	create_new_profile(&"debug")
	print("[Profile Manager] Dummy profile set for testing")


func load_all_profiles() -> void:
	if !DirAccess.dir_exists_absolute(&"user://saves/"):
		DirAccess.make_dir_absolute(&"user://saves/")
	
	var dir: DirAccess = DirAccess.open(&"user://saves/")
	if !dir:
		printerr("[Profile Manager] Cannot open saves directory: ", error_string(DirAccess.get_open_error()))
		return
	profiles = {}
	
	for file in dir.get_files():
		if file.begins_with(&"debug"):
			continue
		if file.ends_with(SAVE_FILE_EX):
			file = file.trim_suffix(SAVE_FILE_EX)
			print("[Profile Manager] Loading ", file)
			var err: Error = load_profile(file)
			if err:
				printerr("[Profile Manager] %s has failed to load!" % file)
	
	all_profiles_loaded.emit()
	print("[Profile Manager] All profiles loaded!")


func create_new_profile(_name: StringName) -> void:
	current_profile = Profile.new()
	current_profile.name = _name
	save_current_profile()
	profiles[_name] = current_profile
	
	profile_created.emit(_name)
	print("[Profile Manager] Profile %s created!" % _name)

#func profile_exists(name: StringName) -> bool:
	#return FileAccess.file_exists("user://%s.ths" % name)

## Use this to set current profile
func set_current_profile(_name: StringName) -> bool:
	if profiles.has(_name):
		current_profile = profiles[_name]
		current_profile_set.emit(_name)
		return false
	else:
		create_new_profile(_name)
		current_profile_set.emit(_name)
		return true


func load_profile(_name: StringName) -> Error:
	var path: String = convert_to_path(_name)
	if !FileAccess.file_exists(path):
		create_new_profile(_name)
		return OK
	
	var data: String = FileAccess.get_file_as_string(path)
	var dict = JSON.parse_string(data)
	
	if dict == null:
		OS.alert("Failed to load save " + _name, "Can't load save file!")
		return ERR_INVALID_DATA
	if !(dict is Dictionary):
		printerr("[Profile Manager] Invalid profile data: ", _name)
		return ERR_INVALID_DATA
	
	var profile: Profile = Profile.new()
	profile.name = _name
	profile.data = dict
	_restore_profile_fields(profile.data)
	if dict.get("saved_profile_data") is Dictionary:
		_restore_profile_fields(dict.saved_profile_data)
	if dict.get("saved_values") is Dictionary:
		Data.restore_saved_values(dict.saved_values)
	if Data.is_save_integer(dict.get("remaining_continues")):
		dict.remaining_continues = int(dict.remaining_continues)

	profiles[_name] = profile
	return OK


func _restore_profile_fields(data: Dictionary) -> void:
	for key in ["lives", "deaths"]:
		if Data.is_save_integer(data.get(key)):
			data[key] = int(data[key])
	# Save pipes with a world selector read both parts, even for legacy
	# profiles which only recorded the world. Keep the actual progress intact.
	if data.get("star_world"):
		var selection := Profile.world_text(data.get("star_numbers"))
		if selection.is_empty():
			selection = Profile.world_text(data.get("world_numbers"))
		if selection.get_slice_count("-") < 2 || selection.get_slice("-", 1).is_empty():
			var world := maxi(1, selection.get_slice("-", 0).to_int())
			selection = "%d-1" % world
		data.star_numbers = selection


func delete_profile(_name: StringName) -> void:
	var path: String = convert_to_path(_name)
	if !FileAccess.file_exists(path):
		return
	if profiles.has(_name):
		profiles.erase(_name)
	
	DirAccess.remove_absolute(path)
	profile_deleted.emit(_name)
	print("[Profile Manager] Profile deleted!")


func save_current_profile() -> void:
	if current_profile.data.get("executed") && !Console.cv.can_save_with_console:
		print("[Profile Manager] Save rejected! (Console)")
		return
	if save_profile_data(current_profile.name, current_profile.data):
		current_profile_saved.emit()


func save_profile_data(_name: StringName, _data: Dictionary) -> bool:
	var data = JSON.stringify(_data)
	
	var file: FileAccess = FileAccess.open(
		convert_to_path(_name),
		FileAccess.WRITE
	)
	if !file:
		printerr("[Profile Manager] Cannot open profile ", _name, ": ", error_string(FileAccess.get_open_error()))
		return false
	if !file.store_string(data):
		printerr("[Profile Manager] Cannot write profile ", _name, ": ", error_string(file.get_error()))
		return false
	file.close()
	profile_data_saved.emit(_name)
	print("[Profile Manager] Profile %s saved!" % _name)
	return true


func convert_to_path(file: StringName) -> StringName:
	if file.ends_with(SAVE_FILE_EX):
		file = "user://saves/%s" % [file]
	else:
		file = "user://saves/%s%s" % [file, SAVE_FILE_EX]
	
	return file
