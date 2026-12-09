class_name D09 extends RefCounted

const DIR_N: int = 0
const DIR_S: int = 1
const DIR_E: int = 2
const DIR_W: int = 3

const DIRS: Array[Vector2i] = [
	AOCUtil.NORTH,
	AOCUtil.SOUTH,
	AOCUtil.EAST,
	AOCUtil.WEST,
]
const OPP_DIR: Array[int] = [DIR_S, DIR_N, DIR_W, DIR_E]

const MASK_N: int = 1 << DIR_N
const MASK_S: int = 1 << DIR_S
const MASK_E: int = 1 << DIR_E
const MASK_W: int = 1 << DIR_W

const TILE_MASK: Dictionary = {
	"|": MASK_N | MASK_S,
	"-": MASK_E | MASK_W,
	"F": MASK_S | MASK_E,
	"7": MASK_S | MASK_W,
	"L": MASK_N | MASK_E,
	"J": MASK_N | MASK_W,
}

const MASK_COST: Dictionary = {
	MASK_N | MASK_S: 2,
	MASK_E | MASK_W: 3,
	MASK_S | MASK_E: 5,
	MASK_S | MASK_W: 7,
	MASK_N | MASK_E: 11,
	MASK_N | MASK_W: 13,
}


class SolverState extends RefCounted:
	var edges: PackedInt32Array
	var other_end: PackedInt32Array
	var path_len: PackedInt32Array
	var closed_loops: int = 0

	func clone() -> SolverState:
		var copy: SolverState = SolverState.new()
		copy.edges = edges.duplicate()
		copy.other_end = other_end.duplicate()
		copy.path_len = path_len.duplicate()
		copy.closed_loops = closed_loops
		return copy


func _count_ones(edges: PackedInt32Array, idx: int) -> int:
	var base: int = idx * 4
	var ones: int = 0
	for dir: int in range(4):
		if edges[base + dir] == 1:
			ones += 1
	return ones


func _adj_direction(eu: int, ev: int, cols: int) -> int:
	@warning_ignore("integer_division")
	var dr: int = (ev / cols) - (eu / cols)
	var dc: int = (ev % cols) - (eu % cols)
	if dr == -1 and dc == 0:
		return DIR_N
	if dr == 1 and dc == 0:
		return DIR_S
	if dr == 0 and dc == 1:
		return DIR_E
	if dr == 0 and dc == -1:
		return DIR_W
	return -1


func _set_edge(
	state: SolverState,
	is_wall: PackedByteArray,
	rows: int,
	cols: int,
	total_traces: int,
	single_loop: bool,
	r: int,
	c: int,
	dir: int,
	val: int,
	queue: Array[int],
	in_queue: PackedByteArray
) -> bool:
	var idx: int = r * cols + c
	var slot: int = idx * 4 + dir
	if state.edges[slot] != -1:
		return state.edges[slot] == val

	var dvec: Vector2i = DIRS[dir]
	var nr: int = r + dvec.y
	var nc: int = c + dvec.x
	var has_nbr: bool = nr >= 0 and nr < rows and nc >= 0 and nc < cols
	var nidx: int = -1
	var nslot: int = -1
	if has_nbr:
		nidx = nr * cols + nc
		nslot = nidx * 4 + OPP_DIR[dir]
		if state.edges[nslot] != -1 and state.edges[nslot] != val:
			return false
		if val == 1 and is_wall[nidx] == 1:
			return false
	elif val == 1:
		return false

	state.edges[slot] = val
	if is_wall[idx] == 0 and in_queue[idx] == 0:
		in_queue[idx] = 1
		queue.append(idx)

	if has_nbr and state.edges[nslot] == -1:
		state.edges[nslot] = val
		if is_wall[nidx] == 0 and in_queue[nidx] == 0:
			in_queue[nidx] = 1
			queue.append(nidx)

	if single_loop and val == 1:
		if _count_ones(state.edges, idx) > 2:
			return false
		if _count_ones(state.edges, nidx) > 2:
			return false
		var eu: int = state.other_end[idx]
		var ev: int = state.other_end[nidx]
		if eu == nidx:
			if state.path_len[idx] < total_traces:
				return false
			state.closed_loops += 1
		else:
			var new_len: int = state.path_len[idx] + state.path_len[nidx]
			state.other_end[eu] = ev
			state.other_end[ev] = eu
			state.path_len[eu] = new_len
			state.path_len[ev] = new_len
			if new_len < total_traces:
				var adj_dir: int = _adj_direction(eu, ev, cols)
				if adj_dir != -1 and state.edges[eu * 4 + adj_dir] == -1:
					@warning_ignore("integer_division")
					var r_eu: int = eu / cols
					var c_eu: int = eu % cols
					if not _set_edge(
						state, is_wall, rows, cols, total_traces, true,
						r_eu, c_eu, adj_dir, 0, queue, in_queue
					):
						return false

	return true


