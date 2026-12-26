# ProbeTimer - test helper: a Node placed between siblings that stamps the time when its turn to _process comes, so
# the gap between two probes is what the nodes between them cost that frame. Used by tests/startup_hitch.gd.
extends Node

var stamp := 0
var label := ""


func _process(_delta: float) -> void:
	stamp = Time.get_ticks_usec()
