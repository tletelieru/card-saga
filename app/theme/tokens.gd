class_name Tokens
extends RefCounted

const LIGHT: Dictionary[StringName, Color] = {
	&"bg": Color("#f3f2ef"),
	&"surface": Color("#ffffff"),
	&"raised": Color("#e2e1dc"),
	&"ink": Color("#1d1e22"),
	&"mute": Color("#5b5c63"),
	&"line": Color("#c9c8c2"),
	&"gold": Color("#8a6a00"),
	&"bad": Color("#b3202c"),
	&"good": Color("#1f7a4d"),
	&"on_accent": Color("#ffffff"),
	&"scrim": Color("#000000aa"),
}

const DARK: Dictionary[StringName, Color] = {
	&"bg": Color("#151618"),
	&"surface": Color("#1f2124"),
	&"raised": Color("#303338"),
	&"ink": Color("#f1f0ec"),
	&"mute": Color("#b0b2b9"),
	&"line": Color("#43464c"),
	&"gold": Color("#e5b62e"),
	&"bad": Color("#ff7b86"),
	&"good": Color("#4cc98b"),
	&"on_accent": Color("#121315"),
	&"scrim": Color("#000000aa"),
}

const CARD: Dictionary[StringName, Color] = {
	&"edge": Color("#1c2230"),
	&"face": Color("#fbf5e6"),
	&"focus": Color("#1f5f99"),
	&"best": Color("#a87808"),
}
const SPANISH_SUITS: Array[Color] = [
	Color("#a87808"), Color("#c2362f"), Color("#2f5fa8"), Color("#2f7d3a")
]
const FRENCH_SUITS: Array[Color] = [
	Color("#1c2230"), Color("#c2362f"), Color("#c2362f"), Color("#1c2230")
]
const JOKER := Color("#6b3fa0")
const ONE_HUES: Array[Color] = [
	Color("#c2362f"), Color("#f2c230"), Color("#2f7d3a"), Color("#2f5fa8")
]
const ONE_INKS: Array[Color] = [
	Color("#ffffff"), Color("#1c2230"), Color("#ffffff"), Color("#ffffff")
]
const ONE_WILD := Color("#1c2230")

const PIXEL := 3
const GAP := 10
const PAGE_MARGIN := 14
const TOUCH := 44
const PHONE_COLUMN := 480
const WIDE_COLUMN := 760
const WIDE_FROM := 900
const TEXT_SCALES: Array[float] = [1.0, 1.2, 1.4]


static func colors(dark: bool) -> Dictionary[StringName, Color]:
	return DARK if dark else LIGHT
