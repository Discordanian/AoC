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


func _solve_all(data: String) -> Dictionary:
	var known: Dictionary = {}
	var by_name: Dictionary = {}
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
			_link_rule(by_name, rule.dst, rule)
			_link_rule(by_name, rule.src_a, rule)
		elif tokens.size() == 6 and tokens[2] == "between":
			var rule: Rule = Rule.new(
				RuleKind.BETWEEN, tokens[0], tokens[3], tokens[5]
			)
			_link_rule(by_name, rule.dst, rule)
			_link_rule(by_name, rule.src_a, rule)
			_link_rule(by_name, rule.src_b, rule)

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

	return known


func part1(data: String) -> String:
	var known: Dictionary = _solve_all(data)
	if not known.has("SHOVEL"):
		return ""
	var shovel: Coord = known["SHOVEL"]
	return "%d,%d" % [shovel.x, shovel.y]

func _record_line(
	lines: Dictionary,
	a: int,
	b: int,
	c: int,
	count: int
) -> void:
	var key: String = "%d,%d,%d" % [a, b, c]
	if not lines.has(key) or int(lines[key][3]) < count:
		lines[key] = [a, b, c, count]


func _find_giant_x(points: Array[Coord]) -> String:
	var seen: Set = Set.new()
	var unique: Array[Coord] = []
	for p: Coord in points:
		var k: String = "%d,%d" % [p.x, p.y]
		if not seen.contains(k):
			seen.add(k)
			unique.append(p)

	var m: int = unique.size()
	if m < 4:
		return ""

	var lines: Dictionary = {}

	# Fast exact check for 45-degree diagonals (y - x = c1, y + x = c2).
	var diag_pos: Counter = Counter.new()
	var diag_neg: Counter = Counter.new()
	for p: Coord in unique:
		diag_pos.add(p.y - p.x)
		diag_neg.add(p.y + p.x)

	for entry: Array in diag_pos.most_common(3):
		var d_pos: int = int(entry[0])
		var cnt1: int = int(entry[1])
		_record_line(lines, 1, -1, -d_pos, cnt1)
	for entry: Array in diag_neg.most_common(3):
		var d_neg: int = int(entry[0])
		var cnt2: int = int(entry[1])
		_record_line(lines, 1, 1, d_neg, cnt2)

	# General collinear line scan (handles arbitrary non-45-degree X slopes).
	@warning_ignore("integer_division")
	var stride: int = maxi(1, m / 250)
	var i: int = 0
	while i < m:
		var p1: Coord = unique[i]
		var slope_counts: Dictionary = {}
		for j: int in range(m):
			if i == j:
				continue
			var p2: Coord = unique[j]
			var dx: int = p2.x - p1.x
			var dy: int = p2.y - p1.y
			var g: int = AoCMath.gcd(dx, dy)
			@warning_ignore("integer_division")
			var a: int = -dy / g
			@warning_ignore("integer_division")
			var b: int = dx / g
			if a < 0 or (a == 0 and b < 0):
				a = -a
				b = -b
			var skey: String = "%d,%d" % [a, b]
			slope_counts[skey] = int(slope_counts.get(skey, 0)) + 1

		for skey_var: Variant in slope_counts.keys():
			var cnt: int = int(slope_counts[skey_var]) + 1
			if cnt >= 4:
				var sp: PackedStringArray = str(skey_var).split(",")
				var a: int = sp[0].to_int()
				var b: int = sp[1].to_int()
				var c: int = a * p1.x + b * p1.y
				_record_line(lines, a, b, c, cnt)
		i += stride

	var ranked: Array = lines.values()
	ranked.sort_custom(
		func(u: Array, v: Array) -> bool: return int(u[3]) > int(v[3])
	)
	if ranked.size() < 2:
		return ""

	var l1: Array = ranked[0]
	var a1: int = int(l1[0])
	var b1: int = int(l1[1])
	var c1: int = int(l1[2])

	for idx: int in range(1, ranked.size()):
		var l2: Array = ranked[idx]
		var a2: int = int(l2[0])
		var b2: int = int(l2[1])
		var c2: int = int(l2[2])
		var det: int = a1 * b2 - a2 * b1
		if det == 0:
			continue
		var num_x: int = c1 * b2 - c2 * b1
		var num_y: int = a1 * c2 - a2 * c1
		var ix: int = roundi(float(num_x) / float(det))
		var iy: int = roundi(float(num_y) / float(det))
		if num_x % det == 0 and num_y % det == 0:
			@warning_ignore("integer_division")
			ix = num_x / det
			@warning_ignore("integer_division")
			iy = num_y / det
		print(
			"D07 part2: pts=%d L1=(%d,%d,%d) cnt=%d L2=(%d,%d,%d) cnt=%d -> %d,%d"
			% [m, a1, b1, c1, int(l1[3]), a2, b2, c2, int(l2[3]), ix, iy]
		)
		return "%d,%d" % [ix, iy]

	return ""


func part2(data: String) -> String:
	var known: Dictionary = _solve_all(data)
	var points: Array[Coord] = []
	for val: Variant in known.values():
		var p: Coord = val
		points.append(p)
	return _find_giant_x(points)
