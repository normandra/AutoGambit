class_name UiTheme
extends RefCounted

## "Ivalice Chronicle" Stylized Fantasy RPG Theme:
## - Bundled Cinzel (carved serif display) + Lato (crisp UI & outlined FF12 text)
## - Handcrafted 9-slice SVG FF12 glossy metallic Gambit bars & semicircular capsules
## - Sculpted brass-indigo panels, bronze title/HUD plaques & gemstone RPG buttons

const BG_PANEL := Color(0.068, 0.082, 0.125, 0.96)
const BG_CARD := Color(0.095, 0.115, 0.170, 0.96)
const BG_DARK := Color(0.048, 0.060, 0.096, 0.96)
const BORDER_SLATE := Color(0.38, 0.46, 0.62, 0.90)
const BORDER_GOLD := Color(0.92, 0.76, 0.40, 0.95)

const COL_TARGET := Color(0.26, 0.66, 0.94)
const COL_COND := Color(0.92, 0.66, 0.24)
const COL_ACTION := Color(0.86, 0.30, 0.34)
const COL_SUPPORT := Color(0.24, 0.72, 0.48)
const COL_RELIC := Color(0.60, 0.44, 0.94)
const COL_GOLD := Color(0.96, 0.82, 0.44)
const COL_TEXT := Color(0.95, 0.97, 1.0)
const COL_MUTED := Color(0.70, 0.76, 0.87)
const COL_OUTLINE := Color(0.03, 0.05, 0.10, 0.95)

const FONT_DISPLAY := "res://assets/ui/fonts/Cinzel.ttf"
const FONT_BODY := "res://assets/ui/fonts/Lato-Regular.ttf"
const FONT_BOLD := "res://assets/ui/fonts/Lato-Bold.ttf"

const TEX_IVALICE_BG := "res://assets/ui/stylized/ivalice_backdrop.png"
const TEX_PANEL_IVALICE := "res://assets/ui/stylized/panel_ivalice.svg"
const TEX_PLAQUE_GOLD := "res://assets/ui/stylized/panel_plaque_gold.svg"
const TEX_CARD_DARK := "res://assets/ui/stylized/panel_card_dark.svg"
const TEX_PORTRAIT_ACTIVE := "res://assets/ui/stylized/portrait_frame_active.svg"
const TEX_PORTRAIT_IDLE := "res://assets/ui/stylized/portrait_frame_idle.svg"

const TEX_GAMBIT_BAR_BLUE := "res://assets/ui/stylized/gambit_bar_blue.svg"
const TEX_GAMBIT_BAR_RED := "res://assets/ui/stylized/gambit_bar_red.svg"
const TEX_GAMBIT_BAR_OFF := "res://assets/ui/stylized/gambit_bar_off.svg"
const TEX_GAMBIT_BAR_MOVE := "res://assets/ui/stylized/gambit_bar_move.svg"

const TEX_GAMBIT_CAP_BLUE := "res://assets/ui/stylized/gambit_cap_blue.svg"
const TEX_GAMBIT_CAP_RED := "res://assets/ui/stylized/gambit_cap_red.svg"
const TEX_GAMBIT_CAP_OFF := "res://assets/ui/stylized/gambit_cap_off.svg"
const TEX_GAMBIT_CAP_GOLD := "res://assets/ui/stylized/gambit_cap_gold.svg"

const TEX_FF_ARROW := "res://assets/ui/stylized/icon_ff_arrow.svg"
const TEX_FF_HAND := "res://assets/ui/stylized/icon_ff_hand.svg"

const TEX_BTN_GOLD := "res://assets/ui/stylized/btn_rpg_gold.svg"
const TEX_BTN_EMERALD := "res://assets/ui/stylized/btn_rpg_emerald.svg"
const TEX_BTN_SAPPHIRE := "res://assets/ui/stylized/btn_rpg_sapphire.svg"
const TEX_BTN_CRIMSON := "res://assets/ui/stylized/btn_rpg_crimson.svg"
const TEX_BTN_SLATE := "res://assets/ui/stylized/btn_rpg_slate.svg"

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
	"ff_arrow": TEX_FF_ARROW,
	"ff_hand": TEX_FF_HAND,
}