func _drain_queue(
	state: SolverState,
	is_wall: PackedByteArray,
	rows: int,
	cols: int,
	total_traces: int,
	single_loop: bool,
	queue: Array[int],
	in_queue: PackedByteArray
) -> bool:
	var head: int = 0
	while head < queue.size():
		var idx: int = queue[head]
		head += 1
		in_queue[idx] = 0
		if is_wall[idx] == 1:
			continue

		var ones: int = 0
		var zeros: int = 0
		var base: int = idx * 4
		for dir: int in range(4):
			var s: int = state.edges[base + dir]
			if s == 1:
				ones += 1
			elif s == 0:
				zeros += 1

		if ones > 2 or zeros > 2:
			return false
		if ones + zeros == 4:
			continue

		@warning_ignore("integer_division")
		var r: int = idx / cols
		var c: int = idx % cols
		if ones == 2:
			for dir: int in range(4):
				if state.edges[base + dir] == -1:
					if not _set_edge(
						state, is_wall, rows, cols, total_traces, single_loop,
						r, c, dir, 0, queue, in_queue
					):
						return false
		elif zeros == 2:
			for dir: int in range(4):
				if state.edges[base + dir] == -1:
					if not _set_edge(
						state, is_wall, rows, cols, total_traces, single_loop,
						r, c, dir, 1, queue, in_queue
					):
						return false

	return true


func _init_state(
	grid: Array[Array],
	is_wall: PackedByteArray,
	rows: int,
	cols: int,
	total_traces: int,
	single_loop: bool
) -> SolverState:
	var total_cells: int = rows * cols
	var state: SolverState = SolverState.new()
	state.edges = PackedInt32Array()
	state.edges.resize(total_cells * 4)
	state.edges.fill(-1)
	state.other_end = PackedInt32Array()
	state.other_end.resize(total_cells)
	state.path_len = PackedInt32Array()
	state.path_len.resize(total_cells)
	for i: int in range(total_cells):
		state.other_end[i] = i
		state.path_len[i] = 1

	var in_queue: PackedByteArray = PackedByteArray()
	in_queue.resize(total_cells)
	var queue: Array[int] = []

	for r: int in range(rows):
		for c: int in range(cols):
			var ch: String = str(grid[r][c])
			if ch == "#":
				for dir: int in range(4):
					if not _set_edge(
						state, is_wall, rows, cols, total_traces, single_loop,
						r, c, dir, 0, queue, in_queue
					):
						return null
				continue

			for dir: int in range(4):
				var dvec: Vector2i = DIRS[dir]
				var nr: int = r + dvec.y
				var nc: int = c + dvec.x
				if nr < 0 or nr >= rows or nc < 0 or nc >= cols:
					if not _set_edge(
						state, is_wall, rows, cols, total_traces, single_loop,
						r, c, dir, 0, queue, in_queue
					):
						return null

			if TILE_MASK.has(ch):
				var mask: int = int(TILE_MASK[ch])
				for dir: int in range(4):
					var val: int = 1 if (mask & (1 << dir)) != 0 else 0
					if not _set_edge(
						state, is_wall, rows, cols, total_traces, single_loop,
						r, c, dir, val, queue, in_queue
					):
						return null

	if not _drain_queue(
		state, is_wall, rows, cols, total_traces, single_loop, queue, in_queue
	):
		return null
	return state


