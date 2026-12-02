class_name KenneyModelLibrary
extends RefCounted

## Verified registry & AABB-normalized loader for CC0 Kenney 3D GLB assets.

const CHARACTER_PATHS: Dictionary = {
	"soldier": "res://assets/kenney/mini-arena/character-soldier.glb",
	"human": "res://assets/kenney/mini-dungeon/character-human.glb",
	"orc": "res://assets/kenney/mini-dungeon/character-orc.glb",
	"skeleton": "res://assets/kenney/graveyard-kit/character-skeleton.glb",
	"vampire": "res://assets/kenney/graveyard-kit/character-vampire.glb",
	"ghost": "res://assets/kenney/graveyard-kit/character-ghost.glb",
	"zombie": "res://assets/kenney/graveyard-kit/character-zombie.glb",
	"keeper": "res://assets/kenney/graveyard-kit/character-keeper.glb",
	"blocky_a": "res://assets/kenney/blocky-characters/character-a.glb",
	"blocky_c": "res://assets/kenney/blocky-characters/character-c.glb",
	"blocky_e": "res://assets/kenney/blocky-characters/character-e.glb",
	"blocky_i": "res://assets/kenney/blocky-characters/character-i.glb",
	"blocky_m": "res://assets/kenney/blocky-characters/character-m.glb",
}

const PROP_PATHS: Dictionary = {
	"floor": "res://assets/kenney/mini-dungeon/floor.glb",
	"floor_detail": "res://assets/kenney/mini-dungeon/floor-detail.glb",
	"wall": "res://assets/kenney/mini-dungeon/wall.glb",
	"wall_half": "res://assets/kenney/mini-dungeon/wall-half.glb",
	"wall_opening": "res://assets/kenney/mini-dungeon/wall-opening.glb",
	"column": "res://assets/kenney/mini-dungeon/column.glb",
	"gate": "res://assets/kenney/mini-dungeon/gate.glb",
	"banner_dungeon": "res://assets/kenney/mini-dungeon/banner.glb",
	"banner_arena": "res://assets/kenney/mini-arena/banner.glb",
	"barrel": "res://assets/kenney/mini-dungeon/barrel.glb",
	"chest": "res://assets/kenney/mini-dungeon/chest.glb",
	"coin": "res://assets/kenney/mini-dungeon/coin.glb",
	"pot": "res://assets/kenney/mini-dungeon/pot.glb",
	"potion": "res://assets/kenney/mini-dungeon/potion.glb",
	"rocks": "res://assets/kenney/mini-dungeon/rocks.glb",
	"stones": "res://assets/kenney/mini-dungeon/stones.glb",
	"trap": "res://assets/kenney/mini-dungeon/trap.glb",
	"sword": "res://assets/kenney/mini-dungeon/weapon-sword.glb",
	"spear": "res://assets/kenney/mini-dungeon/weapon-spear.glb",
	"shield_rect": "res://assets/kenney/mini-dungeon/shield-rectangle.glb",
	"shield_round": "res://assets/kenney/mini-dungeon/shield-round.glb",
	"altar": "res://assets/kenney/graveyard-kit/altar-stone.glb",
	"candle": "res://assets/kenney/graveyard-kit/candle.glb",
	"candle_multi": "res://assets/kenney/graveyard-kit/candle-multiple.glb",
	"lantern": "res://assets/kenney/graveyard-kit/lantern-candle.glb",
	"obelisk": "res://assets/kenney/graveyard-kit/pillar-obelisk.glb",
	"urn": "res://assets/kenney/graveyard-kit/urn-round.glb",
	"fence": "res://assets/kenney/graveyard-kit/iron-fence.glb",
	"gravestone": "res://assets/kenney/graveyard-kit/gravestone-decorative.glb",
	"statue": "res://assets/kenney/mini-arena/statue.glb",
	"trophy": "res://assets/kenney/mini-arena/trophy.glb",
	"weapon_rack": "res://assets/kenney/mini-arena/weapon-rack.glb",
}

static var _scene_cache: Dictionary = {}


static func get_all_manifest_paths() -> Array[String]:
	var out: Array[String] = []
	for p in CHARACTER_PATHS.values():
		out.append(str(p))
	for p in PROP_PATHS.values():
		out.append(str(p))
	return out


