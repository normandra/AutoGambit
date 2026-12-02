class_name BattleArena3D
extends Node3D

## Sunlit-torchlit Kenney 3D Dungeon Diorama, tactical 3x3 formation grids,
## adaptive portrait/landscape camera, and lightweight WebGL2-safe 3D VFX.

signal player_tile_tapped(grid_pos: Vector2i)
signal unit_tapped(uid: String, team: String)

const TILE_STEP_X: float = 1.48
const TILE_STEP_Z: float = 1.45
const PLAYER_ORIGIN_X: float = -4.25
const ENEMY_ORIGIN_X: float = 1.30
const GRID_ORIGIN_Z: float = -1.45

const CAM_LOOK_BASE := Vector3(0.0, 0.45, 0.15)
const CAM_VIEW_DIR := Vector3(0.0, 0.6078, 0.7941)
const ARENA_FIT_HALF_W: float = 5.75
const ARENA_FIT_HALF_H: float = 4.25
const ARENA_FRONT_Z_OFFSET: float = 1.15
const ZOOM_MIN: float = 0.45
const ZOOM_MAX: float = 1.50
const PAN_LIMIT_X: float = 4.8
const PAN_LIMIT_Z: float = 3.2

var camera: Camera3D
var _environment: WorldEnvironment
var _sun_light: DirectionalLight3D
var _rim_light: DirectionalLight3D
var _torch_lights: Array[OmniLight3D] = []
var _units_root: Node3D
var _vfx_root: Node3D
var _tiles_root: Node3D

var _unit_visuals: Dictionary = {}
var _player_pad_meshes: Dictionary = {}
var _selected_hero_uid: String = ""
var _prep_mode: bool = false
var _flicker_t: float = 0.0

var _last_vp_size: Vector2 = Vector2(1280.0, 720.0)
var _base_dist: float = 12.34
var _zoom_factor: float = 1.0
var _zoom_target: float = 1.0
var _pan_offset: Vector2 = Vector2.ZERO
var _pan_target: Vector2 = Vector2.ZERO


func _ready() -> void:
	_setup_lighting_and_camera()
	_build_kenney_dungeon_stage()
	_units_root = Node3D.new()
	_units_root.name = "UnitsRoot"
	add_child(_units_root)
	_vfx_root = Node3D.new()
	_vfx_root.name = "VfxRoot"
	add_child(_vfx_root)
	_build_formation_pads()
	update_camera_for_viewport(get_viewport().get_visible_rect().size)


func _process(delta: float) -> void:
	_flicker_t += delta * 4.4
	for i in range(_torch_lights.size()):
		var light: OmniLight3D = _torch_lights[i]
		if is_instance_valid(light):
			light.light_energy = 0.82 + 0.08 * sin(_flicker_t + float(i) * 1.9)
	_apply_camera_transform(false, delta)


