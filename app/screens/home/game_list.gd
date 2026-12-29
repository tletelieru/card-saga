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


static func tile(game: StringName) -> OxGameTile:
	var key := String(game).to_upper()
	return OxGameTile.create(
		game, "GAME_%s" % key, "GAME_%s_SUMMARY" % key, "GAME_%s_PLAYERS" % key, icon(game)
	)


static func icon(game: StringName) -> StringName:
	return ICONS.get(game, &"crown")
