class_name OxMeldBoard
extends ScrollContainer

signal chosen(meld: int, at_start: bool)

const SCALES: Array[Array] = [
	[OxCard.SMALL, OxMeldView.STEP],
	[Vector2(28, 40), 14.0],
	[Vector2(23, 33), 12.0],
]
const GAP := 6.0
const REACH := 14.0
const STILL := 10.0
const SPARE := 8.0
const NAME_SHARE := 0.5

var _melds: Array[PackedInt32Array] = []
var _owners: Array[String] = []
var _canvas := Control.new()
var _pressed_at := Vector2.INF
var _boxes: Array[Rect2] = []


func _init() -> void:
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_canvas.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_canvas.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_canvas.mouse_filter = Control.MOUSE_FILTER_PASS
	_canvas.gui_input.connect(_on_input)
	add_child(_canvas)
	resized.connect(_fill)


func show_melds(melds: Array[PackedInt32Array], owners: Array[String]) -> void:
	if melds == _melds and owners == _owners:
		return
	_melds = melds
	_owners = owners
	_fill()


func card_node(card: int) -> OxCard:
	for part in _canvas.get_children():
		if part.is_queued_for_deletion() or not part is OxMeldView:
			continue
		for child in part.get_children():
			var node := child as OxCard
			if node != null and node.card == card:
				return node
	return null


func _fill() -> void:
	for child in _canvas.get_children():
		child.queue_free()
	_boxes.clear()
	_canvas.custom_minimum_size.y = 0.0
	if _melds.is_empty() or size.x <= 0.0:
		return
	var labels: Array[Rect2] = []
	var card_size := OxCard.SMALL
	var step := OxMeldView.STEP
	for option in SCALES:
		card_size = option[0]
		step = option[1]
		labels = _arrange(card_size, step)
		if _bottom() <= size.y:
			break
	_canvas.custom_minimum_size.y = _bottom()
	var top := floorf(maxf(size.y - _bottom(), 0.0) / 2.0)
	for index in _melds.size():
		var part := OxMeldView.create(_melds[index], false, card_size, step)
		_boxes[index].position.y += top
		part.position = _boxes[index].position
		part.size = _boxes[index].size
		_canvas.add_child(part)
		if labels[index].size.x > 0.0:
			var label := OxLabel.literal(_owners[index], &"OxMuted").one_line()
			label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			label.mouse_filter = Control.MOUSE_FILTER_IGNORE
			label.position = labels[index].position + Vector2(0.0, top)
			label.size = labels[index].size
			_canvas.add_child(label)


func _arrange(card_size: Vector2, step: float) -> Array[Rect2]:
	_boxes.clear()
	var labels: Array[Rect2] = []
	var at := Vector2.ZERO
	for index in _melds.size():
		var width := OxMeldView.width_of(_melds[index].size(), card_size, step)
		var label := Rect2()
		var first := index == 0 or _owners[index] != _owners[index - 1]
		var needed := width
		if first:
			label.size = Vector2(_name_width(_owners[index]), card_size.y)
			needed = label.size.x + GAP + _group_width(index, card_size, step)
		if at.x > 0.0 and at.x + needed > size.x and at.x + (needed if first else width) > size.x:
			at = Vector2(0.0, at.y + card_size.y + GAP)
		if first:
			label.position = at
			at.x += label.size.x + GAP
			if at.x + width > size.x:
				at = Vector2(0.0, at.y + card_size.y + GAP)
		labels.append(label)
		_boxes.append(Rect2(at, Vector2(width, card_size.y)))
		at.x += width + GAP
	return labels


func _group_width(from: int, card_size: Vector2, step: float) -> float:
	var total := 0.0
	for index in range(from, _melds.size()):
		if _owners[index] != _owners[from]:
			break
		total += OxMeldView.width_of(_melds[index].size(), card_size, step) + GAP
	return total - GAP


func _name_width(text: String) -> float:
	var font := get_theme_font(&"font", &"Label")
	var text_size := get_theme_font_size(&"font_size", &"Label")
	var full := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, text_size).x
	return minf(ceilf(full) + SPARE, size.x * NAME_SHARE)


func _bottom() -> float:
	return 0.0 if _boxes.is_empty() else _boxes[-1].end.y


func _on_input(event: InputEvent) -> void:
	var button := event as InputEventMouseButton
	if button == null or button.button_index != MOUSE_BUTTON_LEFT:
		return
	if button.pressed:
		_pressed_at = button.global_position
		return
	if button.global_position.distance_to(_pressed_at) > STILL:
		return
	var closest := -1
	var least := REACH
	for index in _boxes.size():
		var box := _boxes[index]
		var away := button.position.distance_to(button.position.clamp(box.position, box.end))
		if away < least:
			closest = index
			least = away
	if closest >= 0:
		chosen.emit(closest, button.position.x < _boxes[closest].get_center().x)
