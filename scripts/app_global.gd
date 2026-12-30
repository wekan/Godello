extends Node


enum Storage {LOCAL,ELIXIR}

var backend: int = Storage.LOCAL
var local_repository : String = "user://repository"
var executable_path : String
var config_file_path = "user://config.cfg"
var local_owner = UserModel.new("1","Local","User")		# temporary user for local backend might add the feature of multiple local users.
var local_backend = preload("res://scripts/local_storage.gd")


func _ready() -> void:
	var window := get_window()
	if OS.has_feature("pc") and DisplayServer.get_name() != "headless":
		window.mode = Window.MODE_MAXIMIZED
	executable_path = OS.get_executable_path()
	load_config()
	_start_backend()


func load_config() -> void:
	var config = ConfigFile.new()
	var err = config.load(config_file_path)

	if err == ERR_FILE_NOT_FOUND:
		return
	if err != OK:
		push_error("[app_global.load_config] couldn't load config file error %d" % err)
	else:
		backend = config.get_value("server","backend",backend)
		local_repository = config.get_value("local","repository_path",local_repository)


func save_config() -> void:
	var config = ConfigFile.new()
	config.set_value("server","backend",backend)
	config.set_value("local","repository_path",local_repository)

	var err = config.save(config_file_path)

	if err != OK:
		push_error("app_global.save_config] couldn't save config file error %d" % err)


func set_backend(value: int) -> void:
	if backend == value:
		return
	backend = value
	save_config()
	_start_backend()
	DataRepository.reset_backend()


func _start_backend() -> void:
	var storage = get_node_or_null("LocalStorage")
	if storage:
		storage.free()
	if backend == Storage.LOCAL:
		add_child(local_backend.new())
