class_name D11 extends RefCounted

enum OpKind { ADD, SUB_FROM }
enum CondKind { ALWAYS, LT, GT }

class Inst extends RefCounted:
	var op: OpKind
	var x: int
	var cond: CondKind
	var y: int

	func _init(
		p_op: OpKind,
		p_x: int,
		p_cond: CondKind = CondKind.ALWAYS,
		p_y: int = 0
	) -> void:
		op = p_op
		x = p_x
		cond = p_cond
		y = p_y


func _parse_program(data: String) -> Array[Inst]:
	var prog: Array[Inst] = []
	for line: String in AOCUtil.string_to_lines(data):
		var trimmed: String = line.strip_edges()
		if trimmed.is_empty():
			continue

		var parts: PackedStringArray = trimmed.split(" if ", true, 1)
		var op_tokens: PackedStringArray = parts[0].strip_edges().split(" ", false)
		if op_tokens.size() != 5:
			continue

		var op: OpKind = OpKind.ADD
		var x: int = 0
		if op_tokens[2] == "acc" and op_tokens[3] == "+":
			op = OpKind.ADD
			x = op_tokens[4].to_int()
		elif op_tokens[3] == "-" and op_tokens[4] == "acc":
			op = OpKind.SUB_FROM
			x = op_tokens[2].to_int()
		else:
			continue

		var cond: CondKind = CondKind.ALWAYS
		var y: int = 0
		if parts.size() == 2:
			var c_toks: PackedStringArray = parts[1].strip_edges().split(" ", false)
			if c_toks.size() == 3:
				if c_toks[1] == "<":
					cond = CondKind.LT
					y = c_toks[2].to_int()
				elif c_toks[1] == ">":
					cond = CondKind.GT
					y = c_toks[2].to_int()

		prog.append(Inst.new(op, x, cond, y))
	return prog


func _run(prog: Array[Inst], start_acc: int) -> int:
	var acc: int = start_acc
	for inst: Inst in prog:
		var fire: bool = true
		if inst.cond == CondKind.LT:
			fire = acc < inst.y
		elif inst.cond == CondKind.GT:
			fire = acc > inst.y
		if fire:
			if inst.op == OpKind.ADD:
				acc = acc + inst.x
			else:
				acc = inst.x - acc
	return acc


func part1(data: String) -> String:
	var prog: Array[Inst] = _parse_program(data)
	if prog.is_empty():
		return "0"
	return str(_run(prog, 2026))

class WeightedRange extends RefCounted:
	var span: BigRange
	var mult: int

	func _init(p_span: BigRange, p_mult: int) -> void:
		span = p_span
		mult = p_mult


func _emit_mapped(
	out: Array[WeightedRange],
	lo: int,
	hi: int,
	mult: int,
	inst: Inst
) -> void:
	if lo > hi:
		return
	if inst.op == OpKind.ADD:
		out.append(WeightedRange.new(BigRange.new(lo + inst.x, hi + inst.x), mult))
	else:
		out.append(WeightedRange.new(BigRange.new(inst.x - hi, inst.x - lo), mult))


func _overlay_ranges(raw: Array[WeightedRange]) -> Array[WeightedRange]:
	if raw.is_empty():
		return []

	var deltas: Dictionary = {}
	for wr: WeightedRange in raw:
		var lo: int = wr.span.begin
		var hi_ex: int = wr.span.end + 1
		deltas[lo] = int(deltas.get(lo, 0)) + wr.mult
		deltas[hi_ex] = int(deltas.get(hi_ex, 0)) - wr.mult

	var coords: Array[int] = []
	for k: Variant in deltas.keys():
		coords.append(int(k))
	coords.sort()

	var merged: Array[WeightedRange] = []
	var cur_mult: int = 0
	for i: int in range(coords.size() - 1):
		var x0: int = coords[i]
		var x1: int = coords[i + 1]
		cur_mult += int(deltas[x0])
		if cur_mult <= 0 or x0 > x1 - 1:
			continue
		if not merged.is_empty():
			var prev: WeightedRange = merged[merged.size() - 1]
			if prev.mult == cur_mult and prev.span.end + 1 == x0:
				prev.span.end = x1 - 1
				continue
		merged.append(WeightedRange.new(BigRange.new(x0, x1 - 1), cur_mult))

	return merged


func part2(data: String) -> String:
	var prog: Array[Inst] = _parse_program(data)
	if prog.is_empty():
		return "0"

	var max_abs: int = 2026
	for inst: Inst in prog:
		max_abs = maxi(max_abs, maxi(abs(inst.x), abs(inst.y)))
	var min_bound: int = 1_000_000_000_000
	var max_bound: int = 10_000_000_000_000_000
	var bound: int = maxi(min_bound, (max_abs + 1) * (prog.size() + 2) * 4)
	bound = mini(bound, max_bound)

	var pieces: Array[WeightedRange] = [
		WeightedRange.new(BigRange.new(-bound, bound), 1)
	]

	for inst: Inst in prog:
		var next_raw: Array[WeightedRange] = []
		for wr: WeightedRange in pieces:
			var lo: int = wr.span.begin
			var hi: int = wr.span.end
			var mult: int = wr.mult
			if inst.cond == CondKind.ALWAYS:
				_emit_mapped(next_raw, lo, hi, mult, inst)
			elif inst.cond == CondKind.LT:
				_emit_mapped(next_raw, lo, mini(hi, inst.y - 1), mult, inst)
				var s_lo: int = maxi(lo, inst.y)
				if s_lo <= hi:
					next_raw.append(
						WeightedRange.new(BigRange.new(s_lo, hi), mult)
					)
			else:
				_emit_mapped(next_raw, maxi(lo, inst.y + 1), hi, mult, inst)
				var s_hi: int = mini(hi, inst.y)
				if lo <= s_hi:
					next_raw.append(
						WeightedRange.new(BigRange.new(lo, s_hi), mult)
					)
		pieces = _overlay_ranges(next_raw)

	for wr: WeightedRange in pieces:
		if wr.span.in_range(2026):
			return str(wr.mult)
	return "0"
