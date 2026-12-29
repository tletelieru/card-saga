class_name TestCodec
extends GdUnitTestSuite

const HELLO: Dictionary = {
	"protocol": ProtocolVersion.CURRENT,
	"app_version": "0.1",
	"name": "Nico",
	"room_code": "4K7P",
	"resume_token": "",
	"user": "",
	"password": "",
	"create": {}
}


func test_a_message_comes_back_the_same() -> void:
	var message := Codec.decode(Codec.encode(Message.HELLO, HELLO))
	assert_str(message["kind"]).is_equal("hello")
	assert_dict(message["fields"] as Dictionary).is_equal(HELLO)


func test_typed_lists_keep_their_type() -> void:
	var legal: Array[Dictionary] = [{"type": &"play", "card": 3}]
	var view := {"legal": legal, "hand": PackedInt32Array([1, 2])}
	var data := Codec.encode(Message.VIEW, {"seq": 1, "view": view, "left_ms": 5, "round": 1})
	var back: Dictionary = Codec.decode(data)["fields"]["view"]
	var typed: Array[Dictionary] = back["legal"]
	assert_bool(typed[0]["type"] == &"play").is_true()
	assert_bool(back == view).is_true()


func test_broken_messages_are_rejected() -> void:
	var good := Codec.encode(Message.HELLO, HELLO)
	var huge := good.duplicate()
	huge.encode_u32(0, 1 << 30)
	var wrong_size := good.duplicate()
	wrong_size.encode_u32(0, 7)
	var flood := PackedByteArray()
	flood.resize(Codec.LIMIT + 1)
	for data: PackedByteArray in [PackedByteArray(), good.slice(0, 20), huge, wrong_size, flood]:
		assert_dict(Codec.decode(data)).is_empty()


func test_random_bytes_never_break_the_decoder() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 4
	for step in 300:
		var data := Codec.encode(Message.HELLO, HELLO)
		for change in rng.randi_range(1, 6):
			data[rng.randi_range(4, data.size() - 1)] = rng.randi_range(0, 255)
		var message := Codec.decode(data)
		if not message.is_empty():
			(
				assert_bool(
					Message.is_valid(message["kind"] as StringName, message["fields"] as Dictionary)
				)
				. is_true()
			)


func test_unknown_or_wrong_fields_are_invalid() -> void:
	var extra := HELLO.duplicate()
	extra["admin"] = true
	var wrong := HELLO.duplicate()
	wrong["protocol"] = "1"
	var missing := HELLO.duplicate()
	missing.erase("name")
	var long := HELLO.duplicate()
	long["name"] = "x".repeat(500)
	for fields: Dictionary in [extra, wrong, missing, long]:
		assert_bool(Message.is_valid(Message.HELLO, fields)).is_false()
	assert_bool(Message.is_valid(&"hack", {})).is_false()


func test_every_full_view_is_small() -> void:
	for game in GameRegistry.ids():
		_check_view_size(GameRegistry.module(game))


func _check_view_size(module: GameModule) -> void:
	var biggest := 0
	var players: int = module.seat_options()[-1]
	var bot := module.create_bot(&"easy")
	for seed_value in 5:
		var rng := Rng.new(seed_value)
		var state := module.create_match(MatchConfig.create(module.id(), players), seed_value)
		while not state.is_over():
			if state.is_round_over():
				state = module.next_round(state)
			var seat := module.acting_seats(state)[0]
			var legal := module.legal_actions(state, seat)
			var action := bot.choose(module.view_for(state, seat), legal, rng.below(Rng.MASK), 0)
			state = module.apply_action(state, action)
			for viewer in players:
				var fields := {
					"seq": 1, "view": module.view_for(state, viewer), "left_ms": 1, "round": 1
				}
				biggest = maxi(biggest, Codec.encode(Message.VIEW, fields).size())
	print("Biggest %s view: %d bytes" % [module.id(), biggest])
	assert_int(biggest).is_less(2048)
