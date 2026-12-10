class_name D10 extends RefCounted

const INF: int = 1000000000000


func _split_regions(data: String) -> Array[Array]:
	var regions: Array[Array] = []
	var current: Array[String] = []
	for line: String in AOCUtil.string_to_lines(data):
		var trimmed: String = line.strip_edges().replace("\u2026", "...")
		if trimmed.is_empty():
			if not current.is_empty():
				regions.append(current)
				current = []
		else:
			current.append(trimmed)
	if not current.is_empty():
		regions.append(current)
	return regions


func _bfs_from(
	grid: Array[Array],
	rows: int,
	cols: int,
	start: Vector2i
) -> PackedInt32Array:
	var dist: PackedInt32Array = PackedInt32Array()
	dist.resize(rows * cols)
	dist.fill(-1)

	var start_idx: int = start.x * cols + start.y
	dist[start_idx] = 0
	var queue: Array[int] = [start_idx]
	var head: int = 0

	while head < queue.size():
		var cur: int = queue[head]
		head += 1
		@warning_ignore("integer_division")
		var r: int = cur / cols
		var c: int = cur % cols
		var next_d: int = dist[cur] + 1

		for dvec: Vector2i in AOCUtil.NEIGHBORS:
			var nr: int = r + dvec.y
			var nc: int = c + dvec.x
			if nr < 0 or nr >= rows or nc < 0 or nc >= grid[nr].size():
				continue
			if str(grid[nr][nc]) == "#":
				continue
			var nidx: int = nr * cols + nc
			if dist[nidx] == -1:
				dist[nidx] = next_d
				queue.append(nidx)

	return dist


func _hungarian(cost: Array[PackedInt64Array], n: int, m: int) -> int:
	var u: PackedInt64Array = PackedInt64Array()
	u.resize(n + 1)
	var v: PackedInt64Array = PackedInt64Array()
	v.resize(m + 1)
	var p: PackedInt32Array = PackedInt32Array()
	p.resize(m + 1)
	var way: PackedInt32Array = PackedInt32Array()
	way.resize(m + 1)

	for i: int in range(1, n + 1):
		p[0] = i
		var j0: int = 0
		var minv: PackedInt64Array = PackedInt64Array()
		minv.resize(m + 1)
		minv.fill(INF)
		var used: PackedByteArray = PackedByteArray()
		used.resize(m + 1)

		while true:
			used[j0] = 1
			var i0: int = p[j0]
			var delta: int = INF
			var j1: int = 0
			for j: int in range(1, m + 1):
				if used[j] == 0:
					var cur: int = cost[i0 - 1][j - 1] - u[i0] - v[j]
					if cur < minv[j]:
						minv[j] = cur
						way[j] = j0
					if minv[j] < delta:
						delta = minv[j]
						j1 = j
			for j: int in range(0, m + 1):
				if used[j] == 1:
					u[p[j]] += delta
					v[j] -= delta
				else:
					minv[j] -= delta
			j0 = j1
			if p[j0] == 0:
				break

		while true:
			var j1: int = way[j0]
			p[j0] = p[j1]
			j0 = j1
			if j0 == 0:
				break

	var total: int = 0
	for j: int in range(1, m + 1):
		if p[j] > 0:
			total += cost[p[j] - 1][j - 1]
	return total


func _solve_region(lines: Array) -> int:
	var region_text: String = "\n".join(PackedStringArray(lines))
	var grid: Array[Array] = AOCUtil.string_to_2d_char_array(region_text)
	var dims: Vector2i = AOCUtil.dimensions_of_2d_array(grid)
	var rows: int = dims.x
	var cols: int = dims.y

	var robots: Array[Vector2i] = []
	var shelters: Array[Vector2i] = []
	for r: int in range(rows):
		var row_arr: Array = grid[r]
		if row_arr.size() != cols:
			push_warning(
				"D10 row %d has length %d (expected %d): %s"
				% [r, row_arr.size(), cols, "".join(PackedStringArray(row_arr))]
			)
		for c: int in range(mini(cols, row_arr.size())):
			var ch: String = str(row_arr[c])
			if ch == "@":
				robots.append(Vector2i(r, c))
			elif ch == "S":
				shelters.append(Vector2i(r, c))

	var n: int = robots.size()
	var m: int = shelters.size()
	if n == 0:
		return 0

	var cost: Array[PackedInt64Array] = []
	for i: int in range(n):
		var dist: PackedInt32Array = _bfs_from(grid, rows, cols, robots[i])
		var row: PackedInt64Array = PackedInt64Array()
		row.resize(m)
		for j: int in range(m):
			var s: Vector2i = shelters[j]
			var d: int = dist[s.x * cols + s.y]
			row[j] = d if d >= 0 else INF
		cost.append(row)

	return _hungarian(cost, n, m)


