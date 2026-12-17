extends Control

signal output_changed(vec: Vector2)

@export var max_radius: float = 65.0

var _touch_index: int = -1
var _knob_offset: Vector2 = Vector2.ZERO
var output: Vector2 = Vector2.ZERO


func _draw() -> void:
	var center := size * 0.5
	draw_arc(center, max_radius, 0.0, TAU, 32, Color(0.0, 0.9, 1.0, 0.35), 3.0)
	draw_circle(center + _knob_offset, 26.0, Color(0.0, 0.95, 1.0, 0.55))


func _gui_input(event: InputEvent) -> void:
	var center := size * 0.5
	if event is InputEventScreenTouch:
		if event.pressed and _touch_index == -1:
			_touch_index = event.index
			_update_knob(event.position - center)
		elif not event.pressed and event.index == _touch_index:
			_reset()
	elif event is InputEventScreenDrag and event.index == _touch_index:
		_update_knob(event.position - center)


func _update_knob(delta_vec: Vector2) -> void:
	if delta_vec.length() > max_radius:
		delta_vec = delta_vec.normalized() * max_radius
	_knob_offset = delta_vec
	output = delta_vec / max_radius
	output_changed.emit(output)
	queue_redraw()


func _reset() -> void:
	_touch_index = -1
	_knob_offset = Vector2.ZERO
	output = Vector2.ZERO
	output_changed.emit(output)
	queue_redraw()
