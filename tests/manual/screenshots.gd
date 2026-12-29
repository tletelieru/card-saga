extends SceneTree

const OUTPUT := "res://build/screens"
const SHOTS: Array[Array] = [
	[&"welcome", Vector2i(390, 844), {}],
	[&"home", Vector2i(390, 844), {}],
	[&"settings", Vector2i(390, 844), {}],
	[&"home", Vector2i(390, 844), {&"theme": 2}],
	[&"settings", Vector2i(360, 640), {&"theme": 2, &"text_size": 2}],
	[&"home", Vector2i(360, 640), {&"text_size": 2, &"pixel_font": false}],
	[&"home", Vector2i(1280, 800), {&"language": "en"}],
]


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	DirAccess.make_dir_recursive_absolute(OUTPUT)
	var settings := root.get_node(^"Settings")
	var router := root.get_node(^"Router")
	var saved: Dictionary = (settings.get(&"_values") as Dictionary).duplicate()
	for index in SHOTS.size():
		var values: Dictionary = settings.get(&"_values")
		values.assign(saved)
		values[&"theme"] = 1
		values[&"language"] = "es"
		values[&"player_name"] = "Nico"
		values.merge(SHOTS[index][2] as Dictionary, true)
		settings.call(&"_apply")
		var host := SubViewport.new()
		host.size = SHOTS[index][1]
		host.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		root.add_child(host)
		var screens: Dictionary = router.get(&"SCREENS")
		var path: String = screens[SHOTS[index][0]]
		host.add_child((load(path) as PackedScene).instantiate())
		for frame in 6:
			await process_frame
		host.get_texture().get_image().save_png("%s/%02d_%s.png" % [OUTPUT, index, SHOTS[index][0]])
		host.queue_free()
	quit()
