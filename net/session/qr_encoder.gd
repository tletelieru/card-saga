class_name QrEncoder
extends RefCounted

const LAYOUT: Array[Array] = [
	[16, 10, 1], [28, 16, 1], [44, 26, 1], [32, 18, 2], [43, 24, 2], [27, 16, 4]
]
const FINDER := 7
const FORMAT_MASK := 0x5412
const FORMAT_POLY := 0x537
const FIELD_POLY := 0x11d
const PAD: Array[int] = [0xec, 0x11]
const HEADER_BITS := 12
const MASKS := 8

var size := 0
var _dark := PackedByteArray()
var _fixed := PackedByteArray()


static func encode(text: String) -> QrEncoder:
	var bytes := text.to_utf8_buffer()
	for index in LAYOUT.size():
		var blocks: int = LAYOUT[index][2]
		var capacity: int = LAYOUT[index][0] * blocks
		if bytes.size() * 8 + HEADER_BITS <= capacity * 8:
			var code := QrEncoder.new()
			code._build(index + 1, _with_correction(_pack(bytes, capacity), index))
			return code
	return null


func is_dark(x: int, y: int) -> bool:
	return _dark[y * size + x] == 1


static func _pack(bytes: PackedByteArray, capacity: int) -> PackedByteArray:
	var bits: Array[int] = []
	_push(bits, 4, 4)
	_push(bits, bytes.size(), 8)
	for byte in bytes:
		_push(bits, byte, 8)
	for zero in mini(4, capacity * 8 - bits.size()):
		bits.append(0)
	while bits.size() % 8 != 0:
		bits.append(0)
	var data := PackedByteArray()
	for start in range(0, bits.size(), 8):
		var value := 0
		for offset in 8:
			value = value << 1 | bits[start + offset]
		data.append(value)
	var pad := 0
	while data.size() < capacity:
		data.append(PAD[pad % 2])
		pad += 1
	return data


static func _push(bits: Array[int], value: int, count: int) -> void:
	for shift in range(count - 1, -1, -1):
		bits.append(value >> shift & 1)


static func _with_correction(data: PackedByteArray, index: int) -> PackedByteArray:
	var length: int = LAYOUT[index][0]
	var extra: int = LAYOUT[index][1]
	var blocks: Array[PackedByteArray] = []
	var checks: Array[PackedByteArray] = []
	for block: int in LAYOUT[index][2]:
		blocks.append(data.slice(block * length, (block + 1) * length))
		checks.append(_remainder(blocks[-1], extra))
	var result := PackedByteArray()
	for position in length:
		for block in blocks:
			result.append(block[position])
	for position in extra:
		for check in checks:
			result.append(check[position])
	return result


static func _remainder(data: PackedByteArray, count: int) -> PackedByteArray:
	var generator := PackedByteArray([1])
	var root := 1
	for step in count:
		var next := PackedByteArray()
		next.resize(generator.size() + 1)
		for index in generator.size():
			next[index] ^= generator[index]
			next[index + 1] ^= _multiply(generator[index], root)
		generator = next
		root = _multiply(root, 2)
	var rest := data.duplicate()
	rest.resize(data.size() + count)
	for index in data.size():
		var factor := rest[index]
		for offset in generator.size():
			rest[index + offset] ^= _multiply(generator[offset], factor)
	return rest.slice(data.size())


static func _multiply(a: int, b: int) -> int:
	var product := 0
	while b > 0:
		if b & 1:
			product ^= a
		a <<= 1
		if a & 0x100:
			a ^= FIELD_POLY
		b >>= 1
	return product


