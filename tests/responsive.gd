extends Node

const SIZES := [
	Vector2i(288, 280), Vector2i(320, 280), Vector2i(320, 480), Vector2i(390, 844), Vector2i(768, 1024),
	Vector2i(1024, 768), Vector2i(1440, 900), Vector2i(1920, 1080),
	Vector2i(844, 390), Vector2i(568, 320), Vector2i(320, 480)
]
const LONG_TITLE := "A long title for a project that should wrap without pushing buttons off the screen"
var viewport := SubViewport.new()
var failures := 0


func _ready():
	viewport.size = SIZES[0]
	add_child(viewport)
	var login = preload("res://scenes/login_register.tscn").instantiate()
	viewport.add_child(login)
	for dimensions in SIZES:
		viewport.size = dimensions
		for form in [login.sign_in_local, login.sign_up_form, login.settings_panel]:
			login._show_form(form)
			await settle()
			fits(form)
	login.free()

	# Populate in memory without reading or writing the user's boards.
	AppGlobal.backend = AppGlobal.Storage.ELIXIR
	DataRepository.reset_backend()
	for i in 12:
		var board = DataRepository.get_draft_board(false)
		board.title = LONG_TITLE
		DataRepository.add_board(board)
	var main = preload("res://scenes/main_scene.tscn").instantiate()
	viewport.add_child(main)
	var grid = main.route_scene.personal_boards_container
	for dimensions in SIZES:
		viewport.size = dimensions
		await settle()
		fits(main.user_button.get_parent())
		fits(main.user_button.get_parent().get_node("LogOutButton"))
		fits(grid)
		for tile in grid.get_children():
			fits(tile)
			check(tile.size.x >= 238, "tile too small")
	grid.get_child(0).pressed.emit()
	var view = main.route_scene
	for i in 6:
		var list = ListModel.new(str(i), view.model.id, LONG_TITLE)
		for j in 8:
			list.add_card(CardModel.new(str(i, "-", j), list.id, LONG_TITLE))
		DataRepository.add_list(list)
	view.set_model(view.model)
	var first = view.list_container.get_child(0)
	var card = first.card_container.get_child(0)
	view._on_ShowMenuButton_pressed()
	await get_tree().create_timer(0.25).timeout
	for dimensions in SIZES:
		viewport.size = dimensions
		await settle()
		fits(view.title_label.get_parent())
		fits(view.menu)
		check(view.menu.menu_actions.get_global_rect().end.y <= dimensions.y, "menu actions clipped")
		check(view.list_container_scroll.get_h_scroll_bar().size.y >= 12, "thin horizontal scrollbar")
		check(first.card_container_scroll.get_v_scroll_bar().size.x >= 12, "thin vertical scrollbar")
		check(first.size.x <= view.list_container_scroll.size.x, "list too wide")
		check(card.size.x <= first.size.x, "card too wide")
		check(first.add_card_button.get_global_rect().end.y <= dimensions.y, "footer clipped")
		check(first.add_card_button.size.y >= 44, "small footer")
		if dimensions.x < 600:
			check(view.next_list.visible and not view.next_list.disabled, "navigation hidden")
			view.next_list.pressed.emit()
			await settle()
			fits(view.list_container.get_child(1))
			for i in 5:
				view.next_list.pressed.emit()
			await settle()
			fits(view.add_list_button)
			check(view.next_list.disabled, "navigation past the final column")
			for i in 6:
				view.previous_list.pressed.emit()
			await settle()
			fits(first)
	view.menu.menu_close_requested.emit()
	view._on_card_clicked(card.model)
	var details = view.card_details
	for dimensions in SIZES:
		viewport.size = dimensions
		await settle()
		fits(details.get_node("ScrollContainer"))
		fits(details.get_node("ScrollContainer/PanelContainer"))
		fits(details.close_button)
		fits(details.archive_button)
	if failures == 0:
		print("Responsive layout tests passed")
	get_tree().quit(1 if failures else 0)


func settle():
	await get_tree().process_frame
	await get_tree().process_frame


func fits(control):
	var rect = control.get_global_rect()
	check(rect.position.x >= -1 and rect.end.x <= viewport.size.x + 1, str(control.name, " outside ", rect))


func check(ok, message):
	if not ok:
		failures += 1
		print("FAIL ", viewport.size, " ", message)
