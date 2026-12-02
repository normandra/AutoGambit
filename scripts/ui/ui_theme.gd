class_name UiTheme
extends RefCounted

## "Gilded Obsidian & Illuminated Script" UI Theme & Kenney 2D Asset Bridge:
## Restrained obsidian glass surfaces, hairline borders, antique brass accents,
## Kenney Game Icons & Fantasy Borders, and semantic Pythonic token styles.

const BG_PANEL := Color(0.068, 0.078, 0.112, 0.96)
const BG_CARD := Color(0.095, 0.110, 0.155, 0.96)
const BG_DARK := Color(0.048, 0.056, 0.084, 0.96)
const BORDER_SLATE := Color(0.28, 0.34, 0.46, 0.85)
const BORDER_GOLD := Color(0.86, 0.70, 0.36, 0.92)

const COL_TARGET := Color(0.24, 0.62, 0.88)
const COL_COND := Color(0.88, 0.62, 0.22)
const COL_ACTION := Color(0.84, 0.30, 0.34)
const COL_SUPPORT := Color(0.22, 0.68, 0.46)
const COL_RELIC := Color(0.58, 0.42, 0.92)
const COL_GOLD := Color(0.94, 0.78, 0.40)
const COL_TEXT := Color(0.93, 0.95, 0.99)
const COL_MUTED := Color(0.62, 0.68, 0.79)
const COL_KW := Color(0.78, 0.57, 0.92)

const TEX_PANEL_BLUE := "res://assets/kenney/ui/rpg/panel_blue.png"
const TEX_PANEL_INSET := "res://assets/kenney/ui/rpg/panelInset_blue.png"
const TEX_BTN_LONG := "res://assets/kenney/ui/rpg/buttonLong_grey.png"
const TEX_BTN_LONG_PRESSED := "res://assets/kenney/ui/rpg/buttonLong_grey_pressed.png"
const TEX_BORDER_ORNATE := "res://assets/kenney/ui/borders/panel-border-000.png"
const TEX_BORDER_CARD := "res://assets/kenney/ui/borders/panel-border-015.png"
const TEX_DIVIDER := "res://assets/kenney/ui/borders/divider-fade-000.png"

const KENNEY_ICONS: Dictionary = {
	"atk": "res://assets/kenney/ui/rpg/cursorSword_gold.png",
	"mnd": "res://assets/kenney/ui/icons/star.png",
	"def": "res://assets/ui/icons/act_shield.svg",
	"spd": "res://assets/kenney/ui/icons/fastForward.png",
	"hp": "res://assets/ui/icons/target_low_hp.svg",
	"rows": "res://assets/kenney/ui/icons/barsHorizontal.png",
	"gold": "res://assets/ui/icons/icon_gold.svg",
	"relic": "res://assets/kenney/ui/icons/trophy.png",
	"gear": "res://assets/kenney/ui/icons/gear.png",
	"floor": "res://assets/kenney/ui/icons/target.png",
	"info": "res://assets/kenney/ui/icons/information.png",
	"question": "res://assets/kenney/ui/icons/question.png",
	"audio_on": "res://assets/kenney/ui/icons/audioOn.png",
	"audio_off": "res://assets/kenney/ui/icons/audioOff.png",
	"up": "res://assets/kenney/ui/icons/up.png",
	"down": "res://assets/kenney/ui/icons/down.png",
	"close": "res://assets/kenney/ui/icons/cross.png",
	"check": "res://assets/kenney/ui/icons/checkmark.png",
	"pause": "res://assets/kenney/ui/icons/pause.png",
	"play": "res://assets/kenney/ui/icons/right.png",
	"shop": "res://assets/kenney/ui/icons/shoppingBasket.png",
	"gambit": "res://assets/ui/icons/icon_gambit.svg",
}

static var _theme_cache: Theme = null
static var _tex_cache: Dictionary = {}


static func _load_tex(path: String) -> Texture2D:
	if path == "":
		return null
	if _tex_cache.has(path):
		return _tex_cache[path]
	if ResourceLoader.exists(path):
		var res: Resource = load(path)
		if res is Texture2D:
			_tex_cache[path] = res
			return res
	return null


static func get_kenney_icon(key: String) -> Texture2D:
	return _load_tex(str(KENNEY_ICONS.get(key, "")))


static func get_all_ui_asset_paths() -> Array[String]:
	var out: Array[String] = [
		TEX_PANEL_BLUE, TEX_PANEL_INSET, TEX_BTN_LONG, TEX_BTN_LONG_PRESSED,
		TEX_BORDER_ORNATE, TEX_BORDER_CARD, TEX_DIVIDER,
	]
	for p in KENNEY_ICONS.values():
		out.append(str(p))
	return out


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