static var _theme_cache: Theme = null
static var _tex_cache: Dictionary = {}
static var _display_font_cache: Font = null
static var _body_font_cache: Font = null
static var _bold_font_cache: Font = null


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


static func get_display_font() -> Font:
	if _display_font_cache != null:
		return _display_font_cache
	if ResourceLoader.exists(FONT_DISPLAY):
		var base: Resource = load(FONT_DISPLAY)
		if base is FontFile:
			var fv := FontVariation.new()
			fv.base_font = base
			fv.variation_opentype = {"wght": 700}
			_display_font_cache = fv
			return fv
	return ThemeDB.fallback_font


static func get_body_font() -> Font:
	if _body_font_cache != null:
		return _body_font_cache
	if ResourceLoader.exists(FONT_BODY):
		var f: Resource = load(FONT_BODY)
		if f is Font:
			_body_font_cache = f
			return f
	return ThemeDB.fallback_font


static func get_bold_font() -> Font:
	if _bold_font_cache != null:
		return _bold_font_cache
	if ResourceLoader.exists(FONT_BOLD):
		var f: Resource = load(FONT_BOLD)
		if f is Font:
			_bold_font_cache = f
			return f
	return get_body_font()


static func get_all_ui_asset_paths() -> Array[String]:
	var out: Array[String] = [
		TEX_IVALICE_BG, TEX_PANEL_IVALICE, TEX_PLAQUE_GOLD, TEX_CARD_DARK,
		TEX_PORTRAIT_ACTIVE, TEX_PORTRAIT_IDLE,
		TEX_GAMBIT_BAR_BLUE, TEX_GAMBIT_BAR_RED, TEX_GAMBIT_BAR_OFF, TEX_GAMBIT_BAR_MOVE,
		TEX_GAMBIT_CAP_BLUE, TEX_GAMBIT_CAP_RED, TEX_GAMBIT_CAP_OFF, TEX_GAMBIT_CAP_GOLD,
		TEX_FF_ARROW, TEX_FF_HAND,
		TEX_BTN_GOLD, TEX_BTN_EMERALD, TEX_BTN_SAPPHIRE, TEX_BTN_CRIMSON, TEX_BTN_SLATE,
		TEX_PANEL_BLUE, TEX_PANEL_INSET, TEX_BTN_LONG, TEX_BTN_LONG_PRESSED,
		TEX_BORDER_ORNATE, TEX_BORDER_CARD, TEX_DIVIDER,
	]
	for p in KENNEY_ICONS.values():
		var sp := str(p)
		if not out.has(sp):
			out.append(sp)
	return out


static func get_all_font_paths() -> Array[String]:
	return [FONT_DISPLAY, FONT_BODY, FONT_BOLD]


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


static func make_ivalice_panel_style(pad_x: int = 14, pad_y: int = 12) -> StyleBox:
	var tex: Texture2D = _load_tex(TEX_PANEL_IVALICE)
	if tex == null:
		return make_panel_style(BG_PANEL, BORDER_GOLD, 10, 2)
	var sb := StyleBoxTexture.new()
	sb.texture = tex
	sb.texture_margin_left = 26
	sb.texture_margin_right = 26
	sb.texture_margin_top = 26
	sb.texture_margin_bottom = 26
	sb.content_margin_left = pad_x
	sb.content_margin_right = pad_x
	sb.content_margin_top = pad_y
	sb.content_margin_bottom = pad_y
	return sb


