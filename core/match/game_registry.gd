class_name GameRegistry
extends RefCounted

static var _modules: Dictionary[StringName, GameModule] = {
	&"trebol": TrebolModule.new(),
	&"brisca": BriscaModule.new(),
	&"escoba": EscobaModule.new(),
	&"tele": TeleModule.new(),
	&"carioca": CariocaModule.new(),
	&"one": OneModule.new(),
}


static func ids() -> Array[StringName]:
	return _modules.keys()


static func has(id: StringName) -> bool:
	return _modules.has(id)


static func module(id: StringName) -> GameModule:
	return _modules[id]