func _setup_lighting_and_camera() -> void:
	var sky_mat := ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Color(0.22, 0.29, 0.43)
	sky_mat.sky_horizon_color = Color(0.14, 0.17, 0.25)
	sky_mat.ground_bottom_color = Color(0.08, 0.10, 0.14)
	sky_mat.ground_horizon_color = Color(0.13, 0.16, 0.23)
	sky_mat.sky_curve = 0.25

	var sky := Sky.new()
	sky.sky_material = sky_mat

	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.075, 0.09, 0.13)
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_sky_contribution = 0.72
	env.ambient_light_energy = 0.48
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_exposure = 1.0
	env.tonemap_white = 4.5
	env.adjustment_enabled = true
	env.adjustment_contrast = 1.06
	env.adjustment_saturation = 1.08
	env.fog_enabled = true
	env.fog_mode = Environment.FOG_MODE_DEPTH
	env.fog_light_color = Color(0.085, 0.105, 0.155)
	env.fog_depth_begin = 14.5
	env.fog_depth_end = 30.0
	env.fog_density = 0.45

	_environment = WorldEnvironment.new()
	_environment.environment = env
	add_child(_environment)

	# Warm Key Light with tight orthogonal 2048x2048 tabletop shadow frustum
	_sun_light = DirectionalLight3D.new()
	_sun_light.light_color = Color(1.0, 0.90, 0.76)
	_sun_light.light_energy = 0.88
	_sun_light.shadow_enabled = true
	_sun_light.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	_sun_light.directional_shadow_max_distance = 22.0
	_sun_light.shadow_bias = 0.015
	_sun_light.shadow_normal_bias = 0.9
	_sun_light.shadow_blur = 2.2
	_sun_light.shadow_opacity = 0.76
	_sun_light.rotation_degrees = Vector3(-44.0, 34.0, 0.0)
	add_child(_sun_light)

	# Cool Rear Rim Light carving silhouettes against dungeon masonry
	_rim_light = DirectionalLight3D.new()
	_rim_light.light_color = Color(0.46, 0.68, 1.0)
	_rim_light.light_energy = 0.42
	_rim_light.shadow_enabled = false
	_rim_light.rotation_degrees = Vector3(-24.0, -145.0, 0.0)
	add_child(_rim_light)

	camera = Camera3D.new()
	camera.current = true
	camera.fov = 38.0
	camera.near = 0.2
	camera.far = 120.0
	add_child(camera)


func update_camera_for_viewport(vp_size: Vector2) -> void:
	if camera == null or vp_size.x <= 1.0 or vp_size.y <= 1.0:
		return
	_last_vp_size = vp_size
	var aspect: float = vp_size.x / vp_size.y
	if aspect < 0.75:
		camera.fov = 45.0
	elif aspect < 1.2:
		camera.fov = 41.0
	elif vp_size.y < 520.0:
		camera.fov = 39.0
	else:
		camera.fov = 38.0

	var tan_v: float = tan(deg_to_rad(camera.fov * 0.5))
	var tan_h: float = tan_v * aspect
	var d_x: float = ARENA_FIT_HALF_W / maxf(0.10, tan_h) + ARENA_FRONT_Z_OFFSET
	var d_y: float = ARENA_FIT_HALF_H / maxf(0.15, tan_v)
	_base_dist = clampf(maxf(d_x, d_y), 11.5, 36.0)
	_apply_camera_transform(true)


func _apply_camera_transform(instant: bool = false, delta: float = 0.016) -> void:
	if camera == null:
		return
	if instant:
		_zoom_factor = _zoom_target
		_pan_offset = _pan_target
	else:
		var t: float = minf(1.0, delta * 12.0)
		_zoom_factor = lerpf(_zoom_factor, _zoom_target, t)
		_pan_offset = _pan_offset.lerp(_pan_target, t)

	var cur_dist: float = _base_dist * _zoom_factor
	var look_pt: Vector3 = CAM_LOOK_BASE + Vector3(_pan_offset.x, 0.0, _pan_offset.y)
	camera.position = look_pt + CAM_VIEW_DIR.normalized() * cur_dist
	camera.look_at(look_pt, Vector3.UP)

	if _environment != null and _environment.environment != null:
		_environment.environment.fog_depth_begin = maxf(14.5, cur_dist + 4.5)
		_environment.environment.fog_depth_end = maxf(30.0, cur_dist + 24.0)
	if _sun_light != null:
		_sun_light.directional_shadow_max_distance = maxf(24.0, cur_dist + 14.0)


func zoom_by_factor(mult: float) -> void:
	_zoom_target = clampf(_zoom_target * mult, ZOOM_MIN, ZOOM_MAX)


