class_name RoomMember
extends RefCounted

var id: int
var player_name: String
var token: String
var ready := false
var link: PeerLink
var away_ms := 0


func is_online() -> bool:
	return link != null
