class_name TouchScrollContainer
extends ScrollContainer

## Vertical-only mobile touch ScrollContainer with drag inertia and tap-vs-drag guard.

const DRAG_THRESHOLD: float = 10.0

var _dragging: bool = false
var _moved_far: bool = false
var _press_pos: Vector2 = Vector2.ZERO
var _last_pos: Vector2 = Vector2.ZERO
var _velocity_y: float = 0.0
var _last_drag_msec: int = 0


func _ready() -> void:
	horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	follow_focus = false
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	size_flags_vertical = Control.SIZE_EXPAND_FILL


func _gui_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		var st := event as InputEventScreenTouch
		if st.pressed:
			_dragging = true
			_moved_far = false
			_press_pos = st.position
			_last_pos = st.position
			_velocity_y = 0.0
		else:
			if _moved_far:
				_last_drag_msec = Time.get_ticks_msec()
			_dragging = false
	elif event is InputEventScreenDrag and _dragging:
		var sd := event as InputEventScreenDrag
		if sd.position.distance_to(_press_pos) > DRAG_THRESHOLD:
			_moved_far = true
			_last_drag_msec = Time.get_ticks_msec()
		var dy: float = _last_pos.y - sd.position.y
		scroll_vertical = maxi(0, scroll_vertical + int(round(dy)))
		_velocity_y = dy * 35.0
		_last_pos = sd.position


func _process(delta: float) -> void:
	if not _dragging and absf(_velocity_y) > 8.0:
		scroll_vertical = maxi(0, scroll_vertical + int(round(_velocity_y * delta)))
		_velocity_y = lerpf(_velocity_y, 0.0, minf(1.0, delta * 8.5))


func was_recent_drag() -> bool:
	return (Time.get_ticks_msec() - _last_drag_msec) < 180
