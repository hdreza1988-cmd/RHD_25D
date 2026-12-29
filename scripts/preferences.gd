extends RefCounted

const CONFIG_PATH = "user://preferences.cfg"


static func load_config() -> ConfigFile:
	var config := ConfigFile.new()
	config.load(CONFIG_PATH)
	return config


static func save_config(config: ConfigFile) -> void:
	config.save(CONFIG_PATH)


static func apply_volume(config: ConfigFile) -> void:
	var volume := clampf(float(config.get_value("audio", "master_volume", 0.8)), 0.0, 1.0)
	AudioServer.set_bus_mute(0, volume <= 0.0)
	AudioServer.set_bus_volume_db(0, linear_to_db(maxf(volume, 0.0001)))
