# Archway — builds the Great Platte River Road Archway into a LandmarkKit (D-049): a covered span over I-80
# (steel deck, timber-faced walls with maroon X-trusses outside, a shallow barrel roof) between two brick towers
# on stone bases with green copper pyramid roofs and bronze eagles, plus the low visitor centre. Walkable inside:
# the north tower's ground-floor lobby (east door) and switchback stairs up to the museum deck - four exhibit rooms
# (wagon trail, buffalo + Pony Express with Evan's jerky smoker, the 1950s diner with a broken overlook window onto
# the interstate, the gift shop) - and the south tower's upper room, Evan's camp. Loot containers come from the data
# file; Evan is placed as a ResidentNpc. Origin = middle of the span on the ground, x east, z south.
# Depends on: LandmarkKit, scenes/loot_container.tscn, scenes/resident_npc.tscn.
extends RefCounted

const LOOT := preload("res://scenes/loot_container.tscn")
const NPC := preload("res://scenes/resident_npc.tscn")
const Exhibits := preload("res://tools/landmarks/archway/archway_exhibits.gd")
const Lobby := preload("res://tools/landmarks/archway/archway_lobby.gd")
const Camp := preload("res://tools/landmarks/archway/archway_camp.gd")


static func build(k: LandmarkKit, d: Dictionary, rng: RandomNumberGenerator) -> void:
	k.floors = [0.05, float(d.span.deck_y)]   # D-218
	k.cell_m = 90.0
	var sp: Dictionary = d.span
	var tw: Dictionary = d.towers
	WornTrim.indoor(k, d.get("indoor", []))
	_span(k, sp)
	_tower(k, tw, float(tw.north_z), 1.0, true, float(sp.deck_y))
	_tower(k, tw, float(tw.south_z), -1.0, false, float(sp.deck_y))
	_visitor_centre(k, d.visitor_centre)
	Exhibits.build(k, sp, rng)   # D-218 rooms in tools/landmarks/archway/
	Lobby.build(k, float(tw.north_z), float(sp.deck_y))
	Camp.build(k, float(tw.south_z), float(sp.deck_y), rng)
	for s: Dictionary in d.signs:
		_sign(k, str(s.text), float(tw.north_z if s.tower == "north" else tw.south_z), tw)
	_lights(k, d)
	for l: Dictionary in d.loot:
		var p: Array = l.pos
		var sz: Array = l.size
		k.place(LOOT, Transform3D(Basis(), Vector3(p[0], p[1], p[2])), {"container_id": "archway_" + str(l.id),
			"display_name": str(l.name), "loot_table": str(l.table), "size": Vector3(sz[0], sz[1], sz[2]),
			"color": Color(0.42, 0.33, 0.25)}, "Loot_" + str(l.id))
	preload("res://tools/landmarks/landmark_parts.gd").fills(k, d, float(sp.deck_y))   # D-218
	var e: Dictionary = d.evan
	var ep: Array = e.pos
	k.place(NPC, Transform3D(Basis(), Vector3(ep[0], ep[1], ep[2])), {"npc_id": str(e.npc_id)}, "Evan")


# --- span --------------------------------------------------------------------------------------