func _build(version: int, data: PackedByteArray) -> void:
	size = 17 + version * 4
	_dark.resize(size * size)
	_fixed.resize(size * size)
	for corner: Vector2i in [Vector2i.ZERO, Vector2i(size - FINDER, 0), Vector2i(0, size - FINDER)]:
		_draw_square(corner + Vector2i(3, 3), 4, [1, 1, 0, 1, 0])
	if version > 1:
		_draw_square(Vector2i(size - 7, size - 7), 2, [1, 0, 1])
	for index in range(FINDER + 1, size - FINDER - 1):
		_fix(index, 6, index % 2 == 0)
		_fix(6, index, index % 2 == 0)
	_draw_format(0)
	_place(data)
	var plain := _dark.duplicate()
	var best := plain
	var lowest := -1
	for mask in MASKS:
		_dark = plain.duplicate()
		_apply_mask(mask)
		_draw_format(mask)
		var penalty := _penalty()
		if lowest < 0 or penalty < lowest:
			lowest = penalty
			best = _dark
	_dark = best


func _draw_square(center: Vector2i, radius: int, rings: Array[int]) -> void:
	for y in range(-radius, radius + 1):
		for x in range(-radius, radius + 1):
			var spot := center + Vector2i(x, y)
			if spot.x >= 0 and spot.y >= 0 and spot.x < size and spot.y < size:
				_fix(spot.x, spot.y, rings[maxi(absi(x), absi(y))] == 1)


func _draw_format(mask: int) -> void:
	var rest := mask << 10
	for shift in range(4, -1, -1):
		if rest >> (shift + 10) & 1:
			rest ^= FORMAT_POLY << shift
	var bits := (mask << 10 | rest) ^ FORMAT_MASK
	for index in 15:
		var on := bits >> index & 1 == 1
		if index < 6:
			_fix(8, index, on)
		elif index < 8:
			_fix(8, index + 1, on)
		elif index == 8:
			_fix(7, 8, on)
		else:
			_fix(14 - index, 8, on)
		if index < 8:
			_fix(size - 1 - index, 8, on)
		else:
			_fix(8, size - 15 + index, on)
	_fix(8, size - 8, true)


func _fix(x: int, y: int, on: bool) -> void:
	_dark[y * size + x] = int(on)
	_fixed[y * size + x] = 1


func _place(data: PackedByteArray) -> void:
	var bit := 0
	var column := size - 1
	var up := true
	while column > 0:
		if column == 6:
			column -= 1
		for step in size:
			var y := size - 1 - step if up else step
			for x: int in [column, column - 1]:
				if _fixed[y * size + x] == 1:
					continue
				if bit < data.size() * 8:
					_dark[y * size + x] = data[bit >> 3] >> (7 - (bit & 7)) & 1
				bit += 1
		up = not up
		column -= 2


func _apply_mask(mask: int) -> void:
	for y in size:
		for x in size:
			if _fixed[y * size + x] == 0 and _is_masked(mask, x, y):
				_dark[y * size + x] ^= 1


func _is_masked(mask: int, x: int, y: int) -> bool:
	match mask:
		0:
			return (x + y) % 2 == 0
		1:
			return y % 2 == 0
		2:
			return x % 3 == 0
		3:
			return (x + y) % 3 == 0
		4:
			return (x / 3 + y / 2) % 2 == 0
		5:
			return x * y % 2 + x * y % 3 == 0
		6:
			return (x * y % 2 + x * y % 3) % 2 == 0
	return ((x + y) % 2 + x * y % 3) % 2 == 0


func _penalty() -> int:
	var total := 0
	for line in size:
		total += _run_penalty(line * size, 1) + _run_penalty(line, size)
	for y in size - 1:
		for x in size - 1:
			var at := y * size + x
			var sum := _dark[at] + _dark[at + 1] + _dark[at + size] + _dark[at + size + 1]
			total += 3 if sum % 4 == 0 else 0
	var share := _dark.count(1) * 100 / _dark.size()
	return total + absi(share - 50) / 5 * 10


func _run_penalty(start: int, step: int) -> int:
	var total := 0
	var run := 1
	for index in range(1, size):
		if _dark[start + index * step] == _dark[start + (index - 1) * step]:
			run += 1
			if run == 5:
				total += 3
			elif run > 5:
				total += 1
		else:
			run = 1
	return total
