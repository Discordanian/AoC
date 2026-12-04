class_name D03 extends RefCounted


func _count_squares(data: String, allow_rotated: bool) -> String:
	var cleaned: String = data.replace("\r", "").strip_edges()
	if cleaned.is_empty():
		return "0"

	var grid: Array[Array] = AOCUtil.string_to_2d_char_array(cleaned)
	var dims: Vector2i = AOCUtil.dimensions_of_2d_array(grid)
	var rows: int = dims.x
	var cols: int = dims.y

	var has_tree: PackedByteArray = PackedByteArray()
	has_tree.resize(rows * cols)
	var row_trees: Array[Array] = []
	for r: int in range(rows):
		var cols_in_row: Array[int] = []
		var row_offset: int = r * cols
		for c: int in range(cols):
			if grid[r][c] == "#":
				has_tree[row_offset + c] = 1
				cols_in_row.append(c)
		row_trees.append(cols_in_row)

	var squares: int = 0
	for r0: int in range(rows - 1):
		var r0_trees: Array = row_trees[r0]
		for c0_idx: int in range(r0_trees.size()):
			var c0: int = r0_trees[c0_idx]
			var max_r1: int = r0
			if allow_rotated:
				max_r1 = mini(rows - 2, r0 + c0)

			for r1: int in range(r0, max_r1 + 1):
				var dr: int = r1 - r0
				var max_c1: int = mini(cols - 1, c0 + rows - 1 - r1)
				if max_c1 <= c0:
					continue

				var r1_trees: Array = row_trees[r1]
				var start_idx: int = r1_trees.bsearch(c0 + 1)
				for idx: int in range(start_idx, r1_trees.size()):
					var c1: int = r1_trees[idx]
					if c1 > max_c1:
						break
					var dc: int = c1 - c0
					var p3: int = (r0 + dc) * cols + (c0 - dr)
					var p2: int = (r1 + dc) * cols + (c1 - dr)
					if has_tree[p3] == 1 and has_tree[p2] == 1:
						squares += 1

	return str(squares)


func part1(data: String) -> String:
	return _count_squares(data, false)


func part2(data: String) -> String:
	return _count_squares(data, true)
