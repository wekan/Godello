extends PanelContainer


const StyleDragged := preload("res://assets/style_panel_list_dragged.tres")
const ListDragPreview := preload("res://scenes/list_mouse_preview.tscn")
const CardScene := preload("res://scenes/card.tscn")

var model : ListModel: get = get_model, set = set_model
var is_dragged := false: set = set_is_dragged
var is_any_data_dragged := false

@onready var list_content := $MarginContainer
@onready var card_container := $MarginContainer/VerticalContent/CardContainerScroll/CardContainer
@onready var card_container_scroll := $MarginContainer/VerticalContent/CardContainerScroll
@onready var title_label := $MarginContainer/VerticalContent/TitleContainer/Title
@onready var add_card_button := $MarginContainer/VerticalContent/AddCardButton


func _ready():
	set_default_cursor_shape(Control.CURSOR_POINTING_HAND)

# warning-ignore:return_value_discarded
	Events.connect("card_dragged", Callable(self, "_on_card_dragged"))
# warning-ignore:return_value_discarded
	Events.connect("card_dropped", Callable(self, "_on_card_dropped"))
# warning-ignore:return_value_discarded
	Events.connect("list_dragged", Callable(self, "_on_list_dragged"))
# warning-ignore:return_value_discarded
	Events.connect("list_dropped", Callable(self, "_on_list_dropped"))

# warning-ignore:return_value_discarded
	DataRepository.connect("card_created", Callable(self, "_on_card_created"))
# warning-ignore:return_value_discarded
	DataRepository.connect("list_updated", Callable(self, "_on_list_updated"))
# warning-ignore:return_value_discarded
	DataRepository.connect("list_deleted", Callable(self, "_on_list_deleted"))


func _unhandled_input(event):
	# Since Godot doesn't handle drops in failed places,
	# we have to handle this by ourselves
	if event is InputEventMouseButton and is_dragged:
		set_is_dragged(false)


func set_model(_model : ListModel):
	model = _model
	set_name("List_" + model.id)

	title_label.set_text(model.title)
	title_label.tooltip_text = model.title

	for card in model.cards:
		add_card(card)


func get_model():
	return model


func set_is_dragged(value := true):
	if value:
		set("theme_override_styles/panel", StyleDragged)
	else:
		set("theme_override_styles/panel", null)

	list_content.set_visible(not value)
	is_dragged = value


func add_card(card : CardModel):
	var card_element = CardScene.instantiate()
	card_container.add_child(card_element)
	card_element.set_model(card)


func _get_drag_data(_pos):
	var list = ListDragPreview.instantiate()
	get_parent().add_child(list)
	list.set_data(self, get_model())
	get_parent().remove_child(list)
	list.custom_minimum_size.x = size.x
	set_drag_preview(list)

	set_is_dragged()

	Events.emit_signal("list_dragged", self, get_model())

	return list.drag_data


func _can_drop_data(mouse_pos, data):
	if not data is Dictionary or not data.get("model") is CardModel:
		return false

	var card_node = data.node
	if card_node.get_parent() != card_container:
		card_node.reparent(card_container, false)

	# Compare in content coordinates, including the title, padding and scroll.
	var y = mouse_pos.y + global_position.y - card_container.global_position.y
	var index = 0
	for child in card_container.get_children():
		if child == card_node:
			continue
		if child.visible and y < child.position.y + child.size.y / 2:
			break
		index += 1
	card_container.move_child(card_node, index)
	return true


func _drop_data(_pos, data):
	Events.card_dropped.emit(data, model)


func _on_card_created(_model):
	if _model.list_id == model.id:
		add_card(_model)


func _on_card_dragged(_node, _model):
	is_any_data_dragged = true


func _on_card_dropped(_drop_data, _into_list):
	is_any_data_dragged = false


func _on_list_updated(_model):
	if _model.id == model.id:
		title_label.text = _model.title
		title_label.tooltip_text = _model.title


func _on_list_deleted(_model):
	if _model.id == model.id:
		queue_free()


func _on_list_dragged(_node, _model):
	is_any_data_dragged = true
	set("mouse_filter", MOUSE_FILTER_PASS)


func _on_list_dropped(_drop_data):
	is_any_data_dragged = false
	set("mouse_filter", MOUSE_FILTER_STOP)

	if _drop_data and _drop_data["node"] == self:
		set_is_dragged(false)
		Events.emit_signal("order_updated", get_parent().get_children(), Model.ModelTypes.LIST)


func _on_AddCardButton_pressed():
	Events.emit_signal("add_card_clicked", model)


func _on_ListActionsButton_pressed():
	SceneUtils.create_input_field_dialog(
		SceneUtils.InputFieldDialogMode.EDIT_LIST,
		DataRepository.get_board(model.board_id), model
	)