static func load_packed(res_path: String) -> PackedScene:
	if res_path == "":
		return null
	if _scene_cache.has(res_path):
		return _scene_cache[res_path]
	var loaded: Resource = load(res_path)
	if loaded is PackedScene:
		_scene_cache[res_path] = loaded
		return loaded
	return null


static func instantiate_prop(prop_key: String, target_scale: float = 1.0) -> Node3D:
	var path: String = str(PROP_PATHS.get(prop_key, ""))
	var packed: PackedScene = load_packed(path)
	if packed == null:
		return Node3D.new()
	var inst: Node = packed.instantiate()
	if inst is Node3D:
		inst.scale = Vector3.ONE * target_scale
		return inst
	return Node3D.new()


static func instantiate_character(model_key: String, desired_height: float = 1.32) -> Dictionary:
	var path: String = str(CHARACTER_PATHS.get(model_key, CHARACTER_PATHS["human"]))
	var packed: PackedScene = load_packed(path)
	var holder := Node3D.new()
	var anim_player: AnimationPlayer = null
	var meshes: Array[MeshInstance3D] = []

	if packed != null:
		var inst: Node = packed.instantiate()
		if inst is Node3D:
			holder.add_child(inst)
			_collect_meshes_and_anim(inst, meshes)
			anim_player = _find_animation_player(inst)
			var bounds: AABB = _compute_combined_aabb(inst)
			if bounds.size.y > 0.05:
				var factor: float = desired_height / bounds.size.y
				inst.scale = Vector3.ONE * factor
				inst.position = Vector3(
					-(bounds.position.x + bounds.size.x * 0.5) * factor,
					-bounds.position.y * factor,
					-(bounds.position.z + bounds.size.z * 0.5) * factor
				)

	return {
		"root": holder,
		"anim_player": anim_player,
		"meshes": meshes,
		"height": desired_height,
	}


static func _collect_meshes_and_anim(node: Node, out_meshes: Array[MeshInstance3D]) -> void:
	if node is MeshInstance3D:
		out_meshes.append(node)
	for child in node.get_children():
		_collect_meshes_and_anim(child, out_meshes)


static func _find_animation_player(node: Node) -> AnimationPlayer:
	if node is AnimationPlayer:
		return node
	for child in node.get_children():
		var found := _find_animation_player(child)
		if found != null:
			return found
	return null


static func _compute_combined_aabb(root: Node3D) -> AABB:
	var has_box: bool = false
	var combined := AABB()
	var stack: Array[Dictionary] = [{"node": root, "xform": Transform3D.IDENTITY}]
	while not stack.is_empty():
		var item: Dictionary = stack.pop_back()
		var n: Node = item["node"]
		var xf: Transform3D = item["xform"]
		if n is Node3D and n != root:
			xf = xf * (n as Node3D).transform
		if n is MeshInstance3D:
			var mi := n as MeshInstance3D
			if mi.mesh != null:
				var local_aabb: AABB = mi.mesh.get_aabb()
				var transformed: AABB = _transform_aabb(xf, local_aabb)
				if not has_box:
					combined = transformed
					has_box = true
				else:
					combined = combined.merge(transformed)
		for child in n.get_children():
			stack.append({"node": child, "xform": xf})
	return combined


static func _transform_aabb(xf: Transform3D, aabb: AABB) -> AABB:
	var min_p := Vector3(INF, INF, INF)
	var max_p := Vector3(-INF, -INF, -INF)
	for ix in [0.0, 1.0]:
		for iy in [0.0, 1.0]:
			for iz in [0.0, 1.0]:
				var corner := aabb.position + Vector3(aabb.size.x * ix, aabb.size.y * iy, aabb.size.z * iz)
				var wc: Vector3 = xf * corner
				min_p.x = minf(min_p.x, wc.x)
				min_p.y = minf(min_p.y, wc.y)
				min_p.z = minf(min_p.z, wc.z)
				max_p.x = maxf(max_p.x, wc.x)
				max_p.y = maxf(max_p.y, wc.y)
				max_p.z = maxf(max_p.z, wc.z)
	return AABB(min_p, max_p - min_p)
