class_name MapGenerator
extends RefCounted

## Generates a deterministic 10-floor Slay-the-Spire branching DAG leading to the Act Boss.

const TOTAL_FLOORS: int = 10


static func generate(rng: RandomNumberGenerator) -> Array[Array]:
	var floors: Array[Array] = []
	var counts: Array[int] = [3, 3, 4, 3, 4, 3, 4, 3, 3, 1]

	for f_idx in range(TOTAL_FLOORS):
		var floor_num: int = f_idx + 1
		var count: int = counts[f_idx]
		var nodes: Array[Dictionary] = []
		for i in range(count):
			var lane: float = 0.5 if count == 1 else (0.14 + 0.72 * float(i) / float(count - 1))
			var n_type: String = _pick_node_type(floor_num, i, count, rng)
			nodes.append({
				"id": "f%d_n%d" % [floor_num, i],
				"floor": floor_num,
				"col": i,
				"lane": lane,
				"type": n_type,
				"next": [],
				"parents": [],
				"visited": false,
			})
		floors.append(nodes)

	# Wire non-crossing forward edges so every node connects cleanly to Floor 10
	for f_idx in range(TOTAL_FLOORS - 1):
		var cur_nodes: Array = floors[f_idx]
		var nxt_nodes: Array = floors[f_idx + 1]
		var c_len: int = cur_nodes.size()
		var n_len: int = nxt_nodes.size()

		if n_len == 1:
			for c in cur_nodes:
				c["next"].append(str(nxt_nodes[0]["id"]))
				nxt_nodes[0]["parents"].append(str(c["id"]))
			continue

		for i in range(c_len):
			var base_target: int = int(round(float(i) * float(n_len - 1) / float(maxi(1, c_len - 1))))
			base_target = clampi(base_target, 0, n_len - 1)
			var chosen: Array[int] = [base_target]
			if rng.randf() < 0.55:
				var offset: int = -1 if (base_target == n_len - 1 or (base_target > 0 and rng.randf() < 0.5)) else 1
				var second: int = clampi(base_target + offset, 0, n_len - 1)
				if not chosen.has(second):
					chosen.append(second)
			for idx in chosen:
				var tid: String = str(nxt_nodes[idx]["id"])
				if not cur_nodes[i]["next"].has(tid):
					cur_nodes[i]["next"].append(tid)
					nxt_nodes[idx]["parents"].append(str(cur_nodes[i]["id"]))

		# Guarantee every next node has at least one parent without crossing
		for j in range(n_len):
			if nxt_nodes[j]["parents"].is_empty():
				var p_idx: int = clampi(int(round(float(j) * float(c_len - 1) / float(maxi(1, n_len - 1)))), 0, c_len - 1)
				var tid: String = str(nxt_nodes[j]["id"])
				if not cur_nodes[p_idx]["next"].has(tid):
					cur_nodes[p_idx]["next"].append(tid)
					nxt_nodes[j]["parents"].append(str(cur_nodes[p_idx]["id"]))

		# Avoid consecutive Elites or Shops if a node only leads to same special type
		for c in cur_nodes:
			var c_type: String = str(c["type"])
			if c_type == "elite" or c_type == "shop":
				for tid in c["next"]:
					for n in nxt_nodes:
						if str(n["id"]) == str(tid) and str(n["type"]) == c_type:
							n["type"] = "battle"

	return floors


static func _pick_node_type(floor_num: int, idx: int, count: int, rng: RandomNumberGenerator) -> String:
	if floor_num == 1:
		return "battle"
	if floor_num == 10:
		return "boss"
	if floor_num == 5:
		if idx == 1:
			return "chest"
		elif idx == 2:
			return "campfire"
		elif idx == 0:
			return "battle"
		return "event"
	if floor_num == 9:
		if idx == 0:
			return "campfire"
		elif idx == count - 1:
			return "shop"
		return "campfire" if rng.randf() < 0.5 else "event"
	if floor_num == 2:
		if idx == count - 1:
			return "shop"
		return "battle" if rng.randf() < 0.55 else "event"

	var roll: float = rng.randf()
	if floor_num >= 4 and roll < 0.18:
		return "elite"
	if roll < 0.52:
		return "battle"
	if roll < 0.72:
		return "event"
	if roll < 0.86:
		return "shop"
	return "campfire"
