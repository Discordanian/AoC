class_name D06 extends RefCounted


func _add_edge(adj: Dictionary, u: String, v: String) -> void:
	if not adj.has(u):
		adj[u] = Set.new()
	if not adj.has(v):
		adj[v] = Set.new()
	var set_u: Set = adj[u]
	var set_v: Set = adj[v]
	set_u.add(v)
	set_v.add(u)


func _build_graph(data: String) -> Dictionary:
	var adj: Dictionary = {}
	for line: String in AOCUtil.string_to_lines(data):
		var trimmed: String = line.strip_edges()
		if trimmed.is_empty():
			continue
		var parts: PackedStringArray = trimmed.split("-")
		if parts.size() != 2:
			continue
		var src: String = parts[0].strip_edges()
		for dst_raw: String in parts[1].split(","):
			var dst: String = dst_raw.strip_edges()
			if not dst.is_empty():
				_add_edge(adj, src, dst)
	return adj


func part1(data: String) -> String:
	var adj: Dictionary = _build_graph(data)
	if adj.is_empty():
		return ""
	if adj.size() == 1:
		return str(adj.keys()[0])

	var visited: Set = Set.new()
	var queue: Array[String] = []

	for node_key: Variant in adj.keys():
		var node: String = str(node_key)
		var neighbors: Set = adj[node]
		if neighbors.size() < 4:
			visited.add(node)
			queue.append(node)

	var head: int = 0
	var last_node: String = ""
	while head < queue.size():
		var cur: String = queue[head]
		head += 1
		last_node = cur
		var neighbors: Set = adj[cur]
		for nbr_key: Variant in neighbors.get_as_array():
			var nbr: String = str(nbr_key)
			if not visited.contains(nbr):
				visited.add(nbr)
				queue.append(nbr)

	return last_node

func _bfs_distances(adj: Dictionary, start: String) -> Dictionary:
	var dist: Dictionary = {start: 0}
	var queue: Array[String] = [start]
	var head: int = 0
	while head < queue.size():
		var cur: String = queue[head]
		head += 1
		var next_d: int = int(dist[cur]) + 1
		var neighbors: Set = adj[cur]
		for nbr_key: Variant in neighbors.get_as_array():
			var nbr: String = str(nbr_key)
			if not dist.has(nbr):
				dist[nbr] = next_d
				queue.append(nbr)
	return dist


func _coord_of(
	node: String,
	dist0: Dictionary,
	dist1: Dictionary,
	d_adj: int
) -> Vector2i:
	var d0: int = int(dist0[node])
	var d1: int = int(dist1[node])
	var r: int = (d0 + d1 - d_adj) >> 1
	var c: int = (d0 - d1 + d_adj) >> 1
	return Vector2i(r, c)


func _transform(p: Vector2i, idx: int) -> Vector2i:
	match idx:
		0: return Vector2i(p.x, p.y)
		1: return Vector2i(p.x, -p.y)
		2: return Vector2i(-p.x, p.y)
		3: return Vector2i(-p.x, -p.y)
		4: return Vector2i(p.y, p.x)
		5: return Vector2i(p.y, -p.x)
		6: return Vector2i(-p.y, p.x)
		7: return Vector2i(-p.y, -p.x)
	return p


func _solve_position(
	adj: Dictionary,
	anchors: Dictionary,
	target_id: String
) -> String:
	if adj.is_empty() or not adj.has(target_id):
		return ""

	var corners: Array[String] = []
	for node_key: Variant in adj.keys():
		var node: String = str(node_key)
		var neighbors: Set = adj[node]
		if neighbors.size() == 2:
			corners.append(node)
	if corners.size() < 2:
		return ""

	var c0: String = corners[0]
	var dist0: Dictionary = _bfs_distances(adj, c0)

	var c1: String = corners[1]
	var d_adj: int = int(dist0[c1])
	for i: int in range(2, corners.size()):
		var cand: String = corners[i]
		var d: int = int(dist0[cand])
		if d < d_adj:
			d_adj = d
			c1 = cand

	var dist1: Dictionary = _bfs_distances(adj, c1)

	var id1: String = "1"
	var id2: String = "2"
	var id3: String = "3"
	if not adj.has(id1) or not adj.has(id2) or not adj.has(id3):
		return ""

	var p1: Vector2i = _coord_of(id1, dist0, dist1, d_adj)
	var p2: Vector2i = _coord_of(id2, dist0, dist1, d_adj)
	var p3: Vector2i = _coord_of(id3, dist0, dist1, d_adj)
	var pt: Vector2i = _coord_of(target_id, dist0, dist1, d_adj)

	var t1: Vector2i = anchors[id1]
	var t2: Vector2i = anchors[id2]
	var t3: Vector2i = anchors[id3]

	for idx: int in range(8):
		var offset: Vector2i = t1 - _transform(p1, idx)
		var match2: bool = _transform(p2, idx) + offset == t2
		var match3: bool = _transform(p3, idx) + offset == t3
		if match2 and match3:
			var res: Vector2i = _transform(pt, idx) + offset
			return "%d,%d" % [res.x, res.y]

	return ""


func part2(data: String) -> String:
	var adj: Dictionary = _build_graph(data)
	if adj.has("2026"):
		var anchors: Dictionary = {
			"1": Vector2i(47, 30),
			"2": Vector2i(29, 59),
			"3": Vector2i(56, 35),
		}
		return _solve_position(adj, anchors, "2026")

	var ex_anchors: Dictionary = {
		"1": Vector2i(11, 20),
		"2": Vector2i(10, 22),
		"3": Vector2i(12, 20),
	}
	return _solve_position(adj, ex_anchors, "7")