static func make_panel_style(bg: Color = BG_PANEL, border: Color = BORDER_SLATE, radius: int = 8, border_w: int = 1) -> StyleBoxFlat:
	var flat := StyleBoxFlat.new()
	flat.bg_color = bg
	flat.border_color = border
	flat.set_border_width_all(border_w)
	flat.set_corner_radius_all(radius)
	flat.content_margin_left = 10
	flat.content_margin_right = 10
	flat.content_margin_top = 8
	flat.content_margin_bottom = 8
	return flat


static func make_left_accent_card_style(accent: Color, bg: Color = BG_CARD, radius: int = 7) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = Color(accent.r, accent.g, accent.b, 0.88)
	sb.border_width_left = 3
	sb.border_width_top = 1
	sb.border_width_right = 1
	sb.border_width_bottom = 1
	sb.set_corner_radius_all(radius)
	sb.content_margin_left = 10
	sb.content_margin_right = 10
	sb.content_margin_top = 7
	sb.content_margin_bottom = 7
	return sb


static func make_code_token_style(accent: Color, selected: bool = false, empty: bool = false) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	if empty:
		sb.bg_color = Color(0.055, 0.065, 0.095, 0.85)
		sb.border_color = BORDER_GOLD if selected else Color(0.32, 0.38, 0.50, 0.55)
	else:
		sb.bg_color = Color(accent.r * 0.22 + 0.05, accent.g * 0.22 + 0.06, accent.b * 0.22 + 0.08, 0.94)
		sb.border_color = BORDER_GOLD if selected else Color(accent.r, accent.g, accent.b, 0.58)
	sb.set_border_width_all(2 if selected else 1)
	sb.set_corner_radius_all(5)
	sb.content_margin_left = 8
	sb.content_margin_right = 8
	sb.content_margin_top = 3
	sb.content_margin_bottom = 3
	return sb


static func make_tab_style(active: bool, accent: Color = BORDER_GOLD) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(accent.r * 0.16 + 0.06, accent.g * 0.16 + 0.07, accent.b * 0.16 + 0.10, 0.90) if active else Color(0.0, 0.0, 0.0, 0.0)
	sb.border_color = accent if active else Color(0.32, 0.38, 0.48, 0.35)
	sb.border_width_left = 0
	sb.border_width_right = 0
	sb.border_width_top = 0
	sb.border_width_bottom = 2 if active else 1
	sb.set_corner_radius_all(4)
	sb.content_margin_left = 10
	sb.content_margin_right = 10
	sb.content_margin_top = 5
	sb.content_margin_bottom = 5
	return sb


static func make_hairline(color: Color = Color(1.0, 1.0, 1.0, 0.08)) -> ColorRect:
	var cr := ColorRect.new()
	cr.color = color
	cr.custom_minimum_size = Vector2(0, 1)
	cr.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return cr


static func make_kenney_rpg_panel(tint: Color = Color(0.18, 0.22, 0.32, 0.96), inset: bool = false, pad_x: int = 10, pad_y: int = 8) -> StyleBox:
	var tex: Texture2D = _load_tex(TEX_PANEL_INSET if inset else TEX_PANEL_BLUE)
	if tex == null:
		return make_panel_style(BG_PANEL, BORDER_SLATE)
	var sb := StyleBoxTexture.new()
	sb.texture = tex
	sb.texture_margin_left = 14
	sb.texture_margin_right = 14
	sb.texture_margin_top = 14
	sb.texture_margin_bottom = 14
	sb.content_margin_left = pad_x
	sb.content_margin_right = pad_x
	sb.content_margin_top = pad_y
	sb.content_margin_bottom = pad_y
	sb.modulate_color = tint
	return sb


static func make_button_style(bg: Color, border: Color, radius: int = 6, pressed: bool = false) -> StyleBox:
	# Sleek beveled obsidian/metallic buttons instead of washed-out full-width slabs
	var flat := StyleBoxFlat.new()
	flat.bg_color = Color(bg.r, bg.g, bg.b, 0.94)
	flat.border_color = Color(border.r, border.g, border.b, 0.78)
	flat.border_width_left = 1
	flat.border_width_right = 1
	flat.border_width_top = 2 if pressed else 1
	flat.border_width_bottom = 1 if pressed else 2
	flat.set_corner_radius_all(radius)
	flat.content_margin_left = 10
	flat.content_margin_right = 10
	flat.content_margin_top = 5
	flat.content_margin_bottom = 5
	return flat


static func attach_kenney_border(parent_panel: Control, border_color: Color = BORDER_GOLD, ornate: bool = true) -> NinePatchRect:
	var tex: Texture2D = _load_tex(TEX_BORDER_ORNATE if ornate else TEX_BORDER_CARD)
	if tex == null or parent_panel == null:
		return null
	var np := NinePatchRect.new()
	np.name = "KenneyBorderFrame"
	np.texture = tex
	np.patch_margin_left = 14
	np.patch_margin_right = 14
	np.patch_margin_top = 14
	np.patch_margin_bottom = 14
	np.modulate = border_color
	np.mouse_filter = Control.MOUSE_FILTER_IGNORE
	np.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	parent_panel.add_child(np)
	return np


