class_name D07 extends RefCounted

enum RuleKind { OFFSET, BETWEEN }


class Coord extends RefCounted:
	var x: int
	var y: int

	func _init(p_x: int, p_y: int) -> void:
		x = p_x
		y = p_y


class Rule extends RefCounted:
	var kind: RuleKind
	var dst: String
	var src_a: String
	var src_b: String
	var dx: int
	var dy: int

	func _init(
		p_kind: RuleKind,
		p_dst: String,
		p_src_a: String,
		p_src_b: String = "",
		p_dx: int = 0,
		p_dy: int = 0
	) -> void:
		kind = p_kind
		dst = p_dst
		src_a = p_src_a
		src_b = p_src_b
		dx = p_dx
		dy = p_dy


func _parse_pair(text: String) -> Coord:
	var parts: PackedStringArray = text.split(",")
	return Coord.new(parts[0].to_int(), parts[1].to_int())


func _link_rule(by_name: Dictionary, name: String, rule: Rule) -> void:
	if not by_name.has(name):
		var list: Array[Rule] = []
		by_name[name] = list
	var rules_for_name: Array = by_name[name]
	rules_for_name.append(rule)


func _parse_and_propagate(data: String) -> Dictionary:
	var known: Dictionary = {}
	var by_name: Dictionary = {}
	var all_rules: Array[Rule] = []
	var queue: Array[String] = []

	for line: String in AOCUtil.string_to_lines(data):
		var trimmed: String = line.strip_edges()
		if trimmed.is_empty():
			continue
		var tokens: PackedStringArray = trimmed.split(" ", false)
		if tokens.size() == 4 and tokens[2] == "at":
			var name: String = tokens[0]
			if not known.has(name):
				known[name] = _parse_pair(tokens[3])
				queue.append(name)
		elif tokens.size() == 5 and tokens[3] == "from":
			var delta: Coord = _parse_pair(tokens[2])
			var rule: Rule = Rule.new(
				RuleKind.OFFSET, tokens[0], tokens[4], "", delta.x, delta.y
			)
			all_rules.append(rule)
			_link_rule(by_name, rule.dst, rule)
			_link_rule(by_name, rule.src_a, rule)
		elif tokens.size() == 6 and tokens[2] == "between":
			var rule: Rule = Rule.new(
				RuleKind.BETWEEN, tokens[0], tokens[3], tokens[5]
			)
			all_rules.append(rule)
			_link_rule(by_name, rule.dst, rule)
			_link_rule(by_name, rule.src_a, rule)
			_link_rule(by_name, rule.src_b, rule)
		else:
			push_warning("D07 unparsed line: " + trimmed)

	var head: int = 0
	while head < queue.size():
		var cur: String = queue[head]
		head += 1
		if not by_name.has(cur):
			continue
		var rules: Array = by_name[cur]
		for item: Variant in rules:
			var r: Rule = item
			if r.kind == RuleKind.OFFSET:
				if known.has(r.src_a) and not known.has(r.dst):
					var p: Coord = known[r.src_a]
					known[r.dst] = Coord.new(p.x + r.dx, p.y + r.dy)
					queue.append(r.dst)
				elif known.has(r.dst) and not known.has(r.src_a):
					var p: Coord = known[r.dst]
					known[r.src_a] = Coord.new(p.x - r.dx, p.y - r.dy)
					queue.append(r.src_a)
			elif r.kind == RuleKind.BETWEEN:
				var has_d: bool = known.has(r.dst)
				var has_a: bool = known.has(r.src_a)
				var has_b: bool = known.has(r.src_b)
				if has_a and has_b and not has_d:
					var pa: Coord = known[r.src_a]
					var pb: Coord = known[r.src_b]
					@warning_ignore("integer_division")
					known[r.dst] = Coord.new((pa.x + pb.x) / 2, (pa.y + pb.y) / 2)
					queue.append(r.dst)
				elif has_d and has_a and not has_b:
					var pd: Coord = known[r.dst]
					var pa: Coord = known[r.src_a]
					known[r.src_b] = Coord.new(2 * pd.x - pa.x, 2 * pd.y - pa.y)
					queue.append(r.src_b)
				elif has_d and has_b and not has_a:
					var pd: Coord = known[r.dst]
					var pb: Coord = known[r.src_b]
					known[r.src_a] = Coord.new(2 * pd.x - pb.x, 2 * pd.y - pb.y)
					queue.append(r.src_a)

	return {"known": known, "rules": all_rules}


func _add_term(
	coeffs: Dictionary,
	known: Dictionary,
	name: String,
	weight: float,
	rhs: PackedFloat64Array
) -> void:
	if known.has(name):
		var p: Coord = known[name]
		rhs[0] -= weight * float(p.x)
		rhs[1] -= weight * float(p.y)
	else:
		coeffs[name] = float(coeffs.get(name, 0.0)) + weight


