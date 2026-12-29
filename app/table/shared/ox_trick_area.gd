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


func play(place: Place, card: int, from: Rect2) -> void:
	var node := OxCard.create(card)
	_cards[place] = node
	var target := (_center(place) - OxCard.NORMAL / 2.0).round()
	await OxCardFlight.fly(self, node, from, Rect2(global_position + target, OxCard.NORMAL))


func collect(to: Rect2) -> void:
	var leaving: Array[OxCard] = []
	leaving.assign(_cards.values())
	_cards.clear()
	if not leaving.is_empty():
		await OxCardFlight.gather(self, leaving, to, false)


func mark_best(place: int) -> void:
	for key in _cards:
		_cards[key].best = key == place


func _draw() -> void:
	OxCard.draw_slot(self, Rect2(_center(Place.BOTTOM) - OxCard.NORMAL / 2.0, OxCard.NORMAL))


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
