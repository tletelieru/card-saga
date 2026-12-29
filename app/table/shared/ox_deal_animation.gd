class_name OxDealAnimation
extends Control

signal landed(seat: int, count: int)

const CARD_SECONDS := 0.16
const STAGGER := 0.05

var _skipped := false


func _init() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and (event as InputEventMouseButton).pressed:
		_skipped = true


func run(first: int, packets: PackedInt32Array, anchors: Array[Vector2], deck: OxDeckPile) -> void:
	_skipped = OxMotion.reduced
	var counts := PackedInt32Array()
	counts.resize(anchors.size())
	for packet in packets:
		for offset in anchors.size():
			var seat := (first + offset) % anchors.size()
			deck.count -= packet
			if not _skipped:
				OxSfx.play(&"draw")
				await _fly_packet(packet, deck.center(), anchors[seat])
			counts[seat] += packet
			landed.emit(seat, counts[seat])


func _fly_packet(packet: int, origin: Vector2, target: Vector2) -> void:
	for index in packet:
		var card := OxCard.back(OxCard.SMALL)
		_fly_one(card, origin, target)
		if not _skipped:
			await OxMotion.pause(self, STAGGER)
	if not _skipped:
		await OxMotion.pause(self, CARD_SECONDS)


func _fly_one(card: OxCard, origin: Vector2, target: Vector2) -> void:
	await OxCardFlight.fly(self, card, origin, target, CARD_SECONDS)
	card.queue_free()
