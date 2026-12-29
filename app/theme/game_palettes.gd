class_name GamePalettes
extends RefCounted

const HUB := &"hub"

const LIGHT: Dictionary[StringName, Color] = {
	&"hub": Color("#1d1e22"),
	&"trebol": Color("#1f7a4d"),
	&"brisca": Color("#9b2335"),
	&"carioca": Color("#1f5f99"),
	&"escoba": Color("#8a6a00"),
	&"tele": Color("#0f7480"),
	&"one": Color("#5b3cc4"),
}

const DARK: Dictionary[StringName, Color] = {
	&"hub": Color("#f1f0ec"),
	&"trebol": Color("#37b678"),
	&"brisca": Color("#e0566b"),
	&"carioca": Color("#4a9be0"),
	&"escoba": Color("#e5b62e"),
	&"tele": Color("#45c4d0"),
	&"one": Color("#9b82f5"),
}


static func accent(game: StringName, dark: bool) -> Color:
	var palette := DARK if dark else LIGHT
	return palette.get(game, palette[HUB])