func pan_by_screen_delta(screen_delta: Vector2) -> void:
	if camera == null:
		return
	var vp_h: float = maxf(1.0, _last_vp_size.y)
	var world_h: float = 2.0 * (_base_dist * _zoom_target) * tan(deg_to_rad(camera.fov * 0.5))
	var world_per_px: float = world_h / vp_h
	_pan_target.x = clampf(_pan_target.x - screen_delta.x * world_per_px, -PAN_LIMIT_X, PAN_LIMIT_X)
	_pan_target.y = clampf(_pan_target.y - screen_delta.y * world_per_px * 1.15, -PAN_LIMIT_Z, PAN_LIMIT_Z)


func reset_camera(instant: bool = false) -> void:
	_zoom_target = 1.0
	_pan_target = Vector2.ZERO
	if instant:
		_apply_camera_transform(true)


func get_camera_state() -> Dictionary:
	return {
		"zoom": _zoom_factor,
		"zoom_target": _zoom_target,
		"pan": _pan_offset,
		"pan_target": _pan_target,
		"base_dist": _base_dist,
	}


func _build_kenney_dungeon_stage() -> void:
	var stage := Node3D.new()
	stage.name = "DungeonStage"
	add_child(stage)

	# Tiled stone dungeon floor (7x5 Kenney floor slabs)
	for gx in range(-3, 4):
		for gz in range(-2, 3):
			var prop_key: String = "floor_detail" if ((gx + gz) % 2 == 0) else "floor"
			var tile := KenneyModelLibrary.instantiate_prop(prop_key, 2.0)
			tile.position = Vector3(float(gx) * 2.0, 0.0, float(gz) * 2.0)
			stage.add_child(tile)

	# Back stone walls & arched gate
	for gx in range(-3, 4):
		var wall_key: String = "wall_opening" if gx == 0 else "wall"
		var w := KenneyModelLibrary.instantiate_prop(wall_key, 2.0)
		w.position = Vector3(float(gx) * 2.0, 0.0, -4.1)
		stage.add_child(w)

	# Framing pillars, banners, statue & dungeon props
	var prop_placements: Array[Dictionary] = [
		{"key": "gate", "pos": Vector3(0.0, 0.0, -4.1), "rot": 0.0, "scale": 2.0},
		{"key": "column", "pos": Vector3(-5.6, 0.0, -3.5), "rot": 0.0, "scale": 2.0},
		{"key": "column", "pos": Vector3(5.6, 0.0, -3.5), "rot": 0.0, "scale": 2.0},
		{"key": "banner_arena", "pos": Vector3(-3.0, 0.0, -3.55), "rot": 0.0, "scale": 1.8},
		{"key": "banner_dungeon", "pos": Vector3(3.0, 0.0, -3.55), "rot": 0.0, "scale": 1.8},
		{"key": "statue", "pos": Vector3(-1.7, 0.0, -3.45), "rot": 0.2, "scale": 1.45},
		{"key": "weapon_rack", "pos": Vector3(1.8, 0.0, -3.45), "rot": -0.2, "scale": 1.45},
		{"key": "barrel", "pos": Vector3(-5.5, 0.0, -1.9), "rot": 0.4, "scale": 1.55},
		{"key": "chest", "pos": Vector3(-5.4, 0.0, 2.1), "rot": 0.5, "scale": 1.55},
		{"key": "altar", "pos": Vector3(5.45, 0.0, -2.0), "rot": -0.4, "scale": 1.35},
		{"key": "obelisk", "pos": Vector3(5.5, 0.0, 2.0), "rot": -0.3, "scale": 1.45},
		{"key": "lantern", "pos": Vector3(-4.2, 0.0, -3.2), "rot": 0.0, "scale": 1.5},
		{"key": "lantern", "pos": Vector3(4.2, 0.0, -3.2), "rot": 0.0, "scale": 1.5},
		{"key": "candle_multi", "pos": Vector3(0.0, 0.0, -3.25), "rot": 0.0, "scale": 1.6},
	]
	for p in prop_placements:
		var node := KenneyModelLibrary.instantiate_prop(str(p["key"]), float(p["scale"]))
		node.position = p["pos"]
		node.rotation.y = float(p["rot"])
		stage.add_child(node)

	_tune_stage_materials(stage)

	# Localized warm lantern & candelabra light pools (short range, quadratic attenuation)
	for pos in [Vector3(-4.2, 1.45, -2.95), Vector3(4.2, 1.45, -2.95), Vector3(0.0, 1.25, -2.95)]:
		var torch := OmniLight3D.new()
		torch.light_color = Color(1.0, 0.62, 0.24)
		torch.light_energy = 0.82
		torch.omni_range = 4.6
		torch.omni_attenuation = 2.0
		torch.shadow_enabled = false
		torch.position = pos
		stage.add_child(torch)
		_torch_lights.append(torch)


