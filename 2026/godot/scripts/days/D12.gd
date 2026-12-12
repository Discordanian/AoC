class_name D12 extends RefCounted

const INF: int = 1 << 60
const PORT_N: int = 0
const PORT_S: int = 1
const PORT_W: int = 2
const PORT_E: int = 3
const START_ROOM: String = "T"


func _store_room(rooms: Dictionary, name: String, lines: Array[String]) -> void:
	if name.is_empty() or lines.is_empty():
		return
	@warning_ignore("integer_division")
	var half: int = lines.size() / 2
	var rec: Array[String] = []
	var mun: Array[String] = []
	for i: int in range(lines.size()):
		if i < half:
			rec.append(lines[i])
		else:
			mun.append(lines[i])
	rooms[name] = {"rec": rec, "mun": mun}


func _parse_rooms(data: String) -> Dictionary:
	var rooms: Dictionary = {}
	var name: String = ""
	var grid_lines: Array[String] = []
	for line: String in AOCUtil.string_to_lines(data):
		var t: String = line.strip_edges()
		if t.begins_with("Room"):
			_store_room(rooms, name, grid_lines)
			var q1: int = t.find("\"")
			var q2: int = t.find("\"", q1 + 1)
			name = t.substr(q1 + 1, q2 - q1 - 1)
			grid_lines = []
		elif not t.is_empty() and not name.is_empty():
			grid_lines.append(t)
	_store_room(rooms, name, grid_lines)
	return rooms


func _find_doors(mun: Array[String]) -> Array[Vector2i]:
	var m: int = mun.size()
	var doors: Array[Vector2i] = [
		Vector2i(-1, -1), Vector2i(-1, -1), Vector2i(-1, -1), Vector2i(-1, -1)
	]
	for k: int in range(m):
		if mun[0][k] == ".":
			doors[PORT_N] = Vector2i(0, k)
		if mun[m - 1][k] == ".":
			doors[PORT_S] = Vector2i(m - 1, k)
		if mun[k][0] == ".":
			doors[PORT_W] = Vector2i(k, 0)
		if mun[k][m - 1] == ".":
			doors[PORT_E] = Vector2i(k, m - 1)
	return doors


## door-to-door distances
func _mundane_matrix(mun: Array[String]) -> PackedInt64Array:
	var m: int = mun.size()
	var doors: Array[Vector2i] = _find_doors(mun)
	var mat: PackedInt64Array = PackedInt64Array()
	mat.resize(16)
	mat.fill(INF)

	for p: int in range(4):
		var src: Vector2i = doors[p]
		if src.x < 0:
			continue
		var dist: PackedInt32Array = PackedInt32Array()
		dist.resize(m * m)
		dist.fill(-1)
		dist[src.x * m + src.y] = 0
		var queue: Array[int] = [src.x * m + src.y]
		var head: int = 0
		while head < queue.size():
			var cur: int = queue[head]
			head += 1
			@warning_ignore("integer_division")
			var r: int = cur / m
			var c: int = cur % m
			for dvec: Vector2i in AOCUtil.NEIGHBORS:
				var nr: int = r + dvec.y
				var nc: int = c + dvec.x
				if nr < 0 or nr >= m or nc < 0 or nc >= m:
					continue
				if mun[nr][nc] != ".":
					continue
				var nidx: int = nr * m + nc
				if dist[nidx] == -1:
					dist[nidx] = dist[cur] + 1
					queue.append(nidx)
		for q: int in range(4):
			var dst: Vector2i = doors[q]
			if dst.x >= 0 and dist[dst.x * m + dst.y] >= 0:
				mat[p * 4 + q] = dist[dst.x * m + dst.y]
	return mat


## Dijkstra over the (n x n sub-blocks) x (4 ports)
func _composite_dijkstra(
	rec: Array[String],
	prev_d: Dictionary,
	init: PackedInt64Array
) -> PackedInt64Array:
	var n: int = rec.size()
	var v_count: int = n * n * 4
	var dist: PackedInt64Array = init.duplicate()
	var done: PackedByteArray = PackedByteArray()
	done.resize(v_count)

	for _iter: int in range(v_count):
		var u: int = -1
		var best: int = INF
		for k: int in range(v_count):
			if done[k] == 0 and dist[k] < best:
				best = dist[k]
				u = k
		if u == -1:
			break
		done[u] = 1

		var cell: int = u >> 2
		var p: int = u & 3
		@warning_ignore("integer_division")
		var i: int = cell / n
		var j: int = cell % n
		var sub_d: PackedInt64Array = prev_d[rec[i][j]]

		for q: int in range(4):
			var w: int = sub_d[p * 4 + q]
			if w < INF:
				var v: int = cell * 4 + q
				if best + w < dist[v]:
					dist[v] = best + w

		var nv: int = -1
		if p == PORT_E and j + 1 < n:
			nv = (i * n + j + 1) * 4 + PORT_W
		elif p == PORT_W and j > 0:
			nv = (i * n + j - 1) * 4 + PORT_E
		elif p == PORT_S and i + 1 < n:
			nv = ((i + 1) * n + j) * 4 + PORT_N
		elif p == PORT_N and i > 0:
			nv = ((i - 1) * n + j) * 4 + PORT_S
		if nv != -1 and best + 1 < dist[nv]:
			dist[nv] = best + 1

	return dist


