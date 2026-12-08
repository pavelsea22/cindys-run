class_name EnemyThrows
extends Node
## Carrots (Baby Bear: honey pots) thrown at snakes and monkeys. With one in range, the throw
## button lobs at the nearest, on a ballistic arc; a hit kills it. Level calls step() once per
## physics tick. Boss fights throw their own (BossBattle), so fighters are left to it.
##
## Enemies are Snake and Monkey: each has `dead`, aim_point(), hit_rect() and kill().

const TUNING_PATH := "res://game/tuning/throw.tres"

var tuning: ThrowTuning = load(TUNING_PATH)
var enemies: Array[Node2D] = []
var carrots: Array[ThrownCarrot] = []
var _cooldowns: Dictionary = {}  # PlayerController -> seconds until they can throw again


## Can someone at `from` throw at something at `at`? Pure.
static func in_range(from: Vector2, at: Vector2, t: ThrowTuning) -> bool:
	var to := at - from
	return absf(to.x) <= t.range_x and to.y >= -t.range_up and to.y <= t.range_down


## The nearest living enemy `p` can reach, or null. `side`: 1 or -1 to look only that way.
func target_for(p: PlayerController, side: int = 0) -> Node2D:
	var best: Node2D = null
	var nearest := INF
	for e in enemies:
		if e.dead or not in_range(p.global_position, e.aim_point(), tuning):
			continue
		if side != 0 and (e.aim_point().x - p.global_position.x) * side < 0.0:
			continue
		var d := p.global_position.distance_to(e.aim_point())
		if d < nearest:
			best = e
			nearest = d
	return best


## Is there something to throw at for any of these players? (Shows the touch throw button.)
func anyone_in_range(players: Array[PlayerController]) -> bool:
	return players.any(func(p: PlayerController) -> bool:
		return not p.is_bubbled() and not p.is_dying() and target_for(p) != null)


func step(dt: float, players: Array[PlayerController], battle: BossBattle) -> void:
	for p in players:
		_cooldowns[p] = maxf(_cooldowns.get(p, 0.0) - dt, 0.0)
		if p.is_bubbled() or p.is_dying() or p.frozen or (battle and battle.is_fighting(p)):
			continue
		# The walk assist has only one button, so it throws by itself, as in a boss fight.
		if _cooldowns[p] <= 0.0 and (p.last_frame.throw_held or p.assists.walks()):
			_throw(p)
	_move_carrots(dt)


## At the nearest enemy she is facing. With her back to the only ones in range, it flies the
## way she faces (as with the bosses). Nothing in range: no throw.
func _throw(p: PlayerController) -> void:
	var target := target_for(p, 0 if p.assists.walks() else p.facing())
	if target == null and target_for(p) == null:
		return
	var from := p.global_position + Vector2(0, -12)
	var carrot: ThrownCarrot
	if target:
		var to: Vector2 = target.aim_point()
		var time := clampf(from.distance_to(to) / ThrownCarrot.SPEED, tuning.min_flight, tuning.max_flight)
		carrot = ThrownCarrot.create(from, to, time)
	else:
		carrot = ThrownCarrot.create_loose(from, p.facing())
	carrot.honey = p.character.id == "baby_bear"
	_cooldowns[p] = tuning.cooldown
	get_parent().add_child(carrot)
	carrot.reset_physics_interpolation()
	carrots.append(carrot)


## Whatever living enemy a carrot touches on the way is killed, and the carrot is used up.
func _move_carrots(dt: float) -> void:
	for c: ThrownCarrot in carrots.duplicate():
		var done := c.step(dt)
		for e in enemies:
			if not e.dead and e.hit_rect().has_point(c.global_position):
				e.kill()
				done = true
				break
		if done:
			carrots.erase(c)
			c.queue_free()
