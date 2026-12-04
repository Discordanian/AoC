class_name D04 extends RefCounted


func _min_instructions(barcode: String) -> int:
	var bytes: PackedByteArray = barcode.to_ascii_buffer()
	var n: int = bytes.size()
	if n == 0:
		return 0

	var qmark: int = "?".unicode_at(0)
	var known_pos: PackedInt32Array = PackedInt32Array()
	var known_val: PackedByteArray = PackedByteArray()
	for i: int in range(n):
		if bytes[i] != qmark:
			known_pos.append(i)
			known_val.append(bytes[i])

	var k: int = known_pos.size()
	if k <= 1:
		return 1

	# For sparse barcodes 
	if k <= 1000:
		var bad_diff: PackedByteArray = PackedByteArray()
		bad_diff.resize(n)
		for i: int in range(k):
			var pi: int = known_pos[i]
			var vi: int = known_val[i]
			for j: int in range(i + 1, k):
				if known_val[j] != vi:
					bad_diff[known_pos[j] - pi] = 1

		for p: int in range(1, n + 1):
			var ok: bool = true
			var d: int = p
			while d < n:
				if bad_diff[d] == 1:
					ok = false
					break
				d += p
			if ok:
				return p
		return n

	# For denser barcodes
	for p: int in range(1, n + 1):
		var limit: int = mini(p, n - p)
		var ok: bool = true
		for r: int in range(limit):
			var expected: int = 0
			var idx: int = r
			while idx < n:
				var b: int = bytes[idx]
				if b != qmark:
					if expected == 0:
						expected = b
					elif expected != b:
						ok = false
						break
				idx += p
			if not ok:
				break
		if ok:
			return p

	return n


func part1(data: String) -> String:
	var total: int = 0
	for line: String in AOCUtil.string_to_lines(data):
		var trimmed: String = line.strip_edges()
		if trimmed.is_empty():
			continue
		total += _min_instructions(trimmed)
	return str(total)


func part2(data: String) -> String:
	var parts: PackedStringArray = PackedStringArray()
	for line: String in AOCUtil.string_to_lines(data):
		var trimmed: String = line.strip_edges()
		if not trimmed.is_empty():
			parts.append(trimmed)
	return str(_min_instructions("".join(parts)))
