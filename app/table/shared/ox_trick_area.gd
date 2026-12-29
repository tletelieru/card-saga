class_name OxTrickArea
extends Control

enum Place { BOTTOM, RIGHT, TOP, LEFT }

const PLACES: Dictionary[int, Array] = {
	2: [Place.BOTTOM, Place.TOP],
	3: [Place.BOTTOM, Place.RIGHT, Place.LEFT],
	4: [Place.BOTTOM, Place.RIGHT, Place.TOP, Place.LEFT],
}
const GAP := 10.0
const SIDE_GAP := 16.0

var _cards: Dictionary[Place, OxCard] = {}


static func place_of(seat: int, players: int) -> Place:
	return PLACES[players][seat]


func _init() -> void:
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	resized.connect(_layout)


func show_cards(cards: Dictionary[Place, int]) -> void:
	for place: Place in _cards.keys():
		if cards.get(place, -1) != _cards[place].card:
			_cards[place].queue_free()
			_cards.erase(place)
	for place in cards:
		if not _cards.has(place):
			_cards[place] = OxCard.create(cards[place])
			add_child(_cards[place])
	_layout()


func play(place: Place, card: int, from: Vector2) -> void:
	var node := OxCard.create(card)
	_cards[place] = node
	await OxCardFlight.fly(self, node, from, global_position + _center(place))


func collect(to: Vector2) -> void:
	var leaving := _cards.values()
	_cards.clear()
	if leaving.is_empty():
		return
	for node: OxCard in leaving:
		OxMotion.move(node, to - global_position - node.size / 2.0, OxMotion.NORMAL)
		OxMotion.fade_out(node, OxMotion.NORMAL)
	await OxMotion.pause(self, OxMotion.seconds(OxMotion.NORMAL))
	for node: OxCard in leaving:
		node.queue_free()


func mark_best(place: int) -> void:
	for key in _cards:
		_cards[key].best = key == place


func _draw() -> void:
	var slot := Rect2(_center(Place.BOTTOM) - OxCard.NORMAL / 2.0, OxCard.NORMAL).grow(-1.5)
	var color := get_theme_color(&"mute", ThemeBuilder.TYPE)
	var corners: Array[Vector2] = [
		slot.position,
		Vector2(slot.end.x, slot.position.y),
		slot.end,
		Vector2(slot.position.x, slot.end.y)
	]
	for index in 4:
		var next := corners[(index + 1) % 4]
		var toward := (next - corners[index]).normalized() * 6.0
		draw_dashed_line(corners[index] + toward, next - toward, color, 3.0, 6.0)


func _layout() -> void:
	queue_redraw()
	for place in _cards:
		_cards[place].position = (_center(place) - OxCard.NORMAL / 2.0).round()


func _center(place: Place) -> Vector2:
	var middle := size / 2.0
	var down := minf((OxCard.NORMAL.y + GAP) / 2.0, (size.y - OxCard.NORMAL.y) / 2.0)
	match place:
		Place.BOTTOM:
			return middle + Vector2(0.0, down)
		Place.TOP:
			return middle - Vector2(0.0, down)
		Place.LEFT:
			return middle - Vector2(OxCard.NORMAL.x + SIDE_GAP, 0.0)
	return middle + Vector2(OxCard.NORMAL.x + SIDE_GAP, 0.0)
