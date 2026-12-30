extends Node


# warning-ignore-all:unused_signal
signal user_logged_in(user)
signal user_logged_out()

signal card_clicked(model)
signal card_dragged(node, model)
signal card_dropped(_drop_data, into_list)

signal list_dragged(node, model)
signal list_dropped(_drop_data)
signal add_card_clicked(list)

signal order_updated(nodes, model_type)
signal boards_loaded
