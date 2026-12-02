class_name StarterDraftModal
extends ResponsiveModal

## Immediate 0:00 1-of-3 Starter Gambit Kit pick so strategic decisions start at second zero.

signal kit_selected(kit_id: String)

const KITS: Array[Dictionary] = [
	{
		"id": "venom",
		"title": "Venom Stalker Kit",
		"tag": "Poison + Combo",
		"color": Color(0.32, 0.72, 0.25),
		"desc": "Equips Lyra with Venom Dart, Afflicted Target, Target Afflicted Condition, plus Detonate in your bag & +15 Gold.",
	},
	{
		"id": "breaker",
		"title": "Aegis Breaker Kit",
		"tag": "Interrupt + Sunder",
		"color": Color(0.22, 0.56, 0.85),
		"desc": "Equips Sir Aldric with Charging Target + Target Charging + Interrupt Bash to smash Boss telegraphs, Armor Sunder & +15 Gold.",
	},
	{
		"id": "arcane",
		"title": "Warband Tactician Kit",
		"tag": "AoE + Buffs",
		"color": Color(0.74, 0.34, 0.24),
		"desc": "Equips 2+ Enemies Alive + Heavy Cleave on Aldric, Battle Cry on Lyra, Battle Start Opener & +15 Gold.",
	},
]

var _cards_box: BoxContainer


func _init() -> void:
	super._init("Choose Your Starting Gambit Kit", Vector2(760, 440), false)
	var vb := VBoxContainer.new()
	vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vb.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vb.add_theme_constant_override("separation", 8)
	get_body_holder().add_child(vb)

	var intro := UiTheme.make_wrap_label("Pick your opening Gambit package before entering Floor 1 (rearrange anytime in Gambits):", 13, UiTheme.COL_MUTED)
	vb.add_child(intro)

	var scroll := TouchScrollContainer.new()
	vb.add_child(scroll)

	_cards_box = BoxContainer.new()
	_cards_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_cards_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_cards_box.add_theme_constant_override("separation", 10)
	scroll.add_child(_cards_box)

	for kit in KITS:
		var card := PanelContainer.new()
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		card.size_flags_vertical = Control.SIZE_EXPAND_FILL
		card.add_theme_stylebox_override("panel", UiTheme.make_panel_style(UiTheme.BG_CARD, kit["color"], 10, 2))
		_cards_box.add_child(card)

		var cvb := VBoxContainer.new()
		cvb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		cvb.size_flags_vertical = Control.SIZE_EXPAND_FILL
		cvb.add_theme_constant_override("separation", 6)
		card.add_child(cvb)

		var tag_lbl := UiTheme.make_wrap_label(str(kit["tag"]).to_upper(), 11, kit["color"].lightened(0.35))
		cvb.add_child(tag_lbl)

		var name_lbl := UiTheme.make_wrap_label(str(kit["title"]), 16, UiTheme.COL_GOLD)
		cvb.add_child(name_lbl)

		var desc_lbl := UiTheme.make_wrap_label(str(kit["desc"]), 13, UiTheme.COL_TEXT)
		desc_lbl.size_flags_vertical = Control.SIZE_EXPAND_FILL
		cvb.add_child(desc_lbl)

		var pick_btn := Button.new()
		pick_btn.name = "Pick_%s" % str(kit["id"])
		pick_btn.text = "Select Kit"
		pick_btn.custom_minimum_size = Vector2(100, 38)
		UiTheme.style_accent_button(pick_btn, kit["color"], Color.WHITE)
		var kid: String = str(kit["id"])
		pick_btn.pressed.connect(func():
			if not scroll.was_recent_drag():
				kit_selected.emit(kid)
		)
		cvb.add_child(pick_btn)


func on_responsive_relayout(vp_size: Vector2, _modal_size: Vector2) -> void:
	if _cards_box != null:
		_cards_box.vertical = vp_size.x < 680.0
