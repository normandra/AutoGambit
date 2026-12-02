class_name UiLayoutGuard
extends RefCounted

## Headless multi-viewport UI invariant checker matching godot-responsive-ui-guard.

const BOUND_EPS: float = 2.0
const MIN_HIT_PX: float = 24.0


static func audit_tree(root: Control, vp_size: Vector2, context_name: String) -> Array[String]:
	var violations: Array[String] = []
	var vp_rect := Rect2(Vector2.ZERO, vp_size)
	_walk_control(root, vp_rect, context_name, violations, false)
	return violations


static func _walk_control(ctrl: Control, vp_rect: Rect2, ctx: String, out: Array[String], inside_scroll: bool) -> void:
	if not ctrl.is_visible_in_tree():
		return

	var gr: Rect2 = ctrl.get_global_rect()
	var cms: Vector2 = ctrl.get_combined_minimum_size()

	# 1. Viewport containment (skip inner scrolling content whose height scrolls vertically)
	if not inside_scroll:
		if gr.position.x < vp_rect.position.x - BOUND_EPS or gr.position.y < vp_rect.position.y - BOUND_EPS or gr.end.x > vp_rect.end.x + BOUND_EPS or gr.end.y > vp_rect.end.y + BOUND_EPS:
			out.append("[%s] Overflow %s (%s) rect=%s vs vp=%s" % [ctx, ctrl.name, ctrl.get_class(), str(gr), str(vp_rect)])

	if ctrl is Container or ctrl is BaseButton or ctrl is Label:
		if cms.x > vp_rect.size.x + BOUND_EPS:
			out.append("[%s] MinWidth > VP: %s (%s) cms=%s vs vp=%s" % [ctx, ctrl.name, ctrl.get_class(), str(cms), str(vp_rect.size)])
		if not inside_scroll and cms.y > vp_rect.size.y + BOUND_EPS:
			out.append("[%s] MinHeight > VP: %s (%s) cms=%s vs vp=%s" % [ctx, ctrl.name, ctrl.get_class(), str(cms), str(vp_rect.size)])

	# 2. Vertical ScrollContainer horizontal containment
	if ctrl is ScrollContainer:
		var sr: Rect2 = ctrl.get_global_rect()
		for ch in ctrl.get_children():
			if ch is Control and ch.is_visible_in_tree():
				var ch_ctrl := ch as Control
				var ch_cms: Vector2 = ch_ctrl.get_combined_minimum_size()
				var ch_gr: Rect2 = ch_ctrl.get_global_rect()
				if ch_cms.x > sr.size.x + BOUND_EPS:
					out.append("[%s] ScrollChild MinW > ScrollW: %s cms.x=%.1f scroll.w=%.1f" % [ctx, ch_ctrl.name, ch_cms.x, sr.size.x])
				if ch_gr.position.x < sr.position.x - BOUND_EPS or ch_gr.end.x > sr.end.x + BOUND_EPS:
					out.append("[%s] ScrollChild HorizOverflow: %s gr=%s scroll=%s" % [ctx, ch_ctrl.name, str(ch_gr), str(sr)])
				_walk_control(ch_ctrl, vp_rect, ctx, out, true)
		return

	# 3. Usable hit targets
	if ctrl is BaseButton:
		if gr.size.x < MIN_HIT_PX - 0.5 or gr.size.y < MIN_HIT_PX - 0.5:
			out.append("[%s] Button too small: %s ('%s') size=%s" % [ctx, ctrl.name, str((ctrl as BaseButton).get("text")), str(gr.size)])

	# 4. Label & RichTextLabel collapse guard
	if ctrl is Label and not ctrl.text.is_empty():
		if gr.size.x < 8.0 or gr.size.y < 8.0:
			out.append("[%s] Label collapsed: %s ('%s') size=%s" % [ctx, ctrl.name, ctrl.text.left(24), str(gr.size)])
	elif ctrl is RichTextLabel and not (ctrl as RichTextLabel).text.is_empty():
		if gr.size.x < 12.0 or gr.size.y < 8.0:
			out.append("[%s] RichTextLabel collapsed: %s size=%s" % [ctx, ctrl.name, str(gr.size)])
		if cms.x > vp_rect.size.x + BOUND_EPS:
			out.append("[%s] RichTextLabel MinWidth > VP: %s cms=%s" % [ctx, ctrl.name, str(cms)])

	for ch in ctrl.get_children():
		if ch is Control:
			_walk_control(ch as Control, vp_rect, ctx, out, inside_scroll)


static func check_sibling_overlaps(pairs: Array[Array], ctx: String) -> Array[String]:
	var out: Array[String] = []
	for p in pairs:
		var a: Control = p[0]
		var b: Control = p[1]
		if a == null or b == null or not a.is_visible_in_tree() or not b.is_visible_in_tree():
			continue
		var ra: Rect2 = a.get_global_rect().grow(-2.0)
		var rb: Rect2 = b.get_global_rect().grow(-2.0)
		if ra.size.x > 0.0 and ra.size.y > 0.0 and rb.size.x > 0.0 and rb.size.y > 0.0:
			if ra.intersects(rb):
				out.append("[%s] Sibling Overlap: %s %s vs %s %s" % [ctx, a.name, str(ra), b.name, str(rb)])
	return out


static func check_cold_boot_center_clear(top_ctrl: Control, bottom_ctrl: Control, vp_size: Vector2, ctx: String) -> Array[String]:
	var out: Array[String] = []
	var top_end_y: float = top_ctrl.get_global_rect().end.y if (top_ctrl != null and top_ctrl.is_visible_in_tree()) else 0.0
	var bot_start_y: float = bottom_ctrl.get_global_rect().position.y if (bottom_ctrl != null and bottom_ctrl.is_visible_in_tree()) else vp_size.y
	var clear_gap: float = bot_start_y - top_end_y
	var clear_ratio: float = clear_gap / maxf(1.0, vp_size.y)
	var chrome_ratio: float = 1.0 - clear_ratio
	var max_chrome: float = 0.68 if vp_size.x < 600.0 else 0.56
	if clear_ratio < 0.30:
		out.append("[%s] Cold-Boot clear center gap %.1f%% < 30%% (gap=%.1f / vp.y=%.1f)" % [ctx, clear_ratio * 100.0, clear_gap, vp_size.y])
	if chrome_ratio > max_chrome:
		out.append("[%s] Cold-Boot chrome %.1f%% > %.1f%%" % [ctx, chrome_ratio * 100.0, max_chrome * 100.0])
	return out