static func make_gold_plaque_style(pad_x: int = 16, pad_y: int = 8) -> StyleBox:
	var tex: Texture2D = _load_tex(TEX_PLAQUE_GOLD)
	if tex == null:
		return make_panel_style(BG_PANEL, BORDER_GOLD, 10, 1)
	var sb := StyleBoxTexture.new()
	sb.texture = tex
	sb.texture_margin_left = 28
	sb.texture_margin_right = 28
	sb.texture_margin_top = 12
	sb.texture_margin_bottom = 12
	sb.content_margin_left = pad_x
	sb.content_margin_right = pad_x
	sb.content_margin_top = pad_y
	sb.content_margin_bottom = pad_y
	return sb


static func make_card_skin_style(accent: Color = BORDER_SLATE, pad_x: int = 10, pad_y: int = 8) -> StyleBox:
	var tex: Texture2D = _load_tex(TEX_CARD_DARK)
	if tex == null:
		return make_left_accent_card_style(accent, BG_CARD, 8)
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
	# Blend a delicate category aura without muddying the dark metal
	var tint := Color(0.86 + accent.r * 0.14, 0.86 + accent.g * 0.14, 0.88 + accent.b * 0.12, 1.0)
	sb.modulate_color = tint
	return sb


static func make_gambit_bar_style(tone: String) -> StyleBox:
	var path: String = TEX_GAMBIT_BAR_RED
	if tone == "blue":
		path = TEX_GAMBIT_BAR_BLUE
	elif tone == "off":
		path = TEX_GAMBIT_BAR_OFF
	elif tone == "move":
		path = TEX_GAMBIT_BAR_MOVE
	var tex: Texture2D = _load_tex(path)
	if tex == null:
		return make_panel_style(BG_CARD, BORDER_SLATE, 6, 1)
	var sb := StyleBoxTexture.new()
	sb.texture = tex
	sb.texture_margin_left = 10
	sb.texture_margin_right = 10
	sb.texture_margin_top = 8
	sb.texture_margin_bottom = 8
	sb.content_margin_left = 8
	sb.content_margin_right = 6
	sb.content_margin_top = 4
	sb.content_margin_bottom = 4
	return sb


static func make_gambit_capsule_style(tone: String, selected: bool = false, hovered: bool = false) -> StyleBox:
	var path: String = TEX_GAMBIT_CAP_RED
	if tone == "blue":
		path = TEX_GAMBIT_CAP_BLUE
	elif tone == "off":
		path = TEX_GAMBIT_CAP_OFF
	elif tone == "move":
		path = TEX_GAMBIT_CAP_GOLD
	var tex: Texture2D = _load_tex(path)
	if tex == null:
		return make_button_style(COL_TARGET if tone == "blue" else COL_ACTION, BORDER_GOLD if selected else Color.WHITE, 10, false)
	var sb := StyleBoxTexture.new()
	sb.texture = tex
	sb.texture_margin_left = 24
	sb.texture_margin_right = 10
	sb.texture_margin_top = 8
	sb.texture_margin_bottom = 8
	sb.content_margin_left = 18
	sb.content_margin_right = 10
	sb.content_margin_top = 4
	sb.content_margin_bottom = 4
	if selected:
		sb.modulate_color = Color(1.16, 1.12, 0.96, 1.0)
	elif hovered:
		sb.modulate_color = Color(1.10, 1.10, 1.10, 1.0)
	return sb


static func make_stylized_button_style(tone: String = "slate", hovered: bool = false, pressed: bool = false, disabled: bool = false) -> StyleBox:
	var path: String = TEX_BTN_SLATE
	match tone:
		"gold":
			path = TEX_BTN_GOLD
		"emerald":
			path = TEX_BTN_EMERALD
		"sapphire":
			path = TEX_BTN_SAPPHIRE
		"crimson":
			path = TEX_BTN_CRIMSON
	var tex: Texture2D = _load_tex(path)
	if tex == null:
		return make_button_style(BG_CARD, BORDER_SLATE, 7, pressed)
	var sb := StyleBoxTexture.new()
	sb.texture = tex
	sb.texture_margin_left = 16
	sb.texture_margin_right = 16
	sb.texture_margin_top = 10
	sb.texture_margin_bottom = 10
	sb.content_margin_left = 12
	sb.content_margin_right = 12
	sb.content_margin_top = 6 if not pressed else 7
	sb.content_margin_bottom = 6 if not pressed else 5
	if disabled:
		sb.modulate_color = Color(0.55, 0.58, 0.65, 0.72)
	elif pressed:
		sb.modulate_color = Color(0.84, 0.84, 0.88, 1.0)
	elif hovered:
		sb.modulate_color = Color(1.12, 1.12, 1.12, 1.0)
	return sb


