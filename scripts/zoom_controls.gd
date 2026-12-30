extends HBoxContainer


func _ready():
	$ZoomOut.pressed.connect(_step.bind(-10))
	$ZoomIn.pressed.connect(_step.bind(10))
	$ResetZoom.pressed.connect(InterfaceZoom.set_percent.bind(100))
	InterfaceZoom.changed.connect(_refresh)
	_refresh()


func _step(amount: int):
	InterfaceZoom.set_percent(InterfaceZoom.percent + amount)


func _refresh():
	$ResetZoom.text = "%d%%" % InterfaceZoom.percent
	$ZoomOut.disabled = InterfaceZoom.percent <= InterfaceZoom.MIN_PERCENT
	$ZoomIn.disabled = InterfaceZoom.percent >= InterfaceZoom.max_percent
