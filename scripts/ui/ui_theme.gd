class_name UiTheme
extends RefCounted

## Kenney 2D UI (Fantasy Borders + RPG Expansion + Game Icons) theme,
## semantic palette, and responsive UI control factories.

const BG_PANEL := Color(0.11, 0.13, 0.18, 0.97)
const BG_CARD := Color(0.15, 0.18, 0.25, 0.97)
const BG_DARK := Color(0.08, 0.095, 0.14, 0.96)
const BORDER_SLATE := Color(0.45, 0.53, 0.68)
const BORDER_GOLD := Color(0.96, 0.78, 0.34)

const COL_TARGET := Color(0.20, 0.54, 0.84)
const COL_COND := Color(0.86, 0.56, 0.14)
const COL_ACTION := Color(0.82, 0.25, 0.25)
const COL_SUPPORT := Color(0.20, 0.64, 0.42)
const COL_RELIC := Color(0.52, 0.34, 0.96)
const COL_GOLD := Color(0.96, 0.78, 0.32)
const COL_TEXT := Color(0.95, 0.97, 1.0)
const COL_MUTED := Color(0.72, 0.77, 0.86)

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


static func make_panel_style(bg: Color = BG_PANEL, border: Color = BORDER_SLATE, radius: int = 10, border_w: int = 2) -> StyleBox:
	# Blend Kenney RPG 9-slice texture when slate/dark panel, keeping sharp colored border clarity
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


static func make_kenney_rpg_panel(tint: Color = Color(0.28, 0.32, 0.42, 0.96), inset: bool = false, pad_x: int = 10, pad_y: int = 8) -> StyleBox:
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


static func make_button_style(bg: Color, border: Color, radius: int = 8, pressed: bool = false) -> StyleBox:
	var tex: Texture2D = _load_tex(TEX_BTN_LONG_PRESSED if pressed else TEX_BTN_LONG)
	if tex != null:
		var sb := StyleBoxTexture.new()
		sb.texture = tex
		sb.texture_margin_left = 10
		sb.texture_margin_right = 10
		sb.texture_margin_top = 8
		sb.texture_margin_bottom = 10
		sb.content_margin_left = 10
		sb.content_margin_right = 10
		sb.content_margin_top = 6
		sb.content_margin_bottom = 6
		# Keep buttonLong_grey bright enough to read cleanly against white text
		sb.modulate_color = Color(
			clampf(bg.r * 1.15, 0.16, 1.0),
			clampf(bg.g * 1.15, 0.16, 1.0),
			clampf(bg.b * 1.15, 0.16, 1.0),
			1.0
		)
		return sb

	var flat := StyleBoxFlat.new()
	flat.bg_color = bg
	flat.border_color = border
	flat.border_width_left = 2
	flat.border_width_right = 2
	flat.border_width_top = 2
	flat.border_width_bottom = 4
	flat.set_corner_radius_all(radius)
	flat.content_margin_left = 10
	flat.content_margin_right = 10
	flat.content_margin_top = 6
	flat.content_margin_bottom = 6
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
	tr.custom_minimum_size = Vector2(0, 6)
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
	t.set_font_size("font_size", "Button", 14)
	t.set_color("font_color", "Button", COL_TEXT)
	t.set_color("font_hover_color", "Button", Color.WHITE)
	t.set_color("font_pressed_color", "Button", Color(0.92, 0.96, 1.0))
	t.set_color("font_disabled_color", "Button", Color(0.55, 0.59, 0.67))
	t.set_stylebox("normal", "Button", make_button_style(Color(0.24, 0.29, 0.40), BORDER_SLATE, 8, false))
	t.set_stylebox("hover", "Button", make_button_style(Color(0.32, 0.38, 0.52), Color(0.65, 0.74, 0.90), 8, false))
	t.set_stylebox("pressed", "Button", make_button_style(Color(0.18, 0.22, 0.30), BORDER_GOLD, 8, true))
	t.set_stylebox("disabled", "Button", make_button_style(Color(0.15, 0.17, 0.22), Color(0.26, 0.29, 0.36), 8, false))
	t.set_stylebox("panel", "PanelContainer", make_kenney_rpg_panel(Color(0.24, 0.28, 0.38, 0.96)))
	_theme_cache = t
	return t


static func style_accent_button(btn: Button, bg: Color, border: Color = Color.WHITE) -> void:
	btn.add_theme_stylebox_override("normal", make_button_style(bg, border.darkened(0.15), 8, false))
	btn.add_theme_stylebox_override("hover", make_button_style(bg.lightened(0.15), border, 8, false))
	btn.add_theme_stylebox_override("pressed", make_button_style(bg.darkened(0.16), BORDER_GOLD, 8, true))
	btn.add_theme_stylebox_override("disabled", make_button_style(Color(0.18, 0.20, 0.26), Color(0.28, 0.31, 0.38), 8, false))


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
