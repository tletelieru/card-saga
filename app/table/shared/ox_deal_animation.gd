class_name OxDealAnimation
extends Control

signal landed(seat: int, count: int)

const CARD_SECONDS := 0.26
const STAGGER := 0.08

var _skipped := false


func _init() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and (event as InputEventMouseButton).pressed:
		_skipped = true


func run(
	first: int, packets: PackedInt32Array, players: int, place: Callable, deck: OxDeckPile
) -> void:
	_skipped = OxMotion.reduced
	var counts := PackedInt32Array()
	counts.resize(players)
	for packet in packets:
		for offset in players:
			var seat := (first + offset) % players
			deck.count -= packet
			if not _skipped:
				OxSfx.play(&"draw")
				var targets: Array[Rect2] = []
				for index in packet:
					targets.append(place.call(seat, counts[seat] + index))
				await _fly_packet(deck.top_rect(), targets)
			counts[seat] += packet
			landed.emit(seat, counts[seat])


func _fly_packet(origin: Rect2, targets: Array[Rect2]) -> void:
	for target in targets:
		_fly_one(OxCard.back(), origin, target)
		if not _skipped:
			await OxMotion.pause(self, STAGGER)
	if not _skipped:
		await OxMotion.pause(self, CARD_SECONDS)


func _fly_one(card: OxCard, origin: Rect2, target: Rect2) -> void:
	await OxCardFlight.fly(self, card, origin, target, CARD_SECONDS)
	card.queue_free()
