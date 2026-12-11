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

func part2(data: String) -> String:
	return str(data.length())