static func _span(k: LandmarkKit, sp: Dictionary) -> void:
	var hw := float(sp.half_width_m)
	var hl := float(sp.half_length_m)
	var y := float(sp.deck_y)
	var top := y + float(sp.room_h_m)
	# Deck: steel girder box + plank floor.
	k.block(Vector3(-hw, y - float(sp.deck_depth_m), -hl), Vector3(hw, y - 0.1, hl), "steel")
	k.block(Vector3(-hw + 0.4, y - 0.1, -hl), Vector3(hw - 0.4, y, hl), "floor")
	# Side walls (timber facade), the east one broken open over the diner as the interstate overlook.
	var ov: Array = sp.overlook_z
	k.block(Vector3(-hw, y, -hl), Vector3(-hw + 0.4, top, hl), "facade")
	k.block(Vector3(hw - 0.4, y, -hl), Vector3(hw, top, float(ov[0])), "facade")
	k.block(Vector3(hw - 0.4, y, float(ov[1])), Vector3(hw, top, hl), "facade")
	k.block(Vector3(hw - 0.4, y, float(ov[0])), Vector3(hw, y + 1.2, float(ov[1])), "facade")
	k.block(Vector3(hw - 0.4, top - 1.2, float(ov[0])), Vector3(hw, top, float(ov[1])), "facade")
	k.block(Vector3(hw - 0.3, y + 1.2, float(ov[0])), Vector3(hw - 0.25, top - 1.2, float(ov[0]) + 3.5), "glass")
	# Outside: maroon X-trusses, verticals and chords on both faces.
	var panel := float(sp.truss_panel_m)
	var n := roundi(2.0 * hl / panel)
	for side: float in [-1.0, 1.0]:
		var x := side * (hw + 0.15)
		for i in n + 1:
			var z := -hl + i * panel
			k.box(Vector3(x, (y - 1.4 + top) * 0.5, z), Vector3(0.35, top - y + 1.4, 0.35), "truss", 0.0, false)
			if i < n:
				_beam(k, Vector3(x, y - 1.3, z), Vector3(x, top, z + panel), 0.3, "truss")
				_beam(k, Vector3(x, top, z), Vector3(x, y - 1.3, z + panel), 0.3, "truss")
		k.box(Vector3(x, top, 0), Vector3(0.4, 0.4, 2.0 * hl), "truss", 0.0, false)
		k.box(Vector3(x, y - 1.3, 0), Vector3(0.4, 0.4, 2.0 * hl), "truss", 0.0, false)
	# Ceiling (collision) + shallow barrel roof.
	k.block(Vector3(-hw, top, -hl), Vector3(hw, top + 0.15, hl), "ceiling_boards")
	var rise := float(sp.roof_rise_m)
	var r := hw + 0.5
	var segs := 10
	for i in segs:
		var a0 := PI * i / segs
		var a1 := PI * (i + 1) / segs
		var p0 := Vector3(-cos(a0) * r, top + 0.15 + sin(a0) * rise, 0)
		var p1 := Vector3(-cos(a1) * r, top + 0.15 + sin(a1) * rise, 0)
		k.quad(p0 + Vector3(0, 0, -hl - 0.5), p0 + Vector3(0, 0, hl + 0.5), p1 + Vector3(0, 0, hl + 0.5),
			p1 + Vector3(0, 0, -hl - 0.5), "roof_metal")
	# Partition walls between the exhibit rooms, a 3 m doorway in each.
	var parts: Array = sp.partitions_z
	var doors: Array = sp.doors_x
	for i in parts.size():
		var z := float(parts[i])
		var dx := float(doors[i])
		for q: Array in [[-hw + 0.4, dx - 1.5, y], [dx + 1.5, hw - 0.4, y], [dx - 1.5, dx + 1.5, y + 3.0]]:
			k.block(Vector3(q[0], q[2], z - 0.15), Vector3(q[1], top, z), "wall_%d" % i)   # D-218 each room has its own walls
			k.block(Vector3(q[0], q[2], z), Vector3(q[1], top, z + 0.15), "wall_%d" % (i + 1))
		WornTrim.door_frame(k, Transform3D(Basis(), Vector3(dx, y, z)), 3.0, 3.0, 0.3, "timber", 0.2)


# Square beam from a to b (no collision).
static func _beam(k: LandmarkKit, a: Vector3, b: Vector3, t: float, mat: String) -> void:
	var x := (b - a).normalized()
	var ref := Vector3.UP if absf(x.dot(Vector3.UP)) < 0.9 else Vector3.RIGHT
	var z := x.cross(ref).normalized()
	var y := z.cross(x)
	k.box_xf(Transform3D(Basis(x, y, z), (a + b) * 0.5), Vector3(a.distance_to(b), t, t), mat, false)


# --- towers ------------------------------------------------------------------------------------

