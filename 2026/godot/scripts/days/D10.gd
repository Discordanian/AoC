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

func part2(data: String) -> String:
	return str(data.length())
