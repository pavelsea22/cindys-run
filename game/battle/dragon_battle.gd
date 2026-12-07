class_name DragonBattle
extends Node
## The fight with the dragon (a jump can make him take off). Level calls step() once per physics tick: it works out who is in
## the fight, throws their carrots, breathes fire and takes life off whoever gets hit.
## A player has a life meter only while in the arena; at zero they die and respawn (floating up as an angel first).

signal player_defeated(player: PlayerController)
signal won

const TUNING_PATH := "res://game/tuning/dragon_battle.tres"

var dragon: Dragon
var tuning: BattleTuning
var fireballs: Array[Fireball] = []
var carrots: Array[ThrownCarrot] = []
## PlayerController -> {health: Health, meter: LifeMeter, cooldown: float, fighting: bool}
var _fighters: Dictionary = {}
var _won := false
## Decides which jumps make him fly. Seeded, so a run plays out the same every time.
var _rng := RandomNumberGenerator.new()
## The fighter he is following in the air.
var _followed: PlayerController = null


static func create(p_dragon: Dragon, p_tuning: BattleTuning = null) -> DragonBattle:
	var b := DragonBattle.new()
	b.name = "DragonBattle"
	b.dragon = p_dragon
	b.tuning = p_tuning if p_tuning else load(TUNING_PATH) as BattleTuning
	p_dragon.setup(b.tuning)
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
	if dragon.step(dt, anyone_fighting()):
		_breathe()
	_move_carrots(dt)
	_move_fireballs(dt, players)

	if dragon.defeated and not _won:
		_won = true
		for f in fireballs:
			f.queue_free()
		fireballs.clear()
		for p in players:
			_set_fighting(p, false)
		won.emit()


func _update_fighter(dt: float, p: PlayerController) -> void:
	var inside := not p.is_bubbled() and not p.is_dying() and dragon.in_arena(p.global_position)
	if inside and not _fighters.has(p):
		_add_fighter(p)
	if not _fighters.has(p):
		return
	_set_fighting(p, inside)
	var f: Dictionary = _fighters[p]
	f.health.step(dt)
	f.cooldown = maxf(f.cooldown - dt, 0.0)
	# Leaving the floor upward is a jump; some of them make him take off. Not the walk
	# assist's: a one-button player only ever has to jump the fire.
	var airborne := inside and not p.is_on_floor()
	if airborne and not f.airborne and p.velocity.y < 0.0 and not p.assists.walks():
		if _rng.randf() < tuning.fly_chance and dragon.take_off():
			_followed = p
	f.airborne = airborne
	# Blink while safe after a hit.
	p.modulate.a = 0.4 if f.health.safe_left > 0.0 and int(f.health.safe_left * 10.0) % 2 == 0 else 1.0
	# The walk assist has only one button, so it throws by itself.
	if inside and not p.frozen and f.cooldown <= 0.0 and (p.last_frame.throw_held or p.assists.walks()):
		f.cooldown = tuning.throw_cooldown
		var carrot := ThrownCarrot.create(p.global_position + Vector2(0, -12), dragon.global_position + Dragon.TARGET)
		dragon.get_parent().add_child(carrot)
		carrot.reset_physics_interpolation()
		carrots.append(carrot)


## Tells the dragon how high the one he follows is.
func _follow(players: Array[PlayerController]) -> void:
	if not dragon.is_flying():
		return
	if not is_instance_valid(_followed) or not is_fighting(_followed):
		for p in players:
			if is_fighting(p):
				_followed = p
				break
	if is_instance_valid(_followed) and is_fighting(_followed):
		dragon.follow(_height_of(_followed))


## Feet above the arena floor.
func _height_of(p: PlayerController) -> float:
	return maxf(dragon.floor_y() - (p.global_position.y + PlayerController.HITBOX.y / 2.0), 0.0)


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


func _breathe() -> void:
	var fire := Fireball.new()
	fire.speed = tuning.fireball_speed
	fire.position = dragon.mouth()
	fire.target_y = dragon.floor_y() - Fireball.ROLL_HEIGHT
	if dragon.is_flying():
		# Aimed at the jumper's height, but never so low that standing still isn't safe.
		var height := _height_of(_followed) if is_instance_valid(_followed) else 0.0
		fire.target_y = dragon.floor_y() - Fireball.air_height(height)
	dragon.get_parent().add_child(fire)
	fire.reset_physics_interpolation()
	fireballs.append(fire)


func _move_carrots(dt: float) -> void:
	for c: ThrownCarrot in carrots.duplicate():
		if c.step(dt, dragon.global_position + Dragon.TARGET):
			dragon.take_hit()
			carrots.erase(c)
			c.queue_free()


func _move_fireballs(dt: float, players: Array[PlayerController]) -> void:
	var end_x := dragon.global_position.x + Dragon.FRONT_X - dragon.arena_length - 64.0
	for fire: Fireball in fireballs.duplicate():
		fire.step(dt)
		var spent := fire.position.x < end_x
		for p in players:
			if spent or not is_fighting(p):
				continue
			if fire.hits(p.global_position):
				spent = true
				_hurt(p)
		if spent:
			fireballs.erase(fire)
			fire.queue_free()


func _hurt(p: PlayerController) -> void:
	var health: Health = _fighters[p].health
	if not health.hit(tuning.safe_time) or not health.is_empty():
		return
	reset_player(p)
	p.die(Ascension.DURATION if p.character.angel_sheet else 0.0)
	player_defeated.emit(p)
	if not tuning.dragon_keeps_damage:
		var others := _fighters.keys().any(func(o: Variant) -> bool: return o != p and is_fighting(o))
		if not others:
			dragon.health.refill()
