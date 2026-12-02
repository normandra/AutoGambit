class_name RunSummaryModal
extends ResponsiveModal

## Victory / Defeat summary with MVP Hero, Most Triggered Gambit, and Endless Act 2 / New Run.

signal new_run_requested
signal endless_act_requested

var _headline_lbl: Label
var _stats_vbox: VBoxContainer
var _btn_box: BoxContainer
var _endless_btn: Button
var _new_run_btn: Button


func _init() -> void:
	super._init("Run Complete", Vector2(640, 460), false)
	var vb := VBoxContainer.new()
	vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vb.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vb.add_theme_constant_override("separation", 10)
	get_body_holder().add_child(vb)

	_headline_lbl = UiTheme.make_wrap_label("", 18, UiTheme.COL_GOLD)
	_headline_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(_headline_lbl)

	var scroll := TouchScrollContainer.new()
	vb.add_child(scroll)

	_stats_vbox = VBoxContainer.new()
	_stats_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_stats_vbox.add_theme_constant_override("separation", 8)
	scroll.add_child(_stats_vbox)

	_btn_box = BoxContainer.new()
	_btn_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_btn_box.add_theme_constant_override("separation", 8)
	vb.add_child(_btn_box)

	_endless_btn = Button.new()
	_endless_btn.name = "EndlessActButton"
	_endless_btn.text = "Continue to Endless Act"
	_endless_btn.custom_minimum_size = Vector2(140, 42)
	_endless_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	UiTheme.style_accent_button(_endless_btn, UiTheme.COL_RELIC)
	_endless_btn.pressed.connect(func():
		visible = false
		endless_act_requested.emit()
	)
	_btn_box.add_child(_endless_btn)

	_new_run_btn = Button.new()
	_new_run_btn.name = "SummaryNewRunButton"
	_new_run_btn.text = "Start New Run"
	_new_run_btn.custom_minimum_size = Vector2(130, 42)
	_new_run_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	UiTheme.style_accent_button(_new_run_btn, UiTheme.COL_SUPPORT)
	_new_run_btn.pressed.connect(func():
		visible = false
		new_run_requested.emit()
	)
	_btn_box.add_child(_new_run_btn)


func on_responsive_relayout(vp_size: Vector2, _modal_size: Vector2) -> void:
	if _btn_box != null:
		_btn_box.vertical = vp_size.x < 460.0


func open_summary(run_state: RunState, won: bool) -> void:
	set_modal_title("ACT %d VICTORY!" % run_state.act_number if won else "EXPEDITION DEFEATED")
	_headline_lbl.text = "The Iron Sovereign Falls!" if won else "Fallen on Floor %d" % run_state.floor_index
	_headline_lbl.add_theme_color_override("font_color", UiTheme.COL_GOLD if won else Color(1.0, 0.42, 0.42))
	_endless_btn.visible = won
	_endless_btn.text = "Enter Endless Act %d" % (run_state.act_number + 1)

	for ch in _stats_vbox.get_children():
		ch.queue_free()

	var mvp_name: String = "Sir Aldric"
	var mvp_score: float = -1.0
	for u in run_state.party:
		var uid: String = str(u["uid"])
		var score: float = float(run_state.stats["unit_damage"].get(uid, 0.0)) + float(run_state.stats["unit_healing"].get(uid, 0.0))
		if score > mvp_score:
			mvp_score = score
			mvp_name = str(u["name"])

	var top_rule: String = "None recorded"
	var top_cnt: int = 0
	var g_map: Dictionary = run_state.stats.get("gambit_counts", {})
	for rule in g_map.keys():
		if int(g_map[rule]) > top_cnt:
			top_cnt = int(g_map[rule])
			top_rule = "%s (%dx)" % [str(rule), top_cnt]

	var lines: Array[String] = [
		"Floor Reached: Act %d • Floor %d / %d" % [run_state.act_number, run_state.floor_index, MapGenerator.TOTAL_FLOORS],
		"Battles Won: %d (Elites: %d)" % [int(run_state.stats["battles_won"]), int(run_state.stats["elites_won"])],
		"Total Gambits Executed: %d (Interrupts: %d)" % [int(run_state.stats["gambits_fired"]), int(run_state.stats["interrupts_landed"])],
		"Run MVP: %s (%.0f Damage/Support)" % [mvp_name, maxf(0.0, mvp_score)],
		"Most Triggered Gambit: %s" % top_rule,
		"Party Size: %d Heroes • Relics: %d • Remaining Gold: %dG" % [run_state.party.size(), run_state.relic_ids.size(), run_state.gold],
	]
	for line in lines:
		var card := PanelContainer.new()
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		card.add_theme_stylebox_override("panel", UiTheme.make_panel_style(UiTheme.BG_CARD, UiTheme.BORDER_SLATE, 8, 1))
		card.add_child(UiTheme.make_wrap_label(line, 14, UiTheme.COL_TEXT))
		_stats_vbox.add_child(card)

	visible = true
