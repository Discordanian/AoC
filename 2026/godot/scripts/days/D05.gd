class_name D05 extends RefCounted

enum OpKind { APPEND, MUL, DIV, REPLACE, OCT, BKSP }


class ButtonOp extends RefCounted:
	var kind: OpKind
	var arg_a_int: int = 0
	var arg_a_str: String = ""
	var arg_b_str: String = ""

	func _init(
		p_kind: OpKind,
		p_a_int: int = 0,
		p_a_str: String = "",
		p_b_str: String = ""
	) -> void:
		kind = p_kind
		arg_a_int = p_a_int
		arg_a_str = p_a_str
		arg_b_str = p_b_str


func _parse_buttons(data: String) -> Array[ButtonOp]:
	var buttons: Array[ButtonOp] = []
	var regex: RegEx = RegEx.new()
	regex.compile(r"\[([^\]]+)\]")

	for m: RegExMatch in regex.search_all(data):
		var token: String = m.get_string(1).strip_edges()
		if token == "oct":
			buttons.append(ButtonOp.new(OpKind.OCT))
		elif token == "bksp":
			buttons.append(ButtonOp.new(OpKind.BKSP))
		elif token.begins_with("*"):
			var num: int = token.substr(1).to_int()
			buttons.append(ButtonOp.new(OpKind.MUL, num))
		elif token.begins_with("/"):
			var num: int = token.substr(1).to_int()
			buttons.append(ButtonOp.new(OpKind.DIV, num))
		elif token.contains("->"):
			var parts: PackedStringArray = token.split("->")
			buttons.append(ButtonOp.new(OpKind.REPLACE, 0, parts[0], parts[1]))
		elif token.is_valid_int():
			buttons.append(ButtonOp.new(OpKind.APPEND, token.to_int(), token))

	return buttons


func _to_octal_int(val: int) -> int:
	if val == 0:
		return 0
	var digits: String = ""
	var n: int = val
	while n > 0:
		digits = str(n & 7) + digits
		n = n >> 3
	return digits.to_int()


@warning_ignore("integer_division")
func _apply_button(val: int, btn: ButtonOp) -> int:
	match btn.kind:
		OpKind.APPEND:
			if val == 0:
				return btn.arg_a_int
			var appended: String = str(val) + btn.arg_a_str
			if appended.length() > 18:
				return -1
			return appended.to_int()
		OpKind.MUL:
			return val * btn.arg_a_int
		OpKind.DIV:
			if btn.arg_a_int == 0:
				return val
			return val / btn.arg_a_int
		OpKind.REPLACE:
			var replaced: String = str(val).replace(btn.arg_a_str, btn.arg_b_str)
			if replaced.length() > 18:
				return -1
			return replaced.to_int()
		OpKind.OCT:
			return _to_octal_int(val)
		OpKind.BKSP:
			return val / 10
	return val


func _reachable(
	buttons: Array[ButtonOp],
	max_presses: int,
	max_value: int
) -> Set:
	var reached: Set = Set.new()
	reached.add(0)
	var frontier: Array[int] = [0]
	var steps: int = 0

	while not frontier.is_empty():
		if max_presses >= 0 and steps >= max_presses:
			break
		var next_frontier: Array[int] = []
		for val: int in frontier:
			for btn: ButtonOp in buttons:
				var next_val: int = _apply_button(val, btn)
				if next_val < 0:
					continue
				if max_value >= 0 and next_val > max_value:
					continue
				if not reached.contains(next_val):
					reached.add(next_val)
					next_frontier.append(next_val)
		frontier = next_frontier
		steps += 1

	return reached


func _sum_set(values: Set) -> int:
	var total: int = 0
	for num: Variant in values.get_as_array():
		total += int(num)
	return total


func part1(data: String) -> String:
	var buttons: Array[ButtonOp] = _parse_buttons(data)
	var reached: Set = _reachable(buttons, 3, -1)
	return str(_sum_set(reached))


func part2(data: String) -> String:
	var buttons: Array[ButtonOp] = _parse_buttons(data)
	var reached: Set = _reachable(buttons, -1, 9999)
	return str(_sum_set(reached))
