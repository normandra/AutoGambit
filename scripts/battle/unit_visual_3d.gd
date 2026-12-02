class_name UnitVisual3D
extends Node3D

## Wraps an AABB-normalized Kenney 3D character with idle bob, attack lunge,
## hit flash, Charge telegraph halo, and team pedestal ring.

var uid: String = ""
var team: String = "player"
var unit_height: float = 1.35
var base_world_pos: Vector3 = Vector3.ZERO
var accent_color: Color = Color.WHITE

var _model_pivot: Node3D
var _body_holder: Node3D
var _ring_mesh: MeshInstance3D
var _charge_ring: MeshInstance3D
var _shield_bubble: MeshInstance3D
var _contact_shadow: MeshInstance3D
static var _contact_shadow_tex: Texture2D = null
var _anim_player: AnimationPlayer = null
var _meshes: Array[MeshInstance3D] = []
var _flash_mat: StandardMaterial3D
var _idle_phase: float = 0.0
var _is_dead: bool = false
var _is_charging: bool = false
var _selected: bool = false


func setup(unit_data: Dictionary, world_pos: Vector3) -> void:
	uid = str(unit_data.get("uid", ""))
	team = str(unit_data.get("team", "player"))
	base_world_pos = world_pos
	position = world_pos
	accent_color = unit_data.get("accent_color", Color(0.4, 0.8, 1.0))
	var scale_val: float = float(unit_data.get("scale", 1.0))
	unit_height = 1.32 * scale_val
	_idle_phase = float(abs(uid.hash()) % 100) * 0.062

	_model_pivot = Node3D.new()
	add_child(_model_pivot)

	# Face opponents across the X axis (+X for heroes, -X for enemies)
	_model_pivot.rotation.y = PI * 0.5 if team == "player" else -PI * 0.5

	var built: Dictionary = KenneyModelLibrary.instantiate_character(str(unit_data.get("model_key", "human")), unit_height)
	_body_holder = built["root"]
	_anim_player = built["anim_player"]
	for m in built["meshes"]:
		_meshes.append(m)
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	_model_pivot.add_child(_body_holder)

	_attach_hand_props(str(unit_data.get("weapon_key", "")), str(unit_data.get("shield_key", "")), scale_val)
	_build_rings(scale_val, bool(unit_data.get("is_boss", false)), bool(unit_data.get("is_elite", false)))
	_build_contact_shadow(scale_val)

	_flash_mat = StandardMaterial3D.new()
	_flash_mat.albedo_color = Color(1.0, 0.92, 0.88)
	_flash_mat.emission_enabled = true
	_flash_mat.emission = Color(1.0, 0.45, 0.35)
	_flash_mat.emission_energy_multiplier = 1.6

	_try_play_anim(["idle", "Idle", "static"])


func _attach_hand_props(weapon_key: String, shield_key: String, scale_val: float) -> void:
	if weapon_key != "":
		var w := KenneyModelLibrary.instantiate_prop(weapon_key, 0.72 * scale_val)
		w.position = Vector3(0.36 * scale_val, 0.55 * scale_val, 0.22 * scale_val)
		w.rotation = Vector3(0.55, 0.0, -0.25)
		_body_holder.add_child(w)
	if shield_key != "":
		var sh := KenneyModelLibrary.instantiate_prop(shield_key, 0.70 * scale_val)
		sh.position = Vector3(-0.34 * scale_val, 0.58 * scale_val, 0.22 * scale_val)
		sh.rotation = Vector3(0.0, -0.35, 0.0)
		_body_holder.add_child(sh)


func _build_rings(scale_val: float, is_boss: bool, is_elite: bool) -> void:
	var torus := TorusMesh.new()
	torus.inner_radius = 0.46 * scale_val
	torus.outer_radius = 0.58 * scale_val
	torus.rings = 16
	torus.ring_segments = 6

	var ring_mat := StandardMaterial3D.new()
	var base_c: Color = Color(0.28, 0.78, 1.0) if team == "player" else (Color(1.0, 0.28, 0.32) if is_boss or is_elite else Color(0.95, 0.52, 0.28))
	ring_mat.albedo_color = base_c
	ring_mat.emission_enabled = true
	ring_mat.emission = base_c
	ring_mat.emission_energy_multiplier = 0.75
	ring_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED

	_ring_mesh = MeshInstance3D.new()
	_ring_mesh.mesh = torus
	_ring_mesh.material_override = ring_mat
	_ring_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_ring_mesh.position = Vector3(0.0, 0.03, 0.0)
	add_child(_ring_mesh)

	var charge_torus := TorusMesh.new()
	charge_torus.inner_radius = 0.64 * scale_val
	charge_torus.outer_radius = 0.78 * scale_val
	charge_torus.rings = 18
	charge_torus.ring_segments = 6
	var c_mat := StandardMaterial3D.new()
	c_mat.albedo_color = Color(1.0, 0.25, 0.20)
	c_mat.emission_enabled = true
	c_mat.emission = Color(1.0, 0.25, 0.15)
	c_mat.emission_energy_multiplier = 2.0
	c_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED

	_charge_ring = MeshInstance3D.new()
	_charge_ring.mesh = charge_torus
	_charge_ring.material_override = c_mat
	_charge_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_charge_ring.position = Vector3(0.0, 0.06, 0.0)
	_charge_ring.visible = false
	add_child(_charge_ring)

	var dome := SphereMesh.new()
	dome.radius = 0.68 * scale_val
	dome.height = 1.32 * scale_val
	dome.radial_segments = 14
	dome.rings = 8
	var s_mat := StandardMaterial3D.new()
	s_mat.albedo_color = Color(0.32, 0.80, 1.0, 0.18)
	s_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	s_mat.emission_enabled = true
	s_mat.emission = Color(0.32, 0.80, 1.0)
	s_mat.emission_energy_multiplier = 0.6
	s_mat.cull_mode = BaseMaterial3D.CULL_DISABLED

	_shield_bubble = MeshInstance3D.new()
	_shield_bubble.mesh = dome
	_shield_bubble.material_override = s_mat
	_shield_bubble.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_shield_bubble.position = Vector3(0.0, 0.66 * scale_val, 0.0)
	_shield_bubble.visible = false
	add_child(_shield_bubble)