func part1(data: String) -> String:
	var regions: Array[Array] = _split_regions(data)
	if regions.is_empty():
		return "0"
	var product: int = 1
	for region: Array in regions:
		product *= _solve_region(region)
	return str(product)

func _build_pair_pdb(
	ca: int,
	cb: int,
	rev_a: Array,
	rev_b: Array,
	goals_a: Array[int],
	goals_b: Array[int]
) -> PackedInt32Array:
	var pd: PackedInt32Array = PackedInt32Array()
	pd.resize(ca * cb)
	pd.fill(-1)

	var queue: Array[int] = []
	for ga: int in goals_a:
		for gb: int in goals_b:
			var idx: int = ga * cb + gb
			if pd[idx] == -1:
				pd[idx] = 0
				queue.append(idx)

	var head: int = 0
	while head < queue.size():
		var cur: int = queue[head]
		head += 1
		var nd: int = pd[cur] + 1
		@warning_ignore("integer_division")
		var ua: int = cur / cb
		var ub: int = cur % cb

		for d: int in range(4):
			var pa_list: Array = rev_a[d][ua]
			if pa_list.is_empty():
				continue
			var pb_list: Array = rev_b[d][ub]
			if pb_list.is_empty():
				continue
			for pa_v: Variant in pa_list:
				var pa: int = int(pa_v)
				var base: int = pa * cb
				for pb_v: Variant in pb_list:
					var nidx: int = base + int(pb_v)
					if pd[nidx] == -1:
						pd[nidx] = nd
						queue.append(nidx)

	return pd


func _step_shared_dir(
	pos: PackedInt32Array,
	comp_cells: Array,
	global_to_local: Array,
	grid: Array[Array],
	rows: int,
	cols: int,
	dir: int
) -> PackedInt32Array:
	var k: int = pos.size()
	var dvec: Vector2i = AOCUtil.NEIGHBORS[dir]
	var order: Array[int] = []
	var gpos: PackedInt32Array = PackedInt32Array()
	gpos.resize(k)
	for i: int in range(k):
		order.append(i)
		var cells_i: Array = comp_cells[i]
		gpos[i] = int(cells_i[pos[i]])

	# Sort front-to-back in movement direction so trains move together.
	order.sort_custom(func(a: int, b: int) -> bool:
		var ga: int = gpos[a]
		var gb: int = gpos[b]
		@warning_ignore("integer_division")
		var ra: int = ga / cols
		var ca: int = ga % cols
		@warning_ignore("integer_division")
		var rb: int = gb / cols
		var cb: int = gb % cols
		return (ra * dvec.y + ca * dvec.x) > (rb * dvec.y + cb * dvec.x)
	)

	var occupied: Dictionary = {}
	var nxt: PackedInt32Array = PackedInt32Array()
	nxt.resize(k)
	for i: int in order:
		var g: int = gpos[i]
		@warning_ignore("integer_division")
		var r: int = g / cols
		var c: int = g % cols
		var nr: int = r + dvec.y
		var nc: int = c + dvec.x
		var target_g: int = g
		if nr >= 0 and nr < rows and nc >= 0 and nc < grid[nr].size():
			if str(grid[nr][nc]) != "#":
				var cand: int = nr * cols + nc
				if not occupied.has(cand):
					target_g = cand
		occupied[target_g] = true
		var g2l: Dictionary = global_to_local[i]
		nxt[i] = int(g2l[target_g])

	return nxt


func _pack_state(
	pos: PackedInt32Array,
	strides: PackedInt64Array,
	can_pack_int: bool
) -> Variant:
	if can_pack_int:
		var key: int = 0
		for i: int in range(pos.size()):
			key += pos[i] * strides[i]
		return key
	var parts: PackedStringArray = PackedStringArray()
	for i: int in range(pos.size()):
		parts.append(str(pos[i]))
	return ",".join(parts)