# One brick tower at z = tz. `toward` = +1 if the span is on the tower's +z side. The north tower has the lobby
# door (east face) and the stairs; the south one is closed below the deck.
static func _tower(k: LandmarkKit, tw: Dictionary, tz: float, toward: float, stairs: bool, deck_y: float) -> void:
	var hw := float(tw.half_width_m)
	var hd := float(tw.depth_m) * 0.5
	var y0 := float(tw.base_y)
	var y1 := float(tw.top_y)
	var t := 0.5
	var z_lo := tz - hd
	var z_hi := tz + hd
	var span_z := z_hi if toward > 0.0 else z_lo   # face toward the span
	var far_z := z_lo if toward > 0.0 else z_hi
	var room_top := deck_y + 6.2
	# West wall, east wall (with the lobby door), far wall.
	k.block(Vector3(-hw, y0, z_lo), Vector3(-hw + t, y1, z_hi), "brick")
	if stairs:
		k.block(Vector3(hw - t, y0, z_lo), Vector3(hw, y1, tz - 1.5), "brick")
		k.block(Vector3(hw - t, y0, tz + 1.5), Vector3(hw, y1, z_hi), "brick")
		k.block(Vector3(hw - t, 3.0, tz - 1.5), Vector3(hw, y1, tz + 1.5), "brick")
	else:
		k.block(Vector3(hw - t, y0, z_lo), Vector3(hw, y1, z_hi), "brick")
	var fz0 := minf(far_z, far_z + toward * t)
	k.block(Vector3(-hw + t, y0, fz0), Vector3(hw - t, y1, fz0 + t), "brick")
	# Span-side wall with the opening into the deck.
	var sz0 := minf(span_z, span_z - toward * t)
	k.block(Vector3(-hw + t, y0, sz0), Vector3(hw - t, deck_y, sz0 + t), "brick")
	k.block(Vector3(-hw + t, room_top, sz0), Vector3(hw - t, y1, sz0 + t), "brick")
	k.block(Vector3(-hw + t, deck_y, sz0), Vector3(-6.0, room_top, sz0 + t), "brick")
	k.block(Vector3(6.0, deck_y, sz0), Vector3(hw - t, room_top, sz0 + t), "brick")
	# Stone base skin, cornice, cap and copper pyramid roof with a bronze eagle.
	var s0 := float(tw.stone_to_y)
	k.block(Vector3(-hw - 0.12, y0, z_lo - 0.12), Vector3(-hw, s0, z_hi + 0.12), "stone", false)
	k.block(Vector3(-hw, y0, z_lo - 0.12), Vector3(hw, s0, z_lo), "stone", false)
	k.block(Vector3(-hw, y0, z_hi), Vector3(hw, s0, z_hi + 0.12), "stone", false)
	if stairs:
		k.block(Vector3(hw, y0, z_lo - 0.12), Vector3(hw + 0.12, s0, tz - 1.5), "stone", false)
		k.block(Vector3(hw, y0, tz + 1.5), Vector3(hw + 0.12, s0, z_hi + 0.12), "stone", false)
		k.block(Vector3(hw - t - 0.05, 0.0, tz - 1.6), Vector3(hw + 0.15, 3.0, tz - 1.45), "wood", false)
		k.block(Vector3(hw - t - 0.05, 0.0, tz + 1.45), Vector3(hw + 0.15, 3.0, tz + 1.6), "wood", false)
	else:
		k.block(Vector3(hw, y0, z_lo - 0.12), Vector3(hw + 0.12, s0, z_hi + 0.12), "stone", false)
	k.block(Vector3(-hw - 0.35, y1 - 0.6, z_lo - 0.35), Vector3(hw + 0.35, y1, z_hi + 0.35), "stone")
	k.block(Vector3(-hw + t, room_top, z_lo + t), Vector3(hw - t, room_top + 0.2, z_hi - t), "plaster")
	for y: float in [deck_y - 0.2, 15.2]:   # D-218 string courses, tall windows between brick piers
		# D-221 four bands round the outside: one slab through the tower hung over the stairs as a floor you walk through
		k.block(Vector3(-hw - 0.10, y, z_lo - 0.10), Vector3(hw + 0.10, y + 0.32, z_lo), "stone", false)
		k.block(Vector3(-hw - 0.10, y, z_hi), Vector3(hw + 0.10, y + 0.32, z_hi + 0.10), "stone", false)
		k.block(Vector3(-hw - 0.10, y, z_lo), Vector3(-hw, y + 0.32, z_hi), "stone", false)
		k.block(Vector3(hw, y, z_lo), Vector3(hw + 0.10, y + 0.32, z_hi), "stone", false)
	for s: float in [-1.0, 1.0]:
		for i in 3:
			var wx := Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(s * (hw + 0.02), 10.4, tz - 3.4 + i * 3.4))
			WornTrim.bx(k, wx * Transform3D(Basis(), Vector3(0, 1.9, 0)), Vector3(1.3, 3.8, 0.05), "pane_dark")
			WornTrim.window(k, wx, 1.4, 3.8, 0.10, "timber", 2, 4, "pane_dark", [0, 1, 2, 3, 4, 5, 6, 7])
		for i in 2:
			var z := z_lo + 0.45 if i == 0 else z_hi - 0.45
			k.block(Vector3(s * (hw + 0.06) - 0.06, s0, z - 0.5), Vector3(s * (hw + 0.06) + 0.06, y1 - 0.6, z + 0.5), "brick", false)
	k.hip_roof(Vector2(-hw - 0.4, z_lo - 0.4), Vector2(hw + 0.4, z_hi + 0.4), y1, float(tw.roof_rise_m), "copper",
		2.0 * hw - 2.0 * hd)
	_eagle(k, Vector3(0, y1 + float(tw.roof_rise_m), tz))
	# Floors.
	var ix0 := -hw + t
	var ix1 := hw - t
	var iz0 := z_lo + t
	var iz1 := z_hi - t
	if not stairs:
		k.block(Vector3(ix0, deck_y - 0.4, iz0), Vector3(ix1, deck_y, iz1), "floor")
		return
	k.block(Vector3(ix0, -0.3, iz0), Vector3(ix1, 0.05, iz1), "slate")
	k.block(Vector3(hw - t, -0.3, tz - 1.5), Vector3(hw, 0.05, tz + 1.5), "concrete")  # threshold
	k.ramp(Vector3(hw + 3.0, -1.0, tz), Vector3(hw, 0.05, tz), 3.0, 0.4, "concrete")  # step-free door ramp
	# Switchback stairs on the west side: flight 1 runs toward the span, a landing, flight 2 runs back up.
	var dz := toward
	var start := tz - dz * 4.0       # flight 1 foot
	var turn := tz + dz * 3.5        # landing edge
	var mid_y := deck_y * 0.5
	WornTrim.stairs(k, Vector3(-9.0, 0.0, start), Vector3(-9.0, mid_y, turn), 2.0, "timber", "facade", "timber")
	var lz0 := minf(turn, iz1 if dz > 0.0 else iz0)
	var lz1 := maxf(turn, iz1 if dz > 0.0 else iz0)
	k.block(Vector3(ix0, mid_y - 0.3, lz0), Vector3(-6.0, mid_y, lz1), "concrete")
	WornTrim.stairs(k, Vector3(-7.0, mid_y, turn), Vector3(-7.0, deck_y, start), 2.0, "timber", "facade", "timber")
	# Upper floor around the stairwell (open over x -10..-6 between the flights' ends).
	k.block(Vector3(-6.0, deck_y - 0.4, iz0), Vector3(ix1, deck_y, iz1), "floor")
	var fz := minf(start, iz0 if dz > 0.0 else iz1)
	var fz1 := maxf(start, iz0 if dz > 0.0 else iz1)
	k.block(Vector3(ix0, deck_y - 0.4, fz), Vector3(-6.0, deck_y, fz1), "floor")
	var stair_pts := PackedVector3Array([Vector3(-6.0, deck_y, start), Vector3(-6.0, deck_y, iz1 if dz > 0.0 else iz0)])
	k.railing(stair_pts, 1.0, "steel")
	k.railing(PackedVector3Array([Vector3(ix0, deck_y, start), Vector3(-8.0, deck_y, start)]), 1.0, "steel")


