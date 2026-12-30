extends Node

signal changed

const MIN_PERCENT := 75
const MAX_PERCENT := 250
const MIN_LAYOUT := Vector2(288, 280)

var percent := 100
var max_percent := MAX_PERCENT
var density := 1.0
var touches := {}
var pinch_start := 0.0
var pinch_percent := 100
var gesture_percent := 100.0


func _ready():
	var window := get_window()
	window.dpi_changed.connect(_update_density)
	window.size_changed.connect(_apply_zoom)
	_update_density()


func _update_density():
	var screen := get_window().current_screen
	density = DisplayServer.screen_get_scale(screen)
	if OS.has_feature("mobile"):
		density = DisplayServer.screen_get_dpi(screen) / 160.0
	elif OS.has_feature("windows") or OS.has_feature("linux"):
		density = maxf(density, DisplayServer.screen_get_dpi(screen) / 96.0)
	density = maxf(1.0, density)
	if OS.has_feature("pc") and DisplayServer.get_name() != "headless":
		get_window().min_size = Vector2i((MIN_LAYOUT * density).ceil())
	_apply_zoom()


func set_percent(value: int):
	percent = clampi(value, MIN_PERCENT, max_percent)
	gesture_percent = percent
	_apply_zoom()


func _apply_zoom():
	var window := get_window()
	var available := Vector2(window.size) / MIN_LAYOUT
	# Keep the toolbar accessible even on rotation or a narrow split screen.
	var fit := maxf(0.1, minf(available.x, available.y))
	var base := minf(density, fit)
	var limit := floori(100.0 * fit / base)
	max_percent = clampi(limit, 100, MAX_PERCENT)
	if percent > max_percent:
		percent = max_percent
		gesture_percent = percent
	var scale := base * percent / 100.0
	if not is_equal_approx(window.content_scale_factor, scale):
		window.content_scale_factor = scale
	changed.emit()


func _input(event):
	if event is InputEventMagnifyGesture and touches.size() < 2:
		# Trackpad increments can be smaller than one percentage point.
		gesture_percent = clampf(gesture_percent * event.factor, MIN_PERCENT, max_percent)
		percent = roundi(gesture_percent)
		_apply_zoom()
		get_viewport().set_input_as_handled()
	elif event is InputEventScreenTouch:
		if event.pressed:
			touches[event.index] = event.position * get_window().content_scale_factor
		else:
			touches.erase(event.index)
		if touches.size() == 2:
			if get_viewport().gui_is_dragging():
				get_viewport().gui_cancel_drag()
			pinch_start = _distance()
			pinch_percent = percent
			get_viewport().set_input_as_handled()
		else:
			pinch_start = 0.0
	elif event is InputEventScreenDrag and touches.has(event.index):
		# Compare physical distances so changing zoom cannot feed back into the pinch.
		touches[event.index] = event.position * get_window().content_scale_factor
		if pinch_start > 0.0:
			set_percent(roundi(pinch_percent * _distance() / pinch_start))
			get_viewport().set_input_as_handled()


func _distance() -> float:
	var points := touches.values()
	return points[0].distance_to(points[1])


func _notification(what):
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		touches.clear()
		pinch_start = 0.0
