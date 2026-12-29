class_name GameList
extends RefCounted

const ICONS: Dictionary[StringName, StringName] = {
	&"trebol": &"clubs",
	&"brisca": &"oros",
	&"carioca": &"crown",
	&"escoba": &"broom",
	&"tele": &"tv",
	&"one": &"one",
}


static func icon(game: StringName) -> StringName:
	return ICONS.get(game, &"crown")