func _tune_stage_materials(node: Node) -> void:
	if node is MeshInstance3D:
		var mi := node as MeshInstance3D
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		if mi.mesh != null:
			for s_idx in range(mi.mesh.get_surface_count()):
				var mat := mi.get_active_material(s_idx)
				if mat is StandardMaterial3D:
					var dup := (mat as StandardMaterial3D).duplicate() as StandardMaterial3D
					dup.roughness = maxf(dup.roughness, 0.86)
					dup.metallic_specular = minf(dup.metallic_specular, 0.22)
					mi.set_surface_override_material(s_idx, dup)
	for ch in node.get_children():
		_tune_stage_materials(ch)


func _build_formation_pads() -> void:
	_tiles_root = Node3D.new()
	_tiles_root.name = "FormationTiles"
	add_child(_tiles_root)

	var pad_mesh := BoxMesh.new()
	pad_mesh.size = Vector3(1.16, 0.05, 1.16)

	for gx in range(3):
		for gz in range(3):
			var p_pos := Vector2i(gx, gz)
			var p_pad := MeshInstance3D.new()
			p_pad.mesh = pad_mesh
			p_pad.position = grid_to_world("player", p_pos) + Vector3(0.0, 0.025, 0.0)
			var p_mat := StandardMaterial3D.new()
			p_mat.albedo_color = Color(0.22, 0.56, 0.88, 0.28)
			p_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			p_pad.material_override = p_mat
			p_pad.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			_tiles_root.add_child(p_pad)
			_player_pad_meshes[p_pos] = p_pad

			var e_pad := MeshInstance3D.new()
			e_pad.mesh = pad_mesh
			e_pad.position = grid_to_world("enemy", p_pos) + Vector3(0.0, 0.025, 0.0)
			var e_mat := StandardMaterial3D.new()
			e_mat.albedo_color = Color(0.86, 0.28, 0.28, 0.20)
			e_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			e_pad.material_override = e_mat
			e_pad.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			_tiles_root.add_child(e_pad)


func grid_to_world(team: String, grid_pos: Vector2i) -> Vector3:
	var base_x: float = PLAYER_ORIGIN_X if team == "player" else ENEMY_ORIGIN_X
	return Vector3(
		base_x + float(grid_pos.x) * TILE_STEP_X,
		0.0,
		GRID_ORIGIN_Z + float(grid_pos.y) * TILE_STEP_Z
	)


func set_prep_mode(enabled: bool, selected_uid: String = "") -> void:
	_prep_mode = enabled
	_selected_hero_uid = selected_uid
	for pos_key in _player_pad_meshes.keys():
		var pad: MeshInstance3D = _player_pad_meshes[pos_key]
		var mat := pad.material_override as StandardMaterial3D
		if mat != null:
			mat.albedo_color = Color(0.26, 0.72, 1.0, 0.45 if enabled else 0.22)
	for uid in _unit_visuals.keys():
		var vis: UnitVisual3D = _unit_visuals[uid]
		if is_instance_valid(vis):
			vis.set_selected(enabled and uid == selected_uid)


func clear_units() -> void:
	for child in _units_root.get_children():
		child.queue_free()
	_unit_visuals.clear()