func _build_contact_shadow(scale_val: float) -> void:
	if _contact_shadow_tex == null:
		var grad := Gradient.new()
		grad.colors = PackedColorArray([Color(0.02, 0.03, 0.05, 0.62), Color(0.02, 0.03, 0.05, 0.0)])
		grad.offsets = PackedFloat32Array([0.0, 1.0])
		var gtex := GradientTexture2D.new()
		gtex.gradient = grad
		gtex.width = 64
		gtex.height = 64
		gtex.fill = GradientTexture2D.FILL_RADIAL
		gtex.fill_from = Vector2(0.5, 0.5)
		gtex.fill_to = Vector2(0.95, 0.5)
		_contact_shadow_tex = gtex

	var disc := PlaneMesh.new()
	disc.size = Vector2(1.08 * scale_val, 1.08 * scale_val)
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = _contact_shadow_tex
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.no_depth_test = false

	_contact_shadow = MeshInstance3D.new()
	_contact_shadow.mesh = disc
	_contact_shadow.material_override = mat
	_contact_shadow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_contact_shadow.position = Vector3(0.0, 0.014, 0.0)
	add_child(_contact_shadow)


func _process(delta: float) -> void:
	if _is_dead:
		return
	_idle_phase += delta * 2.6
	if _body_holder != null:
		_body_holder.position.y = sin(_idle_phase) * 0.035
	if _is_charging and _charge_ring != null:
		var pulse: float = 1.0 + 0.16 * sin(_idle_phase * 4.5)
		_charge_ring.scale = Vector3(pulse, 1.0, pulse)
		_charge_ring.rotate_y(delta * 2.8)
	if _selected and _ring_mesh != null:
		var s: float = 1.12 + 0.08 * sin(_idle_phase * 3.0)
		_ring_mesh.scale = Vector3(s, 1.0, s)
	elif _ring_mesh != null:
		_ring_mesh.scale = Vector3.ONE


func set_selected(val: bool) -> void:
	_selected = val


func set_charging(val: bool) -> void:
	_is_charging = val
	if _charge_ring != null:
		_charge_ring.visible = val


func set_shield_visible(val: bool) -> void:
	if _shield_bubble != null:
		_shield_bubble.visible = val and not _is_dead


func move_to_tile_pos(new_pos: Vector3) -> void:
	base_world_pos = new_pos
	var tw := create_tween()
	tw.tween_property(self, "position", new_pos, 0.18).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)


func play_attack_lunge(target_world_pos: Vector3) -> void:
	if _is_dead:
		return
	_try_play_anim(["attack", "Attack", "attack-melee-right", "interact-right"])
	var dir: Vector3 = (target_world_pos - base_world_pos)
	dir.y = 0.0
	if dir.length() > 0.01:
		dir = dir.normalized()
	var lunge_pos: Vector3 = base_world_pos + dir * 0.55 + Vector3(0.0, 0.10, 0.0)
	var tw := create_tween()
	tw.tween_property(self, "position", lunge_pos, 0.10).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(self, "position", base_world_pos, 0.16).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)


func play_hit_flash() -> void:
	if _is_dead:
		return
	for m in _meshes:
		if is_instance_valid(m):
			m.material_override = _flash_mat
	var tw := create_tween()
	tw.tween_property(_model_pivot, "position:x", -0.10 if team == "player" else 0.10, 0.05)
	tw.tween_property(_model_pivot, "position:x", 0.0, 0.09)
	tw.tween_callback(_clear_flash)


func _clear_flash() -> void:
	for m in _meshes:
		if is_instance_valid(m):
			m.material_override = null


func play_death() -> void:
	if _is_dead:
		return
	_is_dead = true
	set_charging(false)
	set_shield_visible(false)
	var tw := create_tween()
	tw.set_parallel(true)
	tw.tween_property(_model_pivot, "rotation:x", -PI * 0.48, 0.28)
	tw.tween_property(_model_pivot, "scale", Vector3(0.8, 0.8, 0.8), 0.28)
	tw.tween_property(_ring_mesh, "scale", Vector3(0.1, 0.1, 0.1), 0.25)
	tw.chain().tween_callback(func(): visible = false)


func get_head_screen_pos(cam: Camera3D) -> Vector2:
	if cam == null:
		return Vector2(-9999.0, -9999.0)
	var world_head: Vector3 = global_position + Vector3(0.0, unit_height + 0.36, 0.0)
	if cam.is_position_behind(world_head):
		return Vector2(-9999.0, -9999.0)
	return cam.unproject_position(world_head)


func get_center_world_pos() -> Vector3:
	return global_position + Vector3(0.0, unit_height * 0.52, 0.0)


func _try_play_anim(candidates: Array[String]) -> void:
	if _anim_player == null:
		return
	var anims: PackedStringArray = _anim_player.get_animation_list()
	for c in candidates:
		if anims.has(c):
			_anim_player.play(c)
			return
	for a in anims:
		for c in candidates:
			if str(a).to_lower().contains(c.to_lower()):
				_anim_player.play(a)
				return
