extends Control


const ListScene := preload("res://scenes/list.tscn")
const MenuScene := preload("res://scenes/board_menu.tscn")
const CardDetailsScene := preload("res://scenes/card_details.tscn")
const MemberButtonScene := preload("res://scenes/board_member_button.tscn")

var model : BoardModel: set = set_model
var is_receiving_drag_data = true
var column_width := 320
var resize_index := -1
var menu: PanelContainer
var menu_progress := 0.0
var card_details

@onready var list_container: HBoxContainer = $MarginContainer/VBoxContainer/ListContainerScroll/ListContainer
@onready var list_container_scroll: ScrollContainer = $MarginContainer/VBoxContainer/ListContainerScroll
@onready var add_list_button := $MarginContainer/VBoxContainer/ListContainerScroll/ListContainer/AddListButton
@onready var full_screen_overlay := $FullScreenOverlay
@onready var board_members_container := $MarginContainer/VBoxContainer/BoardInfoContainer/BoardMembers
@onready var board_owner_button := $MarginContainer/VBoxContainer/BoardInfoContainer/BoardOwnerButton
@onready var title_label := $MarginContainer/VBoxContainer/BoardInfoContainer/TitleLabel
@onready var add_board_mamber_button = $MarginContainer/VBoxContainer/BoardInfoContainer/AddBoardMemberButton
@onready var previous_list := $MarginContainer/VBoxContainer/BoardInfoContainer/PreviousList
@onready var next_list := $MarginContainer/VBoxContainer/BoardInfoContainer/NextList


func _ready():
	resized.connect(_layout_board)
	previous_list.pressed.connect(_step_list.bind(-1))
	next_list.pressed.connect(_step_list.bind(1))
	list_container_scroll.get_h_scroll_bar().changed.connect(_update_navigation)
	list_container_scroll.get_h_scroll_bar().value_changed.connect(_update_navigation.unbind(1))
# warning-ignore:return_value_discarded
	Events.connect("card_clicked", Callable(self, "_on_card_clicked"))
# warning-ignore:return_value_discarded
	Events.connect("add_card_clicked", Callable(self, "_on_add_card_clicked"))
# warning-ignore:return_value_discarded
	DataRepository.connect("list_created", Callable(self, "_on_list_created"))
# warning-ignore:return_value_discarded
	DataRepository.connect("board_updated", Callable(self, "_on_board_updated"))
# warning-ignore:return_value_discarded
	DataRepository.connect("board_deleted", Callable(self, "_on_board_deleted"))

	full_screen_overlay.set_visible(false)

	var board = DataRepository.get_active_board()
	assert(board)
	set_model(board)

	if AppGlobal.backend == AppGlobal.Storage.LOCAL:
		add_board_mamber_button.hide()


func set_model(_model : BoardModel):
	model = _model
	set_name("Board_" + model.id)
	title_label.set_text(model.title)
	title_label.tooltip_text = model.title

	board_owner_button.set_model(model.user_owner)

	Utils.clear_children(board_members_container)
	for member in model.members:
		var button = MemberButtonScene.instantiate()
		board_members_container.add_child(button)
		button.set_model(member)
		button.set_board(model)

	# In a high performance/production scenario, we wouldn't always clear the
	# children and recreate them. Instead, we change just what changed.
	# But for the sake of this project, this is enough.
	Utils.clear_children(list_container, [add_list_button])

	for list in model.lists:
		_add_list(list)
	_layout_board()


func _layout_board():
	var margins: MarginContainer = $MarginContainer
	var padding := margins.get_theme_constant("margin_left") + margins.get_theme_constant("margin_right")
	var available := maxi(1, int(size.x) - padding)
	var gap := list_container.get_theme_constant("separation")
	var count := maxi(1, floori((available + gap) / (320.0 + gap)))
	var width := floori((available + gap) / float(count)) - gap
	if width != column_width and resize_index == -1:
		resize_index = roundi(list_container_scroll.scroll_horizontal / float(column_width + gap))
		_restore_column()
	column_width = width
	for child in list_container.get_children():
		child.custom_minimum_size.x = column_width
	board_owner_button.visible = count > 1
	board_members_container.visible = size.x > 500 + 52 * model.members.size()
	if is_instance_valid(menu):
		_position_menu(menu_progress)


