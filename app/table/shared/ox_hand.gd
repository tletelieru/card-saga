class_name OxHand
extends Control

signal card_selected(card: int)
signal card_confirmed(card: int)

const ONE_ROW := 7
const ROW_OVERLAP := 12.0
const GAP := 6.0

var selected := -1
var can_play := true
var several := false:
	set(value):
		several = value
		chosen.clear()
		select(-1)
var chosen := PackedInt32Array()
var expected := 0
var _order := PackedInt32Array()
var _nodes: Dictionary[int, OxCard] = {}
var _wide := false
var _dimmed: Array[int] = []
var _arriving := -1


func _init() -> void:
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	resized.connect(_place.bind(0.0))


func reserve(most_cards: int, wide: bool) -> void:
	_wide = wide
	var rows := 1 if wide or most_cards <= ONE_ROW else 2
	custom_minimum_size.y = (
		OxCard.NORMAL.y + OxCard.RAISE + (rows - 1) * (OxCard.NORMAL.y - ROW_OVERLAP)
	)
	_place(0.0)


func cards() -> PackedInt32Array:
	return _order


func set_cards(hand: PackedInt32Array, sorter: Callable, moving: bool = true) -> void:
	var kept := PackedInt32Array()
	for card in _order:
		if hand.has(card):
			kept.append(card)
	var added := Array(hand).filter(func(card: int) -> bool: return not kept.has(card))
	if kept.is_empty():
		added.sort_custom(sorter)
	kept.append_array(PackedInt32Array(added))
	_order = kept
	for card: int in _nodes.keys():
		if not hand.has(card):
			_nodes[card].queue_free()
			_nodes.erase(card)
	for card in _order:
		if not _nodes.has(card):
			_nodes[card] = _create(card)
	if not _order.has(selected):
		selected = -1
	for card in chosen.duplicate():
		if not _order.has(card):
			chosen.remove_at(chosen.find(card))
	for card: int in added:
		_nodes[card].position = _slot(_order.find(card), _order.size())
	_place(OxMotion.QUICK if moving else 0.0)


func receive(card: int, from: Rect2) -> void:
	var node := _create(card)
	_order.append(card)
	_nodes[card] = node
	OxCardFlight.start_at(node, from)
	node.z_index = 1
	_arriving = card
	_place(OxMotion.QUICK)
	await OxMotion.travel(node, _slot(_order.size() - 1, _order.size()))
	_arriving = -1
	node.z_index = 0


func sort(sorter: Callable) -> void:
	var sorted := Array(_order)
	sorted.sort_custom(sorter)
	_order = PackedInt32Array(sorted)
	_place(OxMotion.NORMAL)


func select(card: int) -> void:
	selected = card
	_place(OxMotion.QUICK)


func is_raised(card: int) -> bool:
	return card == selected or chosen.has(card)


func dim(cards_to_dim: Array[int]) -> void:
	_dimmed = cards_to_dim
	for card in _nodes:
		_nodes[card].dimmed = card in _dimmed


func card_rect(card: int) -> Rect2:
	return _nodes[card].get_global_rect() if _nodes.has(card) else middle_rect()


func middle_rect(card_size: Vector2 = OxCard.NORMAL) -> Rect2:
	return Rect2(get_global_rect().get_center() - card_size / 2.0, card_size)


func slot_rect(index: int, total: int) -> Rect2:
	return Rect2(global_position + _slot(index, total), OxCard.NORMAL)


func _create(card: int) -> OxCard:
	var node := OxCard.create(card, OxCard.NORMAL, true)
	node.pressed.connect(_on_pressed.bind(card))
	node.drag_started.connect(_on_drag_started.bind(card))
	node.dropped.connect(_on_dropped.bind(card))
	add_child(node)
	node.position = Vector2((size.x - node.size.x) / 2.0, OxCard.RAISE)
	return node


func _place(duration: float) -> void:
	for index in _order.size():
		var card := _order[index]
		var node := _nodes[card]
		node.selected = is_raised(card)
		move_child(node, index)
		if card == _arriving:
			continue
		if node.dragging:
			node.z_index = 1
			continue
		node.z_index = 0
		var target := _slot(index, _order.size())
		if is_raised(card):
			target.y -= OxCard.RAISE
		OxMotion.move(node, target, duration)


func _rows(total: int) -> int:
	return 1 if _wide or total <= ONE_ROW else 2


func _slot(index: int, count: int) -> Vector2:
	var total := maxi(count, expected)
	var rows := _rows(total)
	var top := ceili(float(total) / rows)
	var row := index / top
	var in_row := top if row == 0 else total - top
	var step := OxCard.NORMAL.x + GAP
	if in_row > 1:
		step = minf(step, (size.x - OxCard.NORMAL.x) / (in_row - 1))
	var width := step * (in_row - 1) + OxCard.NORMAL.x
	var from_bottom := (rows - 1 - row) * (OxCard.NORMAL.y - ROW_OVERLAP)
	return Vector2(
		roundf((size.x - width) / 2.0 + step * (index % top)),
		roundf(size.y - OxCard.NORMAL.y - from_bottom)
	)


func _on_pressed(card: int) -> void:
	if _nodes[card].dragging:
		return
	if several:
		_toggle(card)
		return
	if selected == card:
		card_confirmed.emit(card)
		return
	select(card)
	card_selected.emit(card)


func _toggle(card: int) -> void:
	if chosen.has(card):
		chosen.remove_at(chosen.find(card))
	else:
		chosen.append(card)
	_place(OxMotion.QUICK)
	card_selected.emit(card)


func _on_drag_started(card: int) -> void:
	_nodes[card].z_index = 1


func _on_dropped(card: int) -> void:
	var node := _nodes[card]
	var center := node.position + node.size / 2.0
	if center.y < -node.size.y / 3.0 and not several:
		node.dragging = false
		card_confirmed.emit(card)
		_place(OxMotion.QUICK)
		return
	var closest := 0
	for index in _order.size():
		var best := _slot(closest, _order.size()) + OxCard.NORMAL / 2.0
		var slot := _slot(index, _order.size()) + OxCard.NORMAL / 2.0
		if slot.distance_to(center) < best.distance_to(center):
			closest = index
	_order.remove_at(_order.find(card))
	_order.insert(closest, card)
	node.dragging = false
	_place(OxMotion.QUICK)
