extends "res://scripts/section_page.gd"

const Preferences = preload("res://scripts/preferences.gd")
var config: ConfigFile


func _ready() -> void:
	super._ready()
	config = Preferences.load_config()
	$VolumeSlider.set_value_no_signal(float(config.get_value("audio", "master_volume", 0.8)))
	update_volume_label($VolumeSlider.value)
	$VolumeSlider.value_changed.connect(on_volume_changed)
	$SaveTimer.timeout.connect(save_settings)


func on_volume_changed(value: float) -> void:
	config.set_value("audio", "master_volume", value)
	Preferences.apply_volume(config)
	update_volume_label(value)
	$SaveTimer.start()


func update_volume_label(value: float) -> void:
	$VolumeLabel.text = "صدای کلی  %d%%" % roundi(value * 100.0)


func save_settings() -> void:
	Preferences.save_config(config)


func go_back() -> void:
	save_settings()
	super.go_back()
