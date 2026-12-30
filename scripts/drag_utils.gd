class_name DragUtils extends Object


static func _get_drag_data(_node, _model) -> Dictionary:
	return {
		"node": _node,
		"model": _model
	}


static func find_closest_horizontal_child(mouse_pos, compare_to, container, container_scroll, ignore_child = null) -> Array:
	var closest_child
	var last_distance : float = -1
	var is_before := true

	var scrolled_mouse_pos := Vector2(mouse_pos.x + container_scroll.scroll_horizontal, mouse_pos.y)

	for child in container.get_children():
		if ignore_child and child.get_name() == ignore_child:
			continue

		var distance : float = child.get_position().distance_to(scrolled_mouse_pos)

		if last_distance == -1 or (distance < last_distance):
			last_distance = distance
			closest_child = child

	if closest_child and closest_child != compare_to:
		var x = closest_child.get_position().x
		var width = closest_child.get_size().x
		is_before = scrolled_mouse_pos.x <= (x + width * 0.5)
		return [closest_child, is_before]

	return [false]
