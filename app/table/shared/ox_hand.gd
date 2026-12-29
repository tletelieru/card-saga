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
var _order := PackedInt32Array()
var _nodes: Dictionary[int, OxCard] = {}
var _wide := false
var _dimmed: Array[int] = []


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
	_place(OxMotion.QUICK if moving else 0.0)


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


func card_center(card: int) -> Vector2:
	if not _nodes.has(card):
		return get_global_rect().get_center()
	return _nodes[card].get_global_rect().get_center()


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
		if node.dragging:
			node.z_index = 1
			continue
		node.z_index = 0
		var target := _slot(index)
		if is_raised(card):
			target.y -= OxCard.RAISE
		OxMotion.move(node, target, duration)


func _rows() -> int:
	return 1 if _wide or _order.size() <= ONE_ROW else 2


func _slot(index: int) -> Vector2:
	var rows := _rows()
	var top := ceili(float(_order.size()) / rows)
	var row := index / top
	var in_row := top if row == 0 else _order.size() - top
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
		var slot := _slot(index) + OxCard.NORMAL / 2.0
		if slot.distance_to(center) < (_slot(closest) + OxCard.NORMAL / 2.0).distance_to(center):
			closest = index
	_order.remove_at(_order.find(card))
	_order.insert(closest, card)
	node.dragging = false
	_place(OxMotion.QUICK)
