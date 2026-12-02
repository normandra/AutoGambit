class_name MapView
extends Control

## Slay-the-Spire 10-Floor Branching DAG Map Screen.

signal node_selected(node_id: String)
signal edit_gambits_requested

const NODE_LABELS: Dictionary = {
	"battle": "Battle",
	"elite": "Elite",
	"event": "Event",
	"camp": "Camp",
	"campfire": "Camp",
	"shop": "Shop",
	"chest": "Chest",
	"boss": "BOSS",
}

const NODE_ICONS: Dictionary = {
	"battle": "res://assets/ui/icons/node_battle.svg",
	"elite": "res://assets/ui/icons/node_elite.svg",
	"event": "res://assets/ui/icons/node_event.svg",
	"campfire": "res://assets/ui/icons/node_camp.svg",
	"shop": "res://assets/ui/icons/node_shop.svg",
	"chest": "res://assets/ui/icons/node_chest.svg",
	"boss": "res://assets/ui/icons/node_boss.svg",
}

const NODE_COLORS: Dictionary = {
	"battle": Color(0.68, 0.24, 0.24),
	"elite": Color(0.52, 0.22, 0.72),
	"event": Color(0.20, 0.44, 0.76),
	"campfire": Color(0.76, 0.42, 0.14),
	"shop": Color(0.14, 0.56, 0.50),
	"chest": Color(0.75, 0.56, 0.16),
	"boss": Color(0.84, 0.18, 0.20),
}

var _margin: MarginContainer
var _root_panel: PanelContainer
var _header_lbl: Label
var _scroll: TouchScrollContainer
var _canvas: _DagCanvas
var _footer_bar: BoxContainer
var _legend_lbl: Label
var _gambits_btn: Button
var _run_state: RunState = null


func _init() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	theme = UiTheme.get_app_theme()

	_margin = MarginContainer.new()
	_margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_margin.add_theme_constant_override("margin_left", 10)
	_margin.add_theme_constant_override("margin_right", 10)
	_margin.add_theme_constant_override("margin_top", 72)
	_margin.add_theme_constant_override("margin_bottom", 10)
	add_child(_margin)

	_root_panel = PanelContainer.new()
	_root_panel.clip_contents = true
	_root_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_root_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_root_panel.add_theme_stylebox_override("panel", UiTheme.make_panel_style(Color(0.09, 0.11, 0.16, 0.94), UiTheme.BORDER_SLATE, 12, 2))
	_margin.add_child(_root_panel)

	var vb := VBoxContainer.new()
	vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vb.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vb.add_theme_constant_override("separation", 6)
	_root_panel.add_child(vb)

	_header_lbl = UiTheme.make_wrap_label("The Clockwork Catacombs — Floor 0 / 10", 15, UiTheme.COL_GOLD)
	vb.add_child(_header_lbl)

	_scroll = TouchScrollContainer.new()
	vb.add_child(_scroll)

	_canvas = _DagCanvas.new()
	_canvas.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_canvas.node_pressed.connect(func(nid: String):
		if not _scroll.was_recent_drag():
			node_selected.emit(nid)
	)
	_scroll.add_child(_canvas)

	_footer_bar = BoxContainer.new()
	_footer_bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_footer_bar.add_theme_constant_override("separation", 8)
	vb.add_child(_footer_bar)

	_legend_lbl = UiTheme.make_wrap_label("Select a highlighted chamber to advance. Open the Gambit Board anytime before combat.", 12, UiTheme.COL_MUTED)
	_footer_bar.add_child(_legend_lbl)

	_gambits_btn = Button.new()
	_gambits_btn.name = "MapGambitsButton"
	_gambits_btn.text = "Gambit Board"
	_gambits_btn.icon = UiTheme.get_kenney_icon("gambit")
	_gambits_btn.expand_icon = true
	_gambits_btn.custom_minimum_size = Vector2(142, 36)
	UiTheme.style_accent_button(_gambits_btn, UiTheme.COL_TARGET, Color.WHITE)
	_gambits_btn.pressed.connect(func(): edit_gambits_requested.emit())
	_footer_bar.add_child(_gambits_btn)


func _ready() -> void:
	var vp := get_viewport()
	if vp != null and not vp.size_changed.is_connected(_relayout):
		vp.size_changed.connect(_relayout)
	_relayout()


func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED or what == NOTIFICATION_VISIBILITY_CHANGED:
		_relayout()


func set_top_offset(px: float) -> void:
	if _margin != null:
		_margin.add_theme_constant_override("margin_top", maxi(56, int(ceil(px)) + 8))


func render_map(run_state: RunState) -> void:
	_run_state = run_state
	if run_state == null:
		return
	var act_text: String = "Act %d — " % run_state.act_number if run_state.act_number > 1 else ""
	_header_lbl.text = "%sThe Clockwork Catacombs — Floor %d / %d" % [act_text, run_state.floor_index, MapGenerator.TOTAL_FLOORS]
	_canvas.rebuild(run_state)
	_relayout()