func populate_diorama_showcase() -> void:
	var p_demo: Array[Dictionary] = []
	for hid in ["hero_aldric", "hero_lyra", "hero_orin"]:
		var h: Dictionary = UnitDB.get_hero(hid).duplicate(true)
		h["uid"] = "demo_" + hid
		h["team"] = "player"
		h["grid_pos"] = h.get("default_pos", Vector2i(1, 1))
		p_demo.append(h)

	var e_demo: Array[Dictionary] = [
		_make_demo_enemy("orc_warchief", Vector2i(0, 1), "demo_e1"),
		_make_demo_enemy("bone_archer", Vector2i(2, 0), "demo_e2"),
		_make_demo_enemy("hex_acolyte", Vector2i(2, 2), "demo_e3"),
	]
	spawn_units(p_demo + e_demo)
	set_prep_mode(false, "")


func _make_demo_enemy(enemy_id: String, pos: Vector2i, uid: String) -> Dictionary:
	var base: Dictionary = UnitDB.get_enemy(enemy_id).duplicate(true)
	base["uid"] = uid
	base["team"] = "enemy"
	base["grid_pos"] = pos
	return base


func spawn_units(unit_list: Array[Dictionary]) -> void:
	clear_units()
	for u in unit_list:
		var vis := UnitVisual3D.new()
		var team_str: String = str(u.get("team", "player"))
		var wpos: Vector3 = grid_to_world(team_str, u["grid_pos"])
		vis.setup(u, wpos)
		_units_root.add_child(vis)
		_unit_visuals[str(u["uid"])] = vis


func update_hero_positions(party: Array[Dictionary]) -> void:
	for u in party:
		var uid: String = str(u["uid"])
		if _unit_visuals.has(uid):
			var vis: UnitVisual3D = _unit_visuals[uid]
			vis.move_to_tile_pos(grid_to_world("player", u["grid_pos"]))


func get_visual(uid: String) -> UnitVisual3D:
	return _unit_visuals.get(uid, null)


func get_all_visuals() -> Dictionary:
	return _unit_visuals


func handle_screen_tap(screen_pos: Vector2) -> void:
	if camera == null:
		return
	var ray_orig: Vector3 = camera.project_ray_origin(screen_pos)
	var ray_dir: Vector3 = camera.project_ray_normal(screen_pos)

	# 1. Check unit hit cylinder/sphere first for crisp unit selection
	var closest_uid: String = ""
	var closest_team: String = ""
	var best_dist: float = 0.78
	for uid in _unit_visuals.keys():
		var vis: UnitVisual3D = _unit_visuals[uid]
		if not is_instance_valid(vis) or not vis.visible:
			continue
		var center: Vector3 = vis.get_center_world_pos()
		var to_center: Vector3 = center - ray_orig
		var proj: float = to_center.dot(ray_dir)
		if proj <= 0.0:
			continue
		var closest_pt: Vector3 = ray_orig + ray_dir * proj
		var d: float = closest_pt.distance_to(center)
		if d < best_dist:
			best_dist = d
			closest_uid = uid
			closest_team = vis.team

	if closest_uid != "":
		unit_tapped.emit(closest_uid, closest_team)
		return

	# 2. If in Prep mode, check player formation tiles on ground plane y=0
	if _prep_mode and absf(ray_dir.y) > 0.001:
		var t: float = -ray_orig.y / ray_dir.y
		if t > 0.0:
			var hit_pt: Vector3 = ray_orig + ray_dir * t
			for gx in range(3):
				for gz in range(3):
					var gpos := Vector2i(gx, gz)
					var center: Vector3 = grid_to_world("player", gpos)
					if absf(hit_pt.x - center.x) <= 0.66 and absf(hit_pt.z - center.z) <= 0.66:
						player_tile_tapped.emit(gpos)
						return


