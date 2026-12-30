extends Node


var viewport := SubViewport.new()


func _ready():
	viewport.size = Vector2i(1024, 600)
	add_child(viewport)
	var folder = "user://test-" + UUID.v4()
	AppGlobal.local_repository = folder
	AppGlobal.config_file_path = folder.path_join("config.cfg")
	DirAccess.make_dir_recursive_absolute(folder)
	var login = preload("res://scenes/login_register.tscn").instantiate()
	viewport.add_child(login)
	login.backend_elixir_button.button_pressed = true
	login.backend_local_button.button_pressed = true
	assert(AppGlobal.backend == AppGlobal.Storage.LOCAL)
	if not await exercise(true):
		get_tree().quit(1)
		return
	login.backend_elixir_button.button_pressed = true
	assert(AppGlobal.backend == AppGlobal.Storage.ELIXIR)
	login.free()
	if not await exercise(false):
		get_tree().quit(1)
		return
	DirAccess.remove_absolute(AppGlobal.config_file_path)
	DirAccess.remove_absolute(folder)
	print("Godello backend tests passed")
	get_tree().quit()


func exercise(local):
	await get_tree().process_frame
	var board = DataRepository.get_draft_board(false)
	SceneUtils.create_input_field_dialog(SceneUtils.InputFieldDialogMode.CREATE_BOARD, board)
	var dialog = get_tree().root.get_child(-1).get_child(0)
	dialog.input_field.text = "Test"
	dialog.confirmed.emit()
	assert(DataRepository.get_board(board.id) == board)
	var main = preload("res://scenes/main_scene.tscn").instantiate()
	viewport.add_child(main)
	var board_card = main.route_scene.personal_boards_container.get_child(0)
	board_card.pressed.emit()
	var view = main.route_scene
	board = view.model
	view.add_list_button.pressed.emit()
	dialog = get_tree().root.get_child(-1).get_child(0)
	dialog.input_field.text = "A"
	dialog.confirmed.emit()
	DataRepository.create_list(board, "B")
	var a = view.list_container.get_child(0)
	var b = view.list_container.get_child(1)
	a.add_card_button.pressed.emit()
	var details = view.card_details
	details.title_edit.text = "One"
	details._save_card_title()
	details.queue_free()
	DataRepository.get_draft_card(b.model).set_title("Two")
	await get_tree().process_frame
	await get_tree().process_frame
	assert(a.add_card_button.position.y >= a.card_container_scroll.get_rect().end.y)
	var one = a.card_container.get_child(0)
	var two = b.card_container.get_child(0)
	var bottom = b.card_container_scroll.get_global_rect().get_center()
	assert(await drag(one, bottom))
	assert(a.model.cards.is_empty())
	assert(b.model.cards == [two.model, one.model])
	assert(one.model.list_id == b.model.id)
	assert(not a.model.cards_by_id.has(one.model.id))
	assert(b.model.cards_by_id[one.model.id] == one.model)
	assert(await drag(one, two.global_position + Vector2(10, 4)))
	assert(b.model.cards == [one.model, two.model])
	if local:
		var file = AppGlobal.local_repository.path_join(board.id + ".tres")
		var ordered = ResourceLoader.load(file, "", ResourceLoader.CACHE_MODE_IGNORE)
		assert(ordered.lists[0].cards.is_empty())
		assert(ordered.lists[1].cards[0].id == one.model.id)
		assert(ordered.lists[1].cards[1].id == two.model.id)
	var empty = a.card_container_scroll.get_global_rect().get_center()
	assert(await drag(two, empty, true))
	assert(two.get_parent() == b.card_container and two.get_index() == 1)
	assert(b.model.cards == [one.model, two.model])
	assert(await drag(two, empty))
	assert(a.model.cards == [two.model] and b.model.cards == [one.model])
	var path = AppGlobal.local_repository.path_join(board.id + ".tres")
	assert(FileAccess.file_exists(path) == local)
	if local:
		DataRepository.reset_backend()
		Events.boards_loaded.emit()
		var saved = DataRepository.get_board(board.id)
		assert(saved != board)
		board = saved
		assert(saved.lists.size() == 2)
		assert(DataRepository.get_list(a.model.id) == saved.lists[0])
		assert(DataRepository.cards_by_id[one.model.id] == saved.lists[1].cards[0])
		assert(saved.lists[0].cards[0].title == "Two")
		assert(saved.lists[1].cards[0].title == "One")
		assert(saved.lists[1].cards[0].list_id == b.model.id)
	main.free()
	DataRepository.delete_board(board)
	assert(not FileAccess.file_exists(path))
	return true


func drag(card, target, cancel := false):
	var start = card.get_global_rect().get_center()
	var click = InputEventMouseButton.new()
	click.position = start
	click.global_position = start
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	viewport.push_input(click)
	var motion = InputEventMouseMotion.new()
	motion.position = target
	motion.global_position = target
	motion.relative = target - start
	motion.button_mask = MOUSE_BUTTON_MASK_LEFT
	viewport.push_input(motion)
	await get_tree().process_frame
	assert(card.is_dragged)
	if cancel:
		assert(card.get_parent() != card.original_parent)
		viewport.gui_cancel_drag()
	click.position = target
	click.global_position = target
	click.pressed = false
	viewport.push_input(click)
	await get_tree().process_frame
	return not card.is_dragged
