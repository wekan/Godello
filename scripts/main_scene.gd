extends ColorRect


const BoardsScene := preload("res://scenes/boards.tscn")
const BoardScene := preload("res://scenes/board.tscn")

var route : int
var route_scene : Node

@onready var content_container := $ContentContainer
@onready var top_bar := $ContentContainer/TopBar
@onready var user_button := $ContentContainer/TopBar/HBoxContainer/UserButton


func _ready():
# warning-ignore:return_value_discarded
	SceneUtils.connect("change_route_requested", Callable(self, "_on_change_scene_requested"))
	SceneUtils.go_to_boards()

	resized.connect(_layout_header)
	_layout_header()
	call_deferred("_set_user")


func _layout_header():
	var compact := size.x < 480
	var home := $ContentContainer/TopBar/HBoxContainer/HomeButton
	var logout := $ContentContainer/TopBar/HBoxContainer/LogOutButton
	home.text = "" if compact else "All Boards"
	home.tooltip_text = "All Boards"
	home.custom_minimum_size.x = 44 if compact else 144
	logout.text = "" if compact else "Log Out"
	logout.tooltip_text = "Log Out"
	logout.custom_minimum_size.x = 44 if compact else 120
	user_button.visible = size.x >= 680


func _set_user():
	user_button.set_text(DataRepository.active_user.get_full_name())


func _on_change_scene_requested(next_route : int):
	_go_ro_route(next_route)


func _go_ro_route(next_route : int):
	if route_scene:
		route_scene.queue_free()

	route_scene = _get_scene_for_route(next_route).instantiate()
	content_container.add_child(route_scene)
	route = next_route


func _get_scene_for_route(next_route : int) -> PackedScene:
	match next_route:
		SceneUtils.Routes.BOARD:
			return BoardScene
		_:
			return BoardsScene


func _on_HomeButton_pressed():
	SceneUtils.go_to_boards()


func _on_LogOutButton_pressed():
	Events.emit_signal("user_logged_out")
	SceneUtils.go_to_login()