func _solve_linear_target(
	known: Dictionary,
	all_rules: Array[Rule],
	target: String
) -> Coord:
	# Convert remaining unresolved rules into linear equations over unknowns.
	var eqs: Array[Dictionary] = []
	var var_to_eqs: Dictionary = {}

	for r: Rule in all_rules:
		var coeffs: Dictionary = {}
		var rhs: PackedFloat64Array = PackedFloat64Array([0.0, 0.0])
		if r.kind == RuleKind.OFFSET:
			rhs[0] = float(r.dx)
			rhs[1] = float(r.dy)
			_add_term(coeffs, known, r.dst, 1.0, rhs)
			_add_term(coeffs, known, r.src_a, -1.0, rhs)
		else:
			_add_term(coeffs, known, r.dst, 2.0, rhs)
			_add_term(coeffs, known, r.src_a, -1.0, rhs)
			_add_term(coeffs, known, r.src_b, -1.0, rhs)

		var nonzero: Dictionary = {}
		for k_var: Variant in coeffs.keys():
			var w: float = float(coeffs[k_var])
			if absf(w) > 1e-12:
				nonzero[str(k_var)] = w
		if nonzero.is_empty():
			continue

		var eq_idx: int = eqs.size()
		eqs.append({"coeffs": nonzero, "rx": rhs[0], "ry": rhs[1]})
		for v_key: Variant in nonzero.keys():
			var v_name: String = str(v_key)
			if not var_to_eqs.has(v_name):
				var idx_list: Array[int] = []
				var_to_eqs[v_name] = idx_list
			var list: Array = var_to_eqs[v_name]
			list.append(eq_idx)

	if not var_to_eqs.has(target):
		return null

	# Extract only the connected component containing `target`.
	var comp_vars: Array[String] = [target]
	var var_index: Dictionary = {target: 0}
	var comp_eq_set: Set = Set.new()
	var comp_eqs: Array[int] = []
	var head: int = 0

	while head < comp_vars.size():
		var v: String = comp_vars[head]
		head += 1
		var inc: Array = var_to_eqs[v]
		for eq_i_var: Variant in inc:
			var eq_i: int = int(eq_i_var)
			if comp_eq_set.contains(eq_i):
				continue
			comp_eq_set.add(eq_i)
			comp_eqs.append(eq_i)
			var eq_coeffs: Dictionary = eqs[eq_i]["coeffs"]
			for nbr_var: Variant in eq_coeffs.keys():
				var nbr: String = str(nbr_var)
				if not var_index.has(nbr):
					var_index[nbr] = comp_vars.size()
					comp_vars.append(nbr)

	var n: int = comp_vars.size()
	var m: int = comp_eqs.size()
	var cols: int = n + 2
	var matrix: Array[PackedFloat64Array] = []
	for eq_i: int in comp_eqs:
		var row: PackedFloat64Array = PackedFloat64Array()
		row.resize(cols)
		var eq_dict: Dictionary = eqs[eq_i]
		var eq_coeffs: Dictionary = eq_dict["coeffs"]
		for v_key: Variant in eq_coeffs.keys():
			var col_i: int = int(var_index[str(v_key)])
			row[col_i] = float(eq_coeffs[v_key])
		row[n] = float(eq_dict["rx"])
		row[n + 1] = float(eq_dict["ry"])
		matrix.append(row)

	# Gauss-Jordan elimination (RREF) with partial pivoting and sparse updates.
	var pivot_row_for_col: PackedInt32Array = PackedInt32Array()
	pivot_row_for_col.resize(n)
	pivot_row_for_col.fill(-1)

	var pr: int = 0
	for col: int in range(n):
		if pr >= m:
			break
		var best_r: int = pr
		var best_val: float = absf(matrix[pr][col])
		for r_idx: int in range(pr + 1, m):
			var v_abs: float = absf(matrix[r_idx][col])
			if v_abs > best_val:
				best_val = v_abs
				best_r = r_idx
		if best_val < 1e-9:
			continue

		if best_r != pr:
			var tmp: PackedFloat64Array = matrix[pr]
			matrix[pr] = matrix[best_r]
			matrix[best_r] = tmp

		var p_row: PackedFloat64Array = matrix[pr]
		var inv_piv: float = 1.0 / p_row[col]
		var nz_cols: PackedInt32Array = PackedInt32Array()
		for c_idx: int in range(col, cols):
			var scaled: float = p_row[c_idx] * inv_piv
			if absf(scaled) > 1e-12:
				p_row[c_idx] = scaled
				nz_cols.append(c_idx)
			else:
				p_row[c_idx] = 0.0
		matrix[pr] = p_row

		for r_idx: int in range(m):
			if r_idx == pr:
				continue
			var r_vec: PackedFloat64Array = matrix[r_idx]
			var factor: float = r_vec[col]
			if absf(factor) < 1e-12:
				continue
			for c_idx: int in nz_cols:
				r_vec[c_idx] -= factor * p_row[c_idx]
			r_vec[col] = 0.0
			matrix[r_idx] = r_vec

		pivot_row_for_col[col] = pr
		pr += 1

	var t_row_idx: int = pivot_row_for_col[0]
	if t_row_idx == -1:
		return null

	var t_row: PackedFloat64Array = matrix[t_row_idx]
	for c_idx: int in range(1, n):
		if absf(t_row[c_idx]) > 1e-6:
			return null

	return Coord.new(roundi(t_row[n]), roundi(t_row[n + 1]))


func _solve_target(data: String, target: String) -> String:
	var parsed: Dictionary = _parse_and_propagate(data)
	var known: Dictionary = parsed["known"]
	var coord: Coord = null
	if known.has(target):
		coord = known[target]
	else:
		var all_rules: Array[Rule] = parsed["rules"]
		coord = _solve_linear_target(known, all_rules, target)
	if coord == null:
		return ""
	return "%d,%d" % [coord.x, coord.y]


func part1(data: String) -> String:
	return _solve_target(data, "SHOVEL")


func part2(data: String) -> String:
	return _solve_target(data, "X")
