class_name TouchScrollContainer
extends ScrollContainer

## Vertical-only mobile touch ScrollContainer with drag inertia, topmost-hit guard,
## and tap-vs-drag suppression so child buttons/panels never block or mis-fire during scroll.

const DRAG_THRESHOLD: float = 10.0

var _active_touch_idx: int = -1
var _dragging: bool = false
var _moved_far: bool = false
var _press_pos: Vector2 = Vector2.ZERO
var _last_pos: Vector2 = Vector2.ZERO
var _velocity_y: float = 0.0
var _last_drag_msec: int = 0
var _suppress_next_mouse_up: bool = false


func _ready() -> void:
	horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	follow_focus = false
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	size_flags_vertical = Control.SIZE_EXPAND_FILL


func _input(event: InputEvent) -> void:
	if not is_visible_in_tree():
		return

	if event is InputEventScreenTouch:
		var st := event as InputEventScreenTouch
		if st.pressed:
			if _active_touch_idx == -1 and get_global_rect().has_point(st.position) and _is_topmost_at(st.position) and _get_max_scroll_y() > 0:
				_active_touch_idx = st.index
				_dragging = true
				_moved_far = false
				_press_pos = st.position
				_last_pos = st.position
				_velocity_y = 0.0
				_suppress_next_mouse_up = false
		elif st.index == _active_touch_idx:
			_active_touch_idx = -1
			_dragging = false
			if _moved_far:
				_last_drag_msec = Time.get_ticks_msec()
				_suppress_next_mouse_up = true
				_release_descendant_focus()
				var vp := get_viewport()
				if vp != null:
					vp.set_input_as_handled()

	elif event is InputEventScreenDrag and _dragging:
		var sd := event as InputEventScreenDrag
		if sd.index != _active_touch_idx:
			return
		var dx_total: float = absf(sd.position.x - _press_pos.x)
		var dy_total: float = absf(sd.position.y - _press_pos.y)
		if not _moved_far:
			if dy_total > DRAG_THRESHOLD and dy_total >= dx_total * 0.65:
				_moved_far = true
				_last_drag_msec = Time.get_ticks_msec()
				_suppress_next_mouse_up = true
				_last_pos = sd.position
				_release_descendant_focus()
		if _moved_far:
			var dy: float = _last_pos.y - sd.position.y
			var max_y: int = _get_max_scroll_y()
			scroll_vertical = clampi(scroll_vertical + int(round(dy)), 0, max_y)
			_velocity_y = clampf(dy * 32.0, -2400.0, 2400.0)
			_last_pos = sd.position
			_last_drag_msec = Time.get_ticks_msec()
			var vp := get_viewport()
			if vp != null:
				vp.set_input_as_handled()

	elif event is InputEventMouseMotion:
		if _dragging and _moved_far:
			var vp := get_viewport()
			if vp != null:
				vp.set_input_as_handled()

	elif event is InputEventPanGesture:
		var pg := event as InputEventPanGesture
		if absf(pg.delta.y) > 0.01 and get_global_rect().has_point(pg.position) and _is_topmost_at(pg.position) and _get_max_scroll_y() > 0:
			var max_y: int = _get_max_scroll_y()
			scroll_vertical = clampi(scroll_vertical + int(round(pg.delta.y * 28.0)), 0, max_y)
			var vp := get_viewport()
			if vp != null:
				vp.set_input_as_handled()

	elif event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if not mb.pressed and _suppress_next_mouse_up:
			_suppress_next_mouse_up = false
			_release_descendant_focus()
			var vp := get_viewport()
			if vp != null:
				vp.set_input_as_handled()
			return
		if mb.pressed and (mb.button_index == MOUSE_BUTTON_WHEEL_UP or mb.button_index == MOUSE_BUTTON_WHEEL_DOWN):
			if get_global_rect().has_point(mb.position) and _is_topmost_at(mb.position) and _get_max_scroll_y() > 0:
				var step: int = -48 if mb.button_index == MOUSE_BUTTON_WHEEL_UP else 48
				scroll_vertical = clampi(scroll_vertical + step, 0, _get_max_scroll_y())
				var vp := get_viewport()
				if vp != null:
					vp.set_input_as_handled()


func _process(delta: float) -> void:
	if not _dragging and absf(_velocity_y) > 8.0:
		var max_y: int = _get_max_scroll_y()
		var next_y: int = clampi(scroll_vertical + int(round(_velocity_y * delta)), 0, max_y)
		scroll_vertical = next_y
		if next_y <= 0 or next_y >= max_y:
			_velocity_y = 0.0
		else:
			_velocity_y = lerpf(_velocity_y, 0.0, minf(1.0, delta * 8.5))


func was_recent_drag() -> bool:
	return (Time.get_ticks_msec() - _last_drag_msec) < 220


func _get_max_scroll_y() -> int:
	var vbar: VScrollBar = get_v_scroll_bar()
	if vbar != null:
		var bar_max: int = int(ceil(maxf(0.0, vbar.max_value - vbar.page)))
		if bar_max > 0:
			return bar_max
	var max_child_h: float = 0.0
	for ch in get_children():
		if ch == vbar or ch == get_h_scroll_bar():
			continue
		if ch is Control and (ch as Control).visible:
			var ctrl := ch as Control
			max_child_h = maxf(max_child_h, maxf(ctrl.size.y, ctrl.get_combined_minimum_size().y))
	return maxi(0, int(ceil(max_child_h - size.y)))


func _release_descendant_focus() -> void:
	var vp := get_viewport()
	if vp == null:
		return
	var fo: Control = vp.gui_get_focus_owner()
	if fo != null and (fo == self or is_ancestor_of(fo)):
		fo.release_focus()


func _is_topmost_at(global_pos: Vector2) -> bool:
	var cur: Node = self
	while cur != null:
		var parent: Node = cur.get_parent()
		if parent == null:
			break
		if parent is CanvasLayer or parent is Viewport:
			var my_idx: int = cur.get_index()
			for i in range(my_idx + 1, parent.get_child_count()):
				var sib: Node = parent.get_child(i)
				if _subtree_blocks_point(sib, global_pos):
					return false
		elif parent is Control:
			var my_idx: int = cur.get_index()
			for i in range(my_idx + 1, parent.get_child_count()):
				var sib: Node = parent.get_child(i)
				if _subtree_blocks_point(sib, global_pos):
					return false
		cur = parent
	return true


func _subtree_blocks_point(node: Node, pt: Vector2) -> bool:
	if node is CanvasItem and not (node as CanvasItem).visible:
		return false
	if node is Control:
		var ctrl := node as Control
		var contains_pt: bool = ctrl.get_global_rect().has_point(pt)
		if ctrl.clip_contents and not contains_pt:
			return false
		if ctrl.mouse_filter == Control.MOUSE_FILTER_STOP and contains_pt:
			return true
	for i in range(node.get_child_count() - 1, -1, -1):
		if _subtree_blocks_point(node.get_child(i), pt):
			return true
	return false
