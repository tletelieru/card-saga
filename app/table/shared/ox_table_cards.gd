class_name OxTableCards
extends Control

signal chosen_changed

const GAP := 8.0
const SIZES: Array[Vector2] = [OxCard.NORMAL, Vector2(45, 64), OxCard.SMALL]

var chosen := PackedInt32Array()
var _order := PackedInt32Array()
var _nodes: Dictionary[int, OxCard] = {}
var _fresh := PackedInt32Array()


func _init() -> void:
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	resized.connect(_place.bind(0.0))


func cards() -> PackedInt32Array:
	return _order


func set_cards(next: PackedInt32Array) -> void:
	for card in _order:
		if not next.has(card):
			_nodes[card].queue_free()
			_nodes.erase(card)
	for card in next:
		if not _nodes.has(card):
			_nodes[card] = _create(card)
			add_child(_nodes[card])
			_fresh.append(card)
	_order = next.duplicate()
	var kept := PackedInt32Array()
	for card in chosen:
		if _order.has(card):
			kept.append(card)
	choose(kept)
	_place(OxMotion.QUICK)


func choose(cards_to_choose: PackedInt32Array) -> void:
	chosen = cards_to_choose
	for card in _nodes:
		_nodes[card].selected = chosen.has(card)
	chosen_changed.emit()


func add(card: int, from: Rect2) -> void:
	var node := _create(card)
	_order.append(card)
	_nodes[card] = node
	add_child(node)
	OxCardFlight.start_at(node, from)
	node.z_index = 1
	_place(OxMotion.TRAVEL)
	await OxMotion.pause(self, OxMotion.seconds(OxMotion.TRAVEL))
	if is_instance_valid(node):
		node.z_index = 0


func mark(marked: PackedInt32Array) -> void:
	for card in _nodes:
		_nodes[card].best = marked.has(card)


func collect(taken: PackedInt32Array, to: Rect2, onto_pile: bool) -> void:
	var leaving: Array[OxCard] = []
	var kept := PackedInt32Array()
	for card in _order:
		if taken.has(card):
			leaving.append(_nodes[card])
			_nodes.erase(card)
		else:
			kept.append(card)
	_order = kept
	await OxCardFlight.gather(self, leaving, to, onto_pile)


func _create(card: int) -> OxCard:
	var node := OxCard.create(card, _card_size(_order.size() + 1), true)
	node.draggable = false
	node.pressed.connect(_on_pressed.bind(card))
	return node


func _on_pressed(card: int) -> void:
	var next := chosen.duplicate()
	if next.has(card):
		next.remove_at(next.find(card))
	else:
		next.append(card)
	choose(next)


func _place(duration: float) -> void:
	var card_size := _card_size(_order.size())
	var lines := maxi(floori((size.y + GAP) / (card_size.y + GAP)), 1)
	var columns := maxi(_columns(card_size), ceili(float(_order.size()) / lines))
	var step := card_size.x + GAP
	if columns > 1:
		step = minf(step, (size.x - card_size.x) / (columns - 1))
	var rows := ceili(float(_order.size()) / columns)
	var height := rows * (card_size.y + GAP) - GAP
	for index in _order.size():
		var node := _nodes[_order[index]]
		if node.size != card_size:
			node.scale *= node.size / card_size
			node.custom_minimum_size = card_size
			node.size = card_size
		var row := index / columns
		var in_row := mini(columns, _order.size() - row * columns)
		var width := (in_row - 1) * step + card_size.x
		var target := Vector2(
			(size.x - width) / 2.0 + index % columns * step,
			(size.y - height) / 2.0 + row * (card_size.y + GAP)
		)
		OxMotion.travel(node, target.round(), 0.0 if _fresh.has(_order[index]) else duration)
	_fresh.clear()


func _columns(card_size: Vector2) -> int:
	return maxi(floori((size.x + GAP) / (card_size.x + GAP)), 1)


func _card_size(count: int) -> Vector2:
	for card_size in SIZES:
		var rows := ceili(float(count) / _columns(card_size))
		if rows * (card_size.y + GAP) - GAP <= size.y:
			return card_size
	return SIZES[-1]
