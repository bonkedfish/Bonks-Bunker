# FutsalState - D-226 everything a futsal match is at one moment, plain data: the ball, the six runners, who has it, score, clock, phase and what happened
# in the last step (`events`: [kind, slot or -1, number, more]). One on the host (the truth), one on every guest (what it was told, plus its forecast).
# Phases: "wait" (nobody plays) - "kickoff" (everybody on his spot) - "play" - "goal" - "over". Depends on: FutsalBall, FutsalRunner.
class_name FutsalState
extends RefCounted

const TRAIL := 12

var ball := FutsalBall.new()
var run: Array[FutsalRunner] = []
var brains: Array[FutsalBot] = []
var owner := -1          # slot with the ball at his feet
var last_touch := -1
var last_pass := -1      # the slot that passed to the scorer (assist)
var score := [0, 0]
var phase := "wait"
var timer := 0.0
var clock := 0.0
var golden := false      # level at 0:00: the next goal wins
var last_team := -1      # 0:00 and not level: this side has its last attack
var last_t := 0.0
var kick_team := 0
var winner := -1
var scorer := -1
var scorer_team := -1
var level := 1           # of the bots
var events: Array = []
var trail := PackedVector2Array()  # the ball's last places on the ground, newest at trail_at
var trail_at := 0
var stuck_t := 0.0
var time := 0.0


func _init(size := 3) -> void:
	for team in 2:
		for k in size:
			var r := FutsalRunner.new()
			r.team = team
			r.slot = team * size + k
			run.append(r)
			brains.append(FutsalBot.new())
	trail.resize(TRAIL)


func mark_trail() -> void:
	trail_at = (trail_at + 1) % TRAIL
	trail[trail_at] = ball.flat()


# The nearest the ball came to `at` in the last `ticks` ticks.
func trail_near(at: Vector2, ticks: int) -> float:
	var best := INF
	for k in mini(ticks + 1, TRAIL):
		best = minf(best, trail[(trail_at - k + TRAIL) % TRAIL].distance_to(at))
	return best
