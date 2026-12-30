extends Node


const FILE_FORMAT = ".tres"


func _init() -> void:
	name = "LocalStorage"


func _ready() -> void:
# warning-ignore:return_value_discarded
	Events.connect("boards_loaded", Callable(self, "_load_boards"))
# warning-ignore:return_value_discarded
	DataRepository.connect("board_created", Callable(self, "_save_data"))
# warning-ignore:return_value_discarded
	DataRepository.connect("board_deleted", Callable(self, "_on_board_deleted"))
# warning-ignore:return_value_discarded
	DataRepository.connect("board_updated", Callable(self, "_on_data_event"))
# warning-ignore:return_value_discarded
	DataRepository.connect("list_created", Callable(self, "_on_data_event"))
# warning-ignore:return_value_discarded
	DataRepository.connect("list_deleted", Callable(self, "_on_data_event"))
# warning-ignore:return_value_discarded
	DataRepository.connect("list_updated", Callable(self, "_on_data_event"))
# warning-ignore:return_value_discarded
	DataRepository.connect("card_created", Callable(self, "_on_data_event"))
# warning-ignore:return_value_discarded
	DataRepository.connect("card_deleted", Callable(self, "_on_data_event"))
# warning-ignore:return_value_discarded
	DataRepository.connect("card_updated", Callable(self, "_on_data_event"))

	_check_repository_exist()


func _load_boards() -> void:
	var dir := DirAccess.open(AppGlobal.local_repository)
	if dir == null:
		push_error("Cannot open board directory: %s" % AppGlobal.local_repository)
		return

	for file_name in dir.get_files():
		if not file_name.ends_with(FILE_FORMAT):
			continue
		var path := AppGlobal.local_repository.path_join(file_name)
		var board := ResourceLoader.load(path, "", ResourceLoader.CACHE_MODE_IGNORE) as BoardModel
		if board == null or board.id + FILE_FORMAT != file_name:
			push_warning("Skipping invalid board: %s" % path)
			continue
		board.user_owner = AppGlobal.local_owner
		# Rebuild the lookup tables from the saved order.
		var lists := board.lists.duplicate()
		board.remove_lists()
		DataRepository.add_board(board)
		for list in lists:
			list.index_cards()
			DataRepository.add_list(list)


func _board_path(board: BoardModel) -> String:
	return AppGlobal.local_repository.path_join(board.id + FILE_FORMAT)


func _save_data(board: BoardModel) -> void:
	if DataRepository.boards_by_id.get(board.id) != board:
		return
	var err := ResourceSaver.save(board, _board_path(board))
	if err != OK:
		push_error("Cannot save board %s: %s" % [board.id, error_string(err)])


func _on_board_deleted(board: BoardModel) -> void:
	var path := _board_path(board)
	if FileAccess.file_exists(path):
		var err := DirAccess.remove_absolute(path)
		if err != OK:
			push_error("Cannot delete board %s: %s" % [board.id, error_string(err)])


func _on_data_event(model: Model) -> void:
	var board = model if model is BoardModel else DataRepository.active_board
	if board != null:
		_save_data(board)


func _check_repository_exist() -> void:
	var err := DirAccess.make_dir_recursive_absolute(AppGlobal.local_repository)
	if err != OK:
		push_error("Cannot create board directory: %s" % error_string(err))
