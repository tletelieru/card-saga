class_name TrackMap
extends RefCounted

const HOME := "hub/theme"
const WON := "hub/won"
const LOST := "hub/lost"
const TRACKS: Dictionary[StringName, Dictionary] = {
	&"trebol":
	{
		&"setup": "trebol/intro",
		&"match": "trebol/positive",
		&"negative": "trebol/negative",
		&"special": "trebol/domino"
	},
	&"brisca":
	{&"setup": "brisca/intro", &"match": "brisca/match", &"special": "brisca/last_cards"},
	&"escoba": {&"setup": "escoba/intro", &"match": "escoba/match", &"special": "escoba/final"},
	&"tele": {&"setup": "tele/intro", &"match": "tele/table", &"special": "tele/tense"},
	&"carioca": {&"setup": "carioca/intro", &"match": "carioca/round", &"special": "carioca/royal"},
	&"one": {&"setup": "one/intro", &"match": "one/match", &"special": "one/final"},
}


static func track(game: StringName, part: StringName) -> String:
	if not TRACKS.has(game):
		return HOME
	return TRACKS[game][part]


static func outcome(won: bool) -> String:
	return WON if won else LOST


static func all() -> Array[String]:
	var tracks: Array[String] = [HOME, WON, LOST]
	for game in TRACKS:
		for part: StringName in TRACKS[game]:
			tracks.append(TRACKS[game][part] as String)
	return tracks


static func path(track_id: String) -> String:
	return "res://assets/audio/music/%s.ogg" % track_id
