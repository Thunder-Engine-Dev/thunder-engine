extends CanvasItem

@export_category("Keep only on these Quality Settings")
@export var maximum: bool = true
@export var medium: bool = false
@export var minimum: bool = false

@onready var quality: SettingsManager.QUALITY = SettingsManager.settings.quality
@onready var QUALITY = SettingsManager.QUALITY

func _ready() -> void:
	SettingsManager.settings_updated.connect(_update_visibility)
	if _is_map_text():
		SettingsManager.tweaks_updated.connect(_update_visibility)
		SettingsManager.tweaks_loaded.connect(_update_visibility)
	_update_visibility()


func _is_map_text() -> bool:
	var parent := get_parent()
	return parent != null && parent.is_in_group(&"map_text")


func _update_visibility() -> void:
	quality = SettingsManager.settings.quality
	if quality == QUALITY.MAX && _is_map_text() && SettingsManager.get_tweak("always_classic_world_texts_on_maps", false):
		quality = QUALITY.MID
	visible = (
		(maximum && quality == QUALITY.MAX) ||
		(medium && quality == QUALITY.MID) ||
		(minimum && quality == QUALITY.MIN)
	)
	
