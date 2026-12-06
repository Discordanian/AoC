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

func part2(data: String) -> String:
	return str(data.length())
