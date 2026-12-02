class_name ResponsiveModal
extends Control

## Clamped Ivalice-framed RPG modal container with painterly mist backdrop & Cinzel header.

signal closed

var target_max_size: Vector2 = Vector2(780.0, 560.0)
var min_outer_pad: float = 12.0

var _dimmer: ColorRect
var _margin: MarginContainer
var _panel: PanelContainer
var _bg_tex: TextureRect
var _root_vbox: VBoxContainer
var _header_box: BoxContainer
var _title_lbl: Label
var _close_btn: Button
var _body_holder: MarginContainer
var _in_layout: bool = false
var _last_layout_vp: Vector2 = Vector2(-1.0, -1.0)
var _last_margins := Vector4i(-1, -1, -1, -1)


func _init(p_title: String = "Modal", p_target_size: Vector2 = Vector2(780.0, 560.0), p_closable: bool = true) -> void:
	target_max_size = p_target_size
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	theme = UiTheme.get_app_theme()

	_dimmer = ColorRect.new()
	_dimmer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_dimmer.color = Color(0.015, 0.022, 0.042, 0.78)
	_dimmer.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_dimmer)

	_margin = MarginContainer.new()
	_margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_margin.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_margin)

	_panel = PanelContainer.new()
	_panel.clip_contents = true
	_panel.custom_minimum_size = Vector2.ZERO
	_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_panel.add_theme_stylebox_override("panel", UiTheme.make_ivalice_panel_style(16, 12))
	_margin.add_child(_panel)

	var mist_tex: Texture2D = UiTheme._load_tex(UiTheme.TEX_IVALICE_BG)
	if mist_tex != null:
		_bg_tex = TextureRect.new()
		_bg_tex.texture = mist_tex
		_bg_tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		_bg_tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		_bg_tex.modulate = Color(0.58, 0.68, 0.85, 0.30)
		_bg_tex.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_panel.add_child(_bg_tex)

	_root_vbox = VBoxContainer.new()
	_root_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_root_vbox.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_root_vbox.add_theme_constant_override("separation", 6)
	_panel.add_child(_root_vbox)

	_header_box = BoxContainer.new()
	_header_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_header_box.add_theme_constant_override("separation", 8)
	_root_vbox.add_child(_header_box)

	_title_lbl = Label.new()
	_title_lbl.text = p_title
	_title_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_title_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	UiTheme.apply_display_font(_title_lbl, 19, UiTheme.COL_GOLD)
	_header_box.add_child(_title_lbl)

	_close_btn = Button.new()
	_close_btn.text = "Close"
	_close_btn.icon = UiTheme.get_kenney_icon("close")
	_close_btn.expand_icon = true
	_close_btn.custom_minimum_size = Vector2(76, 30)
	UiTheme.style_accent_button(_close_btn, UiTheme.COL_ACTION, Color.WHITE)
	_close_btn.visible = p_closable
	_close_btn.pressed.connect(func():
		visible = false
		closed.emit()
	)
	_header_box.add_child(_close_btn)

	_root_vbox.add_child(UiTheme.make_kenney_divider(Color(0.92, 0.76, 0.40, 0.60)))

	_body_holder = MarginContainer.new()
	_body_holder.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_body_holder.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_root_vbox.add_child(_body_holder)


func _ready() -> void:
	var vp := get_viewport()
	if vp != null and not vp.size_changed.is_connected(_update_layout_bounds):
		vp.size_changed.connect(_update_layout_bounds)
	_update_layout_bounds()


func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED or what == NOTIFICATION_VISIBILITY_CHANGED:
		_update_layout_bounds()


func set_modal_title(t: String) -> void:
	if _title_lbl != null:
		_title_lbl.text = t


func set_closable(val: bool) -> void:
	if _close_btn != null:
		_close_btn.visible = val


func get_body_holder() -> MarginContainer:
	return _body_holder


func get_header_box() -> BoxContainer:
	return _header_box


func _update_layout_bounds() -> void:
	if _margin == null or _in_layout or not is_inside_tree():
		return
	_in_layout = true
	var vp: Vector2 = UiTheme.get_safe_vp_size(self)
	var pad: float = 8.0 if vp.x < 520.0 else min_outer_pad
	var avail: Vector2 = Vector2(maxf(200.0, vp.x - pad * 2.0), maxf(180.0, vp.y - pad * 2.0))
	var want_w: float = minf(avail.x, target_max_size.x)
	var want_h: float = minf(avail.y, target_max_size.y)
	var mx: int = maxi(int(pad), int(floor((vp.x - want_w) * 0.5)))
	var my: int = maxi(int(pad), int(floor((vp.y - want_h) * 0.5)))
	var new_margins := Vector4i(mx, my, mx, my)
	if new_margins != _last_margins:
		_last_margins = new_margins
		_margin.add_theme_constant_override("margin_left", mx)
		_margin.add_theme_constant_override("margin_right", mx)
		_margin.add_theme_constant_override("margin_top", my)
		_margin.add_theme_constant_override("margin_bottom", my)
	if vp != _last_layout_vp:
		_last_layout_vp = vp
		on_responsive_relayout(vp, Vector2(want_w, want_h))
	_in_layout = false


func on_responsive_relayout(_vp_size: Vector2, _modal_size: Vector2) -> void:
	pass
