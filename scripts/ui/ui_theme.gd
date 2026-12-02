class_name UiTheme
extends RefCounted

## Cohesive Kenney tabletop flat-bevel palette & responsive UI helpers.

const BG_PANEL := Color(0.11, 0.13, 0.18, 0.96)
const BG_CARD := Color(0.15, 0.18, 0.25, 0.96)
const BG_DARK := Color(0.075, 0.09, 0.13, 0.94)
const BORDER_SLATE := Color(0.30, 0.36, 0.48)
const BORDER_GOLD := Color(0.95, 0.76, 0.30)

const COL_TARGET := Color(0.17, 0.51, 0.79)
const COL_COND := Color(0.85, 0.54, 0.11)
const COL_ACTION := Color(0.79, 0.23, 0.23)
const COL_SUPPORT := Color(0.18, 0.62, 0.40)
const COL_RELIC := Color(0.49, 0.30, 1.0)
const COL_GOLD := Color(0.96, 0.78, 0.28)
const COL_TEXT := Color(0.94, 0.96, 0.99)
const COL_MUTED := Color(0.70, 0.75, 0.84)

static var _theme_cache: Theme = null


static func get_safe_vp_size(ctrl: Control) -> Vector2:
	if ctrl != null and is_instance_valid(ctrl) and ctrl.is_inside_tree():
		var r: Vector2 = ctrl.get_viewport_rect().size
		if r.x > 10.0 and r.y > 10.0:
			return r
		var vp := ctrl.get_viewport()
		if vp != null:
			var vr: Vector2 = vp.get_visible_rect().size
			if vr.x > 10.0 and vr.y > 10.0:
				return vr
	return Vector2(1280.0, 720.0)


static func make_panel_style(bg: Color = BG_PANEL, border: Color = BORDER_SLATE, radius: int = 10, border_w: int = 2) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(border_w)
	sb.set_corner_radius_all(radius)
	sb.content_margin_left = 10
	sb.content_margin_right = 10
	sb.content_margin_top = 8
	sb.content_margin_bottom = 8
	return sb


static func make_button_style(bg: Color, border: Color, radius: int = 8) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.border_width_left = 2
	sb.border_width_right = 2
	sb.border_width_top = 2
	sb.border_width_bottom = 4
	sb.set_corner_radius_all(radius)
	sb.content_margin_left = 10
	sb.content_margin_right = 10
	sb.content_margin_top = 6
	sb.content_margin_bottom = 6
	return sb


static func get_app_theme() -> Theme:
	if _theme_cache != null:
		return _theme_cache
	var t := Theme.new()
	t.set_color("font_color", "Label", COL_TEXT)
	t.set_font_size("font_size", "Label", 14)
	t.set_font_size("font_size", "Button", 14)
	t.set_color("font_color", "Button", COL_TEXT)
	t.set_color("font_hover_color", "Button", Color.WHITE)
	t.set_color("font_pressed_color", "Button", Color(0.90, 0.94, 1.0))
	t.set_color("font_disabled_color", "Button", Color(0.50, 0.54, 0.62))
	t.set_stylebox("normal", "Button", make_button_style(Color(0.20, 0.24, 0.34), Color(0.38, 0.45, 0.58)))
	t.set_stylebox("hover", "Button", make_button_style(Color(0.26, 0.31, 0.43), Color(0.54, 0.64, 0.80)))
	t.set_stylebox("pressed", "Button", make_button_style(Color(0.15, 0.18, 0.26), BORDER_GOLD))
	t.set_stylebox("disabled", "Button", make_button_style(Color(0.13, 0.15, 0.20), Color(0.24, 0.27, 0.34)))
	t.set_stylebox("panel", "PanelContainer", make_panel_style())
	_theme_cache = t
	return t


static func style_accent_button(btn: Button, bg: Color, border: Color = Color.WHITE) -> void:
	btn.add_theme_stylebox_override("normal", make_button_style(bg, border.darkened(0.15)))
	btn.add_theme_stylebox_override("hover", make_button_style(bg.lightened(0.12), border))
	btn.add_theme_stylebox_override("pressed", make_button_style(bg.darkened(0.18), BORDER_GOLD))
	btn.add_theme_stylebox_override("disabled", make_button_style(Color(0.16, 0.18, 0.24), Color(0.28, 0.31, 0.38)))


static func make_wrap_label(text_str: String = "", font_size: int = 14, color: Color = COL_TEXT) -> Label:
	var lbl := Label.new()
	lbl.text = text_str
	lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lbl.add_theme_font_size_override("font_size", font_size)
	lbl.add_theme_color_override("font_color", color)
	return lbl


static func category_color(category: String, action_kind: String = "") -> Color:
	match category:
		"target":
			return COL_TARGET
		"condition":
			return COL_COND
		"action":
			if action_kind in ["heal", "shield", "buff", "surge"]:
				return COL_SUPPORT
			return COL_ACTION
	return BORDER_SLATE