func spawn_action_vfx(actor_uid: String, target_uid: String, action_id: String, extra_uids: Array) -> void:
	var actor_vis: UnitVisual3D = get_visual(actor_uid)
	var target_vis: UnitVisual3D = get_visual(target_uid)
	if actor_vis == null or target_vis == null:
		return

	var a_def: Dictionary = GambitDB.get_chip(action_id)
	var delivery: String = str(a_def.get("delivery", "melee"))
	var color: Color = a_def.get("color", Color.WHITE)
	var start_pt: Vector3 = actor_vis.get_center_world_pos()
	var end_pt: Vector3 = target_vis.get_center_world_pos()

	if delivery == "melee":
		actor_vis.play_attack_lunge(target_vis.base_world_pos)
		_spawn_burst_ring(target_vis.base_world_pos + Vector3(0, 0.35, 0), color, 0.85)
	elif delivery == "ranged":
		actor_vis.play_attack_lunge(target_vis.base_world_pos)
		_spawn_projectile(start_pt, end_pt, color)
		for ex_uid in extra_uids:
			var ex_vis: UnitVisual3D = get_visual(str(ex_uid))
			if ex_vis != null:
				_spawn_projectile(end_pt, ex_vis.get_center_world_pos(), color)
	elif delivery == "support":
		_spawn_support_pillar(target_vis.base_world_pos, color)


func spawn_interrupt_vfx(target_uid: String) -> void:
	var vis: UnitVisual3D = get_visual(target_uid)
	if vis != null:
		_spawn_burst_ring(vis.base_world_pos + Vector3(0, 0.55, 0), Color(1.0, 0.88, 0.25), 1.35)


func _spawn_projectile(from_pt: Vector3, to_pt: Vector3, color: Color) -> void:
	var orb := MeshInstance3D.new()
	var sph := SphereMesh.new()
	sph.radius = 0.16
	sph.height = 0.32
	orb.mesh = sph
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.emission_enabled = true
	mat.emission = color
	mat.emission_energy_multiplier = 2.2
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	orb.material_override = mat
	orb.position = from_pt
	_vfx_root.add_child(orb)

	var tw := create_tween()
	tw.tween_property(orb, "position", to_pt, 0.19).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_callback(func():
		_spawn_burst_ring(to_pt, color, 0.65)
		if is_instance_valid(orb):
			orb.queue_free()
	)


func _spawn_burst_ring(center: Vector3, color: Color, radius: float) -> void:
	var mesh_inst := MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = 0.22
	torus.outer_radius = 0.34
	mesh_inst.mesh = torus
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.emission_enabled = true
	mat.emission = color
	mat.emission_energy_multiplier = 2.0
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mesh_inst.material_override = mat
	mesh_inst.position = center
	_vfx_root.add_child(mesh_inst)

	var tw := create_tween()
	tw.set_parallel(true)
	tw.tween_property(mesh_inst, "scale", Vector3(radius * 2.4, 1.0, radius * 2.4), 0.24)
	tw.tween_property(mat, "albedo_color:a", 0.0, 0.24)
	tw.chain().tween_callback(func():
		if is_instance_valid(mesh_inst):
			mesh_inst.queue_free()
	)


func _spawn_support_pillar(base_pt: Vector3, color: Color) -> void:
	var cyl_inst := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = 0.50
	cyl.bottom_radius = 0.56
	cyl.height = 1.65
	cyl_inst.mesh = cyl
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(color.r, color.g, color.b, 0.42)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.emission_enabled = true
	mat.emission = color
	mat.emission_energy_multiplier = 1.6
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	cyl_inst.material_override = mat
	cyl_inst.position = base_pt + Vector3(0.0, 0.85, 0.0)
	_vfx_root.add_child(cyl_inst)

	var tw := create_tween()
	tw.set_parallel(true)
	tw.tween_property(cyl_inst, "scale", Vector3(1.3, 1.25, 1.3), 0.30)
	tw.tween_property(mat, "albedo_color:a", 0.0, 0.30)
	tw.chain().tween_callback(func():
		if is_instance_valid(cyl_inst):
			cyl_inst.queue_free()
	)