static func _eagle(k: LandmarkKit, p: Vector3) -> void:
	k.box(p + Vector3(0, 0.15, 0), Vector3(0.5, 0.3, 0.5), "bronze", 0.0, false)
	k.box(p + Vector3(0, 0.75, 0), Vector3(0.45, 0.9, 0.55), "bronze", 0.0, false)
	k.box(p + Vector3(0, 1.35, -0.25), Vector3(0.28, 0.3, 0.35), "bronze", 0.0, false)
	for s: float in [-1.0, 1.0]:
		_beam(k, p + Vector3(s * 0.2, 1.0, 0.05), p + Vector3(s * 1.5, 1.9, 0.25), 0.18, "bronze")
		_beam(k, p + Vector3(s * 1.5, 1.9, 0.25), p + Vector3(s * 2.0, 1.5, 0.35), 0.14, "bronze")


static func _sign(k: LandmarkKit, text: String, tz: float, tw: Dictionary) -> void:
	var hw := float(tw.half_width_m)
	for side: float in [-1.0, 1.0]:
		var x := side * (hw + 0.13)
		k.box(Vector3(x, 17.5, tz), Vector3(0.12, 1.4, 7.5), "sign", 0.0, false)
		var l := Label3D.new()
		l.name = "Sign_%d_%d" % [int(tz), int(side)]
		l.text = text
		l.font = SignMaker.font("playfair")  # D-197
		l.font_size = 140
		l.pixel_size = 0.01
		l.outline_size = 0
		l.modulate = Color(0.92, 0.82, 0.55)
		l.shaded = true
		l.double_sided = false
		l.position = Vector3(x + side * 0.08, 17.5, tz)
		l.rotation.y = side * PI * 0.5
		l.visibility_range_end = 400.0
		k.root.add_child(l)


