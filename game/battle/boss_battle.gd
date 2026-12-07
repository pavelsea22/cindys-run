class_name BossBattle
extends Node
## A boss fight. Level calls step() once per physics tick: it works out who is in the fight,
## throws their carrots, has the boss shoot and takes life off whoever gets hit.
## A player has a life meter only while in the arena; at zero they die and respawn (floating up as an angel first).

signal player_defeated(player: PlayerController)
signal won

var boss: Boss
var tuning: BattleTuning
var shots: Array[BossShot] = []
var carrots: Array[ThrownCarrot] = []
## PlayerController -> {health: Health, meter: LifeMeter, cooldown: float, fighting: bool}
var _fighters: Dictionary = {}
var _won := false
## Decides which jumps the boss reacts to. Seeded, so a run plays out the same every time.
var _rng := RandomNumberGenerator.new()
## The fighter whose jump the boss is following.
var _followed: PlayerController = null
## Counts shots, so two players take turns being aimed at.
var _shot_count := 0


static func create(p_boss: Boss, p_tuning: BattleTuning = null) -> BossBattle:
	var b := BossBattle.new()
	b.name = "BossBattle"
	b.boss = p_boss
	b.tuning = p_tuning if p_tuning else load(p_boss.tuning_path) as BattleTuning
	p_boss.setup(b.tuning)
	b._rng.seed = 7
	return b


func is_fighting(p: PlayerController) -> bool:
	return _fighters.has(p) and _fighters[p].fighting


func anyone_fighting() -> bool:
	return _fighters.keys().any(func(p: Variant) -> bool: return is_instance_valid(p) and is_fighting(p))


func health_of(p: PlayerController) -> Health:
	return _fighters[p].health if _fighters.has(p) else null


## Forget a player (they died, were reset or left): full life next time.
func reset_player(p: PlayerController) -> void:
	if not _fighters.has(p):
		return
	var f: Dictionary = _fighters[p]
	f.health.refill()
	f.cooldown = 0.0
	_set_fighting(p, false)


func step(dt: float, players: Array[PlayerController]) -> void:
	for p: Variant in _fighters.keys():
		if not is_instance_valid(p) or not players.has(p):
			_fighters.erase(p)
	for p in players:
		_update_fighter(dt, p)

	_follow(players)
	if boss.step(dt, anyone_fighting()):
		_shoot(players)
	_move_carrots(dt)
	_move_shots(dt, players)

	if boss.defeated and not _won:
		_won = true
		for shot in shots:
			shot.queue_free()
		shots.clear()
		for p in players:
			_set_fighting(p, false)
		won.emit()


func _update_fighter(dt: float, p: PlayerController) -> void:
	var inside := not p.is_bubbled() and not p.is_dying() and boss.in_arena(p.global_position)
	if inside and not _fighters.has(p):
		_add_fighter(p)
	if not _fighters.has(p):
		return
	_set_fighting(p, inside)
	var f: Dictionary = _fighters[p]
	f.health.step(dt)
	f.cooldown = maxf(f.cooldown - dt, 0.0)
	# Leaving the floor upward is a jump; the boss may react (the dragon takes off). Not to the
	# walk assist's: a one-button player only ever has to jump the shots.
	var airborne := inside and not p.is_on_floor()
	if airborne and not f.airborne and p.velocity.y < 0.0 and not p.assists.walks():
		if boss.react_to_jump(_rng):
			_followed = p
	f.airborne = airborne
	# Blink while safe after a hit.
	p.modulate.a = 0.4 if f.health.safe_left > 0.0 and int(f.health.safe_left * 10.0) % 2 == 0 else 1.0
	# The walk assist has only one button, so it throws by itself.
	if inside and not p.frozen and f.cooldown <= 0.0 and (p.last_frame.throw_held or p.assists.walks()):
		f.cooldown = tuning.throw_cooldown
		var carrot := _new_carrot(p)
		carrot.honey = p.character.id == "baby_bear"
		boss.get_parent().add_child(carrot)
		carrot.reset_physics_interpolation()
		carrots.append(carrot)