static func make_left_accent_card_style(accent: Color, bg: Color = BG_CARD, radius: int = 7) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = Color(accent.r, accent.g, accent.b, 0.90)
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


static func make_segment_button_style(selected: bool = false, hovered: bool = false) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	if selected:
		sb.bg_color = Color(1.0, 0.92, 0.58, 0.16)
		sb.border_color = BORDER_GOLD
		sb.border_width_bottom = 2
	elif hovered:
		sb.bg_color = Color(1.0, 1.0, 1.0, 0.10)
		sb.border_color = Color(1.0, 1.0, 1.0, 0.35)
		sb.border_width_bottom = 1
	else:
		sb.bg_color = Color(0.0, 0.0, 0.0, 0.0)
		sb.border_width_bottom = 0
	sb.border_width_left = 0
	sb.border_width_right = 0
	sb.border_width_top = 0
	sb.set_corner_radius_all(4)
	sb.content_margin_left = 6
	sb.content_margin_right = 6
	sb.content_margin_top = 3
	sb.content_margin_bottom = 3
	return sb


static func make_tab_style(active: bool, accent: Color = BORDER_GOLD) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(accent.r * 0.22 + 0.08, accent.g * 0.22 + 0.09, accent.b * 0.22 + 0.12, 0.92) if active else Color(0.06, 0.08, 0.12, 0.55)
	sb.border_color = accent if active else Color(0.35, 0.42, 0.54, 0.45)
	sb.border_width_left = 1 if active else 0
	sb.border_width_right = 1 if active else 0
	sb.border_width_top = 1 if active else 0
	sb.border_width_bottom = 2 if active else 1
	sb.set_corner_radius_all(5)
	sb.content_margin_left = 10
	sb.content_margin_right = 10
	sb.content_margin_top = 5
	sb.content_margin_bottom = 5
	return sb


static func make_hairline(color: Color = Color(0.92, 0.78, 0.45, 0.22)) -> ColorRect:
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
	var flat := StyleBoxFlat.new()
	flat.bg_color = Color(bg.r, bg.g, bg.b, 0.94)
	flat.border_color = Color(border.r, border.g, border.b, 0.80)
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
	tr.custom_minimum_size = Vector2(0, 5)
	tr.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tr.modulate = tint
	tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return tr


static func apply_ff12_text_outline(ctrl: Control, font_size: int = 14, text_color: Color = Color.WHITE) -> void:
	if ctrl == null:
		return
	ctrl.add_theme_font_override("font", get_bold_font())
	ctrl.add_theme_font_size_override("font_size", font_size)
	ctrl.add_theme_color_override("font_color", text_color)
	ctrl.add_theme_color_override("font_hover_color", Color(1.0, 0.96, 0.78))
	ctrl.add_theme_color_override("font_pressed_color", COL_GOLD)
	ctrl.add_theme_color_override("font_outline_color", COL_OUTLINE)
	ctrl.add_theme_constant_override("outline_size", 3)


static func apply_display_font(lbl: Label, font_size: int = 20, color: Color = COL_GOLD) -> void:
	if lbl == null:
		return
	lbl.add_theme_font_override("font", get_display_font())
	lbl.add_theme_font_size_override("font_size", font_size)
	lbl.add_theme_color_override("font_color", color)
	lbl.add_theme_color_override("font_outline_color", COL_OUTLINE)
	lbl.add_theme_constant_override("outline_size", 4)