static func make_kenney_divider(tint: Color = BORDER_GOLD) -> TextureRect:
	var tr := TextureRect.new()
	tr.texture = _load_tex(TEX_DIVIDER)
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.stretch_mode = TextureRect.STRETCH_SCALE
	tr.custom_minimum_size = Vector2(0, 4)
	tr.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tr.modulate = tint
	tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return tr


static func get_app_theme() -> Theme:
	if _theme_cache != null:
		return _theme_cache
	var t := Theme.new()
	t.set_color("font_color", "Label", COL_TEXT)
	t.set_font_size("font_size", "Label", 14)
	t.set_font_size("font_size", "Button", 13)
	t.set_color("font_color", "Button", COL_TEXT)
	t.set_color("font_hover_color", "Button", Color.WHITE)
	t.set_color("font_pressed_color", "Button", COL_GOLD)
	t.set_color("font_disabled_color", "Button", Color(0.45, 0.50, 0.58))
	t.set_stylebox("normal", "Button", make_button_style(Color(0.11, 0.135, 0.19), BORDER_SLATE, 6, false))
	t.set_stylebox("hover", "Button", make_button_style(Color(0.16, 0.195, 0.27), Color(0.55, 0.65, 0.82), 6, false))
	t.set_stylebox("pressed", "Button", make_button_style(Color(0.08, 0.10, 0.145), BORDER_GOLD, 6, true))
	t.set_stylebox("disabled", "Button", make_button_style(Color(0.075, 0.085, 0.12), Color(0.20, 0.23, 0.30, 0.6), 6, false))
	t.set_stylebox("panel", "PanelContainer", make_panel_style(BG_PANEL, BORDER_SLATE, 8, 1))
	_theme_cache = t
	return t


static func style_accent_button(btn: Button, bg: Color, border: Color = Color.WHITE) -> void:
	var dark_bg := Color(bg.r * 0.52 + 0.04, bg.g * 0.52 + 0.05, bg.b * 0.52 + 0.07, 0.96)
	var hov_bg := Color(bg.r * 0.68 + 0.06, bg.g * 0.68 + 0.07, bg.b * 0.68 + 0.09, 0.98)
	var rim := Color(border.r, border.g, border.b, 0.72)
	btn.add_theme_stylebox_override("normal", make_button_style(dark_bg, bg.lerp(rim, 0.45), 6, false))
	btn.add_theme_stylebox_override("hover", make_button_style(hov_bg, border, 6, false))
	btn.add_theme_stylebox_override("pressed", make_button_style(dark_bg.darkened(0.18), BORDER_GOLD, 6, true))
	btn.add_theme_stylebox_override("disabled", make_button_style(Color(0.08, 0.09, 0.13, 0.8), Color(0.22, 0.25, 0.32, 0.5), 6, false))


static func style_token_button(btn: Button, accent: Color, selected: bool = false, empty: bool = false) -> void:
	var n_sb := make_code_token_style(accent, selected, empty)
	var h_sb := make_code_token_style(accent.lightened(0.16), true, empty)
	var p_sb := make_code_token_style(accent.darkened(0.12), true, empty)
	btn.add_theme_stylebox_override("normal", n_sb)
	btn.add_theme_stylebox_override("hover", h_sb)
	btn.add_theme_stylebox_override("pressed", p_sb)
	btn.add_theme_color_override("font_color", COL_MUTED if empty else accent.lightened(0.55))
	btn.add_theme_color_override("font_hover_color", Color.WHITE)


static func style_tab_button(btn: Button, active: bool, accent: Color = BORDER_GOLD) -> void:
	var active_sb := make_tab_style(true, accent)
	var idle_sb := make_tab_style(false, accent)
	btn.add_theme_stylebox_override("normal", active_sb if active else idle_sb)
	btn.add_theme_stylebox_override("hover", make_tab_style(true, accent.lightened(0.15)))
	btn.add_theme_stylebox_override("pressed", active_sb)
	btn.add_theme_color_override("font_color", COL_GOLD if active else COL_MUTED)
	btn.add_theme_color_override("font_hover_color", Color.WHITE)


static func make_wrap_label(text_str: String = "", font_size: int = 14, color: Color = COL_TEXT) -> Label:
	var lbl := Label.new()
	lbl.text = text_str
	lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lbl.add_theme_font_size_override("font_size", font_size)
	lbl.add_theme_color_override("font_color", color)
	return lbl


static func make_rich_desc(bbcode: String, font_size: int = 13) -> RichTextLabel:
	var rtl := RichTextLabel.new()
	rtl.bbcode_enabled = true
	rtl.fit_content = true
	rtl.scroll_active = false
	rtl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	rtl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rtl.mouse_filter = Control.MOUSE_FILTER_PASS
	rtl.add_theme_font_size_override("normal_font_size", font_size)
	rtl.add_theme_font_size_override("bold_font_size", font_size)
	rtl.add_theme_color_override("default_color", COL_TEXT)
	rtl.text = bbcode
	return rtl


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
