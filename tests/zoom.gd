extends Node

var controls: HBoxContainer
var failed := false


func _ready():
	var window := get_window()
	window.size = Vector2i(1170, 2532)
	InterfaceZoom.density = 3.0
	InterfaceZoom._apply_zoom()
	var login = preload("res://scenes/login_register.tscn").instantiate()
	add_child(login)
	controls = login.get_node("ZoomControls")
	await expect(100)
	click("ZoomIn")
	await expect(110)
	click("ZoomOut")
	await expect(100)
	touch(1, 200, true)
	touch(3, 600, true)
	drag(3, 680)
	await expect(120)
	drag(1, 240)
	await expect(110)
	drag(3, 560)
	await expect(80)
	touch(3, 560, false)
	touch(1, 240, false)
	login.free()

	AppGlobal.backend = AppGlobal.Storage.ELIXIR
	DataRepository.reset_backend()
	var board = DataRepository.get_draft_board(false)
	DataRepository.add_board(board)
	for i in 6:
		DataRepository.add_list(ListModel.new(str(i), board.id, "List " + str(i)))
	var main = preload("res://scenes/main_scene.tscn").instantiate()
	add_child(main)
	controls = main.get_node("ContentContainer/TopBar/HBoxContainer/ZoomControls")
	await expect(80)
	click("ResetZoom")
	await expect(100)
	main.route_scene._go_to_board(board)
	await expect(100)
	var view = main.route_scene
	view.next_list.pressed.emit()
	view.next_list.pressed.emit()
	await expect(100)
	var magnify := InputEventMagnifyGesture.new()
	magnify.factor = 1.25
	window.push_input(magnify, true)
	await expect(125)
	var third = view.list_container.get_child(2)
	if absf(third.global_position.x - view.list_container_scroll.global_position.x) > 1:
		print("FAIL zoom lost the current list ", third.get_global_rect())
		failed = true
	InterfaceZoom.set_percent(500)
	await expect(135)
	window.size = Vector2i(960, 1920)
	await expect(111)
	InterfaceZoom.set_percent(1)
	await expect(75)
	click("ResetZoom")
	await expect(100)
	if not failed:
		print("Zoom tests passed")
	get_tree().quit(1 if failed else 0)


func click(button: String):
	var event := InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_LEFT
	event.position = controls.get_node(button).get_global_rect().get_center()
	event.global_position = event.position
	event.pressed = true
	get_window().push_input(event, true)
	event.pressed = false
	get_window().push_input(event, true)


func touch(index: int, x: float, pressed: bool):
	var event := InputEventScreenTouch.new()
	event.index = index
	event.position = Vector2(x, 900) / get_window().content_scale_factor
	event.pressed = pressed
	get_window().push_input(event, true)


func drag(index: int, x: float):
	var event := InputEventScreenDrag.new()
	event.index = index
	event.position = Vector2(x, 900) / get_window().content_scale_factor
	get_window().push_input(event, true)


func expect(value: int):
	await get_tree().process_frame
	await get_tree().process_frame
	var label = controls.get_node("ResetZoom").text
	var visible = get_viewport().get_visible_rect()
	if label != "%d%%" % value or not is_equal_approx(get_window().content_scale_factor, 3.0 * value / 100):
		print("FAIL expected ", value, " saw ", label, " at ", get_window().content_scale_factor)
		failed = true
	if not visible.encloses(controls.get_global_rect()):
		print("FAIL controls clipped ", controls.get_global_rect(), " in ", visible)
		failed = true