func _port_nodes(n: int) -> PackedInt32Array:
	@warning_ignore("integer_division")
	var mid: int = n / 2
	var nodes: PackedInt32Array = PackedInt32Array()
	nodes.resize(4)
	nodes[PORT_N] = (0 * n + mid) * 4 + PORT_N
	nodes[PORT_S] = ((n - 1) * n + mid) * 4 + PORT_S
	nodes[PORT_W] = (mid * n + 0) * 4 + PORT_W
	nodes[PORT_E] = (mid * n + (n - 1)) * 4 + PORT_E
	return nodes


func _empty_init(v_count: int) -> PackedInt64Array:
	var init: PackedInt64Array = PackedInt64Array()
	init.resize(v_count)
	init.fill(INF)
	return init


## Shortest left-column to right-column path after `expansions` expansions.
func _solve(data: String, expansions: int) -> int:
	var rooms: Dictionary = _parse_rooms(data)
	if not rooms.has(START_ROOM):
		return 0

	var d_lvl: Dictionary = {}
	var a_lvl: Dictionary = {}
	var b_lvl: Dictionary = {}
	var c_lvl: Dictionary = {}

	# Level 0: mundane rooms.
	for name_v: Variant in rooms.keys():
		var name: String = str(name_v)
		var mun: Array[String] = rooms[name]["mun"]
		var mat: PackedInt64Array = _mundane_matrix(mun)
		var a: PackedInt64Array = PackedInt64Array()
		a.resize(4)
		var b: PackedInt64Array = PackedInt64Array()
		b.resize(4)
		for p: int in range(4):
			a[p] = mat[PORT_W * 4 + p]
			b[p] = mat[p * 4 + PORT_E]
		d_lvl[name] = mat
		a_lvl[name] = a
		b_lvl[name] = b
		c_lvl[name] = mat[PORT_W * 4 + PORT_E]

	# recursive rooms built from previous level.
	for _level: int in range(expansions + 1):
		var nd: Dictionary = {}
		var na: Dictionary = {}
		var nb: Dictionary = {}
		var nc: Dictionary = {}
		for name_v: Variant in rooms.keys():
			var name: String = str(name_v)
			var rec: Array[String] = rooms[name]["rec"]
			var n: int = rec.size()
			var v_count: int = n * n * 4
			var ports: PackedInt32Array = _port_nodes(n)

			var mat: PackedInt64Array = PackedInt64Array()
			mat.resize(16)
			for p: int in range(4):
				var init: PackedInt64Array = _empty_init(v_count)
				init[ports[p]] = 0
				var dist: PackedInt64Array = _composite_dijkstra(rec, d_lvl, init)
				for q: int in range(4):
					mat[p * 4 + q] = dist[ports[q]]

			var init_a: PackedInt64Array = _empty_init(v_count)
			var init_b: PackedInt64Array = _empty_init(v_count)
			for i: int in range(n):
				var left_a: PackedInt64Array = a_lvl[rec[i][0]]
				var right_b: PackedInt64Array = b_lvl[rec[i][n - 1]]
				for q: int in range(4):
					init_a[(i * n + 0) * 4 + q] = left_a[q]
					init_b[(i * n + (n - 1)) * 4 + q] = right_b[q]

			var dist_a: PackedInt64Array = _composite_dijkstra(rec, d_lvl, init_a)
			var dist_b: PackedInt64Array = _composite_dijkstra(rec, d_lvl, init_b)

			var a: PackedInt64Array = PackedInt64Array()
			a.resize(4)
			var b: PackedInt64Array = PackedInt64Array()
			b.resize(4)
			for p: int in range(4):
				a[p] = dist_a[ports[p]]
				b[p] = dist_b[ports[p]]

			var best_c: int = INF
			for i: int in range(n):
				var right_b: PackedInt64Array = b_lvl[rec[i][n - 1]]
				for q: int in range(4):
					var da: int = dist_a[(i * n + (n - 1)) * 4 + q]
					if da < INF and right_b[q] < INF:
						best_c = mini(best_c, da + right_b[q])

			nd[name] = mat
			na[name] = a
			nb[name] = b
			nc[name] = best_c

		d_lvl = nd
		a_lvl = na
		b_lvl = nb
		c_lvl = nc

	var answer: int = int(c_lvl[START_ROOM])
	return answer if answer < INF else 0


func part1(data: String) -> String:
	return str(_solve(data, 8))


func part2(data: String) -> String:
	return str(data.length())