func _solve_region_broadcast(lines: Array) -> int:
	var region_text: String = "\n".join(PackedStringArray(lines))
	var grid: Array[Array] = AOCUtil.string_to_2d_char_array(region_text)
	var dims: Vector2i = AOCUtil.dimensions_of_2d_array(grid)
	var rows: int = dims.x
	var cols: int = dims.y

	var robots: Array[Vector2i] = []
	for r: int in range(rows):
		var row_arr: Array = grid[r]
		for c: int in range(mini(cols, row_arr.size())):
			if str(row_arr[c]) == "@":
				robots.append(Vector2i(r, c))

	var k: int = robots.size()
	if k == 0:
		return 0

	var comp_cells: Array = []
	var comp_sizes: PackedInt32Array = PackedInt32Array()
	comp_sizes.resize(k)
	var global_to_local: Array = []
	var next_local: Array = []
	var is_goal: Array = []
	var goal_lists: Array = []
	var min_dist: Array = []
	var rev_adj: Array = []
	var comp_owner_count: Dictionary = {}
	var comp_sig: Array[int] = []
	var start_pos: PackedInt32Array = PackedInt32Array()
	start_pos.resize(k)

	for i: int in range(k):
		var dist_all: PackedInt32Array = _bfs_from(grid, rows, cols, robots[i])
		var cells: Array[int] = []
		var g2l: Dictionary = {}
		var min_cell: int = -1
		for idx: int in range(rows * cols):
			if dist_all[idx] >= 0:
				if min_cell == -1:
					min_cell = idx
				g2l[idx] = cells.size()
				cells.append(idx)

		var c_size: int = cells.size()
		comp_cells.append(cells)
		comp_sizes[i] = c_size
		global_to_local.append(g2l)
		comp_sig.append(min_cell)
		comp_owner_count[min_cell] = int(comp_owner_count.get(min_cell, 0)) + 1
		start_pos[i] = int(g2l[robots[i].x * cols + robots[i].y])

		var nxt: PackedInt32Array = PackedInt32Array()
		nxt.resize(c_size * 4)
		var goals_mask: PackedByteArray = PackedByteArray()
		goals_mask.resize(c_size)
		var goals_i: Array[int] = []
		var rev_i: Array = []
		for d: int in range(4):
			var d_list: Array = []
			for _u: int in range(c_size):
				var empty_u: Array[int] = []
				d_list.append(empty_u)
			rev_i.append(d_list)

		for u: int in range(c_size):
			var g: int = cells[u]
			@warning_ignore("integer_division")
			var r: int = g / cols
			var c: int = g % cols
			if str(grid[r][c]) == "S":
				goals_mask[u] = 1
				goals_i.append(u)
			for d: int in range(4):
				var dvec: Vector2i = AOCUtil.NEIGHBORS[d]
				var nr: int = r + dvec.y
				var nc: int = c + dvec.x
				var nu: int = u
				if nr >= 0 and nr < rows and nc >= 0 and nc < grid[nr].size():
					if str(grid[nr][nc]) != "#":
						nu = int(g2l[nr * cols + nc])
				nxt[u * 4 + d] = nu
				var rlist: Array = rev_i[d][nu]
				rlist.append(u)

		# Multi-source reverse BFS to nearest shelter in component i.
		var md: PackedInt32Array = PackedInt32Array()
		md.resize(c_size)
		md.fill(-1)
		var q: Array[int] = []
		for gu: int in goals_i:
			md[gu] = 0
			q.append(gu)
		var head: int = 0
		while head < q.size():
			var cur_u: int = q[head]
			head += 1
			var nd: int = md[cur_u] + 1
			for d: int in range(4):
				for prev_v: Variant in rev_i[d][cur_u]:
					var pu: int = int(prev_v)
					if md[pu] == -1:
						md[pu] = nd
						q.append(pu)

		next_local.append(nxt)
		is_goal.append(goals_mask)
		goal_lists.append(goals_i)
		min_dist.append(md)
		rev_adj.append(rev_i)

	var isolated: PackedByteArray = PackedByteArray()
	isolated.resize(k)
	var all_isolated: bool = true
	for i: int in range(k):
		if int(comp_owner_count[comp_sig[i]]) == 1:
			isolated[i] = 1
		else:
			all_isolated = false

	# Precompute exact pairwise PDB heuristics for isolated robot pairs.
	var pair_pdbs: Array = []
	for a: int in range(k):
		if isolated[a] == 0:
			continue
		for b: int in range(a + 1, k):
			if isolated[b] == 0:
				continue
			if comp_sizes[a] * comp_sizes[b] <= 10000:
				var pd: PackedInt32Array = _build_pair_pdb(
					comp_sizes[a],
					comp_sizes[b],
					rev_adj[a],
					rev_adj[b],
					goal_lists[a],
					goal_lists[b]
				)
				pair_pdbs.append([a, b, comp_sizes[b], pd])

	# Mixed-radix integer packing when total state product fits in 60 bits.
	var strides: PackedInt64Array = PackedInt64Array()
	strides.resize(k)
	var prod: int = 1
	var can_pack_int: bool = true
	var limit: int = 1 << 60
	for i: int in range(k - 1, -1, -1):
		strides[i] = prod
		@warning_ignore("integer_division")
		if comp_sizes[i] > 0 and prod > limit / comp_sizes[i]:
			can_pack_int = false
		else:
			prod *= comp_sizes[i]

	var calc_h: Callable = func(pos: PackedInt32Array) -> int:
		var h: int = 0
		for i: int in range(k):
			var md_i: PackedInt32Array = min_dist[i]
			var d_i: int = md_i[pos[i]]
			if d_i < 0:
				return -1
			if d_i > h:
				h = d_i
		for entry: Variant in pair_pdbs:
			var e: Array = entry
			var pd: PackedInt32Array = e[3]
			var d_ab: int = pd[pos[int(e[0])] * int(e[2]) + pos[int(e[1])]]
			if d_ab < 0:
				return -1
			if d_ab > h:
				h = d_ab
		return h

	var h0: int = int(calc_h.call(start_pos))
	if h0 < 0:
		return 0
	if h0 == 0:
		return 0

	var start_key: Variant = _pack_state(start_pos, strides, can_pack_int)
	var g_score: Dictionary = {start_key: 0}
	var closed: Dictionary = {}
	var heap: MinHeap = MinHeap.new()
	heap.push(h0 * 10000, [0, start_pos, start_key])

	while not heap.empty():
		var top: Dictionary = heap.pop()
		var payload: Array = top["v"]
		var cur_g: int = int(payload[0])
		var cur_pos: PackedInt32Array = payload[1]
		var cur_key: Variant = payload[2]
		if closed.has(cur_key):
			continue
		closed[cur_key] = true

		var all_safe: bool = true
		for i: int in range(k):
			var gm: PackedByteArray = is_goal[i]
			if gm[cur_pos[i]] == 0:
				all_safe = false
				break
		if all_safe:
			return cur_g

		var next_g: int = cur_g + 1
		for d: int in range(4):
			var nxt_pos: PackedInt32Array
			if all_isolated:
				nxt_pos = PackedInt32Array()
				nxt_pos.resize(k)
				for i: int in range(k):
					var nl: PackedInt32Array = next_local[i]
					nxt_pos[i] = nl[cur_pos[i] * 4 + d]
			else:
				nxt_pos = _step_shared_dir(
					cur_pos, comp_cells, global_to_local, grid, rows, cols, d
				)

			var nxt_key: Variant = _pack_state(nxt_pos, strides, can_pack_int)
			if closed.has(nxt_key):
				continue
			if g_score.has(nxt_key) and int(g_score[nxt_key]) <= next_g:
				continue

			var h_val: int = int(calc_h.call(nxt_pos))
			if h_val < 0:
				continue
			g_score[nxt_key] = next_g
			var f_val: int = next_g + h_val
			heap.push(f_val * 10000 - next_g, [next_g, nxt_pos, nxt_key])

	return 0


func part2(data: String) -> String:
	var regions: Array[Array] = _split_regions(data)
	if regions.is_empty():
		return "0"
	var product: int = 1
	for region: Array in regions:
		product *= _solve_region_broadcast(region)
	return str(product)