func _pick_branch_edge(
	state: SolverState,
	is_wall: PackedByteArray,
	rows: int,
	cols: int
) -> Vector3i:
	var best: Vector3i = Vector3i(-1, -1, -1)
	var best_score: int = -1
	for r: int in range(rows):
		for c: int in range(cols):
			var idx: int = r * cols + c
			if is_wall[idx] == 1:
				continue
			var base: int = idx * 4
			var known: int = 0
			var ones: int = 0
			var unk_dir: int = -1
			for dir: int in range(4):
				var s: int = state.edges[base + dir]
				if s != -1:
					known += 1
					if s == 1:
						ones += 1
				elif unk_dir == -1:
					unk_dir = dir
			if unk_dir == -1:
				continue
			var score: int = known * 4 + ones
			if score > best_score:
				best_score = score
				best = Vector3i(r, c, unk_dir)
				if known == 2 and ones == 1:
					return best
	return best


func _search(
	state: SolverState,
	is_wall: PackedByteArray,
	rows: int,
	cols: int,
	total_traces: int
) -> SolverState:
	var pick: Vector3i = _pick_branch_edge(state, is_wall, rows, cols)
	if pick.x == -1:
		return state if state.closed_loops == 1 else null

	var total_cells: int = rows * cols
	for val: int in [1, 0]:
		var next_state: SolverState = state.clone()
		var queue: Array[int] = []
		var in_queue: PackedByteArray = PackedByteArray()
		in_queue.resize(total_cells)
		if _set_edge(
			next_state, is_wall, rows, cols, total_traces, true,
			pick.x, pick.y, pick.z, val, queue, in_queue
		) and _drain_queue(
			next_state, is_wall, rows, cols, total_traces, true, queue, in_queue
		):
			var solved: SolverState = _search(
				next_state, is_wall, rows, cols, total_traces
			)
			if solved != null:
				return solved

	return null


func _score_edges(
	edges: PackedInt32Array,
	grid: Array[Array],
	rows: int,
	cols: int
) -> int:
	var total: int = 0
	for r: int in range(rows):
		for c: int in range(cols):
			if str(grid[r][c]) == "#":
				continue
			var base: int = (r * cols + c) * 4
			var mask: int = 0
			var ones: int = 0
			for dir: int in range(4):
				if edges[base + dir] == 1:
					mask |= (1 << dir)
					ones += 1
			if ones == 2 and MASK_COST.has(mask):
				var factor: int = 1 + r + 1000 * c
				total += int(MASK_COST[mask]) * factor
	return total


func _prepare_grid(data: String) -> Dictionary:
	var cleaned: String = data.replace("\r", "").strip_edges()
	if cleaned.is_empty():
		return {}
	var grid: Array[Array] = AOCUtil.string_to_2d_char_array(cleaned)
	var dims: Vector2i = AOCUtil.dimensions_of_2d_array(grid)
	var rows: int = dims.x
	var cols: int = dims.y
	var is_wall: PackedByteArray = PackedByteArray()
	is_wall.resize(rows * cols)
	var total_traces: int = 0
	for r: int in range(rows):
		for c: int in range(cols):
			if str(grid[r][c]) == "#":
				is_wall[r * cols + c] = 1
			else:
				total_traces += 1
	return {
		"grid": grid,
		"is_wall": is_wall,
		"rows": rows,
		"cols": cols,
		"total_traces": total_traces,
	}


func part1(data: String) -> String:
	var info: Dictionary = _prepare_grid(data)
	if info.is_empty():
		return "0"
	var grid: Array[Array] = info["grid"]
	var is_wall: PackedByteArray = info["is_wall"]
	var rows: int = int(info["rows"])
	var cols: int = int(info["cols"])
	var total_traces: int = int(info["total_traces"])
	var state: SolverState = _init_state(
		grid, is_wall, rows, cols, total_traces, false
	)
	if state == null:
		return "0"
	return str(_score_edges(state.edges, grid, rows, cols))


func part2(data: String) -> String:
	var info: Dictionary = _prepare_grid(data)
	if info.is_empty():
		return "0"
	var grid: Array[Array] = info["grid"]
	var is_wall: PackedByteArray = info["is_wall"]
	var rows: int = int(info["rows"])
	var cols: int = int(info["cols"])
	var total_traces: int = int(info["total_traces"])
	var state: SolverState = _init_state(
		grid, is_wall, rows, cols, total_traces, true
	)
	if state == null:
		return "0"
	var solved: SolverState = _search(state, is_wall, rows, cols, total_traces)
	if solved == null:
		return "0"
	return str(_score_edges(solved.edges, grid, rows, cols))