func _relayout() -> void:
	if _footer_bar == null:
		return
	var vp: Vector2 = UiTheme.get_safe_vp_size(self)
	_footer_bar.vertical = vp.x < 520.0
	if _canvas != null and _scroll != null:
		var avail_w: float = _scroll.size.x - 14.0
		if avail_w < 200.0:
			avail_w = vp.x - 54.0
		_canvas.relayout_nodes(maxf(240.0, avail_w))


class _DagCanvas extends Control:
	signal node_pressed(node_id: String)

	const ROW_STEP_Y: float = 84.0
	const PAD_Y: float = 42.0

	var _node_buttons: Dictionary = {}
	var _node_centers: Dictionary = {}
	var _edges: Array[Array] = []
	var _run_ref: RunState = null


	func rebuild(run_state: RunState) -> void:
		_run_ref = run_state
		for ch in get_children():
			ch.queue_free()
		_node_buttons.clear()
		_node_centers.clear()
		_edges.clear()

		var floors: Array = run_state.map_floors
		var selectable: Array[String] = run_state.get_selectable_node_ids()
		var total_h: float = float(floors.size()) * ROW_STEP_Y + PAD_Y
		custom_minimum_size = Vector2(220.0, total_h)

		for f_idx in range(floors.size()):
			var fl: Array = floors[f_idx]
			for n in fl:
				var nid: String = str(n["id"])
				var n_type: String = str(n["type"])
				var is_avail: bool = selectable.has(nid)
				var is_cleared: bool = run_state.cleared_node_ids.has(nid)
				var is_current: bool = run_state.current_node_id == nid

				var btn := Button.new()
				btn.name = "MapNode_" + nid
				btn.text = "%d:%s" % [int(n["floor"]), str(NODE_LABELS.get(n_type, n_type.capitalize()))]
				btn.clip_text = true
				btn.add_theme_font_size_override("font_size", 12)
				var tex_path: String = str(NODE_ICONS.get(n_type, ""))
				if tex_path != "" and ResourceLoader.exists(tex_path):
					btn.icon = load(tex_path)
					btn.expand_icon = true
				btn.custom_minimum_size = Vector2(64, 38)
				btn.disabled = not is_avail

				var base_col: Color = NODE_COLORS.get(n_type, Color.SLATE_GRAY)
				if is_avail:
					UiTheme.style_accent_button(btn, base_col, UiTheme.BORDER_GOLD)
				elif is_cleared or is_current:
					UiTheme.style_accent_button(btn, Color(0.18, 0.34, 0.24), Color(0.45, 0.85, 0.55))
					btn.text = "✓ " + btn.text
				else:
					UiTheme.style_accent_button(btn, base_col.darkened(0.55), Color(0.28, 0.32, 0.40))

				var cap_id: String = nid
				btn.pressed.connect(func(): node_pressed.emit(cap_id))
				add_child(btn)
				_node_buttons[nid] = {"btn": btn, "lane": float(n["lane"]), "floor": int(n["floor"])}

				for nxt_id in n.get("next", []):
					_edges.append([nid, str(nxt_id), is_cleared or is_current, selectable.has(str(nxt_id))])

		relayout_nodes(maxf(260.0, size.x))


	func relayout_nodes(avail_w: float) -> void:
		if _node_buttons.is_empty():
			return
		var w: float = maxf(240.0, avail_w)
		var btn_w: float = clampf(floor((w - 20.0) / 4.25), 64.0, 118.0)
		var btn_h: float = 40.0
		_node_centers.clear()

		var total_floors: int = _run_ref.map_floors.size() if _run_ref != null else 10
		for nid in _node_buttons.keys():
			var info: Dictionary = _node_buttons[nid]
			var btn: Button = info["btn"]
			var lane: float = float(info["lane"])
			var fl_num: int = int(info["floor"])
			# Floor 1 at bottom, Floor 10 Boss at top (classic Slay-the-Spire climb)
			var inv_row: int = total_floors - fl_num
			var cx: float = lerpf(btn_w * 0.5 + 4.0, w - btn_w * 0.5 - 4.0, lane)
			var cy: float = PAD_Y * 0.65 + float(inv_row) * ROW_STEP_Y + btn_h * 0.5
			btn.position = Vector2(cx - btn_w * 0.5, cy - btn_h * 0.5)
			btn.size = Vector2(btn_w, btn_h)
			_node_centers[nid] = Vector2(cx, cy)

		queue_redraw()


	func _draw() -> void:
		for e in _edges:
			var a_id: String = str(e[0])
			var b_id: String = str(e[1])
			if not _node_centers.has(a_id) or not _node_centers.has(b_id):
				continue
			var pa: Vector2 = _node_centers[a_id]
			var pb: Vector2 = _node_centers[b_id]
			var active_edge: bool = bool(e[2]) and bool(e[3])
			var col: Color = UiTheme.COL_GOLD if active_edge else Color(0.40, 0.46, 0.58, 0.55)
			var width: float = 4.0 if active_edge else 2.2
			draw_line(pa, pb, col, width, true)