static func get_app_theme() -> Theme:
	if _theme_cache != null:
		return _theme_cache
	var t := Theme.new()
	t.default_font = get_body_font()
	t.default_font_size = 14
	t.set_font("font", "Label", get_body_font())
	t.set_color("font_color", "Label", COL_TEXT)
	t.set_font_size("font_size", "Label", 14)
	t.set_font("font", "Button", get_bold_font())
	t.set_font_size("font_size", "Button", 13)
	t.set_color("font_color", "Button", COL_TEXT)
	t.set_color("font_hover_color", "Button", Color.WHITE)
	t.set_color("font_pressed_color", "Button", COL_GOLD)
	t.set_color("font_disabled_color", "Button", Color(0.55, 0.60, 0.69))
	t.set_color("font_outline_color", "Button", COL_OUTLINE)
	t.set_constant("outline_size", "Button", 2)
	t.set_stylebox("normal", "Button", make_stylized_button_style("slate", false, false, false))
	t.set_stylebox("hover", "Button", make_stylized_button_style("slate", true, false, false))
	t.set_stylebox("pressed", "Button", make_stylized_button_style("slate", false, true, false))
	t.set_stylebox("disabled", "Button", make_stylized_button_style("slate", false, false, true))
	t.set_stylebox("panel", "PanelContainer", make_panel_style(BG_PANEL, BORDER_SLATE, 8, 1))
	_theme_cache = t
	return t


static func _tone_from_color(bg: Color) -> String:
	if bg.g > 0.55 and bg.r < 0.38:
		return "emerald"
	if bg.b > 0.72 and bg.r < 0.40:
		return "sapphire"
	if bg.r > 0.70 and bg.g > 0.50 and bg.b < 0.48:
		return "gold"
	if bg.r > 0.68 and bg.g < 0.45:
		return "crimson"
	if bg.b > 0.78 and bg.r > 0.45:
		return "sapphire"
	return "slate"


static func style_accent_button(btn: Button, bg: Color, border: Color = Color.WHITE) -> void:
	var tone: String = _tone_from_color(bg)
	if border == BORDER_GOLD and tone == "slate":
		tone = "gold"
	btn.add_theme_font_override("font", get_bold_font())
	btn.add_theme_color_override("font_outline_color", COL_OUTLINE)
	btn.add_theme_constant_override("outline_size", 2)
	btn.add_theme_stylebox_override("normal", make_stylized_button_style(tone, false, false, false))
	btn.add_theme_stylebox_override("hover", make_stylized_button_style(tone, true, false, false))
	btn.add_theme_stylebox_override("pressed", make_stylized_button_style(tone, false, true, false))
	btn.add_theme_stylebox_override("disabled", make_stylized_button_style(tone, false, false, true))


static func style_token_button(btn: Button, selected: bool = false) -> void:
	var n_sb := make_segment_button_style(selected, false)
	var h_sb := make_segment_button_style(selected, true)
	btn.add_theme_stylebox_override("normal", n_sb)
	btn.add_theme_stylebox_override("hover", h_sb)
	btn.add_theme_stylebox_override("pressed", make_segment_button_style(true, false))


static func style_tab_button(btn: Button, active: bool, accent: Color = BORDER_GOLD) -> void:
	var active_sb := make_tab_style(true, accent)
	var idle_sb := make_tab_style(false, accent)
	btn.add_theme_font_override("font", get_bold_font())
	btn.add_theme_color_override("font_outline_color", COL_OUTLINE)
	btn.add_theme_constant_override("outline_size", 2)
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
	lbl.add_theme_font_override("font", get_body_font())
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
	rtl.add_theme_font_override("normal_font", get_body_font())
	rtl.add_theme_font_override("bold_font", get_bold_font())
	rtl.add_theme_font_size_override("normal_font_size", font_size)
	rtl.add_theme_font_size_override("bold_font_size", font_size)
	rtl.add_theme_color_override("default_color", COL_TEXT)
	rtl.add_theme_color_override("font_outline_color", COL_OUTLINE)
	rtl.add_theme_constant_override("outline_size", 2)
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
