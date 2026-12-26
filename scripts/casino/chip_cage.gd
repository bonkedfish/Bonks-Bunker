# ChipCage - D-200 the casino cashier's cage (CasinoTable with two windows): buy chips with bottle caps (1 cap = 1
# chip, the amounts in casino.json cage.buy) or cash every chip back into caps. Host only moves items between the
# player's caps and chips. The cage counter itself is landmark geometry; this node adds the windows, the cashier and
# (D-216) the CasinoCrowd of the room. Depends on: CasinoTable, CasinoKit, CasinoCrowd.
class_name ChipCage
extends CasinoTable

const CAP := "bottle_cap"


func _seat_points() -> Array:
	return [Vector3(-0.8, 0, 0.8), Vector3(0.8, 0, 0.8)]


func _seat_label(_i: int) -> String:
	return "Cashier: buy chips / cash out"


func _build() -> void:
	add_npc(Vector3(-0.8, 0, -0.7), PI, "cashier", "count", {"table_h": 1.05, "table_ahead": 0.4, "gaze": Vector3(-0.8, 1.5, 0.9), "kind": "cashier", "staff": true})
	# D-216 everybody else in the room (casino_people.json "room"), in the landmark's space; one cage = one casino
	var room := CasinoCrowd.new()
	room.name = "RoomCrowd"
	get_parent().add_child.call_deferred(room)


# What the clerk does when you trade.
func _served() -> void:
	var c := crowd.person(0)
	if c:
		c.react("count", 2.4)


@rpc("any_peer", "call_local", "reliable")
func request_trade(kind: String, amount: int) -> void:
	var p := _sender()
	if p == null or not peers.has(int(p.peer_id)):
		return
	var peer := int(p.peer_id)
	if kind == "buy":
		if not CasinoKit.ints(_t_casino.cage.buy).has(amount):
			return
		if int(p.inventory.count(CAP)) < amount:
			toast(peer, "Not enough caps")
			return
		p.inventory.host_remove(CAP, amount)
		CasinoKit.give(p, amount)
		toast(peer, "Bought %d chips" % amount)
	elif kind == "cash":
		var n := CasinoKit.chips(p)
		if n > 0 and CasinoKit.take(p, n):
			p.inventory.host_add(CAP, n)
			toast(peer, "Cashed %d chips into caps" % n)


func _hud_update(h: CasinoHud, _seat: int) -> void:
	var me := CasinoKit.local_player(get_tree())
	var caps := int(me.inventory.count(CAP))
	var chips := CasinoKit.chips(me)
	var buttons := []
	for n: int in _t_casino.cage.buy:
		buttons.append(["buy%d" % n, "Buy %d" % n, caps >= n])
	buttons.append(["cash", "Cash out %d" % chips, chips > 0])
	h.show_panel("Cashier", "Caps: %d   -   1 cap = 1 chip, chips cash back 1 for 1" % caps, chips, -1, buttons)


func _on_button(id: String) -> void:
	_served()
	if id == "cash":
		request_trade.rpc_id(1, "cash", 0)
	elif id.begins_with("buy"):
		request_trade.rpc_id(1, "buy", int(id.substr(3)))