func _restore_column():
	# Wait for the container to recompute the scroll range after zoom or rotation.
	await get_tree().process_frame
	list_container_scroll.scroll_horizontal = resize_index * (column_width + list_container.get_theme_constant("separation"))
	resize_index = -1


func _step_list(direction: int):
	var step := column_width + list_container.get_theme_constant("separation")
	var index := roundi(list_container_scroll.scroll_horizontal / float(step))
	list_container_scroll.scroll_horizontal = (index + direction) * step


func _update_navigation():
	var bar := list_container_scroll.get_h_scroll_bar()
	previous_list.disabled = bar.value <= 0
	next_list.disabled = bar.value + bar.page >= bar.max_value
	previous_list.visible = bar.page < bar.max_value
	next_list.visible = previous_list.visible


func _can_drop_data(mouse_pos, data):
	if data is Dictionary and data.get("model") is ListModel:
		is_receiving_drag_data = true

		var list_node = data.node

		if list_node.get_parent() != list_container:
			list_node.get_parent().remove_child(list_node)
			list_container.add_child(list_node)

		if (list_container.get_child_count() - 1) > 1:
			var closest_list = DragUtils.find_closest_horizontal_child(
				mouse_pos, list_node, list_container, list_container_scroll, "AddListButton"
			)

			if closest_list[0]:
#				var curr_idx = list_node.get_index()
				var closest_idx = closest_list[0].get_index()
				var next_idx = max(0, closest_idx + (-1 if closest_list[1] else 0))
				list_container.move_child(list_node, next_idx)

		_make_button_last_item()
		return true

	is_receiving_drag_data = false
	return false


func _drop_data(_pos, data):
	if data is Dictionary and data.get("model") is ListModel:
		Events.emit_signal("list_dropped", data)


func _make_button_last_item():
	var amount = list_container.get_child_count()
	if amount > 1:
		list_container.move_child(add_list_button, amount - 1)


func _on_card_clicked(model_local):
	card_details = CardDetailsScene.instantiate()
	full_screen_overlay.add_child(card_details)
	card_details.set_card(model_local)
	full_screen_overlay.set_visible(true)

	# Yield until the details modal is exited (when closed, it removes itself with queue_free).
	await card_details.tree_exited
	full_screen_overlay.set_visible(false)


func _on_add_card_clicked(list):
	card_details = CardDetailsScene.instantiate()
	full_screen_overlay.add_child(card_details)

	var draft_card = DataRepository.get_draft_card(list)
	card_details.set_card(draft_card)
	full_screen_overlay.set_visible(true)

	await card_details.tree_exited
	full_screen_overlay.set_visible(false)


func _add_list(list : ListModel):
	var list_element = ListScene.instantiate()
	list_container.add_child(list_element)
	list_element.set_model(list)
	list_element.custom_minimum_size.x = column_width
	_make_button_last_item()


func _on_list_created(list : ListModel):
	if list and list.board_id == model.id:
		_add_list(list)


func _on_board_updated(board):
	if model and board.id == model.id:
		set_model(board)


func _on_board_deleted(board):
	if model and board.id == model.id:
		SceneUtils.go_to_boards()


func _position_menu(progress: float):
	menu_progress = progress
	var width := size.x if size.x < 600 else minf(420, size.x * 0.5)
	menu.offset_left = -width * progress
	menu.offset_right = width * (1.0 - progress)


func _on_ShowMenuButton_pressed():
	if is_instance_valid(menu):
		return
	menu = MenuScene.instantiate()
	add_child(menu)
	move_child(menu, full_screen_overlay.get_index())
	menu.set_board(model)
	_position_menu(0.0)
	var tween = menu.create_tween()
	tween.tween_method(_position_menu, 0.0, 1.0, 0.2).set_trans(Tween.TRANS_SINE)
	await menu.menu_close_requested
	tween.kill()
	tween = menu.create_tween()
	tween.tween_method(_position_menu, menu_progress, 0.0, 0.2).set_trans(Tween.TRANS_QUAD)
	await tween.finished
	menu.queue_free()


func _on_AddListButton_pressed():
	SceneUtils.create_input_field_dialog(SceneUtils.InputFieldDialogMode.CREATE_LIST, model)


func _on_AddBoardMemberButton_pressed():
	SceneUtils.create_input_field_dialog(SceneUtils.InputFieldDialogMode.ADD_BOARD_MEMBER, model)