static func _visitor_centre(k: LandmarkKit, v: Dictionary) -> void:
	var lo: Array = v.lo
	var hi: Array = v.hi
	var h := float(v.height_m)
	k.block(Vector3(lo[0], -3.0, lo[1]), Vector3(hi[0], h, hi[1]), "brick")
	k.block(Vector3(lo[0] - 0.1, -3.0, lo[1] - 0.1), Vector3(hi[0] + 0.1, 1.0, hi[1] + 0.1), "stone", false)
	k.hip_roof(Vector2(lo[0] - 0.8, lo[1] - 0.8), Vector2(hi[0] + 0.8, hi[1] + 0.8), h, float(v.roof_rise_m), "copper",
		float(hi[0]) - float(lo[0]) - (float(hi[1]) - float(lo[1])))
	for i in 9:   # D-218 windows along both long sides
		var wx := float(lo[0]) + 5.0 + i * 6.8
		for f: Array in [[float(lo[1]), PI], [float(hi[1]), 0.0]]:
			if absf(wx - (float(lo[0]) + float(hi[0])) * 0.5) < 6.0 and float(f[1]) > 0.0:
				continue
			var w := Transform3D(Basis(Vector3.UP, f[1]), Vector3(wx, 1.5, f[0]))
			WornTrim.bx(k, w * Transform3D(Basis(), Vector3(0, 1.1, 0.01)), Vector3(2.5, 2.2, 0.03), "pane_dark")
			WornTrim.window(k, w, 2.6, 2.2, 0.06, "timber", 3, 2, "pane_dark", [0, 1, 2, 3, 4, 5])
			if i % 3 == 1:
				WornTrim.boards(k, w * Transform3D(Basis(), Vector3(0, 0.1, 0.07)), 2.5, 2.0, 5, "wood", i)
	k.block(Vector3(float(lo[0]) - 0.9, h - 0.35, float(lo[1]) - 0.9), Vector3(float(hi[0]) + 0.9, h - 0.05, float(hi[1]) + 0.9), "timber", false)
	# Boarded-up entrance on the parking-lot (north) side.
	var cx := (float(lo[0]) + float(hi[0])) * 0.5
	k.block(Vector3(cx - 4.0, 0.0, float(lo[1]) - 0.15), Vector3(cx + 4.0, 3.2, float(lo[1])), "glass", false)
	for i in 5:
		k.box(Vector3(cx, 0.6 + i * 0.6, float(lo[1]) - 0.22), Vector3(8.4, 0.25, 0.05), "wood", 0.08 * (i % 2 * 2 - 1), false)


static func _lights(k: LandmarkKit, d: Dictionary) -> void:
	if d.has("lights2"):   # D-218 small pools of light, each with its own colour
		for q: Dictionary in d.lights2:
			var qc: Array = q.color
			WornTrim.lamp(k, Vector3(q.pos[0], q.pos[1], q.pos[2]), Color(qc[0], qc[1], qc[2]), float(q.energy), float(q.range), "Light")
		return
	var c: Array = d.light_color
	var i := 0
	for p: Array in d.lights:
		var l := OmniLight3D.new()
		l.name = "Light_%d" % i
		l.position = Vector3(p[0], p[1], p[2])
		l.light_color = Color(c[0], c[1], c[2])
		l.light_energy = float(d.light_energy)
		l.omni_range = float(d.light_range_m)
		l.shadow_enabled = false
		l.distance_fade_enabled = true
		l.distance_fade_begin = 60.0
		l.distance_fade_length = 20.0
		k.root.add_child(l)
		i += 1