## Toward the boss, unless her back is to him: then the way she faces. The walk assist, which
## throws by itself, always throws at him.
func _new_carrot(p: PlayerController) -> ThrownCarrot:
	var from := p.global_position + Vector2(0, -12)
	var toward := 1 if boss.target().x >= from.x else -1
	if p.facing() != toward and not p.assists.walks():
		return ThrownCarrot.create_loose(from, p.facing())
	return ThrownCarrot.create(from, boss.target())


## Tells a flying boss how high the one it follows is.
func _follow(players: Array[PlayerController]) -> void:
	if not boss.is_flying():
		return
	if not is_instance_valid(_followed) or not is_fighting(_followed):
		for p in players:
			if is_fighting(p):
				_followed = p
				break
	if is_instance_valid(_followed) and is_fighting(_followed):
		boss.follow(_height_of(_followed))


## Feet above the arena floor.
func _height_of(p: PlayerController) -> float:
	return maxf(boss.floor_y() - (p.global_position.y + PlayerController.HITBOX.y / 2.0), 0.0)


func _add_fighter(p: PlayerController) -> void:
	var health := Health.create(tuning.player_health)
	var meter := LifeMeter.new()
	meter.health = health
	meter.position = Vector2(0, -46)
	p.add_child(meter)
	_fighters[p] = {"health": health, "meter": meter, "cooldown": 0.0, "fighting": false, "airborne": false}


func _set_fighting(p: PlayerController, on: bool) -> void:
	if not _fighters.has(p):
		return
	_fighters[p].fighting = on
	_fighters[p].meter.visible = on
	p.hold_ground = on
	if not on:
		p.modulate.a = 1.0


## Who the next shot is for: the one being followed, otherwise the fighters take turns.
func _aim(players: Array[PlayerController]) -> PlayerController:
	if boss.is_flying() and is_instance_valid(_followed) and is_fighting(_followed):
		return _followed
	var fighters := players.filter(func(p: PlayerController) -> bool: return is_fighting(p))
	return null if fighters.is_empty() else fighters[_shot_count % fighters.size()]


func _shoot(players: Array[PlayerController]) -> void:
	var at := _aim(players)
	if at == null:
		return
	var shot := boss.make_shot(at, _height_of(at))
	if shot == null:
		return
	_shot_count += 1
	boss.get_parent().add_child(shot)
	shot.reset_physics_interpolation()
	shots.append(shot)


func _move_carrots(dt: float) -> void:
	for c: ThrownCarrot in carrots.duplicate():
		var arrived := c.step(dt, boss.target())
		var broke := _break_shot(c.position)
		if arrived and not broke and not c.loose:
			boss.take_hit()
		if arrived or broke:
			carrots.erase(c)
			c.queue_free()


## A carrot that meets a breakable shot (a snowball) destroys it and is used up.
func _break_shot(carrot_at: Vector2) -> bool:
	for shot in shots:
		if shot.broken_by(carrot_at):
			shot.burst()
			return true
	return false


func _move_shots(dt: float, players: Array[PlayerController]) -> void:
	var end_x := boss.global_position.x + boss.front_x - boss.arena_length - 64.0
	for shot: BossShot in shots.duplicate():
		shot.step(dt)
		var spent := shot.position.x < end_x or shot.is_spent()
		for p in players:
			if spent or not is_fighting(p):
				continue
			if shot.hits(p.global_position):
				spent = shot.burst()
				_hurt(p)
		if spent:
			shots.erase(shot)
			shot.queue_free()


func _hurt(p: PlayerController) -> void:
	var health: Health = _fighters[p].health
	if not health.hit(tuning.safe_time) or not health.is_empty():
		return
	reset_player(p)
	p.die(Ascension.DURATION if p.character.angel_sheet else 0.0)
	player_defeated.emit(p)
	if not tuning.boss_keeps_damage:
		var others := _fighters.keys().any(func(o: Variant) -> bool: return o != p and is_fighting(o))
		if not others:
			boss.health.refill()
