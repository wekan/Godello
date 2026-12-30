class_name ListModel extends Model


@export var board_id: String = ""
@export var title: String = ""
@export var cards: Array = []
@export var cards_by_id: Dictionary = {}


# Needs default values to be loaded as custom resource
func _init(
	_id : String = "",
	_board_id : String  = "",
	_title : String = "",
	_cards : Array = []
):
	super(ModelTypes.LIST, _id)
	board_id = _board_id
	title = _title
	cards = _cards
	index_cards()


func set_title(_title : String):
	title = _title
	_notify_updated()


func add_card(card):
	if not cards_by_id.get(card.id):
		card.list_id = id
		cards.append(card)
		cards_by_id[card.id] = card


func remove_cards():
	cards_by_id.clear()
	cards.clear()


func remove_card(card):
	var card_idx = cards.find(card)
	if card_idx != -1:
		cards.remove_at(card_idx)

	if !cards_by_id.erase(card.id):
		push_error("[list_model.remove_card] remove card with id %s not found" % card.id)


func index_cards():
	cards_by_id.clear()
	for card in cards:
		card.list_id = id
		cards_by_id[card.id] = card


func _notify_updated():
	DataRepository.update_list(self)


func _to_string() -> String:
	return JSON.stringify({
		"title":title,
		"id":id
	})
